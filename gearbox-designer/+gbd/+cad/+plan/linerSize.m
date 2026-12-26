function s = linerSize(D, w, t, cast, rings)
%LINERSIZE The wall and the fit of a steel liner in a bearing seat of the cast housing.
%   s = gbd.cad.plan.linerSize(D, w)      with the wall liner_t, less where that does not hold
%   s = gbd.cad.plan.linerSize(D, w, t)   with the wall t [mm] and no other
%   s = gbd.cad.plan.linerSize(D, w, t, cast)   t may be [] here; cast the metal of the housing, as
%       gbd.mat.physics gives it (alpha, E, nu, limit), A357 when it is left out. Its optional field
%       T_seat is what gbd.cad.plan.linerMetal puts there for a hot design: the table of
%       gbd.size.linerHeat, whose rows for the bearings in the liner count, the temperatures of all rows
%       where it has none of them, or only [middle, worst], the highest temperatures of the seat [°C]. They
%       take the place of liner_T_hot
%
%   s = gbd.cad.plan.linerSize(D, w, t, cast, rings)   with the bearings that stand in it, a row [d D]
%       or [d D gap] [mm] for each: cold, their outer rings press on the liner from inside, and the housing
%       carries more, most of it in the moment of the cold start that the table of T_seat holds. A ring with
%       a gap round it (gbd.cad.plan.ringGap) heats the seat but does not press
%
%   D [mm]: the largest bore of the liner, w [mm]: the housing round it. The housing
%   grows more than the liner when it warms up, so a fit that is tight in the workshop gets
%   loose in flight, and squeezes hardest on a cold start. The liner is ground to a class of
%   ISO 286 for a bore H7. The app goes through the classes p6 to zc6 and takes the first with
%   which
%     hot     at liner_T_hot at least liner_hold of interference is left (gbd.therm.seat), after
%             liner_rough of it is lost as the two surfaces flatten
%     cold    at liner_T_cold the equivalent stress at the bore of the housing stays below the
%             limit of the casting (gbd.therm.elastic)
%   With T_seat it looks for one that holds with the worst temperatures. Where the limit of the casting
%   allows none, it takes one that holds at the hottest seat and with the middle cold start, and then one
%   that holds with the middle temperatures.
%   Without such a class it makes the wall thinner in steps of 0.5 mm, down to liner_t_min: a
%   thinner liner has a smaller outside, so that it loses less when hot, and it gives way when
%   cold. A thicker one makes both worse.
%   Fields of s:
%     t, D_out        wall and outside diameter of the liner [mm]
%     hole, shaft     the classes, 'H7' and that of the liner; '' without one
%     fit             [least, most] interference at 20 °C [µm]
%     hold            the least interference left when hot [µm]
%     p_hot, p_cold   the least pressure when hot and the largest when cold [MPa]
%     sigma, limit    the largest equivalent stress of the housing and its limit [MPa]
%     ring_gap        clearance [µm] an outer ring fitted without play has in the liner when
%                     hot. The pressure of the housing had closed the bore of the liner while
%                     it was finished, and it opens as the housing lets go
%     T               the hot and the cold temperature they are for [°C]
%     ok              whether both conditions hold
%   Both parts have the same temperature: the liner takes on that of the housing round it.
%   Bore and rings: gbd.therm.play, whose header names the sources. The rings are those of roller bearings
%   of the accuracy P5 in a bore H7, as the seats have them.

rule = @gbd.cad.rule;
if nargin < 3 || isempty(t)
    walls = rule('liner_t'):-0.5:rule('liner_t_min');
else
    walls = t;
end
if nargin < 4 || isempty(cast)
    cast = gbd.mat.physics('A357');
end
if nargin < 5
    rings = zeros(0, 3);
end
rings(:, end + 1:3) = 0;                    % the gaps, where none are given
rings = unique(rings, 'rows');
[T_hot, start] = deal(rule('liner_T_hot') * [1 1], {zeros(0, 4), zeros(0, 4)});
if isfield(cast, 'T_seat') && ~isempty(cast.T_seat)
    [T_hot, start] = atRings(cast.T_seat, rings);
end
key = sprintf('%.9g ', D, w, cast.alpha, cast.E, cast.nu, cast.limit, walls, -T_hot, start{1}, start{2}, rings);
s = gbd.calc.shared.known('liner_size', {key}, @() chosen(D, w, walls, cast, T_hot, start, rings));
end

function s = chosen(D, w, walls, cast, T_hot, start, rings)
% With the worst or the middle coefficients of the seat and of the cold start.
for k = [2 2 1; 2 1 1]
    s = fitting(D, w, walls, cast, [T_hot(k(1)); gbd.cad.rule('liner_T_cold')], start{k(2)}, rings);
    if s.ok
        break
    end
end
end

function [T, start] = atRings(T_seat, rings)
% The middle and the worst temperature of the seat of these rings, and their cold starts with the same
% coefficients: rows [d D T_housing T_ring] of the rings that press.
[T, start] = deal(T_seat, {zeros(0, 4), zeros(0, 4)});
if size(T_seat, 2) < 8
    return
end
own = ismember(T_seat(:, 1:2), rings(:, 1:2), 'rows');
if any(own)
    T_seat = T_seat(own, :);
end
T = max(T_seat(:, 3:4), [], 1);
rings = rings(rings(:, 3) == 0, 1:2);       % those with a gap do not press
if any(own)
    T_seat = T_seat(ismember(T_seat(:, 1:2), rings, 'rows'), :);
else                                        % other bearings: each of them with the temperatures of every row
    [r, k] = ndgrid(1:size(rings, 1), 1:size(T_seat, 1));
    T_seat = [rings(r(:), :), T_seat(k(:), 3:8)];
