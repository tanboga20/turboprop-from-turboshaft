function S = speedPlans(t, A, in, opt)
%SPEEDPLANS The gear trains that turn every accessory at its speed, before they are placed.
%   S = gbd.agb.speedPlans(t, A, in)
%   S = gbd.agb.speedPlans(t, A, in, opt)
%
%   In a plane every gear has the module and the pitch line speed of the drive gear, so the
%   teeth follow from the speeds alone: z_k = z_d n_d/n_k, the whole number next to it that keeps
%   the window of the accessory, the limits of the teeth and its shaft in the root; the plan
%   counts when there is one. The first plane is driven by a gear on the
%   take-off shaft t (gbd.agb.site), every further one by a second gear on that shaft or on
%   the shaft of an accessory. An optional field tip_max of t is the largest tip radius a gear on
%   the take-off shaft can have [mm]. A are the accessories (gbd.agb.duties), in the inputs of the
%   design. Fields of opt:
%     drive     teeth of the drive gear of the first plane; 20, 22, ... 40, 44, ... 110. Where
%               no plan of these reaches the speeds, and for one accessory, every number of teeth
%     second    teeth of the drive gears of the others; 20, 24, ... 40
%     modules   [mm]; those of gbd.agb.rules
%     planes    the most planes, 3
%     keep      how many plans are given, the lightest first; 2000
%     grow      from how many sets of two planes three are made; 150
%
%   With one plane, and with two planes and up to four accessories, every plan of these
%   lists is counted: each choice of the drive gears, of the shaft that carries the second one
%   and of the plane of every accessory. Beyond that each accessory is put into the plane in
%   which its own gear is lightest. Three planes come from the lightest sets of two. Where no
%   set of two turns and carries everything they come from sets that leave accessories open, those
%   with the fewest open ones first, and of each choice of modules and hosts the lightest.
%
%   S has the fields
%     R         the plans kept, as arrays (gbd.agb.planBound), in the order of est
%     n         NxK the speeds of the accessories [rpm]
%     nd        NxP the speeds of the drive gears [rpm]
%     bound, est   Nx1 [kg] (gbd.agb.planBound)
%     x         what planBound gives with them
%     counted   plans that reach every speed
%     carried   those whose gears carry the load
%     all       true when every plan of the lists was counted
%     best_bound   the smallest bound of all carried plans [kg]
%     left      the bounds of the carried plans that were not kept [kg]
%     why       '' or why there is none: 'speed', 'strength', 'too_fast' (the drive gear
%               would run above 100 m/s or is thinner than the shaft that carries it) or
%               'engine' (it does not fit beside the engine shaft)

r = gbd.agb.rules();
full = struct('drive', [20:2:40, 44:4:r.teeth_max], 'second', r.teeth_second_min:4:r.teeth_second_max, ...
    'modules', r.modules, 'planes', 3, 'keep', 2000, 'grow', 150);
if nargin > 3
    for f = reshape(intersect(fieldnames(opt), fieldnames(full)), 1, [])
        full.(f{1}) = opt.(f{1});
    end
end
K = numel(A);
if nargin < 4 || ~isfield(opt, 'drive')     % the list first, then every number of teeth
    S = struct('counted', 0);
    if K > 1
        S = gbd.agb.speedPlans(t, A, in, full);
    end
    if S.counted == 0
        full.drive = r.teeth_drive_min:r.teeth_max;
        S = gbd.agb.speedPlans(t, A, in, full);
    end
    return
end
opt = full;
nT = [A.n];
[lo, hi] = deal([A.n_lo], [A.n_hi]);
d_min = [A.d_min];
D = driveOf(t, in, r);
S = struct('R', [], 'n', [], 'nd', [], 'bound', [], 'est', [], 'x', [], 'counted', 0, 'carried', 0, ...
    'all', true, 'best_bound', NaN, 'left', zeros(0, 1), 'why', '');

% the drive gears of the first plane: fast enough to be small, thicker than the shaft
[z0, m0] = ndgrid(opt.drive, opt.modules);
[z0, m0] = deal(z0(:), m0(:));
tip_max = Inf;
if isfield(t, 'tip_max')
    tip_max = t.tip_max;
