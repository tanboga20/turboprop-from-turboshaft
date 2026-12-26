function Z = sizeHousing(res, opts)
%SIZEHOUSING The lightest housing that holds, its thickness found zone by zone.
%   Z = gbd.calc.housingfea.sizeHousing(res) for a gbd.run result with a design. The zones are the shell, its walls, the
%   nose, the metal round the bearings, the plate between two stages and the ribs of the nose
%   (gbd.calc.housingfea.zoneNames). None is thinner than rule('housing_wall') and none thicker than MOST,
%   the nose and the ring at its end than their page takes (gbd.calc.housingfea.spec): they are the boss of its
%   bearings and no wall. A rib is at most rule('rib_t_ratio') times as thick as the front wall, as in the housing of the rules, and at the nose
%   at most as thick as the air beside it (assumption: the sand between two ribs has to come out). Between two ribs
%   there is room for the oil line to a bearing (gbd.cad.oil.ribRoom), if need be with a thicker nose. A nose may get
%   more ribs than rule('rib_n'): MORE of them, or SOME where so many leave no room. All these have to hold, with the moment of the propeller in both senses:
%     stress      yielding at the limit load, breaking at 1.5 times it, fatigue at the load of the design, where the
%                 casting is as thin as its tolerance allows and as warm as it gets
%                 (gbd.calc.housingfea.strengthOf)
%     teeth       the load distribution factor of a mesh of two shafts within what its safety factors leave, with
%                 the best helix correction and crown (gbd.calc.housingfea.corrections)
%     coupling    the tilt of a splined joint of the propeller shaft
%     planets     the teeth of the planets with one crown, only with opts.teeth: else
%                 gbd.calc.housingfea.ladder finds the parts that let the tilt pass
%   No kilogram is spent on the vibrations: with a rim that is held rigidly their frequencies are not certain enough
%   for that (gbd.calc.housingfea.compute shows them).
%   The way there, each solution with the finite elements of the app (gbd.calc.housingfea.sizingRun):
%     1  the housing of the rules, then one with each zone as thick as its own stress asks for. Where the free end
%        of the nose is stressed too high, it gets a ring
%     2  that one again with one zone thicker, for every zone but the metal round the bearings: how stresses, tilts and
%        mass answer to it. Then with more ribs, as long as the answers promise a lighter housing with them
%     3  the lightest housing these answers let expect to hold (gbd.calc.housingfea.sizingSearch), solved
%        again. What it shows corrects the answers, at most RUNS times
%     4  the lightest one that held, judged as the page judges it: with both of its meshes
%        (gbd.calc.housingfea.meshPair), every place between two ribs read. Where it does not hold, small steps
%        from the one that misses least, at most FINE times. The mesh with the longer elements comes first: it takes
%        a third of the time, and a housing that misses SURE there misses on the page. The other mesh is then left,
%        and each stress is taken as many times larger as the pair of meshes had it before
%   Steps 1 and 2 take elements ROUGH times as long as those of the page, step 3 COARSE times: the tilts are the
%   same with them, the stresses are not. The first housing of step 3 is therefore solved with the meshes of the
%   page too, and each stress of the long ones is taken as many times larger as it is there. The search aims a
%   little below what is allowed, by what walls 2 % thicker take away, but not below GOAL times it. After
%   each housing that does not hold it aims lower, by one more such step, as the answers have promised too much.
%   The search keeps a small reserve to every limit: once the housing is found, the temperatures of the design are
%   calculated again, and its bearings and liners may change a little. Whether the housing holds is judged by the limits themselves.
%   opts.until ends it earlier: 'model' after step 2, 'sized' after step 3. Then Z.ok, t and kg are what is expected,
%   detail is the housing the answers belong to, g and why stay empty. Where no housing is expected to hold, kg is larger by what is still missed.
%   opts.model goes on from there: Z.model of the same housing, or of one with other parts of the planets in it.
%   With both opts.model and until 'model' the housing of the model is solved once with the other parts.
%   opts.wider: the housing is a few millimetres wider than that of opts.model. The housings solved there no longer
%   count, and the search goes on from the best of them.
%   opts.below [kg]: step 3 ends as soon as the castings cannot be expected to be lighter than that.
%   opts.learn: Z.model of the same housing with other parts of the planets, after step 3. How the walls answer is taken
%   from there. opts.until 'look' ends with what is expected then, without a solution.
%   opts.further: the walls and ribs of res.detail hold already, and lighter ones are looked for near them: step 2 round
%   these walls with their ribs, no step 3, and in step 4 up to FURTHER housings that promise to be lighter. After one
%   that holds the search aims at half the usual distance to the limits, so some of them do not hold. The best one is
%   never heavier than that of res.detail, if that one holds. t0, kg0 and g0 are those of the walls of res.detail.
%   opts.progress is called before each solution starts.
%   Fields of Z:
%     ok       whether the housing found holds with the elements of the page
%     t, t0    1x9 the thicknesses found and those at the start [mm]; kg, kg0 the mass of the castings
%     detail   what goes into res.detail: walls, ribs, helix
%     n, n0    the number of ribs round the nose found and that of the rules, 0 without a nose
%     g, g0    the conditions with the housing found and with the one it started from (gbd.calc.housingfea.sizingRun)
%     why      1x9 cell: the condition of g that decides the zone, [] for its least thickness; oil 1x9 logical, whether
%              the room for the oil between the ribs decides it
%     zoneKg, zoneKg0   the mass of each zone [kg]; there, the zones this housing has
%     model    the answers and what was solved, for going on
%     runs     struct array of the solutions: t, n, kg, use (the worst of the conditions), fine,
%              hoped what the answers let expect of use, NaN without them, worst the condition of use

