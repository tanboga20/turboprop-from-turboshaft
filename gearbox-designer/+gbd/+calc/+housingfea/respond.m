function A = respond(R, Q, H, at, pair, J, whole)
%RESPOND What the loads do to a solved housing.
%   A = gbd.calc.housingfea.respond(R, Q, H, at, pair, J, whole):
%   The results of one model R under the loads Q (6xS): per seat k, the radial stiffness
%   (axial for a four-point bearing) [N/mm], u, the displacement in the same direction [mm], and
%   tilt [rad]; per mesh f_um; the displacements U of the half and of its mirror image, the
%   largest of them, the stress of both, its largest value sigma that can be read, peak, the same per zone, and the half
%   worst that has it; the modes. whole false leaves out all that comes after the tilts.
%   The shafts lie against their bearings, half the gap play of the seats [µm] away from the middle in the
%   direction of the load (gbd.therm.lying); the tilt of that is in f_um. lean holds per mesh the slope of its
%   first part less that of the second [rad]. In X, still is the part of a tilt that comes from the gaps, which no
%   wall can change, and worst is false: the gaps are in the middle of their ranges (gbd.calc.housingfea.worstGaps).

c = R.case;
C = c.C;
C(isnan(C)) = 0;
S = size(Q, 2);
[a, g] = deal(zeros(9, S));                      % a roller presses on one half of its seat
F = Q(1:2, :);
for i = find(strcmp({H.seats(at).role}, 'roller'))
    a(:, i) = gbd.calc.housingfea.bearingPressure(Q(1, i), Q(2, i));
    Q(1:2, i) = 0;
    g(:, i) = gbd.calc.housingfea.ringHelp(H.seats(at(i)));
