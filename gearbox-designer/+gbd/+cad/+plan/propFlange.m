function F = propFlange(params, d_o, load)
%PROPFLANGE The propeller flange of the shaft: the bolts and dowels that join the propeller.
%   F = gbd.cad.plan.propFlange(params, d_o, load): params the inputs of the run (res.params),
%   d_o [mm] the outer diameter of the propeller shaft, load what the flange passes at the
%   limit load: T [N m] the torque, M [N m] the bending moment (gyroscopic moment and weight),
%   F [N] the thrust, and sy [MPa] the yield strength of the shaft steel. Where they are given
%   too, T0 [N m], the torque at take-off, and su [MPa], the tensile strength, bring in the fault
%   of the propeller control (the page of the special cases), and holds(d), true where a shaft of
%   the outer diameter d carries the propeller, lets the end of the shaft be thinner. Left out,
%   the flange has the pattern of its propeller and nothing is checked.
%
%   The propeller is the entry of the propeller library with the diameter, mass and blade
%   count of the inputs. data/cad/propeller_flanges.csv holds the bolt circles that the type
%   certificates publish. The holes have the diameter of the bolts: the clearance is a matter
%   of the maker's installation drawing. A propeller of the library that stands for a class
%   (given = 0 there) and one the library does not know have no flange of their own. The first
%   keeps the pattern of its row where that holds. Else the app takes the published pattern with
%   the lightest flange that carries the load. Where none does, it sizes one of
%   its own, and the propeller has to be made for it: the lightest flange of the threads M12 to
%   M24, class 10.9, with 8, 12 or 16 bolts that pass the checks of the bolt page
%   (gbd.calc.bolt.compute, mode 'axial'). Dowels as thick as the bolts stand midway between
%   them. The bolts are at least four diameters apart, so that one diameter of steel is left
%   between a bolt and a dowel (assumption of the app).
%
%   The dowels alone carry the torque. Friction between the faces helps, but it hangs on how
%   the propeller is tightened, which its maker prescribes, so it is not counted. Shear of a
%   dowel: 2 T/(D_c n) over its section, at most that of the shaft steel with the yield safety
%   1.5, as the shaft-hub page takes it for spline teeth. A hardened dowel is stronger than
%   that. All dowels count as equally loaded in a published pattern. In one of the app only the
%   share rule('prop_dowel_share') of them counts, as no pattern is drilled without error.
%   The flange is a plate held by the shaft. The most loaded bolt bends the sector of it that
%   belongs to this bolt, at the shaft as wide as the round over the number of bolts: t =
%   sqrt(6 F_A (D_c - d_o)/2 / (pi d_o/n sy/1.5)). The neighbours help in fact, so this is on
%   the safe side.
%   The pattern of a given propeller stays as it is. The app chooses only the class of its bolts, the weakest of
%   8.8, 10.9 and 12.9 that passes the page of the bolts, as the certificates do not give one. An
%   inch bolt counts there as the metric one next below it. Where the shaft is too thick for the
%   circle, its end behind the flange is made thinner, if that end still holds. Where the pattern
%   does not carry the load, the text says so and names the next one: a larger flange of the same
%   makers (N, P and A of data/cad/propeller_flanges.csv), else one of the app.
%   Fields of F, lengths in mm:
%     given      true where the pattern is that of the propeller itself
%     taken      true where the app took the pattern of another propeller (state 'known')
%     state      'known', 'own' (sized here), 'unknown' (no pattern and no load given), 'tight'
%                (the bolts of the pattern do not fit round this shaft: they need a bolt
%                diameter between their circle and the shaft, and the shaft cannot be thinner)
%                or 'weak' (the published dowels or bolts do not carry the load, or no pattern of
%                the app does)
%     propeller, model, flange   its id in the library, its model and the letter of its flange
%     n, d_bolt, circle, dowels, d_dowel   the pattern; NaN when it is not known
%     class      the property class of the bolts, '' without a load or where none is enough
%     nose       the diameter of the shaft behind the flange, d_o where it need not be thinner
%     thread     'M16', '' for a published pattern
%     tau, tau_all, dowels_needed   the shear of a dowel [MPa], the allowed one, and how many
%                dowels of this size it takes; NaN without a load. Of the limit load and the two
%                cases of the propeller fault (nothing yields, nothing breaks) the worst one, worst
%                'limit', 'fault' or 'break'
%     t          the thickness of the flange: rule('flange_t'), or what its bending asks for
%     d          the diameter of the flange: rule('flange_d_ratio') d_o, or as much as leaves
%                1.5 bolt diameters from the centre of a bolt to the edge (NASA RP-1228, as the joint of
%                the housing)
%     holes      rows [x y d] of the bolts, 0x3 without holes
%     dowel_holes   the same of the dowels; 0x3 for a published pattern, whose dowel places are
%                not published
%     gap        how far the flange stands ahead of the housing: rule('flange_gap'), or as much
%                as the bolts need to be put in from behind, the flange and
%                rule('prop_bolt_reach') bolt diameters for thread and head
%     source_tr, source_en
%     text_tr, text_en   what the flange has and what it lacks

