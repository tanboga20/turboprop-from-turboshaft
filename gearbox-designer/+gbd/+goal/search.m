function F = search(res, q, opt)
%SEARCH The best designs for a goal under its conditions, with why no other one is better.
%   F = gbd.goal.search(res, q)
%   F = gbd.goal.search(res, q, opt)
%
%   res is the result of an ordinary gbd.run for the inputs: its lightest design is the
%   reference, and the architectures it searched are searched again. q is what is asked for
%   (gbd.goal.spec). The space is every tooth set of each architecture with every module of
%   the list and every width ratio of gbd.arch.stage.widths in each stage.
%   opt has the fields, each optional:
%     budget     seconds the whole search may take, 120
%     arch       the architectures to search (cellstr), those of res
%     modules, widths   other lists than those above
%     KHb        face load factor of every stage, that of the inputs
%     keep       keep(code, X): which tooth sets of the space X (gbd.arch.m0.space) count
%     steps      the mass steps [% above the lightest design] at which the best is shown too,
%                [10 25 50 Inf]; [] for none
%     others     false leaves out the best design of another arrangement or planet count
%     fast, final   checks of a design beyond those of the search: [ok, value, why] =
%                fast(r, value), r the design as a run result (gbd.goal.asResult) and value
%                its measure, less being better; the value they return, with what their
%                remedies cost, must not be better than the one they get. why names what
%                stops it: struct with cause, value and limit
%     Stop       f(), true when the user wants no more: the search then ends as at the end of its
%                time, with the best design found so far, which is the lightest one while
%                there is no other (F.stopped)
%     Progress   f(text id, share): 'open', 'steps', 'others', 'measure'; an error it raises
%                stops the search
%   Best first: every tooth set stands in a queue with the best value any design of it could
%   have. The set at the head is opened into its modules and widths, each with its own bound;
%   the best of these is built (gbd.arch.m1.build, ...), measured, and checked. A step never
%   makes the value better, so a measured and checked design at the head of the queue is the
%   best one: every other set of stages has a bound that is worse, or was built and failed.
%   Within the space, the checks and the measures above this is a proof (proven). A search
%   that runs out of time, as one for a goal with a weak bound does (gbd.goal.catalog,
%   bounded), gives the best design found, and bound_left says how good one still in the
%   queue could be at most.
%
%   F has the fields
%     q, goal    what was asked for and the goal (gbd.goal.catalog)
%     designs    1xn struct array: the best design first, then those of the other mass steps,
%                of another arrangement and the lightest one, each only when it differs from
%                those before it (gbd.goal.distinct). Fields: roles (cellstr: 'best',
%                'step_10', ..., 'step_free', 'other', 'lightest'), is_reference (true for the
%                lightest design of the ordinary run), arch, choice (for gbd.run), L, in (its inputs), stage, value, mass, M (gbd.goal.measures of
%                every goal that is available), score and parts (gbd.goal.mix of a combined
%                goal), X (why it, and its gains and losses: gbd.goal.explain) and proven. [] when
%                no design keeps the conditions
%     reference  the lightest design in the same form
%     steps      1xk struct array: pct, value, mass and design (the index in designs, 0 for
%                none) of the best design at each mass step, and proven
%     proven, bound_left   of the best design; bound_left in the unit of the goal
%     log        what was better on paper and is no design: struct array with arch, teeth
%                (gbd.arch.choice), stage, bound, cause, value, limit
%     floor      what no design of the space can be better than: struct with mass [kg], D_max,
%                L_max [mm] and eta_min [%], by which gbd.goal.noDesign says that a condition
%                asks for too much
%     counts     struct: sets, variants (tooth sets times modules and widths that pass),
%                opened, built, measured
%     seconds    the time taken
%     stopped    true when the user stopped the search (opt.Stop)
%     unchecked  cellstr, the conditions given that no calculation of this version checks:
%                'dry_min', the minutes without oil. A page must say so; no design is refused
%                for them

if nargin < 3
    opt = struct();
end
clock = tic;
o = struct('budget', 120, 'arch', {{}}, 'modules', [], 'widths', [], 'KHb', [], 'keep', [], ...
    'steps', [10 25 50 Inf], 'others', true, 'fast', [], 'final', [], 'Progress', [], 'Stop', []);
