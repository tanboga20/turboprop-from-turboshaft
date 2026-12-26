function D = compare(Ga, Gb)
%COMPARE What two results have in common and where they differ.
%   D = gbd.diff.compare(Ga, Gb) takes the digests (gbd.diff.digest) of the earlier result
%   a and the later one b. Quantities are matched by their trace step and name, so two
%   architectures are compared in what they share. Two numbers count as the same when they
%   differ by less than 1e-9 of the larger. D has the fields
%     verdict      'identical'     every number of the traces and the design are the same
%                  'margins'       the same gearbox, other loads, limits or margins
%                  'design'        the same architecture with another design
%                  'architecture'  another architecture is shown
%                  'failed'        one of the runs, or both, gave no design
%     ok, arch     1x2, of a and b
%     a, b         the two digests
%     inputs       1xK struct array, the parameters whose value differs: id, label_tr,
%                  label_en, unit, type ('number' or 'choice'), kind ('input' for what the
%                  user enters, 'derived' for what follows from it), a, b, source_a,
%                  source_b, change
%     origins      1xK struct array, the engine values that come from another source in b,
%                  whether their value changed or not (gbd.lib.originChanges)
%     rows         1xK struct array, the results of the steps of both traces: step, name,
%                  unit, a, b ([] where the step or the row is missing), change and state
%                  ('same', 'changed', 'only_a' or 'only_b')
%     reads        the same of the values the steps read, with from (the sources in the
%                  digest that has the row)
%     checks       1xK struct array, the checks of both: step, name, unit, op, value_a,
%                  value_b, limit_a, limit_b, margin_a, margin_b (NaN where missing), about,
%                  state
%     governing    struct with a and b, the check nearest to its limit in each result
%                  (gbd.diff.margins; [] without a design), and same: the same check in both
%     design       1xK struct array, the choices of the design: part ('gearbox', 'stage1',
%                  a shaft key), field ('ratio', 'offset'; 'kind', 'z', 'N', 'm', 'b',
%                  'beta', 'bearing', 'd_pin'; 'd_o', 'd_i'), a, b ([] where missing), same
%     masses       1xK struct array of the mass breakdown: name, a, b, delta [kg], a part a
%                  design does not have counting 0; the gears of two different architectures
%                  are one part, 'gears'. The last one is 'total'
%     box          the accessory gearbox: [] when no result has one, else a 1x3 struct array like
%                  masses, name 'box' (as drawn), 'estimate' (of the search) and 'both' (the two
%                  gearboxes together); NaN where a result has none
%     eta          struct with a, b and delta
%     candidates   1xK struct array, the architectures: code, status_a, status_b, mass_a,
%                  mass_b, rank_a, rank_b
%   change is (b - a)/|a| of two numbers, NaN for a text, a row or a = 0, and for a
%   temperature in °C and a per cent, of which a share says nothing.

[Ga, Gb] = deal(withWidth(Ga), withWidth(Gb));
D = struct('verdict', '', 'ok', [Ga.ok, Gb.ok], 'arch', {{Ga.arch, Gb.arch}}, 'a', Ga, 'b', Gb);
D.inputs = inputsOf(Ga, Gb);
D.origins = gbd.lib.originChanges(Ga.params, Ga.sources, Gb.params, Gb.sources);
D.rows = paired(Ga.rows(strcmp({Ga.rows.from}, '')), Gb.rows(strcmp({Gb.rows.from}, '')));
D.reads = paired(Ga.rows(~strcmp({Ga.rows.from}, '')), Gb.rows(~strcmp({Gb.rows.from}, '')));
D.checks = checksOf(Ga.checks, Gb.checks);
D.governing = governingOf(Ga, Gb);
D.design = designOf(Ga.design, Gb.design);
D.masses = massesOf(Ga, Gb);
D.box = boxOf(Ga, Gb);
D.eta = struct('a', Ga.eta, 'b', Gb.eta, 'delta', Gb.eta - Ga.eta);
D.candidates = candidatesOf(Ga.candidates, Gb.candidates);
total = D.masses(end);
if ~all(D.ok)
    D.verdict = 'failed';
elseif ~strcmp(Ga.arch, Gb.arch)
    D.verdict = 'architecture';
elseif ~all([D.design.same]) || ~isSame(total.a, total.b)
    D.verdict = 'design';
elseif any(~strcmp({D.rows.state, D.reads.state, D.checks.state}, 'same')) || ~isSame(Ga.eta, Gb.eta)
    D.verdict = 'margins';
else
    D.verdict = 'identical';
end
end

% ---------------------------------------------------------------- the parts

function G = withWidth(G)
% A digest with the face width ratio of a run made before it was an input: the ratio that
% version took in every stage.
ratio = gbd.lib.earlierWidth(G.params);
if ~isempty(ratio)
    G.params.face_width_ratio = ratio;
    G.sources.face_width_ratio = gbd.ui.str('src_earlier', 'tr');
