function E = massEstimate(res)
%MASSESTIMATE The estimated installed mass of a design with its band [kg].
%   E = gbd.arch.massEstimate(res) estimates, from the design of a gbd.run result, the
%   mass of the gearbox as built and installed. It changes nothing of the design: the
%   ranking uses the total mass of the app (m_total).
%
%     core          the total mass the app computes, res.R.best.mass.total
%     k             the factor: the geometric mean of mass_kg/app_kg over the rows of
%                   data/gearbox_masses.csv that calibrate it
%     installed     core * k
%     lo, hi        the band: the smallest and the largest of installed and the relations
%                   that apply (in_range); both installed when none applies
%     methods       1x3 struct array of published mass relations: id, name_tr/en, value,
%                   source_tr/en, source_url, in_range and state_tr/en (in the band, or
%                   why not)
%     anchors       the rows of the library (table), every one with its kind: 'measured',
%                   'design' (a design study), 'derived' or 'bound'
%     calibrating   nx1 logical, the rows of anchors that give k: a measured gearbox or a
%                   design whose app_kg, the total mass of the app's design for the same
%                   duty, is recorded; a derived mass or a bound never does
%     n_measured    how many of them are measured gearboxes
%     rough         true below three measured gearboxes
%     note_tr/en    what the numbers rest on, in words: a paragraph each for what the
%                   installed mass is, where the factor comes from and the band
%   Without a design (res empty, not ok, or a mass that is not finite) the masses are NaN.
%   Nothing is searched here: app_kg is recorded in the library with how it was made.
%
%   The relations are given the rated power, the power an engine is known by; the design is
%   sized for the larger of the take-off torque and the torque limit. The note says so.
%   P in hp, n and N in rpm (input and propeller), W in lb:
%     WATE-2   W = 324 (P/N)^0.8, NASA CR-159481, PDF p. 47, eq. 29. The report does not
%              name the speed; the turboprop equation of WATE-S (NTRS 19830008072, PDF
%              p. 47, eq. 46) has the same form with the propeller speed. That equation,
%              471.86 (P/N)^0.8, is not used: it does not give the gearbox weight of the
%              report's own sample case (PDF p. 107: 1098.9 hp, 1467 rpm, 214.9 lb)
%     NNEP     W = (0.0174 Q + 45) (0.118 n/N)^0.5, Q the propeller torque in lb ft, NASA
%              TM-83458, PDF pp. 7, 15, 17 and 40
%     AFDD00   W = 95.7634 P^0.78137 n^0.09899 / N^0.80686 (one rotor), NASA
%              TP-2015-218751, p. 236; fitted to 52 rotorcraft, never applied to a
%              propeller, shown for comparison
%   Assumption of the app: WATE-2 and NNEP apply from 1,000 to 2,500 hp, the range NASA
%   TM-83458 (PDF p. 7) gives for the dimensions of turboprop gearboxes; neither report
%   gives a range for the weight.

root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
A = gbd.lib.readLibrary(fullfile(root, 'data', 'gearbox_masses.csv'), ...
    {'P_kW', 'n_in', 'n_out', 'T_out_Nm', 'mass_kg', 'mass_hi_kg', 'app_kg'});
use = ismember(A.kind, ["measured", "design"]) & isfinite(A.app_kg);

E.core = coreMass(res);
E.k = exp(mean(log(A.mass_kg(use) ./ A.app_kg(use))));
E.installed = E.core * E.k;
E.methods = relations(res);
values = [E.installed, E.methods([E.methods.in_range]).value];
E.lo = min(values, [], 'includenan');
E.hi = max(values, [], 'includenan');
E.anchors = A;
E.calibrating = use;
E.n_measured = sum(use & A.kind == "measured");
E.rough = E.n_measured < 3;
[E.note_tr, E.note_en] = note(E);
end

function m = coreMass(res)
m = NaN;
if ~isempty(res) && res.ok && isfinite(res.R.best.mass.total)
    m = res.R.best.mass.total;
end
end

function M = relations(res)
LB = 0.45359237;                        % kg per lb
P = param(res, 'P_rated_kW') / 0.745699872;    % hp (550 lb ft/s)
n = param(res, 'n_out_rpm');
N = param(res, 'n_prop_rpm');
Q = 33000 * P / (2 * pi * N);           % lb ft
known = isfinite(P) && isfinite(n) && isfinite(N);
inPower = known && P >= 1000 && P <= 2500;
M = [relation('wate2', LB * 324 * (P / N)^0.8, inPower, 'power', '19790006875')
    relation('nnep', LB * (0.0174 * Q + 45) * (0.118 * n / N)^0.5, inPower, 'power', '19830024539')
    relation('afdd00', LB * 95.7634 * P^0.78137 * n^0.09899 / N^0.80686, false, 'rotor', '')]';
M(3).source_url = 'https://rotorcraft.arc.nasa.gov/Publications/files/Johnson%20TP-2015-218751.pdf';
if ~known
    s = gbd.calc.shared.say('mass_out_input');
    [M.state_tr] = deal(s{1});
    [M.state_en] = deal(s{2});
end
end

function r = relation(id, value, inRange, reason, ntrs)
key = ['mass_out_' reason];
if inRange
    key = 'mass_in_range';
end
name = gbd.calc.shared.say(['mass_rel_' id]);
src = gbd.calc.shared.say(['mass_src_' id]);
state = gbd.calc.shared.say(key);
r = struct('id', id, 'name_tr', name{1}, 'name_en', name{2}, 'value', value, ...
    'source_tr', src{1}, 'source_en', src{2}, 'source_url', ['https://ntrs.nasa.gov/citations/' ntrs], ...
    'in_range', inRange, 'state_tr', state{1}, 'state_en', state{2});
end

function x = param(res, id)
% A number of the inputs and derived values of the run; NaN when it has none.
x = NaN;
if ~isempty(res) && isstruct(res.params) && isfield(res.params, id) && isscalar(res.params.(id))
    x = double(res.params.(id));
end
end

function [tr, en] = note(E)
[tr, en] = deal('');
if isnan(E.core)
    return
end
fmt = @(x, n) {gbd.ui.fmt(x, 'tr', 'Decimals', n), gbd.ui.fmt(x, 'en', 'Decimals', n)};
parts = gbd.calc.shared.say('mass_note_core', fmt(E.core, 2), fmt(E.k, 3));
row = E.anchors(E.calibrating, :);
if height(row) == 1
    parts(2, :) = gbd.calc.shared.say('mass_note_one', fmt(row.mass_kg, 2), fmt(row.app_kg, 2));
else
    parts(2, :) = gbd.calc.shared.say('mass_note_mean', height(row));
end
parts(3, :) = gbd.calc.shared.say('mass_note_measured', E.n_measured);
if E.rough
    parts(4, :) = gbd.calc.shared.say('mass_note_rough');
end
nBand = sum([E.methods.in_range]);
if nBand > 0
    parts(end + 1, :) = gbd.calc.shared.say('mass_note_band', nBand);
else
    parts(end + 1, :) = gbd.calc.shared.say('mass_note_noband');
end
last = size(parts, 1);
paragraphs = @(j) strjoin({parts{1, j}, strjoin(parts(2:last - 1, j), ' '), parts{last, j}}, newline);
[tr, en] = deal(paragraphs(1), paragraphs(2));
end
