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
%     Progress   a function f(k, K, what), called before each plan is placed: the k-th step of
%                K at most, what the id of the take-off. An error it raises stops the search
%
%   For each take-off:
%     1  gbd.agb.speedPlans lists the trains that turn everything at its speed and carry the
%        load, the lightest estimates first
%     2  of these the first ones are placed quickly, at most four with the same planes, hosts
%        and modules, so that different trains are tried and not one train many times. When
%        none of them fits the next ones follow, five times as many at most
%     3  the best of them are placed carefully
%     4  the teeth of the best one are varied by up to three, and what this gives is placed
%        quickly and then carefully
%   The number of plans is fixed, not the time, so the same input always gives the same train.
%   On the lists of the library's engines twice as many quick plans changed no train that was
%   taken, and took nearly twice the time.
%
%   S has the fields
%     ok         true when a train was found
%     takeoffs   struct array, one element per take-off tried: id, ok, mass_kg (of the best
%                train), counted, carried (gbd.agb.speedPlans), placed (how many plans were
%                placed), fitted (how many of them found their place), best_bound [kg], open
%                (how many carried plans have a bound below the best train and were not
%                placed), all (every plan of the tooth lists was counted), why ('' or the
%                reason: 'too_fast', 'speed', 'strength', or what stood in the way most, as
%                gbd.agb.place names it)
%     trains     struct array, the trains found, the lightest first: takeoff (its number in
%                Y.takeoffs), plan (the row of gbd.agb.speedPlans as a struct), W
%                (gbd.agb.place), bound [kg]
%     skipped    ids of the take-offs that were left out since their face is not the one the box
%                is bolted to
%     proven     true when no plan that is lighter by its bound was left out: only then is the
%                first train the lightest of the tooth lists. Otherwise it is the lightest one
%                found
%     bound_kg   the smallest bound of all plans of the take-offs tried [kg]
%     seconds    time taken

start = tic;
K = numel(A);
full = struct('takeoff', 'auto', 'quick', 60, 'careful', 10, 'beam', 10, 'finalists', 4, ...
    'lists', struct(), 'R_max_mm', [], 'rotation', '', 'Progress', []);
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
    'trains', struct('takeoff', {}, 'plan', {}, 'W', {}, 'bound', {}), 'skipped', {{}}, 'proven', false, ...
    'bound_kg', NaN, 'seconds', NaN);
ids = {Y.takeoffs.id};
if strcmp(opt.takeoff, 'auto')
    first = find(strcmp({Y.takeoffs.side}, Y.mount));
    others = setdiff(1:numel(ids), first);
else
    first = find(strcmp(ids, opt.takeoff));
    others = [];
end
steps = [0, (numel(first) + numel(others)) * (2 * opt.quick + 2 * opt.careful)];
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
    [~, o] = sort(arrayfun(@(q) q.W.mass_kg, S.trains));
    S.trains = S.trains(o);
    S.proven = all([S.takeoffs.all]) && all([S.takeoffs.open] == 0);
end
S.bound_kg = min([S.takeoffs.best_bound, NaN]);
S.seconds = toc(start);

    function one(k)
        % The search for the take-off k.
        t = Y.takeoffs(k);
        t.least = apart(t);
        row = struct('id', t.id, 'ok', false, 'mass_kg', NaN, 'counted', 0, 'carried', 0, 'placed', 0, ...
            'fitted', 0, 'best_bound', NaN, 'open', 0, 'all', true, 'why', '');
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
        while isempty(found) && ~isempty(i)     % the next ones when none of these fits
            found = placed(rowsOf(L, i(1:min(opt.quick, end))), 3);
            i = i(opt.quick + 1:end);
        end
        found = placed({found(1:min(opt.careful, end)).plan}, opt.beam);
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
                like = all(V.R.at == p.at, 2) & sum(~isnan(V.R.host), 2) == sum(use) & ...
                    all(V.R.host(:, use) == p.host(use) & V.R.m(:, use) == p.m(use), 2);
                like = find(like, round(opt.quick / 2));
                more = placed(rowsOf(V, like.'), 3);
                more = placed({more(1:min(ceil(opt.careful / 2), end)).plan}, opt.beam);
                found = [found, more];
                [~, o] = unique(round(arrayfun(@(q) q.W.mass_kg, found), 6));     % the same train once
                found = found(o);
            end
        end
        if isempty(found)
            [names, ~, n] = unique(blocked);
            [~, j] = max(accumarray(n(:), 1));
            row.why = names{j};
        else
            row.ok = true;
            row.mass_kg = found(1).W.mass_kg;
            row.open = max(sum(L.bound < row.mass_kg) - row.placed, 0) + (numel(L.bound) < L.carried);
            found = found(1:min(opt.finalists, end));
            for q = found
                S.trains(end + 1) = struct('takeoff', k, 'plan', q.plan, 'W', q.W, 'bound', q.bound);
            end
        end
        S.takeoffs(end + 1) = row;

        function out = placed(plans, beam)
            % The plans that find their place with this beam, the lightest first.
            out = struct('plan', {}, 'W', {}, 'bound', {});
            for p1 = plans
                steps(1) = steps(1) + 1;
                if ~isempty(opt.Progress)
                    opt.Progress(min(steps(1), steps(2)), steps(2), t.id);
                end
                how = struct('beam', beam, 'R_max_mm', opt.R_max_mm, 'rotation', opt.rotation);
                [W, why] = gbd.agb.place(p1{1}, Y, t, A, in, how);
                if beam > 10                % a wide beam can end behind a narrow one
                    how.beam = 10;
                    other = gbd.agb.place(p1{1}, Y, t, A, in, how);
                    if isempty(W) || (~isempty(other) && other.mass_kg < W.mass_kg)
                        W = other;
                    end
                end
                row.placed = row.placed + (beam == 3);
                if isempty(W)
                    blocked{end + 1} = why; %#ok<AGROW>
                else
                    row.fitted = row.fitted + (beam == 3);
                    out(end + 1) = struct('plan', p1{1}, 'W', W, 'bound', p1{1}.bound); %#ok<AGROW>
                end
            end
            [~, order] = sort(arrayfun(@(q) q.W.mass_kg, out));
            out = out(order);
        end
    end

    function least = apart(t)
        % How far each accessory stands at least from the axis of the take-off [mm]: what may not
        % be touched on the faces it can take.
        r = gbd.agb.rules();
        O = obstacles(Y, t, struct());
        least = zeros(1, K);
        for j = 1:K
            allowed = O.sides;
            if ~strcmp(A(j).side, 'any')
                allowed = 1 - 2 * strcmp(A(j).side, 'front');
            end
            d = zeros(size(allowed));
            for q = 1:numel(allowed)
                C = O.front;
                if allowed(q) > 0
                    C = O.rear;
                end
                R = max([0; C(vecnorm(C(:, 1:2) - t.xy, 2, 2) < 1e-6, 3)]);
                if allowed(q) < 0 && ~isempty(O.hull)
                    R = max(R, O.hull(5));
                end
                d(q) = (R + A(j).D / 2 + r.gap_unit) * (R > 0);
            end
            least(j) = min(d);
        end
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
