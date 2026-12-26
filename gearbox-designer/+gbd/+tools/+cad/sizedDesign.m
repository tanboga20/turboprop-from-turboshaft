function S = sizedDesign(res, S, say, further)
%SIZEDDESIGN The housing and the carriers of a design sized by the app, as the inputs of the tool cad.mounts keep them.
%   S = gbd.tools.cad.sizedDesign(res, S, say): res a gbd.run result with a design, S a struct with the
%   choices coupling and mount ('auto' each when left out), say as opts.progress of
%   gbd.calc.housingfea.sizeDesign, which does the work, takes minutes and ends with the error gbd:stopped when it is
%   stopped before a design holds. S gets, as numbers and tables a
%   project file can hold:
%     of       the design it belongs to (gbd.tools.cad.designMark); bearings, the chosen bearings the housing was sized
%              round (gbd.tools.cad.bearingMark); held, whether all conditions hold; mass, the
%              mass of all drawn parts with the housing of the rules and with that found [kg]
%     walls    one row for each zone (gbd.calc.housingfea.zoneNames): there, before and after [mm], kg_before, kg_after; why,
%              what keeps it from being thinner: the id of a condition with load, a, b and place (its zone), 'cast'
%              for the thinnest wall that can be cast, 'oil' for the room between the ribs, 'rule' for the flange, 'none' where no single condition does
%     limits   one row for each condition: id, a, b, unit, sense, limit, before, after, missed
%     runs     one row for each solution: t1 to t9 [mm], kg, use, fine
%     wider    how much the diameter of the housing grew with these walls so that its oil runs off [mm]
%              (gbd.cad.oil.sumpWider)
%     ribs     how many ribs stand round the nose by the rules and in the housing found
%     helix    a, b, um, crown: the helix corrections and crowns of the meshes of two shafts
%     steps, checks, took   the ladder of the planets' parts and the row taken, [] and 0 without
%     carriers one row for each planetary stage (gbd.calc.carrierfea.sizeCarriers), [] without
%     ways     one row for each way to hold the planets that was compared: coupling, mount, hoped and kg, the expected mass of
%              all parts and that found, may and ok, whether it was expected to hold and does, dry, whether it was left as a
%              place would get no oil; [] without planets
%     further  [searches, kg]: how often a lighter one was looked for after that, and what the last search saved, 0 for nothing
%   S = gbd.tools.cad.sizedDesign(res, S, say, true) goes on from an S that holds (gbd.calc.housingfea.sizeFurther). S
%   changes only when a lighter housing holds; what was before stays that of the rules.
%   gbd.tools.cad.withDetail puts them into the design.

for f = {'coupling', 'mount'}
    if ~isfield(S, f{1})
        S.(f{1}) = 'auto';
    end
end
if nargin < 3
    say = [];
end
if isfield(res, 'detail')                           % it starts from the design itself and the bearings chosen for it
    if isstruct(res.detail) && isscalar(res.detail)
        res.detail = rmfield(res.detail, setdiff(fieldnames(res.detail), {'bearings'}));
    end
    if ~isstruct(res.detail) || isempty(fieldnames(res.detail))
        res = rmfield(res, 'detail');
    end
end
if nargin > 3 && further
    S = onward(res, S, say);
    return
end
R = gbd.calc.housingfea.sizeDesign(res, struct('coupling', S.coupling, 'mount', S.mount, 'progress', say));
[S.of, S.bearings] = deal(gbd.tools.cad.designMark(res), gbd.tools.cad.bearingMark(res));
[S.held, S.mass] = deal(R.ok, [R.kg0, R.kg]);
S.further = [0 0];
S = housing(S, R.Z, R.C);
S.wider = 0;
if isfield(R.detail, 'wider')
    S.wider = R.detail.wider;
end
[S.steps, S.checks, S.took, S.carriers, S.ways] = deal([], [], 0, [], []);
if ~isempty(R.L)
    [S.steps, S.checks] = gbd.tools.cad.stepTables(R.L.steps);
    S.took = height(S.steps);
