function h = linerHold(b, D_out, side, load, beside, cast)
%LINERHOLD What keeps the liner of a four-point bearing from sliding along its axis.
%   h = gbd.cad.plan.linerHold(b, D_out, side, load)
%   h = gbd.cad.plan.linerHold(b, D_out, side, load, beside, cast)
%   h = gbd.cad.plan.linerHold(h, seat)
%
%   b: the two bearings in the liner, the four-point bearing first (gbd.cad.plan.bearingRow);
%   D_out [mm] the outside diameter of the liner; side: the end of the liner that lies at the
%   outside of the housing, -1 its first and 1 its last; load: P [N], M [N·m] and way of
%   gbd.cad.plan.axialLoads. beside has the straight edges that the ring needs where the ring of
%   another shaft lies beside it (gbd.cad.plan.holdsBeside), rows [angle f depth]: the direction from
%   the axis [deg], the distance of the edge from the axis, and how deep the pad has it. The last
%   form adds the places along z for the liner seat of gbd.cad.plan.linerSeat. h is [] where nothing
%   pushes the liner.
%
%   Hot, the interference fit holds less than the bearing can push. So the liner stands
%   between two stops. Inside, the bore of the housing has a step. Outside, a steel ring is
%   bolted to the housing. The liner always goes in and comes out from the outside, so the ring
%   is always there. The step stands before the four-point bearing itself where that is the inner
%   one, and before the wall of the liner alone where a roller is, whose outer ring can then be
%   drawn off past it.
%
%   Loads. The thrust P is taken whole in both directions. It may stand off the axis by e,
%   as the propeller bends the shaft in its bearings: e = M/P, but no more than the radius of the
%   circle of the balls, (d + D)/4, since balls that are pushed one way press nowhere outside
%   that circle. A moment without thrust goes into the two bearings across the shaft.
%   The liner only pushes on a stop, it does not pull. So on a circle of the radius r the push per
%   length is q_0 (cos(phi) - cos(phi_0)), and nothing beyond the angle phi_0. The balance of
%   force and moment gives phi_0 and the most loaded place against the mean, for e <= r/2 with
%   the whole circle under load
%     1 + 2 e/r                                                      and for a longer e
%     pi (1 - cos phi_0)/(sin phi_0 - phi_0 cos phi_0),
%     e/r = (phi_0 - sin phi_0 cos phi_0)/(2 (sin phi_0 - phi_0 cos phi_0)).
%   Ring and screws are taken with the same factor at the circle where they are pushed, as if the
%   ring spread nothing round the circle. That is more than they carry.
%   Step: contact stress, and shear and bending at its root, for a strip that stands out of the
%   bore. Its limit is that of the casting (gbd.therm.elastic) times rule('hold_hot'), what is
%   left of the strength of the alloy in the hot housing.
%   Ring: a strip that bends about the bolt circle, with the yield point of its steel over 1.5.
%   Screws: the ring is a lever. It is pushed at the radius r_c and rests on its outer edge, so
%   a screw carries 1 + a/b times its share, a the distance from r_c to the bolt circle and b
%   from there to the edge. Another 1.5 stands for a neighbour that is broken, whose share
%   goes to the two beside it. That load has to pass gbd.calc.bolt.compute, which asks that the
%   bolt does not yield and that the ring does not lift. As the thrust comes and goes with every
%   flight, the alternating stress Phi F/(2 As) of the full load stays below the endurance limit
%   of a rolled thread, 150/d + 45 MPa, over 1.5 (Roth, Szlosarek and Kröger, Technische
%   Mechanik 44 (2024) 2, p. 123, (1), who take it from VDI 2230 for half of the screws to
%   live). Phi is that of the app's bolt calculation; a thin steel ring on a screw in aluminium
%   has less. How far the screws bend with the ring is not worked out. The first of M6, M8,
%   M10, M12, M14 and M16, in class 8.8 and then 10.9, is taken that needs no closer pitch
%   than rule('hold_pitch') and whose thread in the casting holds. Where none holds, the first
%   that fits the pitch is taken, and weak names the thread.
%   Straight edge: the circle of the screws keeps its even division. The places that would come
%   closer to an edge than rule('hold_pad') asks stay empty. The circle is turned so that
%   the most loaded screw has the least. A screw carries half the angle to each neighbour, and with a
%   broken neighbour half the angle of three spaces, which is the 1.5 of an even circle. Along the
%   edge the ring is a beam between the two screws beside it, as wide as from its bore to the
%   edge. The liner pushes on it on the arc of the radius r_c with its greatest load per length. The
%   ends turn freely in bending. With W the load on the arc, alpha half its angle and r_b the
%   radius of the screws
%     M   = W/2 (r_b sin(alpha) - r_c (1 - cos(alpha))/alpha)            in the middle
%     T   = W/2 |r_c sin(alpha)/alpha - r_b cos(alpha)|                  at the screws
%     tau = 3 T/(b t^2) (1 + 0.6 t/b)                                    of a flat bar.
%   Both together stay below the yield point over 1.5. With one of the two screws broken they
%   stay below the yield point.
%   Thread: a steel wire insert in the casting. The thread of the casting round it holds
%   pi dm Fs L/3 (NASA RP-1228 (1990), p. 21), with the shear strength Fs = 0.6 Rm in the hot
%   housing. The least length of 1.5, 2, 2.5 and 3 d that holds the preload and the
%   share of the load is taken. Böllhoff's table (HELICOIL Plus, 0100/16.02, p. 13) asks for
%   1.5 d in a casting of more than 250 MPa with screws up to class 10.9.
%   Fields of h, lengths in mm:
%     side, P, e, main ('ring' or 'step', which of them the thrust ahead loads), and D_out and
%             load, cast as given
%     step    D its bore, D_o the outside of the solid round it, t, and p, sigma, limit [MPa]
%     ring    D_i, D_o, t, sigma, limit [MPa], flats its straight edges, rows [angle f]
%     screw   thread, class, d, n, places (how many the even circle has), angles (of the n
%             screws from +x [deg]), D_bc, hole, L, head the
%             height of its head; insert the length of the insert, tap the outside diameter
%             of its thread in the casting (not the drill) and depth how deep that is; F [N] the
%             load of the most loaded one, F_max [N] the most it may carry, pull [N] what the thread in the housing holds and pull_need [N]
%             what it has to; M_A its tightening torque [N·m]
%     pad     D, L, the solid round the holes, flats its straight edges, rows [angle f depth]
%     weak    a cell of what does not hold: 'step', 'ring', 'screws', 'thread'
%     ok      whether everything holds
%     with a seat also xy ([0 0]), and z of step, ring and pad and z of the holes in screw.z