[RUNS, FINE, FURTHER, MOST, GOAL, CLOSE] = deal(8, 8, 6, 30, 0.98, 0.6);
[ROUGH, COARSE, SURE] = deal(2.8, 2, 0.01);
[MORE, SOME, OIL] = deal([18 24], 15, gbd.cad.oil.ribRoom());
if nargin < 2
    opts = struct();
end
given = @(id) isfield(opts, id) && ~isempty(opts.(id));
until = @(id) given('until') && strcmp(opts.until, id);
teeth = given('teeth') && opts.teeth;
say = @() [];
if given('progress')
    say = opts.progress;
end
further = given('further') && opts.further;
t0 = startOf(res, further);
Z = struct('ok', false, 't', t0, 't0', t0, 'kg', NaN, 'kg0', NaN, 'detail', [], 'n', 0, 'n0', 0, 'g', [], 'g0', [], 'why', {cell(1, 9)}, 'oil', false(1, 9), ...
    'zoneKg', [], 'zoneKg0', [], 'there', [], 'model', [], 'runs', struct('t', {}, 'n', {}, 'kg', {}, 'use', {}, 'fine', {}, 'hoped', {}, 'worst', {}));
lo = gbd.cad.rule('housing_wall') * ones(1, 9);
lo(7:8) = t0(7:8);                               % the edge of the plate is the flange of the joint
hi = [MOST * ones(1, 3), pageMost('wall_nose_mm'), pageMost('wall_tip_mm'), MOST, MOST, t0(8), MOST];
hi(7) = max(hi(7), lo(7));
% What is known so far. ribs: how many round the nose, [] as the design has them; most: how thick they may be; room: [a b],
% with a nose of t mm they may be a + b * t mm thick for the oil, [] without ribs; aim: how many
% steps below the limits the search aims; more: the stresses of the page's elements over those of the long ones, by key;
% both: those of its two meshes over those of the second one alone;
% tried and fine: the housings solved with both
[never, lost] = deal(false, {});
[M, X] = deal([], struct('ribs', [], 'most', hi(9), 'room', [], 'aim', 1, 'more', struct('key', {{}}, 'by', []), 'both', struct('key', {{}}, 'by', []), 'tried', [], 'fine', [], 'base', []));
if given('model')
    [M, X] = deal(opts.model.M, opts.model.X);
    hi(9) = X.most;
    if given('wider') && opts.wider && ~isempty(X.fine)
        [X.tried, X.fine] = deal(lightest(X.fine), []);
    end