for f = reshape(fieldnames(opt), 1, [])
    if ~isfield(o, f{1})
        error('gbd:goal:option', 'search: unknown option "%s".', f{1});
    end
    o.(f{1}) = opt.(f{1});
end
if ~res.ok || ~isempty(res.choice)
    error('gbd:goal:base', 'search: the result must be an ordinary run with a design.');
end
S = res.params;
goal = gbd.goal.catalog(q.goal);
needs = {q.goal};
if strcmp(q.goal, 'mix')
    needs = reshape(fieldnames(q.weights), 1, []);
end
extra = {};
if ~isnan(q.eta_min)
    extra{end + 1} = 'efficiency';
end
if ~isnan(q.life_min)
    extra{end + 1} = 'overhaul';
end
CHEAP = {'mass', 'size', 'margin'};         % known as soon as the design is built
full = setdiff(union(needs, extra), CHEAP, 'stable');
mopt = struct('size', q.size);
ref = numbersOf(gbd.goal.measures(res, union(needs, extra), mopt));
least = res.R.best.mass.total;
codes = codesOf(res, o.arch);
C = res.catalog;
A = struct('code', {}, 'X', {}, 'G', {}, 'x', {}, 'K', {}, 'sized', {}, 'group', {}, 'build', {}, 'points', {}, ...
    'P_MC', {}, 'made', {}, 'P_prop', {});
for code = codes
    A(end + 1) = spaceOf(C(strcmp({C.code}, code{1})), S, o); %#ok<AGROW>
end
counts = struct('sets', sum([A.K]), 'variants', 0, 'opened', 0, 'built', 0, 'measured', 0);
for a = 1:numel(A)
    n = ones(A(a).K, 1);
    for j = 1:numel(A(a).G)
        w = sum(A(a).G{j}.ok, 2);
        n = n .* w(A(a).X.P(:, j));
    end
    counts.variants = counts.variants + sum(n);
end
known = containers.Map('KeyType', 'char', 'ValueType', 'any');     % what is known of each design
lost = {};                                  % the entries of the log

F = struct('q', q, 'goal', goal, 'designs', [], 'reference', [], 'steps', [], 'proven', false, ...
    'bound_left', NaN, 'log', [], 'floor', floors(), 'counts', counts, 'seconds', 0, ...
    'stopped', false, 'unchecked', {{}});
if ~isnan(q.dry_min)
    F.unchecked = {'dry_min'};
end
limits = unique([q.mass_pct, reshape(o.steps, 1, [])], 'stable');
found = struct('role', {}, 'w', {}, 'pct', {}, 'proven', {});
for k = 1:numel(limits)
    say('steps', (k - 1) / numel(limits));
    until = toc(clock) + (o.budget - toc(clock)) / (numel(limits) - k + 1 + o.others);
    [w, proven, left] = best((1 + limits(k) / 100) * least, [], until);
    role = sprintf('step_%g', limits(k));
    if isinf(limits(k))
        role = 'step_free';
    end
    if k == 1
        role = 'best';
        [F.proven, F.bound_left] = deal(proven, goal.sense * left);
    end
    found(end + 1) = struct('role', role, 'w', w, 'pct', limits(k), 'proven', proven); %#ok<AGROW>
end
w = found(1).w;
if o.others && ~isempty(w) && w.a > 0
    say('others', 1);
    [v, proven] = best((1 + q.mass_pct / 100) * least, {w.a, A(w.a).group{w.k}}, o.budget);
    if ~isempty(v)
        found(end + 1) = struct('role', 'other', 'w', v, 'pct', q.mass_pct, 'proven', proven);
    end
end
say('measure', 1);
F.reference = present({'lightest'}, [], true);
F.steps = struct('pct', {}, 'value', {}, 'mass', {}, 'design', {}, 'proven', {});
D = [];
for k = 1:numel(found)
    at = 0;
    [value, mass] = deal(NaN);
    if ~isempty(found(k).w)
        d = present({found(k).role}, found(k).w, found(k).proven);
        [value, mass] = deal(d.value, d.mass);
        if ~isempty(found(1).w)             % without a best design none is offered
            [D, at] = gbd.goal.distinct(D, d);
        end
    end
    if ~strcmp(found(k).role, 'other')
        F.steps(end + 1) = struct('pct', found(k).pct, 'value', value, 'mass', mass, 'design', at, ...
            'proven', found(k).proven);
    end