end
for k = 1:2
    x = T_seat(:, [1, 2, 3 + 2 * k, 4 + 2 * k]);
    start{k} = x(~any(isnan(x), 2), :);
end
end

function s = fitting(D, w, walls, cast, T, start, rings)
% The first wall and class that hold at the temperatures T with the rings in the liner, and in the rows of
% start, else the tightest one the casting takes.
rule = @gbd.cad.rule;
steel = joined('carb_steel');
pressing = rings(rings(:, 3) == 0, 1:2);                    % a ring with a gap round it does not press
on = inLiner([pressing, T(2) * ones(size(pressing)); start]);
s = [];
for t = walls
    Do = D + 2 * t;
    tried = {};                                            % up to the first class that holds when hot
    for c = gbd.calc.shared.known('liner_fits', {Do}, @() classes(Do))
        [cls, fit] = deal(c.shaft, c.fit);
        q = gbd.therm.seat([D, Do], Do + 2 * w, fit, struct('inner', T, 'outer', T), struct('inner', steel, 'outer', cast));
        hold = q.I(1, 1) - rule('liner_rough');
        tried{end + 1} = struct('t', t, 'D_out', Do, 'hole', 'H7', 'shaft', cls, 'fit', fit, 'hold', hold, ...
            'p_hot', q.p(1, 1) * max(hold, 0) / max(q.I(1, 1), eps), 'p_cold', q.p(2, 2), ...
            'sigma', max(q.eq_outer, [], 'all'), 'limit', cast.limit, ...
            'ring_gap', NaN, 'T', T, 'ok', hold >= rule('liner_hold')); %#ok<AGROW>
        if tried{end}.ok
            break
        end
    end
    for now = flip(tried)                                  % the tightest that the casting takes: a looser one squeezes less
        now = now{1}; %#ok<FXSET>
        [now.p_cold, now.sigma] = withRings(now.p_cold, now.sigma, on, Do, w, now.fit, steel, cast);
        now.ok = now.ok && now.sigma <= now.limit;
        if ~(now.sigma > now.limit)
            s = now;
            break
        end
    end
    if ~isempty(s) && s.ok
        break
    end
end
if isempty(s)
    s = struct('t', walls(end), 'D_out', D + 2 * walls(end), 'hole', '', 'shaft', '', 'fit', [NaN NaN], 'hold', NaN, ...
        'p_hot', NaN, 'p_cold', NaN, 'sigma', NaN, 'limit', cast.limit, 'ring_gap', NaN, 'T', T, 'ok', false);
else
    s.ring_gap = opened(D, w, s, T(1), steel, cast);
end
end

function [p, sigma] = withRings(p, sigma, rings, Do, w, fit, steel, cast)
% The largest pressure when cold and the largest stress of the housing, those of the empty liner or more
% where a ring presses on it (gbd.therm.play). rings is that of inLiner. Over the limit of the housing the
% rest does not count.
for r = rings
    if sigma > cast.limit
        return
    end
    seat = struct('outer', r.fit, 'D_out', Do + 2 * w, 'housing', cast, 'liner', struct('D', Do, 'fit', fit, 'mat', steel));
    b = gbd.therm.play(r.brg, r.T, seat).boss;
    p = max(p, max(b.p(:, 2)));
    sigma = max(sigma, max(b.eq_outer, [], 'all'));
end
end

function on = inLiner(rows)
% The rings that press on the liner, one element for each size: the bearing, its fit and the temperatures. A row
% has d and D [mm] and the temperatures of the housing and of the ring [°C].
on = struct('brg', {}, 'fit', {}, 'T', {});
[sizes, ~, of] = unique(rows(:, 1:2), 'rows', 'stable');
for k = 1:size(sizes, 1)
    fit = gbd.calc.fits.interference(sizes(k, 2), 'outside', 'H7', 'P5');
    if ~any(isnan(fit))
        [house, ring] = deal(rows(of == k, 3), rows(of == k, 4));
        on(end + 1) = struct('brg', struct('type', 'roller', 'd', sizes(k, 1), 'D', sizes(k, 2)), 'fit', fit, ...
            'T', struct('inner', ring, 'outer', ring, 'liner', house, 'housing', house)); %#ok<AGROW>
    end
end
end

function c = classes(Do)
% The classes that a liner of the outside diameter Do [mm] can have in a hole H7, from the loosest on, with
% their interference [µm]. ISO 286 does not have all of them at every diameter.
c = struct('shaft', {}, 'fit', {});
for x = {'p', 'r', 's', 't', 'u', 'v', 'x', 'y', 'z', 'za', 'zb', 'zc'}
    try
        F = gbd.calc.fits.fit(Do, 'H7', [x{1} '6'], []);
    catch err
        if strcmp(err.identifier, 'gbd:iso286:notComputed')
            continue
        end
        rethrow(err);
    end
    c(end + 1) = struct('shaft', [x{1} '6'], 'fit', -[F.P20max, F.P20min]); %#ok<AGROW>
end
end

function m = joined(id)
% Expansion and stiffness of a material.
m = gbd.therm.elastic(id);
m.alpha = gbd.therm.material(id).alpha;
end

function gap = opened(D, w, s, T, steel, cast)
% What the bore of the liner opens when hot, seen by a ring of its size that is not pressed.
brg = struct('type', 'roller', 'd', 0.5 * D, 'D', D);
p = gbd.therm.play(brg, struct('inner', T, 'outer', T), struct('outer', [0 0], 'D_out', s.D_out + 2 * w, 'housing', cast, ...
    'liner', struct('D', s.D_out, 'fit', s.fit, 'mat', steel)));
gap = p.outer.gap(1);
end
