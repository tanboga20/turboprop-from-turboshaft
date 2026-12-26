function R = sizeDesign(res, opts)
%SIZEDESIGN The housing of a design and what holds its planets, sized together to the least mass.
%   R = gbd.calc.housingfea.sizeDesign(res) for a gbd.run result with a design:
%     0  the plates of the planet carriers and the helix correction of the planets
%        (gbd.calc.carrierfea.sizeCarriers), again for every way to hold planets and carrier
%     1  how strength, tilts and mass of the housing answer to each of its walls (gbd.calc.housingfea.sizeHousing)
%     2  where planets drive the propeller, the parts that let the tilt pass (gbd.calc.housingfea.ladder)
%     3  the housing with every way to hold the planets, solved once. The answers of step 1 say what it would weigh. The
%        most promising one is then sized with longer elements, and so is every other that still promises to be LESS
%        times as heavy
%     4  every way with the elements of the page, the most promising one first. Left are only those no housing helps and
%        those that are no lighter even with the thinnest castings (gbd.calc.housingfea.lightestWay). One that leaves a
%        tooth or a bearing without oil is taken only where no other holds
%   Thick walls can move the outlets of the oil. Where it would then touch what turns, the housing gets wider by the
%   least step that lets the oil run off (gbd.cad.oil.sumpWider): R.detail.wider [mm]. It is solved with that diameter.
%   Every housing that counts was solved with the elements of the page. The ways of step 4 do not depend on each other.
%   As many as the free memory holds are sized next to each other (gbd.calc.shared.sideBySide), with the same result.
%   opts: coupling and mount as in gbd.calc.housingfea.ladder, 'auto' or the only one to take; progress, called with the
%   number of the step (0 to 4), that of the solution and about which share of the work is done, 0 to 1. When it
%   gives back true, the search ends with the best design that holds, or without one with the error gbd:stopped.
%   Fields of R:
%     ok       whether all conditions hold, those of the carriers too
%     Z        the housing taken (gbd.calc.housingfea.sizeHousing), with t0, kg0, g0 and zoneKg0 those of the housing of
%              the rules
%     L        the ladder, [] without such planets; its steps are those of step 2, the last one
%              that of the parts taken with the housing taken
%     detail   what goes into res.detail: walls, ribs, helix, carriers and with planets coupling, mount, crown_um
%     kg, kg0  the mass of all the parts the app draws with the design taken and with that of the rules [kg]
%     C        the carriers (gbd.calc.carrierfea.sizeCarriers), [] without planetary stages
%     ways     struct array of the ways compared, the most promising first: coupling, mount; hoped, the expected mass of all
%              parts [kg], may, whether a housing is expected to hold with it; never, whether no housing helps it, why,
%              what fails then: ids of gbd.calc.housingfea.partNames, or 'planets' for the teeth; least, the mass with the
%              thinnest castings [kg], NaN for these; kg and ok of those sized with the elements of the page, NaN and false
%              else; dry, whether it was left as a place gets no oil; took, the time of its own solutions [s]

[LESS, ROUGH] = deal(0.99, 2.8);
PART = [0 0.04 0.2 0.22 0.42 0.99];                  % the share of the work done before each step
TAKES = [6 12 3 16 14];                              % about how many solutions a step has
if nargin < 2
    opts = struct();
end
say = @(step, k, share) false;
if isfield(opts, 'progress') && ~isempty(opts.progress)
    say = opts.progress;
end
if ~isfield(res, 'detail') || ~isstruct(res.detail) || ~isscalar(res.detail)
    res.detail = struct();
end
res.detail = rmfield(res.detail, intersect(fieldnames(res.detail), {'coupling', 'mount', 'wall_mm', 'walls', 'wider', 'helix', 'crown_um', 'carriers'}));
only = struct('coupling', 'auto', 'mount', 'auto');
for f = {'coupling', 'mount'}
    if isfield(opts, f{1}) && ~isempty(opts.(f{1}))
        only.(f{1}) = opts.(f{1});
    end