end
if ~isempty(D)
    D = gbd.goal.distinct(D, F.reference);
    [D.X] = deal([]);
    for k = 1:numel(D)                      % why it, and what it gains and loses
        D(k).X = gbd.goal.explain(D(k), F.reference, q);
        if ~isempty(D(k).choice)
            [D(k).choice.why_tr, D(k).choice.why_en] = deal(D(k).X.why_tr, D(k).X.why_en);
        end
    end
end
[~, order] = sort([F.steps.pct]);
[F.designs, F.steps, F.counts, F.seconds] = deal(D, F.steps(order), counts, toc(clock));
if ~isempty(lost)
    F.log = [lost{:}];
    [~, order] = sort([F.log.bound]);
    F.log = F.log(order);
    for j = 1:numel(F.log)
        F.log(j).bound = goal.sense * F.log(j).bound;
    end
end

% ================================================================ the queue

    function [w, proven, left] = best(limit, but, until)
        % The best design not heavier than limit [kg] and, with but = {architecture, group}, of
        % another architecture or planet count; [] when there is none. until: the time to stop
        % at. left is the best value a design still in the queue could have.
        w = [];
        proven = true;
        q_ = cell(1, numel(A));
        for a_ = 1:numel(A)                 % one node per tooth set
            [v_, m_, A(a_).open] = setBounds(a_, limit);
            if ~isempty(but) && but{1} == a_
                v_(strcmp(A(a_).group, but{2})) = Inf;
            end
            k_ = find(v_ < Inf);
            q_{a_} = [v_(k_), m_(k_), ones(numel(k_), 1), a_ * ones(numel(k_), 1), k_, zeros(numel(k_), 2)];
        end
        Q = vertcat(zeros(0, 7), q_{:});    % value mass kind architecture set variant variant
        lists = containers.Map('KeyType', 'double', 'ValueType', 'any');
        done = 4 + ~isempty(o.fast) + ~isempty(o.final);
        while true
            top = min(Q(:, 1));
            if isempty(top) || isinf(top) && top > 0
                left = Inf;
                return                      % nothing is left: no design
            end
            i = find(Q(:, 1) == top);
            if numel(i) > 1
                [~, j_] = min(Q(i, 2) - 1e6 * (Q(i, 3) >= 4));     % at a tie the measured one, then the lightest
                i = i(j_);
            end
            node = Q(i, :);
            left = top;
            if node(3) == done
                w = winner(node, limit);
                return
            end
            if toc(clock) > until || wantsStop()
                proven = false;
                w = bestSoFar(Q, limit, done);
                if isempty(but) && keepsAll() && (isempty(w) || scoreOf(ref) <= w.value)
                    w = struct('a', 0, 'k', 0, 'i', [0 0], 'value', scoreOf(ref));      % the lightest design itself
                end
                return
            end
            switch node(3)
                case 1                      % a tooth set: its modules and widths
                    counts.opened = counts.opened + 1;
                    list = variants(node(4), node(5), limit, 32);
                    lists(i) = list;
                    Q(i, 1:3) = [headOf(list), 2];
                case 2                      % the best variant not built yet of a tooth set
                    list = lists(i);
                    p_ = list.at;
                    child = [list.v(p_), list.m(p_), 3, node(4:5), list.i1(p_), list.i2(p_)];
                    list.at = p_ + 1;
                    if list.at > numel(list.v) && list.more
                        n_ = list.at - 1;
                        list = variants(node(4), node(5), limit, 8 * n_);
                        list.at = n_ + 1;
                    end
                    lists(i) = list;
                    Q(i, 1:2) = headOf(list);
                    child = built(child, limit);
                    if ~isempty(child)
                        Q(end + 1, :) = child; %#ok<AGROW>
                    end
                case 3                      % built: measure it
                    Q(i, :) = measured(node);
                otherwise                   % measured: the checks beyond the search
                    Q(i, :) = checked(node);
            end
        end
    end

    function tf = wantsStop()
        % Whether the user has asked to stop; asked once, it holds for the steps after it too.
        if ~F.stopped && ~isempty(o.Stop)
            F.stopped = logical(o.Stop());
        end
        tf = F.stopped;
    end

    function tf = keepsAll()
        % Whether the lightest design, the reference, keeps the conditions; it has had no check
        % beyond those of the search.
        E = res.R.best.env;
        tf = isempty(o.fast) && isempty(o.final) && ~(E.D_z > q.D_max) && ~(E.L_g > q.L_max);
        if ~isnan(q.eta_min)
            tf = tf && 100 - ref.efficiency >= q.eta_min;
        end
        if ~isnan(q.life_min)
            tf = tf && ref.overhaul >= q.life_min;
        end
    end

    function h = headOf(list)
        % Bound and mass of the next variant of an opened tooth set; Inf when none is left.
        h = [Inf, Inf];
        if list.at <= numel(list.v)
            h = [list.v(list.at), list.m(list.at)];
        end
    end

    function w = winner(node, ~)
        w = struct('a', node(4), 'k', node(5), 'i', node(6:7), 'value', node(1));
    end

    function w = bestSoFar(Q, limit, done)
        % Out of time: the best design measured so far; when there is none, the best of those
        % built, measured now.
        w = [];
        i = find(Q(:, 3) >= 4 & Q(:, 1) < Inf);
        if isempty(i)
            [~, order_] = sort(Q(:, 1));
            for i = reshape(order_(Q(order_, 3) == 3), 1, [])
                node = measured(Q(i, :));
                if node(1) < Inf
                    w = winner(node, limit);
                    return
                end
            end
            return
        end
        if done > 4 && any(Q(i, 3) == done)
            i = i(Q(i, 3) == done);
        end
        [~, j_] = min(Q(i, 1));
        w = winner(Q(i(j_), :), limit);
    end