end

    function fit = near(wish)
        % The thicknesses that may be cast, next to these.
        fit = min(max(round(2 * wish) / 2, lo), hi);
        if ~isempty(X.room)
            fit(4) = min(max(fit(4), leastNose()), hi(4));
            fit(9) = max(min(fit(9), floor(2 * X.room * [1; fit(4)] + 1e-9) / 2), lo(9));
        end
    end

    function mm = leastNose()
        % The thinnest nose that leaves room for the oil between the thinnest ribs.
        mm = ceil(2 * (lo(9) - X.room(1)) / X.room(2) - 1e-9) / 2;
    end

    function design = ribbed()
        design = res;
        if isempty(X.ribs) || X.ribs == 0
            return
        end
        if ~isfield(design, 'detail') || ~isstruct(design.detail) || ~isscalar(design.detail)
            design.detail = struct();
        end
        if ~isfield(design.detail, 'ribs') || ~isstruct(design.detail.ribs)
            design.detail.ribs = struct('n', [], 't', [], 'L', []);
        end
        design.detail.ribs.n = X.ribs;
    end

    function takeRibs(count, nose)
        % From now on with so many ribs. nose is its inner radius [mm]: half of the way from rib to rib is air.
        X.ribs = count;
        if count > 0 && nose > 0
            hi(9) = max(min(MOST, floor(2 * pi * nose / count) / 2), lo(9));
            X.most = hi(9);
            wide = 2 * sin(pi / count);          % straight from rib to rib, for 1 mm of the radius
            X.room = [nose * wide - OIL, wide];
        end
    end

    function [walls, mass, hopes] = next(step)
        % The lightest housing expected to hold near that of M; when none is, near may be too near.
        found = zeros(0, 10);
        base = whole(M.t);
        about = M;
        about.room = X.room;
        for far = step .^ [1 2 3]
            [walls, hopes] = gbd.calc.housingfea.sizingSearch(about, near(base / far), near(max(base * far, base + 1)), goalOf(M, GOAL, X.aim));
            if walls(5) <= walls(4)
                walls(5) = lo(5);                    % no ring
            end
            found(end + 1, :) = [walls, max(hopes(M.judged))]; %#ok<AGROW>
            if found(end, 10) <= 1 + 1e-6
                found = found(end, :);
                break
            end
        end
        [walls, hopes] = deal(found(1, 1:9), found(1, 10));       % if there is none at all, the one that is near
        [~, mass] = gbd.calc.housingfea.sizingRate(M, walls);
    end

    function run = solved(walls, longer)
        say();
        if longer == 1
            run = onPage(walls);
        else
            run = read(walls, longer);
        end
        never = never || ~isempty(run.lost);
        lost = union(lost, run.lost);
        [run.longer, run.half] = deal(longer, longer == 1 && run.half);
        Z.runs(end + 1) = struct('t', run.t, 'n', run.ribs, 'kg', run.kg, 'use', NaN, 'fine', longer == 1, 'hoped', NaN, 'worst', '');
        if longer == COARSE
            run = corrected(run, X.more);
        end
        noted(run);
    end

    function run = read(walls, meshes)
        run = gbd.calc.housingfea.sizingRun(ribbed(), walls, meshes);
        run.judged = teeth | ~ismember({run.g.id}, {'planets', 'disc', 'pin'});
        run.lost = unique({run.g(run.judged & isinf([run.g.need])).id});      % no wall helps: the others are sized all the same
        run.judged = run.judged & ~isinf([run.g.need]);
        [run.longer, run.half] = deal(max(meshes), false);
    end

    function run = onPage(walls)
        % With both meshes of the page, or with the second one alone where that shows a miss. half says so.
        pair = gbd.calc.housingfea.meshPair();
        second = read(walls, pair(end));
        if ~isempty(X.both.by) && missed(second) > SURE
            run = corrected(second, X.both);
            [run.half, run.unread] = deal(true, 0);
            if missed(run) > SURE
                return
            end
        end
        run = read(walls, pair);                     % the second mesh is kept, see gbd.calc.housingfea.solvedCase
        X.both = ratioOf(run, second);
    end

    function noted(run)
        % The largest condition of the last run in its list.
        names = keyOf(run.g(run.judged));
        [Z.runs(end).use, which] = max([run.g(run.judged).use]);
        Z.runs(end).worst = names{which};
    end

    function run = towards(walls, longer)
        % That housing solved, or where its walls are too thick for each other one half the way to it.
        while true
            try
                run = solved(walls, longer);
                return
            catch e
                half = near(sqrt(walls .* M.t));
                if ~startsWith(e.identifier, 'gbd:calc:housingfea:') || isequal(half, walls)
                    rethrow(e)
                end
                walls = half;
            end
        end
    end

    function cost = priced(answer, many)
        % What is missed and the mass with so many ribs, by the answers.
        M = answer;
        takeRibs(many, first.nose);
        [~, weight, most] = next(4);
        cost = [max(most - 1, 0) * (most > 1 + 1e-6), weight];
    end