end
plain = struct('coupling', 'spline', 'mount', 'straddle');
for f = {'coupling', 'mount'}
    if ~strcmp(only.(f{1}), 'auto')
        plain.(f{1}) = only.(f{1});
    end
end
P = gbd.cad.partPlan(res);
massOf = @(P) gbd.cad.designMass(res, P).drawn;      % the mass the app shows, with bolts and pins
planets = ~strcmp(P.layout.crown.state, 'none');
R = struct('ok', false, 'Z', [], 'L', [], 'detail', [], 'kg', NaN, 'kg0', massOf(P), 'ways', [], 'C', []);

[count, own, stage, share] = deal(0, 0, 0, 0);
    function stop = tick(step)
        % Before each solution. The share only grows.
        own = own * (step == stage) + 1;
        [count, stage] = deal(count + 1, step);
        share = max(share, PART(step + 1) + (PART(step + 2) - PART(step + 1)) * min((own - 1) / TAKES(step + 1), 0.95));
        stop = isequal(say(step, count, share), true);
    end

    function go(step)
        if tick(step)
            error('gbd:stopped', 'The calculation was stopped.');
        end
    end

x = res;
if planets
    [x.detail.coupling, x.detail.mount] = deal(plain.coupling, plain.mount);
end
C = gbd.calc.carrierfea.sizeCarriers(x, struct('progress', @(k, n) go(0)));
x.detail.carriers = C;
if ~planets
    B = roomy(res, x, struct('progress', @() go(max(stage, 1 + 3 * (stage == 1 && own >= TAKES(2))))), @alone);
    [R.ok, R.Z, R.detail, R.C] = deal(B.Z.ok && held(C), B.Z, B.detail, C);
    R.detail.carriers = C;
    R.kg = massOf(gbd.cad.partPlan(detailed(res, B.detail)));
    return
end
Z = gbd.calc.housingfea.sizeHousing(x, struct('teeth', true, 'until', 'model', 'progress', @() go(1)));
runs = Z.runs;
x = detailed(x, Z.detail);                               % the housing that was solved for the answers
L = gbd.calc.housingfea.ladder(x, struct('coupling', only.coupling, 'mount', only.mount, 'longer', ROUGH, ...
    'all', true, 'progress', @(k) go(2)));
if isempty(L)                                        % the page cannot solve this housing: nothing is sure
    B = roomy(res, x, struct('model', Z.model, 'progress', @() go(4)), @alone);
    [R.Z, R.detail, R.C] = deal(B.Z, B.detail, C);
    [R.detail.carriers, R.detail.coupling, R.detail.mount] = deal(C, plain.coupling, plain.mount);
    R.kg = massOf(gbd.cad.partPlan(detailed(res, R.detail)));
    return
end
W = struct('coupling', L.ways(:, 1), 'mount', L.ways(:, 2), 'hoped', NaN, 'may', true, 'kg', NaN, 'ok', false, 'never', false, 'why', '');
n = numel(W);
took = zeros(1, n);                                  % the seconds of each way
for s = L.steps([L.steps.lost])                      % a part fails that no other housing would help
    lost = strcmp({W.coupling}, s.coupling) & strcmp({W.mount}, s.mount);
    [W(lost).never, W(lost).why] = deal(true, strjoin(s.why, ' '));
end
if all([W.never])
    W(1).never = false;
end
[each, model, rest, known] = deal(cell(1, n), cell(1, n), zeros(1, n), []);     % rest: the mass of all parts but the castings
compared();
ways = find(~[W.never]);
for way = ways                                       % what longer elements have shown of one way goes for the others
    compare(way);
end
[~, needs] = arrayfun(@(i) gbd.calc.housingfea.solverMemory(nodesOf(model{i})), 1:n);
together = [];
if gbd.calc.shared.sideBySide('room', numel(ways), needs(ways)) > 1
    together = @finished;