% ================================================================ the bounds

    function x_ = floors()
        % The least mass, diameter, length and the highest efficiency the bounds allow.
        x_ = struct('mass', Inf, 'D_max', Inf, 'L_max', Inf, 'eta_min', -Inf);
        for a_ = 1:numel(A)
            if A(a_).K == 0
                continue
            end
            O = cell(1, numel(A(a_).G));
            for j_ = 1:numel(O)
                O{j_} = leastOf(A(a_).G{j_}, A(a_).G{j_}.ok, A(a_).X.P(:, j_));
            end
            B = gbd.goal.bound(A(a_).code, A(a_).X.in, A(a_).x, O, false);
            x_.mass = min(x_.mass, min(B.mass));
            x_.D_max = min(x_.D_max, min(B.D_z));
            x_.L_max = min(x_.L_max, min(B.L_g));
            x_.eta_min = max(x_.eta_min, 100 - min(bestCase('efficiency', a_, B, O, [])));
        end
    end

    function [v, m, ok] = setBounds(a_, limit)
        % For every tooth set of an architecture the best value and the least mass its designs
        % could have, and which variants of each stage can stay below the limit at all.
        X = A(a_).X;
        n_ = numel(A(a_).G);
        ok = cellfun(@(G) G.ok, A(a_).G, 'UniformOutput', false);
        if A(a_).K == 0
            [v, m] = deal(zeros(0, 1));
            return
        end
        for pass = 1:2
            O = cell(1, n_);
            for j_ = 1:n_
                O{j_} = leastOf(A(a_).G{j_}, ok{j_}, X.P(:, j_));
            end
            B = gbd.goal.bound(A(a_).code, X.in, A(a_).x, O, false);
            m = B.mass;
            if pass == 2 || isinf(limit)
                break
            end
            for j_ = 1:n_                   % a stage too heavy for the limit with the lightest rest
                rest = m - (1 + X.in.misc_share) * O{j_}.mass;
                rest(isnan(rest)) = Inf;
                room = accumarray(X.P(:, j_), rest, [size(ok{j_}, 1), 1], @min, Inf);
                ok{j_} = ok{j_} & (1 + X.in.misc_share) * A(a_).G{j_}.mass + room <= limit * (1 + 1e-12);
            end
        end
        v = valueOf(a_, B, O, X.N) + zeros(A(a_).K, 1);
        v(refused(a_, B, O, limit) | ~A(a_).sized) = Inf;
    end

    function list = variants(a_, k_, limit, count)
        % The modules and widths of tooth set k_ by their bound, at most count of them.
        X = A(a_).X;
        n_ = numel(A(a_).G);
        O = cell(1, n_);
        idx = {1, 1};
        for j_ = 1:n_
            r_ = X.P(k_, j_);
            idx{j_} = find(A(a_).open{j_}(r_, :));
            O{j_} = rowOf(A(a_).G{j_}, r_, idx{j_}, j_ == 1);
        end
        x_ = A(a_).x;
        [x_.d_mid, x_.u] = deal(x_.d_mid(k_), x_.u(k_));
        B = gbd.goal.bound(A(a_).code, X.in, x_, O, true);
        v_ = valueOf(a_, B, O, X.N(k_, :));
        v_ = v_ + zeros(size(B.mass));
        v_(refused(a_, B, O, limit)) = Inf;
        m_ = B.mass;
        good = find(v_ < Inf);
        list = struct('v', [], 'm', [], 'i1', [], 'i2', [], 'more', false, 'at', 1);
        if isempty(good)
            return
        end
        if numel(good) > count
            line = max(mink(v_(good), count));
            keep_ = good(v_(good) <= line);
            list.more = numel(keep_) < numel(good);
            good = keep_;
        end
        [~, order_] = sortrows([v_(good), m_(good)]);
        good = reshape(good(order_), [], 1);
        [c1, c2] = ind2sub([numel(idx{1}), numel(idx{2})], good);
        [list.v, list.m] = deal(v_(good), m_(good));
        list.i1 = reshape(idx{1}(c1), [], 1);
        list.i2 = reshape(idx{2}(c2), [], 1);
    end

    function v = valueOf(a_, B, O, N)
        % The best value of the goal, less being better, the stages O and the bounds B allow.
        M = struct();
        for id = needs
            M.(id{1}) = bestCase(id{1}, a_, B, O, N);
        end
        v = scoreOf(M);
    end

    function x_ = bestCase(id, a_, B, O, N)
        switch id
            case 'mass'
                x_ = B.mass;
            case 'efficiency'
                x_ = A(a_).P_prop;
                for j_ = 1:numel(O)
                    x_ = x_ + O{j_}.loss;
                end
                x_ = 100 * x_ / A(a_).P_MC;
            case 'margin'
                x_ = Inf;
                for j_ = 1:numel(O)
                    x_ = min(x_, O{j_}.k);
                end
            case 'overhaul'                 % the planet bearings alone
                d = 0;
                e = 9 / 8;
                n_ = 0;
                for j_ = 1:numel(O)
                    if isfield(O{j_}, 't_c')
                        n_ = n_ + 1;
                        d = d + N(:, n_) .* O{j_}.L10.^(-e);
                    end
                end
                x_ = (log(100 / pct()) / log(1 / 0.9) ./ d).^(1 / e);
            case 'size'
                x_ = sizeOf(B);
            case 'cost'
                x_ = 0;                     % no cost is below 0: a bound that proves nothing
            otherwise
                x_ = -Inf;
        end
    end

    function x_ = sizeOf(B)
        switch q.size
            case 'length'
                x_ = B.L_g;
            case 'offset'
                x_ = B.offset;
                x_(isnan(x_)) = 0;
            otherwise
                x_ = B.D_z;
        end
    end

    function v = scoreOf(M)
        % The value of the goal from its measures, less being better.
        if strcmp(q.goal, 'mix')
            v = gbd.goal.mix(M, ref, q.weights);
        else
            v = goal.sense * M.(q.goal);
        end
    end

    function bad = refused(a_, B, O, limit)
        % Whether the bounds already break a condition.
        tol = 1 + 1e-12;
        bad = B.mass > limit * tol | B.D_z > q.D_max * tol | B.L_g > q.L_max * tol;
        if any(strcmp(A(a_).code, {'M0', 'M1'})) && ~isnan(S.offset_min_mm)
            bad = bad | B.offset < S.offset_min_mm / tol;
        end
        if ~isnan(q.eta_min)
            bad = bad | bestCase('efficiency', a_, B, O, []) > (100 - q.eta_min) * tol;
        end
        bad = bad | isinf(B.mass) | B.refused;
    end

