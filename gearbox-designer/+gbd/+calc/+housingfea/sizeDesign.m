function R = sizeDesign(res, opts)
%SIZEDESIGN The housing of a design and what holds its planets, sized together to the least mass.
%   R = gbd.calc.housingfea.sizeDesign(res) for a gbd.run result with a design:
%     0  the plates of the planet carriers and the helix correction of the planets
%        (gbd.calc.carrierfea.sizeCarriers), again for every way to hold planets and carrier
%     1  how strength, tilts and mass of the housing answer to each of its walls (gbd.calc.housingfea.sizeHousing)
%     2  where planets drive the propeller, the parts that let the tilt pass (gbd.calc.housingfea.ladder)
%     3  where the plain parts do not hold in a housing that is as strong as its loads ask for: the housing with every way
%        to hold the planets, solved once. The answers of step 1 say what it would weigh. The most promising one
%        is then sized with longer elements, and so is every other that still promises to be LESS times as heavy
%     4  the lightest one with the elements of the page. Another way follows only where this one does not hold or
%        the other is LESS times as heavy
%   Every housing that counts was solved with the elements of the page.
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
%              parts [kg], may, whether a housing is expected to hold with it; kg and ok of those solved with the
%              elements of the page, NaN and false else

[MOST, LESS, ROUGH] = deal(3, 0.99, 2.8);
PART = [0 0.04 0.33 0.36 0.7 0.99];                  % the share of the work done before each step
TAKES = [6 12 2 14 4];                               % about how many solutions a step has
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
res.detail = rmfield(res.detail, intersect(fieldnames(res.detail), {'coupling', 'mount', 'wall_mm', 'walls', 'helix', 'crown_um', 'carriers'}));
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
    Z = gbd.calc.housingfea.sizeHousing(x, struct('progress', @() go(max(stage, 1 + 3 * (stage == 1 && own >= TAKES(2))))));
    [R.ok, R.Z, R.detail, R.C] = deal(Z.ok && held(C), Z, Z.detail, C);
    R.detail.carriers = C;
    R.kg = massOf(gbd.cad.partPlan(detailed(res, Z.detail)));
    return
end
Z = gbd.calc.housingfea.sizeHousing(x, struct('teeth', true, 'until', 'model', 'progress', @() go(1)));
runs = Z.runs;
x = detailed(x, Z.detail);                               % the housing that was solved for the answers
L = gbd.calc.housingfea.ladder(x, struct('coupling', only.coupling, 'mount', only.mount, 'longer', ROUGH, 'progress', @(k) go(2)));
if isempty(L)                                        % the page cannot solve this housing: nothing is sure
    Z = gbd.calc.housingfea.sizeHousing(x, struct('model', Z.model, 'progress', @() go(4)));
    [R.Z, R.detail, R.C] = deal(Z, Z.detail, C);
    [R.detail.carriers, R.detail.coupling, R.detail.mount] = deal(C, plain.coupling, plain.mount);
    R.kg = massOf(gbd.cad.partPlan(detailed(res, R.detail)));
    return
end
W = L.ways;
if isequal(L.taken, 1)                               % the plain parts hold already
    W = W(1, :);
end
W = struct('coupling', W(:, 1), 'mount', W(:, 2), 'hoped', NaN, 'may', true, 'kg', NaN, 'ok', false, 'never', false);
n = numel(W);
for s = L.steps([L.steps.lost])                      % a part fails that no other housing would help
    [W(strcmp({W.coupling}, s.coupling) & strcmp({W.mount}, s.mount)).never] = deal(true);
end
if all([W.never])
    W(1).never = false;
end
[each, model, rest] = deal(cell(1, n), cell(1, n), zeros(1, n));      % rest: the mass of all parts but the castings
A = [];
try
    compared();
    proven();
catch e
    if ~strcmp(e.identifier, 'gbd:stopped') || isempty(A) || ~A.ok
        rethrow(e)
    end
end
[~, order] = sortrows([~[W.ok].', ~[W.may].', min([W.kg], [W.hoped]).']);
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
            each{i} = x;
            [each{i}.detail.coupling, each{i}.detail.mount] = deal(W(i).coupling, W(i).mount);
            if ~strcmp(W(i).coupling, plain.coupling) || ~strcmp(W(i).mount, plain.mount)
                each{i}.detail.carriers = gbd.calc.carrierfea.sizeCarriers(each{i}, struct('progress', @(k, n) go(3)));
            end
            model{i} = Z.model;
            if n > 1
                sized(i, struct('until', 'model'));
            end
        end
        if all([W.never])                            % no housing holds: the one that comes nearest is shown
            [~, i] = min([W.hoped]);
            W(i).never = false;
        end
        [W([W.never]).may] = deal(false);
        [best, more, learned, left] = deal(Inf, [], [], find(~[W.never] & n > 1));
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
            if ~isempty(more)
                model{i}.X.more = more;
            end
            below = LESS * best - rest(i);
            if ~isfinite(below)
                below = [];
            end
            sized(i, struct('until', 'sized', 'below', below, 'learn', learned));
            learned = model{i};
            more = model{i}.X.more;
            if W(i).may
                best = min(best, W(i).hoped);
            end
        end
    end

    function sized(i, how)
        [how.teeth, how.model, how.progress] = deal(true, model{i}, @() go(3));
        F = gbd.calc.housingfea.sizeHousing(each{i}, how);
        if strcmp(how.until, 'model')
            rest(i) = massOf(gbd.cad.partPlan(each{i})) - F.model.M.kg;
        end
        [runs, model{i}] = deal([runs, F.runs], F.model);
        [W(i).hoped, W(i).may] = deal(rest(i) + F.kg, F.ok && held(each{i}.detail.carriers));
        W(i).never = W(i).never || strcmp(how.until, 'model') && F.never;
    end

    function proven()
        % The most promising ways with the elements of the page.
        [~, by] = sortrows([~[W.may].', [W.hoped].']);
        for i = by(:).'
            if W(i).never || ~isempty(A) && A.ok && (~W(i).may || W(i).hoped >= LESS * A.kg) || nnz(~isnan([W.kg])) == MOST
                continue
            end
            B = finished(each{i}, model{i});
            [W(i).kg, W(i).ok] = deal(B.kg, B.ok);
            if isempty(A) || (B.ok && ~A.ok) || (B.ok == A.ok && B.kg < A.kg)
                A = B;
            end
        end
    end

    function A = finished(y, start)
        % The parts of y with the lightest housing that holds with them, and their own checks.
        A = sizedParts(res, y, struct('model', start, 'progress', @() go(4)), @(k) tick(4), L.detail.crown_um);
        runs = [runs, A.Z.runs];
    end
end

function ok = held(C)
% Without the PDE Toolbox the carriers are not computed: the page of the carrier says so.
ok = isempty(C) || all([C.ok]);
end