if nargin < 3
    load = [];
end
F = struct('state', 'unknown', 'given', false, 'taken', false, 'propeller', '', 'model', '', 'flange', '', 'n', NaN, 'd_bolt', NaN, ...
    'circle', NaN, 'dowels', NaN, 'd_dowel', NaN, 'class', '', 'thread', '', 'tau', NaN, 'tau_all', NaN, ...
    'worst', 'limit', 'nose', d_o, 'dowels_needed', NaN, 't', gbd.cad.rule('flange_t'), 'd', gbd.cad.rule('flange_d_ratio') * d_o, 'holes', zeros(0, 3), ...
    'dowel_holes', zeros(0, 3), 'gap', gbd.cad.rule('flange_gap'), 'source_tr', '', 'source_en', '', ...
    'text_tr', '', 'text_en', '');
root = fileparts(fileparts(fileparts(fileparts(mfilename('fullpath')))));
T = gbd.lib.readLibrary(fullfile(root, 'data', 'cad', 'propeller_flanges.csv'), ...
    {'bolts', 'bolt_in', 'circle_in', 'dowels', 'dowel_in', 'given'});
L = gbd.lib.propellers();
given = [number(params, 'D_prop_m'), number(params, 'prop_mass_kg'), number(params, 'prop_blades')];
k = find(all(abs([L.D_m, L.mass_kg, L.blades] - given) < 1e-6, 2), 1);
row = [];
if ~isempty(k)
    F.propeller = char(L.id(k));
    row = find(T.propeller == L.id(k), 1);
end
if isempty(row)
    F = freePattern(F, d_o, load, T, {'', ''});
    return
end
G = F;
F = drawnFrom(F, T(row, :));
F.given = T.given(row) == 1;
if ~F.given && ~isempty(load) && ~holdsLoad(necked(F, d_o, load), load)
    F = freePattern(G, d_o, load, T, gbd.calc.shared.say('cadplan_flange_class', F.model));
    return
end
F = necked(F, d_o, load);
if F.nose > F.circle - 2 * F.d_bolt + 1e-9
    F.state = 'tight';
    text = gbd.calc.shared.say('cadplan_prop_flange_tight', F.model, F.circle, d_o);
    text = withNext(text, F, d_o, load, T);
    [F.text_tr, F.text_en] = text{:};
    return
end
F.state = 'known';
F = sheared(bolted(drilled(thick(F, F.nose, load), 0), load), load);
text = gbd.calc.shared.say('cadplan_prop_flange_known', F.model, F.n, F.d_bolt, F.circle);
if F.nose < d_o
    text = strcat(text, {' '}, gbd.calc.shared.say('cadplan_flange_nose', F.nose, d_o));
end
if F.dowels_needed > F.dowels
    F.state = 'weak';
    text = gbd.calc.shared.say('cadplan_prop_flange_weak', F.model, F.dowels, F.d_dowel, ...
        gbd.calc.shared.say(['cadplan_flange_case_' F.worst]), F.tau, F.tau_all, F.dowels_needed);
elseif ~isempty(load) && isempty(F.class)
    F.state = 'weak';
    text = gbd.calc.shared.say('cadplan_flange_bolts', F.model, F.n, F.d_bolt);
end
if strcmp(F.state, 'weak')
    text = withNext(text, F, d_o, load, T);
end
[F.text_tr, F.text_en] = text{:};
end

function F = freePattern(F, d_o, load, T, before)
% The flange of a propeller that brings none: the published pattern with the lightest flange that
% carries the load, else one of the app. The text starts with before.
best = [];
for k = 1:height(T) * ~isempty(load)
    G = necked(drawnFrom(F, T(k, :)), d_o, load);
    if ~holdsLoad(G, load)
        continue
    end
    G = sheared(bolted(drilled(thick(G, G.nose, load), 0), load), load);
    if isempty(best) || G.d^2 * G.t < best.d^2 * best.t - 1e-9
        best = G;
    end
end
if isempty(best)
    F = ownPattern(F, d_o, load);
    text = {F.text_tr, F.text_en};