% ================================================================ a design

    function node = built(node, limit)
        % The node of a variant once its design is built, [] when it gives none within the
        % conditions; what is known of it is kept.
        r_ = record(node);
        if ~r_.ok
            node = [];
            return
        end
        conditions = {'mass', r_.mass, limit; 'D_max', r_.D_z, q.D_max; 'L_max', r_.L_g, q.L_max};
        for c_ = conditions.'
            if c_{2} > c_{3} * (1 + 1e-12)
                note(node, c_{1}, c_{2}, c_{3}, c_{3} / c_{2});
                node = [];
                return
            end
        end
        if isempty(full)
            node([1, 3]) = [scoreOf(r_.M), 4];
        else                                % the bound again, with the mass and size it really has
            M = r_.M;
            for id = needs
                if ~isfield(M, id{1})
                    M.(id{1}) = r_.best.(id{1});
                end
            end
            node(1) = max(node(1), scoreOf(M));
        end
        node(2) = r_.mass;
    end

    function node = measured(node)
        % The node with the measures that take a calculation of their own.
        r_ = record(node);
        if ~isempty(setdiff(full, fieldnames(r_.M)))
            counts.measured = counts.measured + 1;
            M = numbersOf(gbd.goal.measures(resultOf(node), full, mopt));
            for id = full
                r_.M.(id{1}) = M.(id{1});
            end
            known(keyOf(node)) = r_;
        end
        node([1, 3]) = [scoreOf(r_.M), 4];
        if isnan(node(1))
            note(node, 'measure', NaN, NaN, 0);
            node(1) = Inf;
        elseif ~isnan(q.eta_min) && 100 - r_.M.efficiency < q.eta_min
            note(node, 'eta_min', 100 - r_.M.efficiency, q.eta_min, (100 - r_.M.efficiency) / q.eta_min);
            node(1) = Inf;
        elseif ~isnan(q.life_min) && ~(r_.M.overhaul >= q.life_min)
            note(node, 'life_min', r_.M.overhaul, q.life_min, r_.M.overhaul / q.life_min);
            node(1) = Inf;
        end
    end

    function node = checked(node)
        % The node after the fast (4 to 5) or the final check.
        check = o.fast;
        if node(3) == 5 || isempty(check)
            check = o.final;
        end
        [pass, value, why] = check(resultOf(node), node(1));
        if pass && isnan(value)
            error('gbd:goal:check', 'A check gave no value.');
        elseif ~pass
            note(node, why.cause, why.value, why.limit, 0);
            value = Inf;
        elseif value < node(1)
            error('gbd:goal:check', 'A check may not make a design better: %g from %g.', value, node(1));
        end
        node([1, 3]) = [value, node(3) + 1];
    end

    function r_ = record(node)
        % What is known of the design of a node, built the first time it is asked for.
        key = keyOf(node);
        if isKey(known, key)
            r_ = known(key);
            return
        end
        counts.built = counts.built + 1;
        [L, ~, why] = make(node);
        r_ = struct('ok', ~isempty(L), 'mass', NaN, 'D_z', NaN, 'L_g', NaN, 'M', struct(), 'best', struct());
        if r_.ok
            [r_.mass, r_.D_z, r_.L_g] = deal(L.mass.total, L.env.D_z, L.env.L_g);
            B = struct('mass', r_.mass, 'D_z', r_.D_z, 'L_g', r_.L_g, 'offset', L.key.offset);
            O = cell(1, numel(A(node(4)).G));
            for j_ = 1:numel(O)
                O{j_} = rowOf(A(node(4)).G{j_}, A(node(4)).X.P(node(5), j_), node(5 + j_), true);
            end
            r_.M.mass = r_.mass;
            r_.M.size = sizeOf(B);
            r_.M.margin = bestCase('margin', node(4), B, O, []);
            for id = setdiff(needs, CHEAP)
                r_.best.(id{1}) = bestCase(id{1}, node(4), B, O, A(node(4)).X.N(node(5), :));
                if strcmp(id{1}, 'overhaul')    % with the best bearings its shafts can take
                    r_.best.overhaul = min(r_.best.overhaul, gbd.goal.lifeCeiling(resultOf(node), pct()));
                end
            end
            if any(strcmp(needs, 'margin'))     % the grid's one, less what tilt, clearance and oil take
                r_.M.margin = min(r_.M.margin, gbd.goal.reserve('design', resultOf(node)));
            end
        elseif numel(why) > 1 && isstruct(why{2})
            note(node, why{1}, why{2}.value, why{2}.limit, why{2}.margin);
        else
            note(node, why{1}, NaN, NaN, 0);
        end
        known(key) = r_;
    end

    function [L, st, why] = make(node)
        % The design of a node, with the stages of the legacy functions.
        a_ = node(4);
        X = A(a_).X;
        t = X.teeth(node(5));
        p = A(a_).points(X.in, t);
        st = stagesOf(node);
        s = cell(1, numel(p));
        [L, why] = deal([], {});
        for j_ = 1:numel(p)
            at_ = [X.P(node(5), j_), node(5 + j_)];
            s{j_} = A(a_).made{j_}{at_(1), at_(2)};
            if isempty(s{j_})
                [s{j_}, w_] = gbd.arch.stage.variant(p(j_).t, p(j_).T, p(j_).n, X.in, st(j_), p(j_).n_lo);
                if isempty(s{j_})
                    why = {sprintf('stage%d_%s', j_, w_.cause), w_.reading};
                    return
                end
                A(a_).made{j_}{at_(1), at_(2)} = s{j_};
            end
        end
        [L, why] = A(a_).build(X.in, t, s, S.offset_min_mm);
        if ~isempty(L) && ~isnan(S.offset_min_mm) && ~isnan(L.key.offset) && L.key.offset < S.offset_min_mm
            why = {'offset', struct('value', L.key.offset, 'limit', S.offset_min_mm, ...
                'margin', L.key.offset / S.offset_min_mm)};
            L = [];
        elseif ~isempty(L) && any(L.key.v > L.key.v_max)
            [~, j_] = max(L.key.v ./ L.key.v_max);
            why = {'speed', struct('value', L.key.v(j_), 'limit', L.key.v_max(j_), ...
                'margin', L.key.v_max(j_) / L.key.v(j_))};
            L = [];
        end
    end

    function st = stagesOf(node)
        G = A(node(4)).G;
        K = o.KHb;
        if isempty(K)
            K = A(node(4)).X.in.f.KHb;
        end
        st = struct('mn', {}, 'psi', {}, 'KHb', {});
        for j_ = 1:numel(G)
            st(j_) = struct('mn', G{j_}.mn(node(5 + j_)), 'psi', G{j_}.psi(node(5 + j_)), 'KHb', K);
        end
    end

    function r = resultOf(node)
        [L, st] = make(node);
        r = gbd.goal.asResult(S, A(node(4)).code, A(node(4)).X.in, L, st);
    end

    function note(node, cause, value, limit, margin)
        % An entry of the log.
        a_ = node(4);
        key = [keyOf(node) cause];
        if isKey(known, key)
            return                          % seen at an earlier mass step
        end
        known(key) = true;
        lost{end + 1} = struct('arch', A(a_).code, 'teeth', A(a_).X.teeth(node(5)), 'stage', stagesOf(node), ...
            'bound', node(1), 'cause', cause, 'value', value, 'limit', limit, 'margin', margin);
    end

    function d = present(roles, w, proven)
        % A design as the result shows it, with every measure.
        if isempty(w) || w.a == 0
            r = res;
            choice = gbd.arch.choice(res, res.R.best, 'mass');
            st = choice.stage;
        else
            node = [w.value, 0, 0, w.a, w.k, w.i];
            r = resultOf(node);
            st = r.R.in.stage;
            choice = gbd.arch.choice(res, r.R.best, q.goal, 'Stage', st, 'Arch', r.arch);
        end
        M = gbd.goal.measures(r, [], mopt);
        x_ = numbersOf(M);
        for id = setdiff(needs, fieldnames(x_))
            x_.(id{1}) = NaN;
        end
        [score, parts] = deal(NaN, []);
        if strcmp(q.goal, 'mix')
            [score, parts] = gbd.goal.mix(x_, ref, q.weights);
            value = score;
        else
            value = x_.(q.goal);
        end
        d = struct('roles', {roles}, 'is_reference', isempty(w) || w.a == 0, 'arch', r.arch, 'choice', choice, 'L', r.R.best, 'in', r.R.in, 'stage', st, ...
            'value', value, 'mass', r.R.best.mass.total, 'M', M, 'score', score, 'parts', parts, ...
            'proven', proven);
    end

    function say(what, share)
        if ~isempty(o.Progress)
            o.Progress(what, share);
        end
    end