end
fits = m0 .* (z0 - 2.5) >= D.root & pi * z0 .* m0 * t.n / 60000 <= 100 & m0 .* (z0 + 2) / 2 <= tip_max;
[z0, m0] = deal(z0(fits), m0(fits));
if isempty(z0)
    S.why = 'too_fast';
    if isfinite(tip_max)                    % would one fit without the engine shaft beside it?
        S.why = gbd.agb.speedPlans(rmfield(t, 'tip_max'), A, in, setfield(opt, 'planes', 1)).why; %#ok<SFLD>
        if ~strcmp(S.why, 'too_fast')
            S.why = 'engine';
        end
    end
    return
end
onEnd = t.direct & t.n >= lo & t.n <= hi;   % accessories the end of the shaft can drive
Q = {};
[z1, n1, v1] = teeth(z0, m0, t.n * ones(size(z0)));
pool = cell(1, 0);                          % sets of two planes for a third one

% one plane
Q{end + 1} = rows(z0, m0, 0 * z0, z1, n1, t.n + 0 * z0, v1, []);

% two planes: the second gear on the take-off shaft or on that of an accessory
if opt.planes >= 2 && K >= 2
    [i, j, l] = ndgrid(1:numel(z0), 1:numel(opt.second), 1:numel(opt.modules));
    [i, zs, ms] = deal(i(:), reshape(opt.second(j), [], 1), reshape(opt.modules(l), [], 1));
    for h = 0:K
        q = i;
        [zd, md, nd] = deal(zs, ms, t.n * ones(size(i)));
        root = D.root;
        if h > 0
            good = v1(i, h);
            [q, zd, md] = deal(i(good), zs(good), ms(good));
            nd = n1(q, h);
            root = d_min(h);
        else
            if any(onEnd) && K == 1
                continue
            end
        end
        good = md .* (zd - 2.5) >= root & pi * zd .* md .* nd / 60000 <= 100 & (h > 0 | md .* (zd + 2) / 2 <= tip_max);
        [q, zd, md, nd] = deal(q(good), zd(good), md(good), nd(good));
        if isempty(q)
            continue
        end
        [z2, n2, v2] = teeth(zd, md, nd);
        Q{end + 1} = rows([z0(q), zd], [m0(q), md], [0 * zd, h + 0 * zd], cat(3, z1(q, :), z2), ...
            cat(3, n1(q, :), n2), [t.n + 0 * nd, nd], cat(3, v1(q, :), v2), h); %#ok<AGROW>
        if opt.planes >= 3 && K >= 3
            pool{end + 1} = pairs([z0(q), zd], [m0(q), md], h, cat(3, z1(q, :), z2), cat(3, n1(q, :), n2), ...
                [t.n + 0 * nd, nd], cat(3, v1(q, :), v2)); %#ok<AGROW>
        end
    end
end
S = gather(Q, S);

% three planes, grown from sets of two
if opt.planes >= 3 && K >= 3
    U = setsOfTwo();
    Q = {};
    [i, j, l] = ndgrid(1:size(U.zd, 1), 1:numel(opt.second), 1:numel(opt.modules));
    [i, zs, ms] = deal(i(:), reshape(opt.second(j), [], 1), reshape(opt.modules(l), [], 1));
    for h = 0:K
        good = true(size(i));
        nd = t.n * ones(size(i));
        root = D.root;
        if h > 0
            good = U.at(i, h) > 0;
            nd = U.n(i, h);
            root = d_min(h);
        end
        good = good & ms .* (zs - 2.5) >= root & pi * zs .* ms .* nd / 60000 <= 100 & (h > 0 | ms .* (zs + 2) / 2 <= tip_max);
        [q, zd, md, nd] = deal(i(good), zs(good), ms(good), nd(good));
        if isempty(q)
            continue
        end
        z = NaN(numel(q), K, 3);
        [n, ok] = deal(z, false(size(z)));
        for p = 1:2
            [z(:, :, p), n(:, :, p), ok(:, :, p)] = teeth(U.zd(q, p), U.m(q, p), U.nd(q, p));
        end
        [z(:, :, 3), n(:, :, 3), ok(:, :, 3)] = teeth(zd, md, nd);
        if h > 0                            % its shaft drives the plane with the speed it has there
            for p = 1:2
                ok(U.at(q, h) ~= p, h, p) = false;
            end
        end
        Q{end + 1} = rows([U.zd(q, 1:2), zd], [U.m(q, 1:2), md], [U.host(q, 1:2), h + 0 * zd], ...
            z, n, [U.nd(q, 1:2), nd], ok, h); %#ok<AGROW>
    end
    if ~isempty(Q)
        S = gather(Q, S);
    end
    S.all = false;