% ---- how the housing answers to its walls
if further
    t = heldOf(res, t0);
    first = solved(t, ROUGH);
    takeRibs(first.ribs, first.nose);
    [F, Z.t0] = deal(first, t);
elseif ~given('model')
    first = solved(t0, COARSE);
    takeRibs(first.ribs, first.nose);
    own = accumarray([[first.g(isfinite([first.g.zone])).zone].'; 9], [[first.g(isfinite([first.g.zone])).use].'; 0], [9 1], @max).';
    t = near(t0 .* min(max(own / GOAL, 1) .^ (1 / 1.5), 2.5));
    t(9) = max(min(t(9), ribMost(t0) * t(3)), lo(9));
    if first.there(5) && own(5) > GOAL               % a ring at the free end of the nose, high enough to work
        t(5) = min(max(t(5), round(5 * t(4)) / 2), hi(5));
    end
    F = solved(t, ROUGH);
end
if ~given('model')
    A = answers(F, first.there & hi > lo, ribMost(t0));
    for z = find(A.free & (1:9) ~= 6 & ((1:9) ~= 5 | t(5) > t(4)))       % for the metal round the other bearings its own stress will do
        t = F.t;
        t(z) = min(round(2.8 * t(z)) / 2, hi(z));
        if t(z) < F.t(z) + 0.5                   % as thick as it may be: thinner then
            t(z) = max(round(2 * t(z) / 1.4) / 2, lo(z));
        end
        G = solved(t, ROUGH);
        tip = (z == 4) * [log(max(t(4:5)) / max(F.t(4:5))), max(t(4:5)) - max(F.t(4:5))];      % grows with the nose
        A.e(:, z) = (seen(A, answers(G, A.free, A.ratio)) - A.e(:, 5) * tip(1)) / log(t(z) / F.t(z));
        s = isnan(A.zone);                           % a tilt answers as gbd.calc.housingfea.sizingRate says
        A.e(s, z) = 2 * (exp(A.e(s, z) * log(t(z) / F.t(z))) - 1) / (1 - (t(z) / F.t(z)) ^ -2);
        A.per_mm(z) = (G.kg - F.kg - A.per_mm(5) * tip(2)) / (t(z) - F.t(z));
    end
    each = {A, first.ribs};
    % room for the oil between ribs with at least as much metal in all as now
    fits = @(n) 2 * (first.nose + F.t(4)) * sin(pi ./ n) - OIL >= max(lo(9), F.t(9) * first.ribs ./ n);
    more = MORE(fits(MORE));
    if isempty(more)
        more = SOME(fits(SOME));
    end
    more = more(A.free(9) & more > first.ribs & ~further);
    price = zeros(1, 2);
    if ~isempty(more)
        price = priced(A, first.ribs);
    end
    for more = more
        takeRibs(more, first.nose);
        G = solved(near(F.t), ROUGH);
        each(end + 1, :) = {moved(A, G, false), more}; %#ok<AGROW>
        each{end, 1}.per_mm(9) = A.per_mm(9) * more / first.ribs;
        price(end + 1, :) = priced(each{end, :}); %#ok<AGROW>
        if ~issorted(price(end - [0 1], :), 'rows')
            break                                    % more ribs do not pay any more
        end
    end
    [~, k] = sortrows(price);
    M = each{k(1), 1};
    takeRibs(each{k(1), 2}, first.nose);
    X.first = struct('ribs', first.ribs, 'kg', first.kg, 'g', first.g(first.judged), 'zoneKg', first.zoneKg, 'there', first.there);