else
    F = best;
    [F.state, F.taken] = deal('known', true);
    text = gbd.calc.shared.say('cadplan_prop_flange_taken', F.model, F.flange, F.n, F.d_bolt, F.circle, F.dowels, F.d_dowel);
    if F.nose < d_o
        text = strcat(text, {' '}, gbd.calc.shared.say('cadplan_flange_nose', F.nose, d_o));
    end
end
text = strtrim(strcat(before, {' '}, text));
[F.text_tr, F.text_en] = text{:};
end

function ok = holdsLoad(F, load)
% A published pattern with room for its bolts round the shaft whose bolts and dowels carry the load.
ok = F.nose <= F.circle - 2 * F.d_bolt + 1e-9;
if ok
    F = sheared(bolted(F, load), load);
    ok = ~isempty(F.class) && F.dowels >= F.dowels_needed;
end
end

function F = drawnFrom(F, t)
% The pattern of the row t of the published ones.
[F.source_tr, F.source_en] = deal(char(t.source_tr), char(t.source_en));
[F.model, F.flange, F.n, F.dowels] = deal(char(t.model), char(t.flange), t.bolts, t.dowels);
[F.d_bolt, F.circle, F.d_dowel] = deal(25.4 * t.bolt_in, 25.4 * t.circle_in, 25.4 * t.dowel_in);
end

function F = necked(F, d_o, load)
% The end of the shaft behind the flange, F.nose: thinner where the bolts need the room, in whole
% millimetres, if that end still carries the propeller.
F.nose = d_o;
d = floor(F.circle - 2 * F.d_bolt + 1e-9);
if d_o > F.circle - 2 * F.d_bolt + 1e-9 && isfield(load, 'holds') && load.holds(d)
    F.nose = d;
end
end

function text = withNext(text, F, d_o, load, T)
% The text with the nearest pattern that carries the load: the next larger published one round
% this shaft, else one of the app.
if isempty(load)
    return
end
[~, order] = sortrows([T.circle_in, T.dowels]);
for k = reshape(order, 1, [])
    G = necked(drawnFrom(F, T(k, :)), d_o, load);
    if T.circle_in(k) * 25.4 >= F.circle - 1e-9 && holdsLoad(G, load)
        text = strcat(text, {' '}, gbd.calc.shared.say('cadplan_flange_next', G.model, G.flange, G.n, ...
            G.d_bolt, G.circle, G.dowels, G.d_dowel));
        return
    end
end
G = ownPattern(F, d_o, load);
if strcmp(G.state, 'own')
    text = strcat(text, {' '}, gbd.calc.shared.say('cadplan_flange_next_own', G.n, G.thread, G.circle, G.dowels, ...
        G.d_dowel));
end
end

function F = bolted(F, load)
% The weakest property class that lets the bolts of a published pattern pass their page.
F.class = '';
if isempty(load)
    return
end
in = gbd.calc.defaults(gbd.calc.bolt.spec());
threads = gbd.calc.bolt.tables();
[in.bolt_mode, in.thread, in.FA_N] = deal('axial', ...
    char(threads.size(find(threads.d <= F.d_bolt + 1e-9, 1, 'last'))), 4000 * load.M / (F.n * F.circle) + load.F / F.n);
for c = {'8.8', '10.9', '12.9'}
    in.strength_class = ['c' strrep(c{1}, '.', '_')];
    if gbd.calc.bolt.holds(in)
        F.class = c{1};
        return
    end
end
end

function F = ownPattern(F, d_o, load)
% The lightest pattern of the app that passes, F.state 'unknown' without a load. The sizing of the
% shafts asks for the same diameters again and again, with other bores: the patterns are kept.
persistent asked found
if isempty(asked)
    [asked, found] = deal({});
end
if isfield(load, 'holds')                   % a function is never equal to another; not needed here
    load = rmfield(load, 'holds');
end
k = find(cellfun(@(x) isequaln(x, {F, d_o, load}), asked), 1);
if isempty(k)
    k = min(numel(asked), 99) + 1;
    [asked, found] = deal([asked(max(1, end - 98):end), {{F, d_o, load}}], ...
        [found(max(1, end - 98):end), {searched(F, d_o, load)}]);
end
F = found{k};
end

function F = searched(F, d_o, load)
% The search behind ownPattern: all threads and numbers of bolts.
if isempty(load)
    text = gbd.calc.shared.say('cadplan_prop_flange_unknown');
    [F.text_tr, F.text_en] = text{:};
    return