end
if isempty(S.R)
    S.why = 'speed';
    if S.counted > 0
        S.why = 'strength';
    end
end

    function [z, n, ok] = teeth(zd, md, nd)
        % The gear of every accessory beside the drive gears zd at the speeds nd: teeth, speed
        % and whether the pair keeps the window, the tooth limits and the shaft in its root.
        x = zd .* nd;
        least = max(ceil(x ./ hi - 1e-9), max(r.teeth_second_min, ceil(d_min ./ md + 2.5 - 1e-9)));
        most = min(floor(x ./ lo + 1e-9), r.teeth_max);
        z = min(max(round(x ./ nT + 1e-9), least), most);
        n = x ./ z;
        ok = least <= most;
    end

    function c = weightOf(z, m, ok)
        % How heavy the gear of each accessory is in each plane: it and its part of the box grow
        % with its diameter. Inf where it does not turn there.
        d = z .* reshape(m, size(z, 1), 1, []);
        c = d.^2 .* (1 + 40 ./ d);
        c(~ok) = Inf;
    end

    function u = pairs(zd, m, h, z, n, nd, ok)
        % Sets of two planes for a third one, the second driven by h, also those in which
        % accessories find no gear: they are left open. Of each pair of modules the lightest.
        cost = weightOf(z, m, ok);
        [least, at] = min(cost, [], 3);
        if h > 0                            % the host turns with the first plane
            [least(:, h), at(:, h)] = deal(cost(:, h, 1), 1);
        end
        miss = ~isfinite(least);
        miss(:, onEnd) = false;
        at(miss) = 0;
        least(~isfinite(least)) = 0;
        [~, ~, g] = unique(m, 'rows');
        [~, o] = sortrows([g, sum(miss, 2), round(sum(least, 2) + sum((zd .* m).^2, 2), 6)]);
        first = [1; find(diff(g(o)) > 0) + 1];
        place = (1:numel(o)).' - first(g(o)) + 1;
        o = o(place <= 12 & sum(miss(o, :), 2) < K);
        nk = n(:, :, 1);
        two = n(:, :, 2);
        nk(at == 2) = two(at == 2);
        u = struct('zd', zd(o, :), 'm', m(o, :), 'host', [0 * o, h + 0 * o], 'at', at(o, :), 'n', nk(o, :), 'nd', nd(o, :));
    end

    function U = setsOfTwo()
        % The sets of two planes a third one is added to: the lightest of those that turn and
        % carry everything, else those that leave accessories open.
        if ~isempty(S.R)
            two = find(sum(~isnan(S.R.host), 2) == 2, opt.grow);
            if ~isempty(two)
                U = struct('zd', S.R.zd(two, 1:2), 'm', S.R.m(two, 1:2), 'host', S.R.host(two, 1:2), ...
                    'at', S.R.at(two, :), 'n', S.n(two, :), 'nd', S.nd(two, 1:2));
                return
            end
        end
        U = struct('zd', zeros(0, 2), 'm', zeros(0, 2), 'host', zeros(0, 2), 'at', zeros(0, K), 'n', zeros(0, K), 'nd', zeros(0, 2));
        for u = [pool{:}]
            for f = reshape(fieldnames(U), 1, [])
                U.(f{1}) = [U.(f{1}); u.(f{1})];
            end
        end
    end

    function q = rows(zd, m, host, z, n, nd, ok, h)
        % The plans of the drive gears zd (rows, a column per plane): every plane of every
        % accessory, or the lightest choice. h: the host of the last plane ([]: one plane).
        [N, P] = size(zd);
        every = P == 1 || (P == 2 && K <= 4);
        q = struct('zd', zeros(0, 3), 'm', [], 'host', [], 'at', [], 'z', [], 'n', [], 'nd', []);
        if every
            C = cell(1, K);
            [C{:}] = ndgrid(0:P);
            C = cell2mat(cellfun(@(c) c(:), C, 'UniformOutput', false));
            C = C(sum(C == 0, 2) <= any(onEnd) & all(C(:, ~onEnd) > 0, 2), :);
            if P == 2
                C = C(any(C == 2, 2) & any(C == 1, 2), :);
                if h > 0
                    C = C(C(:, h) == 1, :); % the host turns with the first plane
                end
            else
                C = C(any(C == 1, 2), :);
            end
            for c = C.'
                add(repmat(c.', N, 1), true(N, 1));
            end
        else
            cost = weightOf(z, m, ok);
            [least, at] = min(cost, [], 3);
            good = isfinite(least);
            if any(onEnd)                   % one accessory on the end of the shaft: one without a
                own = least;                % gear, else the one whose gear is the heaviest
                own(:, ~onEnd) = -1;
                [~, g] = max(own, [], 2);
                e = (1:N).' + (g - 1) * N;
                at(e) = 0;
                good(e) = true;
            end
            good = all(good, 2);
            for p = P:-1:2                  % a host turns with a plane before its own
                for g = 1:K
                    i_h = host(:, p) == g;
                    if any(i_h)
                        [least_h, at_h] = min(cost(i_h, g, 1:p - 1), [], 3);
                        at(i_h, g) = at_h;
                        good(i_h) = good(i_h) & isfinite(least_h);
                    end
                end
            end
            for p = 1:P
                good = good & any(at == p, 2);
            end
            add(at, good);
        end

        function add(at, good)
            % One more plane for every accessory of the drive gears.
            [zk, nk] = deal(zeros(N, K));
            for p2 = 1:P
                on = at == p2;
                [zp, np, op] = deal(z(:, :, p2), n(:, :, p2), ok(:, :, p2));
                zk(on) = zp(on);
                nk(on) = np(on);
                good = good & all(op | ~on, 2);
            end
            nk(at == 0) = t.n;
            pad3 = NaN(N, 3 - P);
            q.zd = [q.zd; [zd(good, :), pad3(good, :)]];
            q.m = [q.m; [m(good, :), pad3(good, :)]];
            q.host = [q.host; [host(good, :), pad3(good, :)]];
            q.nd = [q.nd; [nd(good, :), pad3(good, :)]];
            q.at = [q.at; at(good, :)];
            q.z = [q.z; zk(good, :)];
            q.n = [q.n; nk(good, :)];
        end
    end

    function S = gather(Q, S)
        % The plans Q beside those of S, rated, the lightest kept.
        f = {'zd', 'm', 'host', 'at', 'z', 'n', 'nd'};
        for p = f
            c = cellfun(@(q) q.(p{1}), Q, 'UniformOutput', false);
            M.(p{1}) = vertcat(c{:});
        end
        N = size(M.zd, 1);
        S.counted = S.counted + N;
        S.all = S.all && (K <= 4);
        [bound, est] = deal(zeros(N, 1));
        for a = 1:50000:N
            i = a:min(a + 49999, N);
            [bound(i), est(i)] = gbd.agb.planBound(part(M, i), t, A, in);
        end
        S.carried = S.carried + sum(isfinite(bound));
        S.best_bound = min([S.best_bound; bound(isfinite(bound))]);
        order = inOrder(est);
        order = order(isfinite(est(order)));
        order = order(1:min(max(opt.keep, 3 * opt.grow), end));
        away = isfinite(bound);
        away(order) = false;
        S.left = [S.left; bound(away)];
        L = part(M, order);
        [L.bound, L.est] = deal(bound(order), est(order));
        if ~isempty(S.R)                    % with those kept before
            for p = {'zd', 'm', 'host', 'at', 'z'}
                L.(p{1}) = [S.R.(p{1}); L.(p{1})];
            end
            for p = {'n', 'nd', 'bound', 'est'}
                L.(p{1}) = [S.(p{1}); L.(p{1})];
            end
        end
        order = inOrder(L.est, [L.host, L.zd, L.m, L.at, L.z]);
        L = part(L, order);
        if isempty(L.zd)
            return
        end
        [S.n, S.nd, S.bound, S.est] = deal(L.n, L.nd, L.bound, L.est);
        S.R = struct('host', L.host, 'zd', L.zd, 'm', L.m, 'at', L.at, 'z', L.z);
    end
end

function M = part(M, i)
% The rows i of every array of M.
for f = reshape(fieldnames(M), 1, [])
    M.(f{1}) = M.(f{1})(i, :);
end
end