elseif until('model')
    X.base = solved(M.t, ROUGH);
    M = moved(M, X.base, false);
elseif given('learn') && ~isempty(X.base)
    M = moved(opts.learn.M, X.base, false);          % another way of the planets has shown how the walls answer
end
[Z.kg0, Z.g0, Z.zoneKg0, Z.there, Z.n0] = deal(X.first.kg, X.first.g, X.first.zoneKg, X.first.there, X.first.ribs);
if until('model') || until('look')
    expected();
    return
end

% ---- the lightest one with the longer elements
leap = 4;
for k = 1:RUNS * (isempty(X.tried) && ~further)
    [t, kg, hoped] = next(leap);
    if given('below') && kg * max(hoped, 1) ^ (1 / 1.5) > opts.below
        break
    end
    if ~isempty(X.tried)
        best = lightest(X.tried);
        if ismember(t, vertcat(X.tried.t), 'rows') || missed(best) < 0.02 && abs(kg / best.kg - 1) < 0.01
            break
        end
    end
    F = towards(t, COARSE);
    Z.runs(end).hoped = hoped;
    if isempty(X.more.by) && any([F.g(F.judged & isfinite([F.g.zone])).need] > CLOSE)
        G = solved(F.t, 1);                          % where no stress comes close, its ratio can wait
        X.fine = G;
        X.more = ratioOf(G, F);
        F = corrected(F, X.more);
    end
    M = moved(M, F, true);
    X.tried = [X.tried, F];
    X.aim = 1 + (missed(F) > 0.005) * X.aim;
    leap = 2;
    if max([F.g(F.judged).need]) - hoped > 0.05 && k > 1
        leap = max(leap^0.7, 1.2);               % the answers do not reach that far
    end
end
if until('sized')
    if ~isempty(X.tried)
        M = moved(M, lightest(X.tried), false);
    end
    expected();
    return
end

% ---- and with those of the page
[best, reach, gain, tries] = deal([], 1.12, 0.985, FINE);
if further
    t = first.t;
    G = solved(t, 1);
    M = moved(M, G, false);
    [X.fine, best, reach, gain, tries] = deal(G, G, 1.2, 0.995, FURTHER + 1);      % the first turn finds this one solved
elseif ~isempty(X.fine)
    best = lightest(X.fine);
end
if ~isempty(X.tried)
    F = lightest(X.tried);
    M = moved(M, F, false);
    t = F.t;
    if missed(F) > 0
        t = next(1.3);
    end
    if ~isempty(best) && known(t)
        M = moved(M, best, false);
    end
end
spent = 0;                                           % in solutions with both meshes
for k = 1:tries
    if isempty(best) || ~known(t)
        try
            G = towards(t, 1);
        catch e
            if strcmp(e.identifier, 'gbd:stopped') && ~isempty(best) && missed(best, 0) == 0
                break                                % stopped: one that holds is there
            end
            rethrow(e)
        end
        M = moved(M, G, ~isequal(G.t, M.t));
        if isempty(X.more.by) && isequal(G.t, F.t)
            X.more = ratioOf(G, F);
        end
        X.fine = [X.fine, G];
        spent = spent + 1 - 2 / 3 * G.half;
        if isempty(best) || lighter(G, best)
            best = G;
        else
            M = moved(M, best, false);           % on from the one that misses least
        end
    end
    if missed(best) == 0
        X.aim = 1 - 0.5 * (further && missed(X.fine(end)) == 0);
        [t, kg] = next(reach);
        if spent > 3 && ~further || known(t) || kg > gain * best.kg      % what is left to gain is not worth a solution
            break
        end
        continue
    end
    for aim = k:k + 4
        X.aim = aim;
        t = next(1.12);
        if ~known(t)
            break
        end
    end
    if known(t)
        break
    end
end
if isempty(best)
    best = lightest(X.tried);
elseif best.half                                     % none holds: the one shown is solved in full
    X.both.by = [];
    best = solved(best.t, 1);