if nargin < 5
    beside = zeros(0, 3);
end
if nargin < 6
    cast = [];
end
if nargin == 2
    h = placed(b, D_out);
    return
end
KEPT = 60;                                  % a plan asks for a dozen; the plans of one design ask for the same
h = gbd.calc.shared.remember('liner_hold', {b, D_out, side, load, beside, cast}, ...
    @() held(b, D_out, side, load, beside, cast), KEPT);
end

function h = held(b, D_out, side, load, beside, cast)
h = [];
if ~(load.P > 0)
    return
end
if isempty(cast)
    cast = gbd.mat.physics('A357');
end
rules = gbd.arch.layout.drawnRules();
rule = @(id) rules.(id);
[SAFE, LOST] = deal(1.5, 1.5);                             % on yield and endurance; a broken neighbour
HEAD = 0.5;                                                % mm between the outer ring of a roller and the step
w = rule('housing_wall');
rim = @(q) q.D / 2 - rule('outer_land') * (q.D - q.d) / 2;
[inside, outside] = deal(b(2), b(1));                      % at the step, at the ring
if side > 0
    [inside, outside] = deal(b(1), b(2));
end
P = load.P;
e = min(load.M * 1e3 / P, (b(1).d + b(1).D) / 4);
most = @(r) peakOf(e / r);
R = D_out / 2;

% ---- the step
if side > 0
    [r, to] = deal(rim(inside), inside.D / 2);             % the four-point bearing stands on it
else
    [r, to] = deal(inside.D / 2 + HEAD, R);                % the wall of the liner alone
end
rc = (r + to) / 2;
limit = cast.limit * rule('hold_hot');
p = P * most(rc) / (pi * (to^2 - r^2));
for t = w:4 * w
    line = P * most(rc) / (2 * pi * R);                    % N per mm at the root
    sigma = hypot(6 * line * (R - rc) / t^2, sqrt(3) * line / t);
    if sigma <= limit
        break
    end
end
step = struct('D', 2 * r, 'D_o', D_out + 2 * w, 't', t, 'p', p, 'sigma', sigma, 'limit', limit);

