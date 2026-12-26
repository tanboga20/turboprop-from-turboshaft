function M = designMass(res, P)
%DESIGNMASS The mass of a design as its drawn parts weigh it, and the estimate of the search.
%   M = gbd.cad.designMass(res) for the gbd.run result res of a design.
%   M = gbd.cad.designMass(res, P) with its part plan P (gbd.cad.partPlan) already at hand.
%
%   M is a struct with
%     drawn     sum of the drawn parts of the reducer and of the bolts, nuts, washers, dowels,
%               pins and snap rings that belong to them [kg]: the mass the app shows
%     estimate  the mass the search compared the designs with, res.R.best.mass.total [kg]
%               (gbd.arch.layout.drawnMass, a closed form of the same parts)
%     diff_pct  100 (estimate/drawn - 1) [%]
%     with_oil  the same with the oil system of the plan P [kg]: the ribs and the holes the oil needs in the
%               parts of the gearbox, the parts made for the oil on this gearbox and the screws of its
%               clamps. NaN without an oil system in P
%     groups    struct array of the groups of parts: id, drawn and estimate [kg]. The groups
%               are own (pinions and suns with the shafts they are cut on), gears, planets
%               (with their rollers), carrier (with the planet pins), ring, prop (the propeller
%               shaft with its flange), bearings, coupling, housing and fasteners; one that
%               neither side has is left out
%   Not in it are what the app does not draw with the reducer: the accessory gearbox and its
%   drives, the seals and the sensors. The oil system stands apart in with_oil, without its bought
%   parts (P.oil.beside, P.mass.oil_unknown). NaN and no groups without a design.
%   A weighed design keeps its drawn mass in L.mass.drawn (gbd.arch.select.weigh); that value is
%   taken when no plan is given and the groups are not asked for (one output more would plan
%   again: gbd.cad.designMass(res, gbd.calc.shared.designPlan(res)) gives them).

M = struct('drawn', NaN, 'estimate', NaN, 'diff_pct', NaN, 'with_oil', NaN, 'groups', struct('id', {}, 'drawn', {}, 'estimate', {}));
if isempty(gbd.arch.parts(res).arch)
    return
end
m = res.R.best.mass;
M.estimate = m.total;
if nargin < 2
    if isfield(m, 'drawn') && isfinite(m.drawn)
        M.drawn = m.drawn;
        M.diff_pct = 100 * (M.estimate / M.drawn - 1);
        return
    end
    P = gbd.calc.shared.designPlan(res);
end
[parts, bolts] = ofGearbox(P);
if isfield(P, 'oil')
    M.with_oil = sum([parts.qty] .* [parts.mass_kg]) + bolts + gbd.cad.partsMass(P).mass.oil_kg;
    [parts, bolts] = deal(P.oil.dry.parts, P.oil.dry.hardware_kg);
    parts = parts(~ismember([parts.group], [5 6]));
end
id = {'own', 'gears', 'planets', 'carrier', 'ring', 'prop', 'bearings', 'coupling', 'housing', 'fasteners'};
drawn = zeros(1, numel(id));
for p = parts
    k = strcmp(id, groupOf(p.id));
    drawn(k) = drawn(k) + p.qty * p.mass_kg;
end
drawn(end) = drawn(end) + bolts;
M.drawn = sum(drawn);
M.diff_pct = 100 * (M.estimate / M.drawn - 1);
estimate = estimateOf(m, id);
for k = find(drawn > 0 | estimate > 0)
    M.groups(end + 1) = struct('id', id{k}, 'drawn', drawn(k), 'estimate', estimate(k));
end
end

function [parts, bolts] = ofGearbox(P)
% The parts of the reducer itself and the mass of its bolts, screws, pins and rings [kg].
parts = reshape(P.parts, 1, []);
parts = parts([parts.group] ~= 5 & [parts.group] ~= 6);         % 5 the oil system, 6 the accessory gearbox
hardware = reshape(P.layout.hardware, 1, []);
bolts = sum([hardware.qty] .* [hardware.mass_kg]);
end

function g = groupOf(id)
% The group of a drawn part by its id.
id = regexprep(id, '[12]$', '');
if startsWith(id, 'spacer_')
    id = regexprep(id, '_[a-z]$', '');          % a ring on a shaft counts with the shaft
end
if startsWith(id, {'housing', 'liner', 'retainer'})
    g = 'housing';
elseif startsWith(id, 'brg_')
    g = 'bearings';
elseif any(strcmp(id, {'gear', 'idler_gear'}))
    g = 'gears';
elseif any(strcmp(id, {'carrier', 'planet_pin'}))
    g = 'carrier';
elseif startsWith(id, 'planet')
    g = 'planets';
elseif any(strcmp(id, {'ring', 'coupling'}))
    g = id;
elseif any(strcmp(id, {'prop_shaft', 'spacer_prop'}))
    g = 'prop';
else
    g = 'own';
end
end

function e = estimateOf(m, id)
% The groups of the estimate from the fields of L.mass; a result saved with an older mass model
% may have fields of its own, which no group holds.
e = zeros(1, numel(id));
to = struct('pinion', 'own', 'idler_pinions', 'own', 'sun', 'own', 'gear', 'gears', 'idler_gears', 'gears', ...
    'planets', 'planets', 'carrier', 'carrier', 'ring', 'ring', 'prop_shaft', 'prop', 'shafts', 'own', ...
    'bearings', 'bearings', 'coupling', 'coupling', 'housing', 'housing', 'fasteners', 'fasteners');
for f = fieldnames(m).'
    name = regexprep(f{1}, '[12]$', '');
    if isfield(to, name)
        k = strcmp(id, to.(name));
        e(k) = e(k) + m.(f{1});
    end
end
if isfield(m, 'prop_shaft')
    e(1) = e(1) - m.prop_shaft;                 % a share of the shafts
end
end