end
end

function I = inputsOf(Ga, Gb)
I = reshape(struct('id', {}, 'label_tr', {}, 'label_en', {}, 'unit', {}, 'type', {}, 'kind', {}, 'a', {}, ...
    'b', {}, 'source_a', {}, 'source_b', {}, 'change', {}), 1, 0);
for d = gbd.params.definitions()
    [a, sa] = valueOf(Ga, d.id);
    [b, sb] = valueOf(Gb, d.id);
    if isSame(a, b)
        continue
    end
    kinds = {'input', 'derived'};
    I(end + 1) = struct('id', d.id, 'label_tr', d.label_tr, 'label_en', d.label_en, 'unit', d.unit, ...
        'type', d.type, 'kind', kinds{1 + strcmp(d.kind, 'derived')}, 'a', a, 'b', b, 'source_a', sa, ...
        'source_b', sb, 'change', changeOf(a, b, d.unit)); %#ok<AGROW>
end
end

function [x, source] = valueOf(G, id)
% A parameter of a digest and its source; a run of an earlier version may lack it.
[x, source] = deal([], '');
if isfield(G.params, id)
    x = G.params.(id);
end
if isfield(G.sources, id)
    source = G.sources.(id);
end
end

function R = paired(A, B)
% The rows of two digests side by side, those of a in their order, then those of b alone.
[ka, kb] = deal(keysOf(A), keysOf(B));
[~, inB] = ismember(ka, kb);
extra = find(~ismember(kb, ka));
n = numel(A) + numel(extra);
R = reshape(struct('step', cell(1, n), 'name', '', 'unit', '', 'from', '', 'a', [], 'b', [], 'change', NaN, ...
    'state', ''), 1, []);
for k = 1:n
    if k <= numel(A) && inB(k) > 0
        [x, a, b] = deal(B(inB(k)), A(k).value, B(inB(k)).value);
        states = {'changed', 'same'};
        [R(k).a, R(k).b, R(k).change, R(k).state] = deal(a, b, changeOf(a, b, x.unit), states{1 + isSame(a, b)});
    elseif k <= numel(A)
        x = A(k);
        [R(k).a, R(k).state] = deal(x.value, 'only_a');
    else
        x = B(extra(k - numel(A)));
        [R(k).b, R(k).state] = deal(x.value, 'only_b');
    end
    [R(k).step, R(k).name, R(k).unit, R(k).from] = deal(x.step, x.name, x.unit, x.from);
end
end

function k = keysOf(x)
% What the rows or checks of two digests are matched by; the second of two alike rows of
% one step (M_tip,0 is checked twice) keeps its place.
k = strcat({x.step}, '|', {x.name});
if isempty(k)
    k = cell(1, 0);
    return
end
[~, ~, id] = unique(k, 'stable');
for j = 1:numel(k)
    k{j} = sprintf('%s|%d', k{j}, nnz(id(1:j) == id(j)));
end
end

function C = checksOf(A, B)
[ka, kb] = deal(keysOf(A), keysOf(B));
all_ = [ka, kb(~ismember(kb, ka))];
C = reshape(struct('step', cell(1, numel(all_)), 'name', '', 'unit', '', 'op', '', 'value_a', NaN, 'value_b', NaN, ...
    'limit_a', NaN, 'limit_b', NaN, 'margin_a', NaN, 'margin_b', NaN, 'about', '', 'state', ''), 1, []);
for k = 1:numel(all_)
    a = A(strcmp(ka, all_{k}));
    b = B(strcmp(kb, all_{k}));
    x = [b, a];
    [C(k).step, C(k).name, C(k).unit, C(k).op, C(k).about] = deal(x(1).step, x(1).name, x(1).unit, x(1).op, x(1).about);
    if ~isempty(a)
        [C(k).value_a, C(k).limit_a, C(k).margin_a] = deal(a.value, a.limit, a.margin);
    end
    if ~isempty(b)
        [C(k).value_b, C(k).limit_b, C(k).margin_b] = deal(b.value, b.limit, b.margin);
    end
    if isempty(b)
        C(k).state = 'only_a';
    elseif isempty(a)
        C(k).state = 'only_b';
    elseif isSame(a.value, b.value) && isSame(a.limit, b.limit)
        C(k).state = 'same';
    else
        C(k).state = 'changed';
    end
end
end

function g = governingOf(Ga, Gb)
g = struct('a', [], 'b', [], 'same', false);
[Ca, ka] = gbd.diff.margins(Ga.checks);
[Cb, kb] = gbd.diff.margins(Gb.checks);
if Ga.ok && ~isempty(ka)
    g.a = Ca(ka);
end
if Gb.ok && ~isempty(kb)
    g.b = Cb(kb);
end
g.same = ~isempty(g.a) && ~isempty(g.b) && strcmp(g.a.step, g.b.step) && strcmp(g.a.name, g.b.name);
end