end
in = gbd.calc.defaults(gbd.calc.bolt.spec());
[in.strength_class, in.bolt_mode] = deal('c10_9', 'axial');
best = [];
for d = [12 14 16 20 24]
    for n = [8 12 16]
        G = F;
        [G.n, G.d_bolt, G.d_dowel, G.class, G.thread, G.model, G.flange, G.nose] = ...
            deal(n, d, d, '10.9', sprintf('M%d', d), '', '', d_o);
        head = gbd.cad.rule('prop_bolt_head') * d;
        G.circle = max(d_o + head + 2 * gbd.cad.rule('running_clearance') + d, 4 * d * n / pi);
        [in.thread, in.FA_N] = deal(G.thread, 4000 * load.M / (n * G.circle) + load.F / n);
        if ~gbd.calc.bolt.holds(in)
            continue
        end
        G.dowels = n;                                      % one between every two bolts, or fewer
        G = sheared(G, load);
        may = [n / 4, n / 2, n];
        may = may(gbd.cad.rule('prop_dowel_share') * may >= G.dowels_needed);
        if isempty(may)
            continue
        end
        G.dowels = may(1);
        G = drilled(thick(sheared(G, load), d_o, load), G.dowels);
        G.tau = G.tau / gbd.cad.rule('prop_dowel_share');  % of those that carry
        if isempty(best) || G.d^2 * G.t < best.d^2 * best.t
            best = G;
        end
    end
end
if isempty(best)
    F.state = 'weak';
    text = gbd.calc.shared.say('cadplan_prop_flange_none');
else
    F = best;
    F.state = 'own';
    text = gbd.calc.shared.say('cadplan_prop_flange_own', F.n, F.thread, F.dowels, F.d_dowel, F.circle);
end
[F.text_tr, F.text_en] = text{:};
end

function F = sheared(F, load)
% The shear of the dowels under the torque and how many it takes, in the worst of three cases: the
% limit load with the safety 1.5 of the shaft-hub page, and the fault of the propeller control,
% where nothing may yield, and nothing may break under 1.5 times as much.
if isempty(load)
    return
end
one = pi / 4 * F.d_dowel^2 * F.circle / 2000;               % N m that a dowel carries at 1 MPa
cases = {'limit', load.T, load.sy / sqrt(3) / gbd.audit.limit('joint_yield', 'L')};
if all(isfield(load, {'T0', 'su'}))
    k = faultFactors();
    cases = [cases; {'fault', k(1) * load.T0, load.sy / sqrt(3); 'break', k(1) * k(2) * load.T0, load.su / sqrt(3)}];
end
[~, w] = max([cases{:, 2}] ./ [cases{:, 3}] - 1e-9 * (0:size(cases, 1) - 1));
[F.worst, all_T, F.tau_all] = cases{w, :};
[F.tau, F.dowels_needed] = deal(all_T / F.dowels / one, ceil(all_T / one / F.tau_all - 1e-9));
end

function k = faultFactors()
% How far the fault of the propeller control raises the torque, and the factor of the ultimate
% load: the defaults of the page of the special cases.
persistent K
if isempty(K)
    d = gbd.calc.defaults(gbd.calc.special.spec());
    K = [d.kprop, d.kult];
end
k = K;
end

function F = thick(F, d_o, load)
% The thickness of the flange under its most loaded bolt, whole millimetres.
if isempty(load)
    return
end
FA = 4000 * load.M / (F.n * F.circle) + load.F / F.n;
t = sqrt(6 * FA * (F.circle - d_o) / 2 / (pi * d_o / F.n * load.sy / gbd.audit.limit('joint_yield', 'L')));
F.t = max(F.t, ceil(t - 1e-9));
end

function F = drilled(F, dowels)
% The flange for this pattern: its diameter, its way from the housing, the places of the bolts
% and, for a pattern of the app, of the dowels between them.
F.d = max(F.d, F.circle + 3 * F.d_bolt);
F.gap = max(F.gap, F.t + gbd.cad.rule('prop_bolt_reach') * F.d_bolt ...
    + gbd.cad.rule('running_clearance'));
at = @(a, d) [F.circle / 2 * cosd(a), F.circle / 2 * sind(a), repmat(d, numel(a), 1)];
F.holes = at(90 + 360 / F.n * (0:F.n - 1).', F.d_bolt);
if dowels > 0
    F.dowel_holes = at(90 + 180 / F.n + 360 / dowels * (0:dowels - 1).', F.d_dowel);
end
end

function x = number(S, name)
x = NaN;
if isfield(S, name) && isnumeric(S.(name)) && isscalar(S.(name))
    x = S.(name);
end
end