end
Z.ok = missed(best, 0) == 0 && ~never;
[Z.never, Z.lost] = deal(never, lost);
M = moved(M, best, false);
F = corrected(struct('g', X.first.g), X.more);       % the housing of the rules was solved with the longer elements
Z.g0 = F.g;
why = gbd.calc.housingfea.sizingWhy(M, lo);
[Z.t, Z.kg, Z.g, Z.zoneKg] = deal(best.t, best.kg, best.g(best.judged), best.zoneKg);
for z = 1:9
    if why(z) > 0
        Z.why{z} = best.g(why(z));
    end
end
Z.oil(4) = isempty(Z.why{4}) && ~isempty(X.room) && best.t(4) > lo(4) && best.t(4) - 0.5 < leastNose();
Z.model = struct('M', M, 'X', X);
Z.n = X.ribs;
x = gbd.calc.housingfea.withWalls(ribbed(), Z.t);
Z.detail = struct('walls', x.detail.walls, 'ribs', x.detail.ribs, 'helix', best.helix);

    function tf = known(walls)
        tf = any(all(vertcat(X.fine.t) == walls, 2));
    end

    function expected()
        % What the answers promise, for an end before the elements of the page.
        [Z.t, Z.kg, hopes] = next(4);
        if ~isempty(X.tried)
            [Z.t, Z.kg, hopes] = next(1.3);
        end
        Z.ok = hopes <= 1 + 1e-6 && ~never;
        [Z.never, Z.lost] = deal(never, lost);
        Z.kg = Z.kg * max(hopes, 1) ^ (1 / 1.5);     % what is missing, as step 1 makes a wall thicker by its stress
        [Z.n, Z.model] = deal(X.ribs, struct('M', M, 'X', X));
        x = gbd.calc.housingfea.withWalls(ribbed(), M.t);
        Z.detail = struct('walls', x.detail.walls, 'ribs', x.detail.ribs, 'helix', struct('a', {}, 'b', {}, 'um', {}, 'crown', {}));
    end
end

function M = answers(F, free, ratio)
% How the housing F would answer, before the first comparison: each stress to its own zone only.
n = numel(F.g);
M = struct('t', F.t, 'kg', F.kg, 'free', free, 'per_mm', F.zoneKg ./ whole(F.t), 'key', {keyOf(F.g)}, 'use', min([F.g.need], 1e3), ...
    'zone', [F.g.zone], 'e', zeros(n, 9), 'judged', F.judged, 'ratio', ratio, 'longer', F.longer);
s = find(isfinite(M.zone));
M.e(sub2ind([n, 9], s, M.zone(s))) = -1.5;
end

