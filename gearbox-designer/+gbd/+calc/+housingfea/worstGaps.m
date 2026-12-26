function W = worstGaps(A, Q, H, at, pair)
%WORSTGAPS The tilt of the teeth with the gaps of the bearings at the worst ends of their ranges.
%   W = gbd.calc.housingfea.worstGaps(A, Q, H, at, pair): A the answer of gbd.calc.housingfea.respond to the
%   loads Q of the seats H.seats(at), with the gaps in the middle of the tolerances (H.seats.play). Every bearing
%   that stands for the slope of a shaft (pair) can have the middle gap plus or less H.seats.spread [µm]; all
%   combinations are looked at, so the gaps add up plainly. [] when no gap has a range. Fields:
%     f_um   2xM, per mesh the misalignment [µm] of the two combinations that move it farthest to either side
%     X      the balances of the carrier for the combinations that tilt one of its meshes most, as A.X, with worst
%            true; empty without a balance
%     f      per element of X a row: the misalignment of the meshes A.on [µm], as gbd.calc.housingfea.planetTilt gives it
%   Nothing here solves the housing again: a gap moves the shaft, and that adds to what the housing does.

W = [];
if ~isfield(H.seats, 'spread')
    return
end
move = gbd.therm.lying(Q(1:2, :), [H.seats(at).spread]).';
if ~any(move(:))
    return
end
column = zeros(1, numel(H.seats));
column(at) = 1:numel(at);
W = struct('f_um', repmat(A.f_um, 2, 1), 'X', [], 'f', []);
for k = 1:numel(H.meshes)
    e = H.meshes(k);
    if strcmp(e.b, 'sun') || any(A.on == k)
        continue
    end
    [da, db] = deal(ends(e.a), ends(e.b));
    f = zeros(size(da, 1), size(db, 1));
    for i = 1:size(da, 1)
        for j = 1:size(db, 1)
            d = A.lean(k, :) + da(i, :) - db(j, :);
            f(i, j) = norm(d);
            if isfinite(e.dir) && ~isRing(e.b)
                f(i, j) = d * [cosd(e.dir); sind(e.dir)] - e.helix / 1000 / e.width;
            end
        end
    end
    W.f_um(:, k) = 1000 * e.width * [min(f(:)); max(f(:))];
end
if isempty(A.X)
    return
end

% ---- the carrier or gear on its coupling
[shaft, first] = ends('prop');
mate = zeros(1, 0);                                  % the mesh whose other part has bearings of its own
other = [0 0];
for n = 1:numel(A.on)
    e = H.meshes(A.on(n));
    name = e.b;
    if strcmp(name, 'prop')
        name = e.a;
    end
    if ~isRing(name) && ~strcmp(name, 'sun')
        [mate, other] = deal(n, ends(name));
    end
end
[X, f] = deal([], zeros(0, numel(A.on)));
for i = 1:size(shaft, 1)
    for j = 1:size(other, 1)
        x = A.X;
        x.worst = true;
        [x.J.shaft, x.J.still] = deal(x.J.shaft + shaft(i, :), x.J.still + shaft(i, :));
        if x.J.ahead ~= 0
            side = first(i, :) + shaft(i, :) * x.J.ahead;
            [x.J.side, x.J.still_side] = deal(x.J.side + side, x.J.still_side + side);
        end
        if ~isempty(mate)
            [x.G(mate).slope, x.G(mate).still] = deal(x.G(mate).slope + other(j, :), x.G(mate).still + other(j, :));
        end
        X = [X, x]; %#ok<AGROW>
        f(end + 1, :) = gbd.calc.housingfea.planetTilt(x); %#ok<AGROW>
    end
end
[~, n] = max(f, [], 1);
n = unique(n);
[W.X, W.f] = deal(X(n), f(n, :));
for n = 1:numel(A.on)                                % the same tilt either way round
    W.f_um(:, A.on(n)) = [-1; 1] * max(f(:, n));
end

    function [d, s] = ends(name)
        % The changes of the slope of a shaft [rad], a row per combination of the ends of the gaps of its two
        % bearings, and those of the place of the first bearing [mm]. A ring has none.
        [d, s] = deal([0 0]);
        own = find(strcmp({H.seats.part}, name));
        own = own(find(pair(own, 1), 1));
        if isempty(own) || isRing(name)
            return
        end
        two = pair(own, :);
        mid = [H.seats(two).z0] + [H.seats(two).B] / 2;
        way = [-1 -1; -1 1; 1 -1; 1 1];
        [a, b] = deal(way(:, 1) * move(column(two(1)), :), way(:, 2) * move(column(two(2)), :));
        both = unique([(b - a) / diff(mid), a], 'rows');
        [d, s] = deal(both(:, 1:2), both(:, 3:4));
    end

    function tf = isRing(name)
        tf = any(strcmp({H.seats.part}, name) & strcmp({H.seats.role}, 'ring'));
    end
end