end

% ---------------------------------------------------------------- without the queue

function p = pct()
% The percentage of gearboxes the overhaul period is given for.
persistent kept
if isempty(kept)
    kept = gbd.maint.reliability().proposed;
end
p = kept;
end

function key = keyOf(node)
key = sprintf('%d|%d|%d|%d', node(4:7));
end

function x = numbersOf(M)
% The values of the measures alone.
x = structfun(@(m) m.value, M, 'UniformOutput', false);
end

function codes = codesOf(res, only)
% The architectures to search: those the run searched, or the ones asked for among them.
codes = {res.arch};
if ~isempty(res.candidates)
    codes = {res.candidates(~ismember({res.candidates.status}, {'screened', 'not_requested'})).code};
end
if ~isempty(only)
    codes = codes(ismember(codes, cellstr(only)));
end
end

function A = spaceOf(c, S, o)
% The space of an architecture with every variant of its stages.
X = c.space(S);
K = size(X.P, 1);
P_MC = X.in.P;
if isfield(S, 'P_MC_kW') && isfinite(S.P_MC_kW)
    P_MC = 1000 * S.P_MC_kW;
end
T_oil = 115;                                % as gbd.calc.efficiency.designLosses
if gbd.arch.stage.isPlain(X.in)
    T_oil = gbd.arch.stage.plainOptions(X.in).T_en + 15;
