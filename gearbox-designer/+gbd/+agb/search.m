function S = search(Y, A, in, opt)
%SEARCH The lightest accessory trains found for a reducer: speed plans first, then their places.
%   S = gbd.agb.search(Y, A, in)
%   S = gbd.agb.search(Y, A, in, opt)
%
%   Y = gbd.agb.site(res), A = gbd.agb.duties(acc, in) and in the inputs of the design
%   (res.R.in). Fields of opt, each optional:
%     takeoff    'auto' (default): every shaft that is reached from the face the accessory
%                gearbox is bolted to (Y.mount), and the others when none of these gives a
%                train; or the id of one take-off
%     quick      how many plans of a take-off are placed with a narrow beam; 60
%     careful    how many of the best of them are placed again with the full beam; 10
%     beam       the full beam (gbd.agb.place); 10. A longer search takes 40
%     finalists  how many trains are given for each take-off; 4
%     lists      a struct with the options drive, second, modules and planes of
%                gbd.agb.speedPlans, to search other lists of teeth
%     R_max_mm, rotation   as in gbd.agb.place
%     sizes      a cell for each of Y.takeoffs: [], or a struct with the shafts and bearings that
%                are known (known of gbd.agb.sizeTrain); every layout has room for them then
%     Progress   a function f(k, K, what), called before each plan is placed: the k-th step of
%                K at most, what the id of the take-off. An error it raises stops the search
%
%   For each take-off:
%     1  gbd.agb.speedPlans lists the trains that turn everything at its speed and carry the
%        load, the lightest estimates first
%     2  of these the first ones are placed quickly, at most four with the same planes, hosts
%        and modules, so that different trains are tried and not one train many times. When
%        none of them fits the next ones follow, five times as many at most
%     3  the best of them are placed carefully; the quick place of a plan stays where the careful
%        one is no lighter, or finds none
%     4  the teeth of the best one are varied by up to three, and what this gives is placed
%        quickly and then carefully
%     5  where the lightest box, or one of its accessories, reaches further from the propeller
%        axis than the reducer does, the best plans are placed again with a price on that
%        distance: so that taking all of it away is worth flat_band of the mass, and three times
%        that. Of what this gives the boxes within flat_band that reach at least flat_step less
%        far are kept beside the lightest ones, those that reach least first
%   The number of plans is fixed, not the time, so the same input always gives the same train.
%   On the lists of the library's engines twice as many quick plans changed no train that was
%   taken, and took nearly twice the time.
%
%   S has the fields
%     ok         true when a train was found
%     takeoffs   struct array, one element per take-off tried: id, ok, mass_kg (of the best
%                train), counted, carried (gbd.agb.speedPlans), placed (how many plans were
%                placed), fitted (how many of them found their place), best_bound [kg], open
%                (how many carried plans of the tooth lists have a bound below the best train
%                and were not placed), all (every plan of the tooth lists was counted), why ('' or the
%                reason: 'quill' (no metal for its spline in the bore of this
%                shaft), 'too_fast', 'engine', 'speed', 'strength', or what stood in the way most, as
%                gbd.agb.place names it)
%     trains     struct array, the trains found, the lightest first: takeoff (its number in
%                Y.takeoffs), plan (the row of gbd.agb.speedPlans as a struct), W
%                (gbd.agb.place), bound [kg], flat, the price it was placed with [kg/mm]
%     spares     the same for the next plans behind them, the first of each arrangement (planes,
%                hosts and modules), three times as many as finalists: gbd.agb.run sizes them
%                when no shaft or bearing holds in the lightest ones
%     skipped    ids of the take-offs that were left out since their face is not the one the box
%                is bolted to
%     proven     true when every plan of the tooth lists was counted and each one with a bound
%                below the first train was placed: no other plan is lighter then, as far as
%                gbd.agb.place finds the best place of a plan. Its beam keeps the lightest
%                layouts at each step, not all of them, so another place for a plan that was
%                tried stays possible
%     bound_kg   the smallest bound of all plans of the take-offs tried [kg]
%     seconds    time taken

start = tic;
full = struct('takeoff', 'auto', 'quick', 60, 'careful', 10, 'beam', 10, 'finalists', 4, ...
    'lists', struct(), 'R_max_mm', [], 'rotation', '', 'sizes', {{}}, 'Progress', []);
if nargin > 3
    for f = reshape(intersect(fieldnames(opt), fieldnames(full)), 1, [])
        if ~isempty(opt.(f{1}))
            full.(f{1}) = opt.(f{1});
        end
    end
end
opt = full;
S = struct('ok', false, 'takeoffs', struct('id', {}, 'ok', {}, 'mass_kg', {}, 'counted', {}, 'carried', {}, ...
    'placed', {}, 'fitted', {}, 'best_bound', {}, 'open', {}, 'all', {}, 'why', {}), ...
    'trains', struct('takeoff', {}, 'plan', {}, 'W', {}, 'bound', {}, 'flat', {}), ...
    'spares', struct('takeoff', {}, 'plan', {}, 'W', {}, 'bound', {}, 'flat', {}), 'skipped', {{}}, 'proven', false, ...
    'bound_kg', NaN, 'seconds', NaN);