function T = designOf(a, b)
T = reshape(struct('part', {}, 'field', {}, 'a', {}, 'b', {}, 'same', {}), 1, 0);
for f = {'ratio', 'offset'}
    T(end + 1) = choice('gearbox', f{1}, a.(f{1}), b.(f{1})); %#ok<AGROW>
end
for list = {'stages', 'shafts'}
    [A, B] = deal(a.(list{1}), b.(list{1}));
    for part = reshape(unique([{A.key}, {B.key}], 'stable'), 1, [])
        x = A(strcmp({A.key}, part{1}));
        y = B(strcmp({B.key}, part{1}));
        for f = setdiff(reshape(fieldnames(A), 1, []), {'key', 'tag'}, 'stable')
            [u, v] = deal([]);
            if ~isempty(x), u = x.(f{1}); end
            if ~isempty(y), v = y.(f{1}); end
            T(end + 1) = choice(part{1}, f{1}, u, v); %#ok<AGROW>
        end
    end
end
end

function t = choice(part, field, a, b)
t = struct('part', part, 'field', field, 'a', a, 'b', b, 'same', isSame(a, b));
end

function M = massesOf(Ga, Gb)
[A, B] = deal(Ga.masses, Gb.masses);
if ~strcmp(Ga.arch, Gb.arch)                % the gear parts of two architectures have other names
    [A, B] = deal(gearsAsOne(A), gearsAsOne(B));
end
names = reshape(unique([{A.name}, {B.name}], 'stable'), 1, []);
names = [names(~strcmp(names, 'total')), {'total'}];
M = reshape(struct('name', names, 'a', 0, 'b', 0, 'delta', 0), 1, []);
for k = 1:numel(names)
    M(k).a = sum([A(strcmp({A.name}, names{k})).mass]);
    M(k).b = sum([B(strcmp({B.name}, names{k})).mass]);
end
if isempty(A), [M.a] = deal(NaN); end       % no design: no mass, not 0 kg
if isempty(B), [M.b] = deal(NaN); end
for k = 1:numel(M)
    M(k).delta = M(k).b - M(k).a;
end
end

function M = boxOf(Ga, Gb)
M = [];
c = cell(1, 2);
for j = 1:2
    G = Ga;
    if j == 2
        G = Gb;
    end
    c{j} = struct('mass', NaN, 'estimate', NaN, 'both', NaN);
    if isfield(G, 'box') && ~isempty(G.box)
        c{j} = G.box;
    end
end
if isnan(c{1}.mass) && isnan(c{2}.mass)
    return
end
of = @(x) {x.mass, x.estimate, x.both};
M = struct('name', {'box', 'estimate', 'both'}, 'a', of(c{1}), 'b', of(c{2}), 'delta', NaN);
for k = 1:3
    M(k).delta = M(k).b - M(k).a;
end
end

function m = gearsAsOne(m)
if isempty(m)
    return
end
own = ismember({m.name}, {'shafts', 'bearings', 'coupling', 'housing', 'fasteners', 'details', 'total'}) | startsWith({m.name}, 'carrier');
carrier = startsWith({m.name}, 'carrier');
[m(carrier).name] = deal('carrier');
[m(~own).name] = deal('gears');
end

function C = candidatesOf(A, B)
codes = reshape(unique([{A.code}, {B.code}], 'stable'), 1, []);
C = reshape(struct('code', codes, 'status_a', '', 'status_b', '', 'mass_a', NaN, 'mass_b', NaN, 'rank_a', NaN, ...
    'rank_b', NaN), 1, []);
for k = 1:numel(codes)
    a = A(strcmp({A.code}, codes{k}));
    b = B(strcmp({B.code}, codes{k}));
    if ~isempty(a)
        [C(k).status_a, C(k).mass_a, C(k).rank_a] = deal(a.status, a.mass, a.rank);
    end
    if ~isempty(b)
        [C(k).status_b, C(k).mass_b, C(k).rank_b] = deal(b.status, b.mass, b.rank);
    end
end
end

% ---------------------------------------------------------------- the same and by how much

function tf = isSame(a, b)
% Equal values: numbers within 1e-9 of the larger one, NaN equal to NaN; texts alike.
if (isnumeric(a) || islogical(a)) && (isnumeric(b) || islogical(b))
    tf = isequal(size(a), size(b));
    if tf && ~isempty(a)
        [a, b] = deal(double(a(:)), double(b(:)));
        tf = all(a == b | isnan(a) & isnan(b) | abs(a - b) < 1e-9 * max(abs(a), abs(b)));
    end
else
    tf = isequal(char(string(a)), char(string(b)));
end
end

function c = changeOf(a, b, unit)
c = NaN;
if ~any(strcmp(unit, {'°C', '%'})) && isnumeric(a) && isnumeric(b) && isscalar(a) && isscalar(b) && a ~= 0
    c = (b - a) / abs(a);
end
end