end
if any(g, 'all')                                 % the steel rings keep a part of it
    a(:) = (eye(9 * S) + g(:) .* c.Cw) \ (a(:) - g(:) .* (c.Cp.' * Q(:)));
end
q = reshape(C * Q(:) + c.Cp * a(:), 6, []);
[A.k, A.u, A.tilt] = deal(NaN(1, S));
for i = 1:S
    ii = 6 * (i - 1) + (1:2);
    A.u(i) = hypot(q(1, i), q(2, i));
    switch H.seats(at(i)).role
        case 'roller'
            A.k(i) = 1 / max(eig((C(ii, ii) + C(ii, ii).') / 2));
        case 'qj'
            A.k(i) = 1 / C(ii(1) + 2, ii(1) + 2);
            A.u(i) = abs(q(3, i));
    end
    A.tilt(i) = hypot(q(4, i), q(5, i));
end
moved = zeros(size(q));                          % what the gaps of the bearings let the shafts move
if isfield(H.seats, 'play')
    moved(1:2, :) = gbd.therm.lying(F, [H.seats(at).play]);
    q = q + moved;
end
column = zeros(1, numel(H.seats));
column(at) = 1:S;
[A.f_um, A.lean] = deal(zeros(1, 0), zeros(0, 2));
for e = H.meshes
    if strcmp(e.b, 'sun')                           % one without bearings stands as its planets do
        A.f_um(end + 1) = 0;
        A.lean(end + 1, :) = [0 0];
        continue
    end
    d = slope(e.a, q) - slope(e.b, q);
    A.lean(end + 1, :) = d;
    f = norm(d);
    if isfinite(e.dir) && ~isRing(e.b)
        f = d * [cosd(e.dir); sind(e.dir)] - e.helix / 1000 / e.width;
    end
    A.f_um(end + 1) = 1000 * e.width * f;
end
[A.f_rigid, A.floats, A.float, A.X, A.on] = deal(A.f_um, false(size(A.f_um)), [], [], []);
if ~isempty(J)
    onSplines();
end
if nargin > 6 && ~whole
    return
end
part = cell(1, 2);
for i = 1:2
    part{i} = double(c.U{i}) * (c.map{i} * Q(:)) + double(c.Up{i}) * (c.mapp{i} * a(:));
end
A.U = {part{1} + part{2}, part{1} - part{2}};       % the second as the half x >= 0 sees it
A.u_max = max(cellfun(@(u) max(vecnorm(reshape(u, [], 3).')), A.U));
sigma = [0 0];
for i = 1:2
    s = gbd.calc.housingfea.stresses(R.mesh, A.U{i}, R.E, R.nu);
    A.stress{i} = s(:, 7);
    sigma(i) = max(s(R.on, 7));
end
s = max(A.stress{1}, A.stress{2});
A.peak = accumarray(R.zone(R.on).', s(R.on), [9 1], @max).';   % per zone of gbd.calc.housingfea.zoneNames
[A.sigma, A.worst] = max(sigma);
[A.f, A.share, A.side] = deal(c.f, c.share, c.side);
A.shape = c.shape(:, 1:min(1, end));

    function d = slope(name, q)
        own = find(strcmp({H.seats.part}, name));
        if isRing(name)
            j = column(own(strcmp({H.seats(own).role}, 'ring')));
            d = [q(5, j(1)), -q(4, j(1))];
        else
            two = pair(own(find(pair(own, 1), 1)), :);
            mid = [H.seats(two).z0] + [H.seats(two).B] / 2;
            d = (q(1:2, column(two(2))) - q(1:2, column(two(1)))).' / diff(mid);
        end
    end

    function onSplines()
        % The meshes of the carrier or gear on crowned splines with the tilt it really has.
        on = strcmp({H.meshes.a}, 'prop') | strcmp({H.meshes.b}, 'prop');
        planets = ~strcmp(J.type, 'gear');
        if planets
            on = strcmp({H.meshes.a}, 'prop') & ~isfinite([H.meshes.dir]);
            on = on & any(on & cellfun(@isRing, {H.meshes.b}));
        end
        if ~any(on)
            return
        end
        [s, still] = deal(slope('prop', q), slope('prop', moved));
        G = struct('w', {}, 'c', {}, 'width', {}, 'n', {}, 'dir', {}, 'slope', {}, 'still', {}, 'own', {}, 'over', {}, 'rest', {});
        [x, back] = deal(struct('T', J.T, 'mu', J.mu, 'k', J.k, 'shaft', s, 'arm', NaN, 'reach', 0, 'side', [0 0], ...
            'still', still, 'still_side', [0 0], 'ahead', 0), [0 0]);
        if planets
            e = H.meshes(find(on & cellfun(@isRing, {H.meshes.b}), 1));
            ring = find(strcmp({H.seats.part}, e.b) & strcmp({H.seats.role}, 'ring'), 1);
            z = H.seats(ring).z0 + H.seats(ring).B / 2;
            back = slope(e.b, q);
            own = find(strcmp({H.seats.part}, 'prop'));
            first = pair(own(find(pair(own, 1), 1)), 1);
            at0 = H.seats(first).z0 + H.seats(first).B / 2;
            shaft = q(1:2, column(first)).' + s * (J.z2 - at0);
            [x.shaft, x.arm, x.reach] = deal(s - back, J.z2 - J.z1, J.z1 - z);
            x.side = shaft - q(1:2, column(ring)).' - back * (J.z2 - z);
            x.ahead = J.z2 - at0;
            x.still_side = moved(1:2, column(first)).' + still * x.ahead;
            on = on & (strcmp({H.meshes.b}, e.b) | ~cellfun(@isRing, {H.meshes.b}));
        end
        ring = cellfun(@isRing, {H.meshes.b});
        for k = [find(on & ~ring), find(on & ring)]         % the sun first, as tiltThrough takes them
            e = H.meshes(k);
            other = e.a;
            if strcmp(e.a, 'prop')
                other = e.b;
            end
            [tilt, still] = deal([NaN NaN]);
            if ~strcmp(other, 'sun')
                [tilt, still] = deal(slope(other, q) - back, slope(other, moved));
            end
            if isfinite(e.dir)                              % a corrected helix is a tilt the teeth have already
                way = 2 * strcmp(e.a, 'prop') - 1;
                tilt = tilt + way * e.helix / 1000 / e.width * [cosd(e.dir), sind(e.dir)];
            end
            made = [];
            if isfield(e, 'KHb_made')
                made = e.KHb_made;
            end
            G(end + 1) = struct('w', e.w, 'c', e.c, 'width', e.width, 'n', J.n, 'dir', e.dir, 'slope', tilt, 'still', still, ...
                'own', gbd.calc.housingfea.ownTilt(e.KHb, e.w, e.c, made), 'over', H.over, ...
                'rest', H.rest * ~isfinite(e.dir)); %#ok<AGROW>
            A.on(end + 1) = k;
        end
        A.X = struct('J', x, 'G', G, 'P', J.P, 'worst', false);
        A.float = gbd.calc.housingfea.tiltThrough(x, G, J.P);
        for n = 1:numel(A.on)
            k = A.on(n);
            A.f_um(k) = A.float.f(n) + G(n).rest;           % all planets have what the carrier leaves them
            if strcmp(H.meshes(k).b, 'prop')
                A.f_um(k) = -A.float.f(n);
            end
        end
        A.floats = on;
    end

    function tf = isRing(name)
        tf = any(strcmp({H.seats.part}, name) & strcmp({H.seats.role}, 'ring'));
    end
end