ids = {Y.takeoffs.id};
if strcmp(opt.takeoff, 'auto')
    first = find(strcmp({Y.takeoffs.side}, Y.mount));
    others = setdiff(1:numel(ids), first);
else
    first = find(strcmp(ids, opt.takeoff));
    others = [];
end
steps = [0, (numel(first) + numel(others)) * (2 * opt.quick + 4 * opt.careful)];
rules = gbd.agb.rules();
for k = first
    one(k);
end
if ~any([S.takeoffs.ok])
    for k = others
        one(k);
    end
else
    S.skipped = ids(others);
end
S.ok = ~isempty(S.trains);
if S.ok
    [S.trains, S.spares] = deal(byMass(S.trains), byMass(S.spares));
    S.proven = all([S.takeoffs.all]) && all([S.takeoffs.open] == 0);
end
S.bound_kg = min([S.takeoffs.best_bound, NaN]);
S.seconds = toc(start);

    function one(k)
        % The search for the take-off k.
        t = gbd.agb.limits(Y, Y.takeoffs(k), A);
        row = struct('id', t.id, 'ok', false, 'mass_kg', NaN, 'counted', 0, 'carried', 0, 'placed', 0, ...
            'fitted', 0, 'best_bound', NaN, 'open', 0, 'all', true, 'why', '');
        if strcmp(t.drive, 'own') && ~mainQuill(0, 0, t.d_o, t.d_i).fits
            row.why = 'quill';              % the wall of its end is too thin for any spline
            S.takeoffs(end + 1) = row;
            return
        end
        L = gbd.agb.speedPlans(t, A, in, opt.lists);
        [row.counted, row.carried, row.all, row.why] = deal(L.counted, L.carried, L.all, L.why);
        if isempty(L.R)
            S.takeoffs(end + 1) = row;
            return
        end
        row.best_bound = L.best_bound;
        blocked = {};
        i = distinct(L, 4, 5 * opt.quick);
        found = [];
        tried = false(size(L.bound));
        while isempty(found) && ~isempty(i)     % the next ones when none of these fits
            now = i(1:min(opt.quick, end));
            found = placed(rowsOf(L, now), 3, 0);
            tried(now) = true;
            i = i(opt.quick + 1:end);
        end
        found = lightest(found, placed({found(1:min(opt.careful, end)).plan}, opt.beam, 0));
        if ~isempty(found)                  % the teeth of the best one varied
            p = found(1).plan;
            use = ~isnan(p.host);
            near = @(z) unique(max(z + (-3:3), 20));
            vary = struct('drive', near(p.zd(1)), 'modules', unique(p.m(use)), 'planes', sum(use), 'keep', 2000, 'grow', 400);
            if sum(use) > 1
                vary.second = near(p.zd(2));
                if sum(use) > 2
                    vary.second = unique([vary.second, near(p.zd(3))]);
                end
            end
            V = gbd.agb.speedPlans(t, A, in, vary);
            if ~isempty(V.R)
                row.best_bound = min(row.best_bound, V.best_bound);
                like = all(V.R.at == p.at, 2) & sum(~isnan(V.R.host), 2) == sum(use) & ...
                    all(V.R.host(:, use) == p.host(use) & V.R.m(:, use) == p.m(use), 2);
                like = find(like, round(opt.quick / 2));
                more = placed(rowsOf(V, like.'), 3, 0);
                more = lightest(more, placed({more(1:min(ceil(opt.careful / 2), end)).plan}, opt.beam, 0));
                found = lightest(found, more);
            end
        end
        if isempty(found)
            [names, ~, n] = unique(blocked);
            [~, j] = max(accumarray(n(:), 1));
            row.why = names{j};
        else
            [found, flat] = flatter(found);
            row.ok = true;
            row.mass_kg = found(1).W.mass_kg;
            row.open = sum(L.bound < row.mass_kg & ~tried) + sum(L.left < row.mass_kg);
            behind = found(opt.finalists + 1:end);
            [~, i] = unique(fillmissing(arrangement(behind), 'constant', -1), 'rows', 'stable');
            for q = behind(i(1:min(3 * opt.finalists, end)))
                S.spares(end + 1) = struct('takeoff', k, 'plan', q.plan, 'W', q.W, 'bound', q.bound, 'flat', q.flat);
            end
            found = [found(1:min(opt.finalists, end)), flat];
            for q = found
                S.trains(end + 1) = struct('takeoff', k, 'plan', q.plan, 'W', q.W, 'bound', q.bound, 'flat', q.flat);
            end
        end
        S.takeoffs(end + 1) = row;

        function [found, out] = flatter(found)
            % The boxes that weigh nearly as little as the lightest one and reach less far. The
            % search for them can come upon a lighter one: then that is the one they are held to.
            out = found([]);
            light = found(1).W;
            far = light.reach - light.free;
            if far < rules.flat_step
                return
            end
            price = rules.flat_band / 100 * light.mass_kg / far;
            plans = {found(1:min(ceil(opt.careful / 2), end)).plan};
            more = [placed(plans, opt.beam, price), placed(plans, opt.beam, 3 * price)];
            W = [more.W];
            if isempty(W)
                return
            end
            same = more;
            [same.flat] = deal(0);
            found = lightest(found, same);
            light = found(1).W;
            near = [W.mass_kg] <= light.mass_kg * (1 + rules.flat_band / 100) & [W.reach] <= light.reach - rules.flat_step;
            more = more(near);
            o = inOrder(arrayfun(@(q) max(q.W.reach, q.W.free), more), keysOf(more));
            out = more(o(1:min(opt.finalists, end)));
        end

        function out = placed(plans, beam, flat)
            % The plans that find their place with this beam, the lightest first; flat the price
            % of a millimetre beyond the reducer.
            out = struct('plan', {}, 'W', {}, 'bound', {}, 'flat', {});
            for p1 = plans
                steps(1) = steps(1) + 1;
                if ~isempty(opt.Progress)
                    opt.Progress(min(steps(1), steps(2)), steps(2), t.id);
                end
                how = struct('beam', beam, 'R_max_mm', opt.R_max_mm, 'rotation', opt.rotation, 'flat', flat);
                if ~isempty(opt.sizes) && ~isempty(opt.sizes{k})
                    for f1 = fieldnames(opt.sizes{k}).'
                        how.(f1{1}) = opt.sizes{k}.(f1{1});
                    end
                end
                [W, why] = gbd.agb.place(p1{1}, Y, t, A, in, how);
                if beam > 10                % a wide beam can end behind a narrow one
                    how.beam = 10;
                    other = gbd.agb.place(p1{1}, Y, t, A, in, how);
                    if isempty(W) || (~isempty(other) && round(priced(other, flat), 3) < round(priced(W, flat), 3))
                        W = other;
                    end
                end
                row.placed = row.placed + (beam == 3);
                if isempty(W)
                    blocked{end + 1} = why; %#ok<AGROW>
                else
                    row.fitted = row.fitted + (beam == 3);
                    out(end + 1) = struct('plan', p1{1}, 'W', W, 'bound', p1{1}.bound, 'flat', flat); %#ok<AGROW>
                end
            end
            out = byMass(out);
        end
    end
end

function m = priced(W, flat)
% The mass of a layout with the price of what it reaches beyond the reducer.
m = W.mass_kg + flat * max(W.reach - W.free, 0);
end

function out = lightest(a, b)
% The trains of both lists, the lightest first; of one plan, and of one mass, only the first.
out = [a, b];
if isempty(out)
    return
end
out = byMass(out);
[~, first] = unique(fillmissing(keysOf(out), 'constant', -1), 'rows', 'stable');
out = out(first);
[~, first] = unique(round(arrayfun(@(q) q.W.mass_kg, out), 6), 'stable');
out = out(first);
end

function out = byMass(out)
% The lightest first; of masses that are equal to a gram the teeth of the train decide.
if ~isempty(out)
    out = out(inOrder(arrayfun(@(q) q.W.mass_kg, out), keysOf(out)));
end
end

function key = keysOf(out)
% A row of numbers for the plan of each train: its hosts, teeth, modules and places.
key = cellfun(@(p) [p.host, p.zd, p.m, p.at, p.z], {out.plan}, 'UniformOutput', false);
key = vertcat(key{:});
end

function key = arrangement(out)
% A row of numbers for the planes, hosts and modules of each train.
key = zeros(numel(out), 0);
if ~isempty(out)
    key = cellfun(@(p) [p.host, p.m, p.at], {out.plan}, 'UniformOutput', false);
    key = vertcat(key{:});
end
end

function i = distinct(L, most, n)
% The first n plans of L with at most so many of the same planes, hosts, modules and places.
[~, ~, g] = unique([L.R.host, L.R.m, L.R.at], 'rows', 'stable');
g(isnan(g)) = 0;
seen = zeros(max(g), 1);
i = zeros(1, 0);
for k = 1:numel(g)
    if seen(g(k)) < most
        seen(g(k)) = seen(g(k)) + 1;
        i(end + 1) = k; %#ok<AGROW>
        if numel(i) == n
            return
        end
    end
end
end

function c = rowsOf(L, i)
% The plans i of L as a cell of structs, as gbd.agb.place takes them.
c = cell(1, numel(i));
for k = 1:numel(i)
    j = i(k);
    c{k} = struct('host', L.R.host(j, :), 'zd', L.R.zd(j, :), 'm', L.R.m(j, :), 'at', L.R.at(j, :), ...
        'z', L.R.z(j, :), 'n', L.n(j, :), 'nd', L.nd(j, :), 'bound', L.bound(j), 'est', L.est(j));
end
end