% ---- the ring and its screws
if side > 0
    rc = (outside.D / 2 + R) / 2;                          % the liner pushes with its wall
else
    rc = (rim(outside) + outside.D / 2) / 2;               % the four-point bearing pushes itself
end
STEEL = ringSteel();
INSERTS = [1.5 2 2.5 3];                                   % times d
Rm = gbd.cad.grade(cast.id).Rm_MPa * rule('hold_hot');
for pass = 1:2                                             % first a screw whose thread holds, else any that fits
    for B = screws()
        [thread, class, head, d] = deal(B.thread, B.class, B.head, B.d);
        edge = rule('hold_edge') * d;
        rb = R + edge;
        F_max = min([B.F_SAlim / B.Phi, B.F_Mmin / (1 - B.Phi) * (1 - 1e-6), ...
            2 * B.As * (150 / d + 45) / SAFE / B.Phi]);
        F_all = P * most(rc) * (1 + (rb - rc) / edge);     % on all screws
        fits = false;
        for n = rule('hold_screws_min'):max(rule('hold_screws_min'), floor(2 * pi * rb / (rule('hold_pitch') * d) + 1e-9))
            [angles, share] = screwPlaces(n, beside, rb, max(edge, rule('hold_pad') * d));
            F = F_all * share;
            fits = F <= F_max * (1 + 1e-9) && numel(angles) >= rule('hold_screws_min');
            if fits
                break
            end
        end
        holds = pi * (d + 0.65 * B.P) * 0.6 * Rm * INSERTS(end) * d / 3 >= B.F_M + B.Phi * F;
        taken = fits && (holds || pass == 2);
        if taken
            break
        end
    end
    if taken
        break
    end
end
for t = w:4 * w
    sigma = 6 * P * most(rc) * LOST * (rb - rc) / ((2 * pi * rb - numel(angles) * B.hole) * t^2);
    for k = 1:size(beside, 1)
        sigma = max(sigma, edgeStress(angles, beside(k, :), P * most(rc), rb, rc, rim(outside), t, SAFE));
    end
    if sigma <= STEEL / SAFE
        break
    end
end
ring = struct('D_i', 2 * rim(outside), 'D_o', 2 * (rb + edge), 't', t, 'sigma', sigma, 'limit', STEEL / SAFE, ...
    'flats', beside(beside(:, 2) < rb + edge - 1e-9, 1:2));
need = B.F_M + B.Phi * F;
for insert = INSERTS * d
    pull = pi * (d + 0.65 * B.P) * 0.6 * Rm * insert / 3;
    if pull >= need
        break
    end
end
LENGTHS = [16 20 25 30 35 40 45 50 55 60 65 70 80];
L = LENGTHS(find(LENGTHS >= t + insert, 1));
depth = L - t + rule('hold_runout') * B.P;                 % the tap does not cut to the bottom
screw = struct('thread', thread, 'class', class, 'd', d, 'n', numel(angles), 'places', n, 'angles', angles, 'D_bc', 2 * rb, 'hole', B.hole, 'head', head, 'L', L, ...
    'insert', insert, 'tap', d + 1.299 * B.P, 'depth', depth, 'F', F, 'F_max', F_max, 'pull', pull, 'pull_need', need, 'M_A', B.M_A);
pad = struct('D', 2 * (rb + rule('hold_pad') * d), 'L', depth + w, 'flats', zeros(0, 3));
pad.flats = beside(beside(:, 2) < pad.D / 2 - 1e-9 & beside(:, 3) > 1e-9, :);
weak = {'step', 'ring', 'screws', 'thread'};
weak = weak([step.sigma > limit || p > limit, ring.sigma > ring.limit, ~fits || F > F_max * (1 + 1e-9), pull < need]);
main = {'step', 'ring'};
h = struct('side', side, 'P', P, 'e', e, 'main', main{1 + (load.way == side)}, 'D_out', D_out, 'load', load, 'cast', cast, 'step', step, 'ring', ring, ...
    'screw', screw, 'pad', pad, 'weak', {weak}, 'ok', isempty(weak));
end

function R = ringSteel()
% The yield point of the ring's steel [MPa].
persistent kept
if isempty(kept)
    kept = gbd.cad.grade('4340').Rp02_MPa;
end
R = kept;
end