end
G = cell(1, numel(X.stages));
made = G;
for j = 1:numel(G)
    st = X.stages{j};
    st.share = P_MC / X.in.P;
    G{j} = gbd.goal.grid(X.in, st, struct('modules', o.modules, 'widths', o.widths, 'KHb', o.KHb, ...
        'v_max', st.v_max, 'T_oil', T_oil));
    made{j} = cell(size(G{j}.ok));
end
x = gbd.goal.shaftFloor(c.code, X.in, X.u);
P_prop = gbd.goal.propLoss(X.in, P_MC / X.in.P, gbd.calc.shared.oil('mil23699', T_oil).nu);
if ~isnan(S.offset_min_mm)
    x.e_min = S.offset_min_mm;
end
sized = true(K, 1);
if ~isempty(o.keep)
    sized = reshape(o.keep(c.code, X), K, 1);
end
group = cell(K, 1);
for k = 1:K
    group{k} = sprintf('%d ', X.N(k, :));
end
A = struct('code', c.code, 'X', X, 'G', {G}, 'x', x, 'K', K, 'sized', sized, 'group', {group}, 'build', c.build, ...
    'points', c.points, 'P_MC', P_MC, 'made', {made}, 'P_prop', P_prop);
end

function o = leastOf(G, ok, rows)
% The best value of each field over the variants of a stage that can stand, for the tooth
% sets rows; Inf, or 0 for the reserve and the life, for a stage without one.
o = struct();
for f = {'mass', 'b', 'D', 't_c', 'a', 'da1', 'da2', 'loss', 'd_in', 'd_mid'}
    if isfield(G, f{1})
        x = G.(f{1});
        x(~ok) = Inf;
        x = min(x, [], 2);
        o.(f{1}) = x(rows);
    end
end
mn = repmat(G.mn, size(ok, 1), 1);
mn(~ok) = Inf;
mn = min(mn, [], 2);
o.mn = mn(rows);
for f = {'k', 'L10'}
    x = G.(f{1});
    x(~ok) = 0;
    x = max(x, [], 2);
    o.(f{1}) = x(rows);
end
end

function o = rowOf(G, row, idx, column)
% The variants idx of one tooth set, as a column or a row.
o = struct();
for f = {'mass', 'b', 'D', 't_c', 'a', 'da1', 'da2', 'loss', 'd_in', 'd_mid', 'ds', 'k', 'L10'}
    if isfield(G, f{1})
        o.(f{1}) = shaped(G.(f{1})(row, idx), column);
    end
end
o.mn = shaped(G.mn(idx), column);
end

function x = shaped(x, column)
x = reshape(x, 1, []);
if column
    x = x.';
end
end