end
if ~isempty(R.ways)
    w = R.ways(:);
    S.ways = table({w.coupling}.', {w.mount}.', [w.hoped].', [w.least].', [w.kg].', double([w.may].'), double([w.ok].'), ...
        double([w.dry].'), {w.why}.', [w.took].', ...
        'VariableNames', {'coupling', 'mount', 'hoped', 'least', 'kg', 'may', 'ok', 'dry', 'why', 'took'});
end
if ~isempty(R.C)
    S.carriers = struct2table(R.C(:), 'AsArray', true);
end
S.held = S.held && ~gbd.tools.cad.carriersOpen(res, S);
end

function S = onward(res, old, say)
% The same after a longer search, with the numbers of the housing of the rules as they were.
S = old;
x = gbd.tools.cad.withDetail(res, old);
x.R = res.R;                                        % the masses are asked for again
F = gbd.calc.housingfea.sizeFurther(x, struct('progress', say));
S = housing(S, F.Z, []);
new = S;
if ~F.lighter
    S = old;
end
S.runs = [old.runs; new.runs];
if ~isfield(old, 'further') || isempty(old.further)
    S.further = [0 0];
end
S.further = [S.further(1) + 1, max(F.kg0 - F.kg, 0) * F.lighter];
if ~F.lighter
    return
end
S.mass(2) = old.mass(2) + F.kg - F.kg0;
S.ribs(1) = old.ribs(1);
[S.walls.before, S.walls.kg_before] = deal(old.walls.before, old.walls.kg_before);
key = @(T) strcat(cellstr(T.id), '|', cellstr(T.a), '|', cellstr(T.b));
[there, k] = ismember(key(S.limits), key(old.limits));
S.limits.before(:) = NaN;
S.limits.before(there) = old.limits.before(k(there));
S.limits = [S.limits; old.limits(strcmp(old.limits.id, 'carrier'), :)];
if ~isempty(F.last)                                 % the step taken, now with this housing
    [row, checks] = gbd.tools.cad.stepTables(F.last);
    for f = {'SH', 'SF', 'crown_um', 'teeth', 'parts', 'ok', 'exact', 'width', 'share'}
        S.steps.(f{1})(S.took) = row.(f{1});
    end
    S.steps.kg(S.took) = S.steps.kg(S.took) + F.kg - F.kg0;
    checks.step(:) = S.steps.step(S.took);
    kept = S.checks(S.checks.step ~= S.steps.step(S.took), :);
    [kept.id, kept.unit] = deal(cellstr(kept.id), cellstr(kept.unit));
    S.checks = [kept; checks];
end
end

function S = housing(S, Z, C)
% The housing Z of gbd.calc.housingfea.sizeHousing and the carriers C as tables.
S.ribs = [Z.n0, Z.n];
names = {'id', 'load', 'a', 'b'};
W = cell(9, 5);
for z = 1:9
    W(z, :) = {'none', '', '', '', NaN};
    if ~isempty(Z.why{z})
        W(z, :) = [cellfun(@(n) Z.why{z}.(n), names, 'UniformOutput', false), {Z.why{z}.zone}];
    elseif Z.oil(z)
        W{z, 1} = 'oil';
    elseif z == 8
        W{z, 1} = 'rule';
    elseif Z.t(z) <= gbd.cad.rule('housing_wall') + 1e-9
        W{z, 1} = 'cast';
    end
end
S.walls = table(double(Z.there).', Z.t0.', Z.t.', Z.zoneKg0.', Z.zoneKg.', W(:, 1), W(:, 2), W(:, 3), W(:, 4), vertcat(W{:, 5}), ...
    'VariableNames', {'there', 'before', 'after', 'kg_before', 'kg_after', 'why', 'load', 'a', 'b', 'place'});
S.limits = limits(Z, C);
r = Z.runs(:);
S.runs = [array2table(vertcat(r.t), 'VariableNames', compose('t%d', 1:9)), ...
    table([r.n].', [r.kg].', [r.use].', double([r.fine].'), 'VariableNames', {'ribs', 'kg', 'use', 'fine'})];
h = Z.detail.helix(:);
S.helix = table(reshape({h.a}, [], 1), reshape({h.b}, [], 1), reshape([h.um], [], 1), reshape([h.crown], [], 1), ...
    'VariableNames', {'a', 'b', 'um', 'crown'});
end

function T = limits(Z, C)
% The conditions in the numbers a reader knows. The worst zone stands for the strength.
S = gbd.calc.housingfea.spec();
default = @(id) S.inputs(strcmp({S.inputs.id}, id)).default;
load = @(g) regexprep(strcat({g.id}, '|', {g.load}), '^(disc|pin)\|.*', '$1|');      % the larger one of both loads
keys = @(g) strcat(load(g), '|', {g.a}, '|', {g.b});
[key, key0] = deal(keys(Z.g), keys(Z.g0));
rows = cell(0, 9);
for k = unique(key, 'stable')
    own = Z.g(strcmp(key, k{1}));
    use = [NaN, max([own.use])];
    if any(strcmp(key0, k{1}))
        use(1) = max([Z.g0(strcmp(key0, k{1})).use]);
    end
    own = own(1);
    id = own.id;
    switch id
        case 'stress'
            id = own.load;
            [unit, sense, limit, v] = deal('', 'min', 1, 1 ./ use);
        case 'coupling'
            [unit, sense, limit] = deal('mrad', 'max', default('cpl_angle_mrad'));
            v = use * limit;
        otherwise
            [unit, sense, limit, v] = deal('%', 'max', 100, 100 * use);
    end
    rows(end + 1, :) = {id, own.a, own.b, unit, sense, limit, v(1), v(2), double(use(2) > 1 + 1e-6)}; %#ok<AGROW>
end
for c = reshape(C, 1, [])
    rows(end + 1, :) = {'carrier', sprintf('%d', c.stage), '', '%', 'max', 100, 100 * c.part0, 100 * c.part, double(~c.ok)}; %#ok<AGROW>
end
T = cell2table(rows, 'VariableNames', {'id', 'a', 'b', 'unit', 'sense', 'limit', 'before', 'after', 'missed'});
end