function M = moved(M, F, learn)
% The model M about the solved housing F. With learn its exponents take what F has shown otherwise, along
% the step from M.t to F.t (Broyden's rule); a stress only from elements of the same length. In a tilt it is the parts
% of the zones that take it. A tilt that M does not know, of a disc or a pin, answers as the teeth of the planets do.
A = answers(F, M.free, M.ratio);
step = log(whole(F.t) ./ whole(M.t));
learn = learn && norm(step) > 0.03;
rise = seen(M, A);
if learn
    s = find(isfinite(M.zone) & M.longer == F.longer);
    M.e(s, :) = M.e(s, :) + (rise(s) - M.e(s, :) * step.') * step / (step * step.');
end
for k = find(isnan(M.zone))
    [part, P] = gbd.calc.housingfea.tiltParts(M.e(k, :));
    by = exp(-P * step);
    if learn && ismember(M.key{k}, A.key)
        part = part + (exp(rise(k)) - 1 - (by - 1) * part.') * (by - 1) / sum((by - 1) .^ 2);
    end
    M.e(k, :) = -P * max(part, -0.2) .* by / max(1 + (by - 1) * part.', 0.02);      % about the new walls
end
[there, k] = ismember(A.key, M.key);
A.e(there, :) = M.e(k(there), :);
like = find(startsWith(M.key, 'planets|'), 1);
new = ~there & isnan(A.zone);
if ~isempty(like) && any(new)
    A.e(new, :) = repmat(M.e(like, :), nnz(new), 1);
end
A.per_mm([1:4, 6:9]) = M.per_mm([1:4, 6:9]);           % the ring is as wide as the nose is thick now
M = A;
end

function t = whole(t)
% The thicknesses with that of the free end of the nose, which is at least as thick as the nose.
t(5) = max(t(4:5));
end

function more = ratioOf(G, F)
% How many times larger each stress of G is than that of F, the same housing with longer elements.
[there, k] = ismember(keyOf(F.g), keyOf(G.g));
s = find(there & isfinite([F.g.zone]));
key = keyOf(F.g(s));
more = struct('key', {key}, 'by', min(max([G.g(k(s)).use] ./ max([F.g(s).use], 1e-6), 1 / 3), 3));
end

function F = corrected(F, more)
% The stresses of F as many times larger as those of the page's elements were.
[there, k] = ismember(keyOf(F.g), more.key);
for i = find(there)
    F.g(i).use = F.g(i).use * more.by(k(i));
    F.g(i).need = F.g(i).use;
end
end

function e = seen(M, A)
% How the conditions of M went up to those of A, as logarithms; 0 where A has none.
[there, k] = ismember(M.key, A.key);
e = zeros(numel(M.key), 1);
e(there) = log(bare(A, k(there)) ./ bare(M, find(there)));
end

function u = bare(M, k)
% The conditions k of M without what the casting tolerance adds to a stress.
u = max(M.use(k), 1e-6);
s = isfinite(M.zone(k));
grow = gbd.calc.housingfea.thinGrowth(M.t);
u(s) = u(s) ./ grow(M.zone(k(s)));
end

function key = keyOf(g)
key = arrayfun(@(g) sprintf('%s|%s|%s|%g|%s|%d', g.id, g.a, g.b, g.zone, g.load, g.sense), g, 'UniformOutput', false);
end

function goal = goalOf(M, least, steps)
% How far below its limit each condition shall be expected, so that the solved housing holds: steps times as much as
% walls 2 % thicker take from it. A condition the walls hardly touch, like the teeth of two shafts, needs next to nothing
% but the reserve.
goal = (1 - reserve()) * max(1.02 .^ -sum(abs(M.e(:, M.free)), 2).', least) .^ steps;
end

function r = ribMost(t)
r = max(gbd.cad.rule('rib_t_ratio'), t(9) / t(3));
end

function t = heldOf(res, t)
% The walls and ribs of a design, with the flange of t.
names = gbd.calc.housingfea.zoneNames();
t(1:7) = cellfun(@(n) res.detail.walls.(n), names(1:7));
t(9) = res.detail.ribs.t;
end

function t = startOf(res, further)
% The housing of the rules, with the thickness of the ribs of the design unless that was sized.
T = gbd.cad.plan.thickness();
t = [T.shell, T.rear, T.front, T.nose, T.tip, T.hub, T.plate, gbd.cad.rule('housing_flange_t'), ...
    gbd.cad.rule('rib_t_ratio') * T.front];
if ~further && isfield(res, 'detail') && isfield(res.detail, 'ribs') && isstruct(res.detail.ribs) && ~isempty(res.detail.ribs.t)
    t(9) = res.detail.ribs.t;
end
end

function F = lightest(tried)
% The best of the solved housings.
F = tried(1);
for G = tried(2:end)
    if lighter(G, F)
        F = G;
    end
end
end

function tf = lighter(F, G)
% Whether F is the better housing: it misses less, or neither misses anything and it is lighter.
[a, b] = deal(missed(F), missed(G));
tf = a < b || a == b && F.kg < G.kg;
end

function x = missed(F, spare)
% What is missed in all, of the limits less the reserve or less spare; as much as a condition can miss where the page
% would not judge, for want of a stress.
if nargin < 2
    spare = reserve();
end
x = sum(min(max([F.g(F.judged).need] - (1 - spare) - 1e-6, 0), 10)) + 10 * (F.longer == 1 && F.unread > 0);
end

function part = reserve()
% How far below each limit the search stays, as a part of it (assumption); for the planets as a part of the tilt that
% their teeth bear, about 0.02 % of their safety factor in the TPE331-10T. Without it the full check of that engine
% found the tilt 0.01 % over its limit: it calculates the temperatures of the sized design anew.
part = 0.002;
end

function most = pageMost(id)
% The largest value the page of the housing takes for an input: what the sizing draws, the page can judge.
in = gbd.calc.housingfea.spec().inputs;
most = in(strcmp({in.id}, id)).hi;
end