function kept = screws()
% The screws from the weakest on with what gbd.calc.bolt.compute gives for each without a load.
persistent K
if isempty(K)
    in = gbd.calc.defaults(gbd.calc.bolt.spec());
    [in.bolt_mode, in.FA_N] = deal('axial', 0);
    T = gbd.lib.readLibrary(fullfile(fileparts(fileparts(fileparts(fileparts(mfilename('fullpath'))))), 'data', 'cad', ...
        'fasteners.csv'), {'k'});
    for thread = [gbd.cad.plan.jointThreads(), {'M14', 'M16'}]     % a large turboprop pushes harder
        for class = {'8.8', '10.9'}
            J = gbd.cad.plan.jointSize(struct('thread', thread{1}, 'class', class{1}));
            [in.thread, in.strength_class] = deal(thread{1}, ['c' strrep(class{1}, '.', '_')]);
            q = gbd.calc.bolt.compute(in);
            of = @(id) q.rows(strcmp({q.rows.id}, id)).value;
            x = struct('thread', thread{1}, 'class', class{1}, 'head', T.k(T.size == string(thread{1})), 'd', J.d, ...
                'hole', J.hole, 'Phi', in.Phi, 'F_SAlim', of('F_SAlim'), 'F_Mmin', of('F_Mmin'), 'As', of('As'), ...
                'F_M', of('F_M'), 'P', of('P'), 'M_A', of('M_A'));
            K = [K, x]; %#ok<AGROW>
        end
    end
end
kept = K;
end

function k = peakOf(c)
% The most loaded place of a circle against the mean, for a push that stands c radii off its
% centre and does not turn into a pull.
k = 1 + 2 * c;
if c > 0.5
    under = @(a) sin(a) - a * cos(a);
    a = fzero(@(a) (a - sin(a) * cos(a)) / (2 * under(a)) - c, [1e-3, pi]);
    k = pi * (1 - cos(a)) / under(a);
end
end

function [angles, share] = screwPlaces(n, beside, rb, room)
% The screws of a circle with n even places that keep the distance room from every straight
% edge, turned so that the most loaded one has the least part of the whole load, one neighbour
% broken: share.
turns = 180 / n;
if ~isempty(beside)
    turns = [turns; beside(:, 1); beside(:, 1) + 180 / n; (0:11).' * 30 / n];
end
[angles, share] = deal([], Inf);
for at = turns.'
    a = at + 360 / n * (0:n - 1);
    a = a(all(rb * cosd(a - beside(:, 1)) + room <= beside(:, 2) + 1e-9, 1));
    if numel(a) < 3
        continue
    end
    a = sort(mod(a, 360));
    gap = mod([a(2:end), a(1)] - a, 360);
    three = max(gap + circshift(gap, 1) + circshift(gap, -1)) / 720;
    if three < share - 1e-9
        [angles, share] = deal(a, three);
    end
end
end

function sigma = edgeStress(angles, flat, Q, rb, rc, ri, t, SAFE)
% The stress of the ring along a straight edge, as a beam between the screws beside it, against
% the limit with all screws: Q the load of the whole circle at its greatest load per length.
sigma = Inf;
if numel(angles) < 3
    return
end
a = sort(mod(angles - flat(1), 360));
gap = a(1) + 360 - a(end);                                 % over the edge
next = max(a(2) - a(1), a(end) - a(end - 1));
b = flat(2) - ri;
s = zeros(1, 2);
wide = [gap, gap + next] / 2;
if wide(2) >= 90                                           % no beam any more
    return
end
for k = 1:2
    alpha = deg2rad(wide(k));
    W = Q * alpha / pi;
    M = W / 2 * (rb * sin(alpha) - rc * (1 - cos(alpha)) / alpha);
    T = W / 2 * abs(rc * sin(alpha) / alpha - rb * cos(alpha));
    s(k) = hypot(6 * M / (b * t^2), sqrt(3) * 3 * T / (b * t^2) * (1 + 0.6 * t / b));
end
sigma = max(s ./ [1, SAFE]);
end

function h = placed(h, s)
if isempty(h)
    return
end
h.xy = [0 0];
if h.side < 0
    h.step.z = s.z1 + [0, h.step.t];
    h.ring.z = s.z0 - [h.ring.t, 0];
    h.pad.z = s.z0 + [0, h.pad.L];
    h.screw.z = s.z0 + [0, h.screw.depth];
else
    h.step.z = s.z0 - [h.step.t, 0];
    h.ring.z = s.z1 + [0, h.ring.t];
    h.pad.z = s.z1 - [h.pad.L, 0];
    h.screw.z = s.z1 - [h.screw.depth, 0];
end
end