end
[A, W, done] = gbd.calc.housingfea.lightestWay(W, @(i) subsref(finished(i), substruct('{}', {1})), ...
    @(i) rest(i) + thinnest(model{i}.M), @(B) oiled(detailed(res, B.detail)), together);
[~, order] = sortrows([W.hoped].');
for way = order(~cellfun(@isempty, done(order))).'
    [runs, took(way)] = deal([runs, done{way}.Z.runs], took(way) + done{way}.seconds);
end
took = num2cell(took);
[W.took] = took{:};
[~, order] = sortrows([~([W.ok].' & ~[W.dry].'), ~[W.may].', min([W.kg], [W.hoped]).']);
R.ways = W(order);
A.Z.runs = runs;
L.taken = [];
if ~isempty(A.last)
    L.steps = [L.steps, A.last];
    L.steps(end).step = 5;
    L.steps(end).kg = A.kg - massOf(gbd.cad.partPlan(x));      % with its own walls and plates, against the first step
    if A.last.ok
        L.taken = numel(L.steps);
    end
end
[R.ok, R.Z, R.L, R.detail, R.kg, R.C] = deal(A.ok, A.Z, L, A.detail, A.kg, A.detail.carriers);

    function compared()
        % Every way with longer elements: once with the housing the answers belong to, then sized as long as it promises more
        % than the best one.
        for i = find(~[W.never])
            begun = tic;
            each{i} = x;
            [each{i}.detail.coupling, each{i}.detail.mount] = deal(W(i).coupling, W(i).mount);
            if ~strcmp(W(i).coupling, plain.coupling) || ~strcmp(W(i).mount, plain.mount)
                each{i}.detail.carriers = gbd.calc.carrierfea.sizeCarriers(each{i}, struct('progress', @(k, n) go(3)));
            end
            model{i} = Z.model;
            took(i) = toc(begun);
            if n > 1
                sized(i, struct('until', 'model'));
            end
        end
        if all([W.never])                            % no housing holds: the one that comes nearest is shown
            [~, i] = min([W.hoped]);
            W(i).never = false;
        end
        [W([W.never]).may] = deal(false);
        [best, learned, left] = deal(Inf, [], find(~[W.never] & n > 1));
        while ~isempty(left)
            for i = left(1:end * ~isempty(learned))      % what the last way has shown changes what the others promise
                sized(i, struct('until', 'look', 'learn', learned));
            end
            [~, by] = sortrows([~[W(left).may].', [W(left).hoped].']);
            i = left(by(1));
            left(by(1)) = [];
            if W(i).hoped >= LESS * best
                continue
            end
            compare(i);
            below = LESS * best - rest(i);
            if ~isfinite(below)
                below = [];
            end
            sized(i, struct('until', 'sized', 'below', below, 'learn', learned));
            [learned, known] = deal(model{i});
            if W(i).may
                best = min(best, W(i).hoped);
            end
        end
    end

    function sized(i, how)
        begun = tic;
        [how.teeth, how.model, how.progress] = deal(true, model{i}, @() go(3));
        F = gbd.calc.housingfea.sizeHousing(each{i}, how);
        if strcmp(how.until, 'model')
            rest(i) = massOf(gbd.cad.partPlan(each{i})) - F.model.M.kg;
        end
        [runs, model{i}] = deal([runs, F.runs], F.model);
        [W(i).hoped, W(i).may] = deal(rest(i) + F.kg, F.ok && held(each{i}.detail.carriers));
        if strcmp(how.until, 'model') && F.never
            [W(i).never, W(i).why] = deal(true, strjoin(F.lost, ' '));
        end
        took(i) = took(i) + toc(begun);
    end

    function compare(i)
        % How the elements of the page read a stress has been seen with other parts of the planets already.
        if ~isempty(known) && isempty(model{i}.X.more.by)
            [model{i}.X.more, model{i}.X.both] = deal(known.X.more, known.X.both);
        end
    end

    function B = finished(list)
        % These ways, a cell with what finishedWay gives for each.
        jobs = cell(1, numel(list));
        for j = 1:numel(list)
            jobs{j} = struct('res', res, 'y', each{list(j)}, 'model', model{list(j)}, 'crown_um', L.detail.crown_um);
        end
        B = gbd.calc.shared.sideBySide(@finishedWay, jobs, @(varargin) tick(4), needs(list));
    end
end

function nodes = nodesOf(model)
% How many nodes the housing expected for a way has with the elements of the page.
nodes = [];
if ~isempty(model) && ~isempty(model.X.tried)
    nodes = model.X.tried(end).nodes;
end
if isempty(nodes)
    nodes = 100000;
end
end

function B = finishedWay(job, tell)
% One way with the lightest housing that holds with its parts, by the elements of the page, and their own checks. []
% when it is stopped before a housing holds.
begun = tic;
try
    B = roomy(job.res, job.y, struct('model', job.model, 'progress', tell), ...
        @(y, how) sizedParts(job.res, y, how, @(k) told(tell), job.crown_um));
    B.seconds = toc(begun);
catch e
    if ~strcmp(e.identifier, 'gbd:stopped')
        rethrow(e)
    end
    B = [];
end
end

function B = alone(y, how)
% A housing without parts of the planets in it.
Z = gbd.calc.housingfea.sizeHousing(y, how);
B = struct('Z', Z, 'detail', Z.detail);
if isfield(y.detail, 'wider')
    B.detail.wider = y.detail.wider;
end
end

function B = roomy(res, y, how, solve)
% The housing B = solve(y, how), with its fields Z and detail, wide enough for its oil: asked before with the walls
% that are expected, and again with those found. The search then goes on from them in the wider housing. When it is
% stopped there, the housing found before counts.
[B, runs, wider] = deal([], [], 0);
if isfield(how, 'model')
    more = gbd.cad.oil.sumpWider(gbd.calc.housingfea.withWalls(y, how.model.M.t));
else
    more = 0;
end
while isempty(B) || more > wider
    if more > wider                                  % not where no growth helps: NaN
        [wider, y.detail.wider] = deal(more);
    end
    try
        N = solve(y, how);
    catch e
        if strcmp(e.identifier, 'gbd:stopped') && ~isempty(B)
            return
        end
        rethrow(e)
    end
    runs = [runs, N.Z.runs]; %#ok<AGROW>
    B = N;
    B.Z.runs = runs;
    more = gbd.cad.oil.sumpWider(detailed(res, B.detail));
    [how.model, how.wider] = deal(B.Z.model, true);
end
end

function told(tell)
% A step of the ladder with the housing found: it is finished even when the reader stops.
try
    tell();
catch e
    if ~strcmp(e.identifier, 'gbd:stopped')
        rethrow(e)
    end
end
end

function tf = oiled(x)
% Whether the oil system of the design x reaches every mesh and bearing.
Y = gbd.cad.oil.system(gbd.cad.partPlan(x), gbd.cad.oil.supply(x));
tf = ~any(strcmp({Y.findings.code}, 'no_oil'));
end

function kg = thinnest(M)
% What the castings of the model M weigh at least: with every wall as thin as a casting may be. The flange stays. A wall
% weighs less for each mm where the others are thinner, so this lies below the real mass (M601E: 49.5 against 50.8 kg
% for all parts).
less = max(M.t - gbd.cad.rule('housing_wall'), 0);
less(7:8) = 0;
kg = M.kg - sum(M.per_mm .* less);
end

function ok = held(C)
% Without the PDE Toolbox the carriers are not computed: the page of the carrier says so.
ok = isempty(C) || all([C.ok]);
end
