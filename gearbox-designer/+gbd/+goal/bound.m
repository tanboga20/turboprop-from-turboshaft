function B = bound(code, in, x, o, tight)
%BOUND What a design cannot be lighter or smaller than, from its stages alone, for arrays.
%   B = gbd.goal.bound(code, in, x, o, tight)
%
%   code is the architecture, in its sizing inputs and x what gbd.goal.shaftFloor gives
%   for its tooth sets: d_in, d_mid and d_prop, the smallest diameters of the input, the
%   intermediate and the propeller shaft [mm]. o is a cell with one struct per stage: the fields
%   mass, b, D (the largest diameter of the stage: the ring's, or the gear's tip circle, d + 2 m_n
%   without profile shift), t_c, ds and d_sun (planetary), a, da1, da2, bore1 and bore2
%   (parallel), mn and, where they follow from the stage alone, d_in and d_mid as gbd.goal.grid
%   gives them, arrays that expand against each other: the options of one tooth set (a column
%   for the first stage, a row for the second), or the smallest value of each field for many
%   tooth sets.
%   tight is true for real options; for the smallest value of each field, which come from
%   different options, false leaves out the rules that do not only rise with their fields.
%   B has the fields mass [kg], D_z, L_g and offset [mm] (the envelope of the housing and the
%   axis offset, NaN for a coaxial architecture) and loss [W], what the bearings of the shafts
%   lose at least that o does not count, and y [mm], how far one of them bends at least (both
%   only of M3 with tight or x.one_module, loss with x.oil: gbd.goal.splitShafts).
%   x.one_module (false) true, with tight false, says that the smallest values are those of the
%   widths of one module in each stage: the diameters and centre distances are then real ones, and
%   the rules on these hold.
%
%   Why they are bounds: the mass is that of the drawn parts, by the functions of
%   gbd.arch.layout.drawnMass. The masses of the gears are exact for the bores they rest on; so
%   are the shafts of M1 and the input shaft of M0, whose loads follow from the first stage
%   (gbd.goal.gearShafts). Any other shaft is not thinner than one that carries its torque
%   alone, since every bending moment and axial force only asks for more; the propeller shaft is
%   taken without the loads of a gear on it. The housing grows with each of a, D_z and the
%   widths, and its joint has the least bolts. This is the design as it is built. x.lean (false)
%   true bounds it once gbd.size.shafts has sized its shafts, which can make it lighter: with
%   the lightest shafts these loads allow (leanMass). In M3 the offset is then that of the
%   thinnest input shaft, and s has the bending moments M_in and M_mid of gbd.goal.grid. x.quick
%   (false) true gives a value a few percent lower in much less time.
%   In M1, M2 and M4 the built design is heavier than its bound only by the bolts its joint
%   needs beyond these and by what holds the liners of its gear shafts. In M0 and M3 a nose
%   behind the housing counts as far as it is sure (rearNose). In M3 the offset is at least that
%   at which its tips clear (gbd.arch.m3.offset, lo), and the idlers lie at least as far from the
%   plane of the axes as they need to clear each other; with tight its shafts carry the forces of
%   its gears (gbd.goal.splitShafts, with s.Ft of both stages). Its offset is the first one from
%   there on at which the teeth of both paths mesh, so it is known closely. The sum H of
%   gbd.arch.m3.offset only falls with the offset, as both cosines only grow there; x.phase has
%   its two factors (gbd.arch.m3.space), 1x2 or a row for each option of the second stage; NaN is
%   quicker and leaves the offset open up to where the idlers would lie in the plane of the axes.
%   The relations are those of the build functions of gbd.arch (gbd.arch.m1.build, ...);
%   GoalMeasureTest compares them.
%   refused (only with tight) is true for variants that cannot be built whatever their other
%   parts are: a shaft too thick for its gear (gbd.arch.layout.gearFit) or too fast for its
%   bearings (DN_max), in M3 also a tip that would touch a shaft it passes.

s1 = o{1};
[d_in, d_mid] = deal(x.d_in, x.d_mid);
if isfield(s1, 'd_in')
    d_in = s1.d_in;
end
if isfield(s1, 'd_mid')
    d_mid = s1.d_mid;
end
r = gbd.arch.layout.drawnRules(in);
[B.offset, B.loss, B.y] = deal(NaN, 0, 0);
lean = isfield(x, 'lean') && x.lean;        % the shafts as gbd.size.shafts may make them
exact = tight || isfield(x, 'one_module') && x.one_module;
load = struct('T_in', in.T_PT, 'M_in', 0, 'T_mid', in.T_PT * x.u, 'M_mid', 0, 'M_prop', 0);
[on.in, on.mid, on.prop] = deal(@(d) 0);    % what the gears gain by another diameter of a shaft
gears = s1.mass;
q = struct('b1', s1.b, 'a', 0);
bored = @(d, d0, b) in.rho_steel * pi / 4 * (d0.^2 - d.^2) .* b;      % what a thicker shaft takes from a gear on it
if exact                                    % the same with the pockets of a wheel or a sun
    wheel = @(s, d) gbd.arch.layout.gearVolume(s.da2 - 2 * s.mn, s.mn, s.b, d, r);
    small = @(s, d) gbd.arch.layout.gearVolume(s.ds, s.mn, s.b, d, r);
    big = @(s, d) in.rho_steel * (wheel(s, d) - wheel(s, s.bore2));
    sun = @(s, d) in.rho_steel * (small(s, d) - small(s, s.d_sun));
else
    big = @(s, d) bored(d, s.bore2, s.b);
    sun = @(s, d) bored(d, s.d_sun, s.b);
end
switch code
    case 'M0'
        q.a = s1.a;
        if lean
            [on.in, on.prop] = deal(@(d) bored(d, s1.bore1, s1.b), @(d) big(s1, d));
            load.M_in = s1.M_in;
            load.M_prop = s1.Ft * hypot(1, tan(deg2rad(in.alpha_n))) * in.prop_span / 4e3;
        end
        B.offset = s1.a;
        B.D_z = s1.D + 30;
        B.L_g = (s1.b + 60) + 200;
    case 'M1'
        s2 = o{2};
        gears = gears + s2.mass;
        q.b2 = s2.b;
        q.a = s1.a;
        B.offset = s1.a;
        if lean
            [on.in, on.mid] = deal(@(d) bored(d, s1.bore1, s1.b), @(d) big(s1, d) + sun(s2, d));
            [load.M_in, load.M_mid] = deal(s1.M_in, s1.M_mid);
        else
            [gears, d_mid] = sunOn(gears, d_mid, s2, tight, in, r);
        end
        B.D_z = max(s1.D, s2.D) + 30;
        B.L_g = (s1.b + 60) + (s2.b + 2 * s2.t_c + 30) + 200;
    case 'M2'
        s2 = o{2};
        gears = gears + s2.mass;
        q.b2 = s2.b;
        q.L_in = s1.b + 60;
        if lean
            [on.in, on.mid] = deal(@(d) sun(s1, d), @(d) sun(s2, d));
        else
            gears = sunOn(sunOn(gears, d_in, s1, tight, in, r), d_mid, s2, tight, in, r);
        end
        B.D_z = max(s1.D, s2.D) + 30;
        B.L_g = (s1.b + 2 * s1.t_c + 30) + (s2.b + 2 * s2.t_c + 30) + 200;
    case 'M3'
        s2 = o{2};
        gears = gears + s2.mass;
        c = in.tip_clear_min;               % modules between two tips
        y = max(s1.da2 + c * s1.mn, s2.da1 + c * s2.mn) / 2;
        clear_ = @(d) (max(s1.da1, 1.6 * d + 20) + s2.da2) / 2 + c * s2.mn;     % the front bearing's outer diameter
        [thin, thick] = deal(@(d) d);       % the input shaft at the first and at the last offset
        if lean
            [thin, thick] = deal(@(d) d - in.shaft_step * thinner(d, in), @(d) d + 3 * in.shaft_step);
        end
        a = max(clear_(thin(d_in)), x.e_min);
        if exact
            [y1, y2] = deal(sqrt(max(s1.a.^2 - y.^2, 0)), sqrt(max(s2.a.^2 - y.^2, 0)));
            a = max(max(a, abs(y1 - y2)), sqrt(abs(s1.a.^2 - s2.a.^2)));
            top = y1 + y2;
            for pass = 1:3 - 2 * any(isnan(x.phase), 'all')
                X = gbd.goal.splitShafts(in, x.u, s1, s2, a, top, x.oil);
                a = max(a, clear_(thin(X.d_in)));   % a thicker input shaft has a larger bearing
                if pass < 3
                    if lean && ~any(isnan(x.phase), 'all')  % its interval ends that much above the offset
                        a = max(a, nextMesh(a, top, s1.a, s2.a, x.phase) - (top - a) / 2^14);
                    end
                    top = nextMesh(max(a, clear_(thick(X.d_most))), top, s1.a, s2.a, x.phase);
                end
            end
            a(y >= min(s1.a, s2.a) | a > (y1 + y2) * (1 + 1e-12)) = Inf;     % no offset
            [d_in, d_mid, x.d_prop, B.loss, B.y] = deal(X.d_in, X.d_mid, X.d_prop, X.loss, X.y);
            [load.M_in, load.M_mid, load.M_prop] = deal(X.M_in, X.M_mid, X.M_prop);
            if ~lean
                gears = gears + 2 * big(s1, d_mid) + big(s2, x.d_prop);
            end
        end
        B.offset = a;
        if lean
            load.T_mid = load.T_mid / 2;    % each of the two paths
            [on.in, on.prop] = deal(@(d) bored(d, s1.bore1, s1.b), @(d) big(s2, d));
            on.mid = @(d) 2 * (big(s1, d) + bored(d, s2.bore1, s2.b));
        else
            gears = gears + bored(d_in, s1.bore1, s1.b) + 2 * bored(d_mid, s2.bore1, s2.b);
        end
        q.b2 = s2.b;
        q.a = a;
        q.beside = a - s2.da2 / 2 - r.running_clearance;
        q.L_mid = s1.b + s2.b + 20 + in.span1_extra;
        q.da1 = s2.da1;
        B.D_z = max(s2.da2, 2 * y + max(s1.da2, s2.da1)) + 30;
        B.L_g = (s1.b + 60) + (s2.b + 60) + 200;
    case 'M4'
        q.L_in = s1.b + 60;
        if lean
            on.in = @(d) sun(s1, d);
        else
            gears = sunOn(gears, d_in, s1, tight, in, r);
        end
        B.D_z = s1.D + 30;
        B.L_g = (s1.b + 2 * s1.t_c + 30) + 200;
    otherwise
        error('gbd:goal:bound', 'No bound is known for the architecture %s.', code);
end
[q.d_in, q.d_mid, q.D_z] = deal(d_in, d_mid, B.D_z);
if exact                                    % the sleeves of the rings in the shell of the housing
    for k = 1:numel(o)
        if isfield(o{k}, 't_c')
            sleeve = o{k}.D + gbd.arch.layout.ringPin(3.5 * o{k}.mn, r) + 2 * r.housing_wall;
            shell = @(D_z, a) gbd.arch.layout.sleeveInShell(sleeve, o{k}.b, D_z, a, r);
            gears = gears + in.rho_al * (shell(B.D_z, q.a) - min(shell(o{k}.D + 30, 0), 0));     % the grid has the last
        end
    end
end
if lean
    B.mass = leanMass(code, in, r, q, gears, on, load, x.d_prop, tight, isfield(x, 'quick') && x.quick);
else
    P = gbd.arch.layout.propEnd(x.d_prop, in, r, gbd.arch.layout.forShaft(in, 'prop').shaft_bore * x.d_prop);
    H = gbd.arch.layout.frame(code, q, P, in, r);
    rear = 0;
    if any(strcmp(code, {'M0', 'M3'}))
        rear = rearNose(H, P, tight, in, r);
        H.L_rear = 0;
    end
    [cast, bolts] = gbd.arch.layout.housingVolume(H, r.joint(1), r);
    B.mass = gears + in.rho_steel * (H.bearings + H.lining + H.screws + bolts) ...
        + gbd.mat.rho(in, 'shaft') * (H.prop + H.own + H.coupling) ...
        + in.rho_al * cast + rear;
end
B.mass(isnan(B.mass)) = Inf;                % a shaft no diameter is enough for
B.refused = false;
if ~exact
    return
end
root = @(d, m) d - 2.5 * m;                 % the root circle, d the pitch diameter
fast = @(d, n) d .* n * in.overspeed > in.DN_max;
switch code
    case 'M0'
        B.refused = root(s1.da1 - 2 * s1.mn, s1.mn) < d_in | fast(d_in, in.n_PT);
    case 'M1'
        B.refused = root(s1.da1 - 2 * s1.mn, s1.mn) < d_in | root(s1.da2 - 2 * s1.mn, s1.mn) < d_mid ...
            | root(s2.ds, s2.mn) < d_mid | fast(d_in, in.n_PT) | fast(d_mid, in.n_PT ./ x.u);
    case 'M2'
        B.refused = root(s1.ds, s1.mn) < d_in | root(s2.ds, s2.mn) < d_mid;
    case 'M3'
        B.refused = root(s1.da1 - 2 * s1.mn, s1.mn) < d_in | root(s2.da1 - 2 * s2.mn, s2.mn) < d_mid ...
            | fast(d_in, in.n_PT) | fast(d_mid, in.n_PT ./ x.u) ...
            | 2 * s1.a - s2.da1 - d_in < 2 * c * s2.mn | 2 * s2.a - s1.da2 - x.d_prop < 2 * c * s1.mn;
    case 'M4'
        B.refused = root(s1.ds, s1.mn) < d_in;
end
end

function [gears, d] = sunOn(gears, d, s, tight, in, r)
% The masses of the gears with the sun of the stage s on a shaft of d instead of its floor. Of
% least values that come from different variants only so much of d counts that a wider sun still
% weighs more on its shaft: the shaft fills 1 - shaft_bore^2 of its circle and is 1.25 times as
% long as the sun, so d may be 1/sqrt(1 - 1.25 (1 - shaft_bore^2)) = 2.2 times the floor.
if tight
    wheel = @(d) gbd.arch.layout.gearVolume(s.ds, s.mn, s.b, d, r);
    gears = gears + in.rho_steel * (wheel(d) - wheel(s.d_sun));
else
    d = min(d, 2.2 * s.d_sun);
    gears = gears - in.rho_steel * pi / 4 * (d.^2 - s.d_sun.^2) .* s.b;
end
end

function e = nextMesh(lo, top, a1, a2, phase)
% The first offset from lo on at which H is a whole number, from above, or top when there is none.
e = top;
if any(isnan(phase), 'all')
    return
end
corner = @(a, b, e) acos(min(max((a.^2 + e.^2 - b.^2) ./ (2 * a .* e), -1), 1));
H = @(e) phase(:, 1).' .* corner(a2, a1, e) + phase(:, 2).' .* corner(a1, a2, e);
all_ = zeros(size(lo + top));
[lo, e] = deal(lo + all_, top + all_);
whole = floor(H(lo));
there = lo < e & H(e) <= whole;
[from, to] = deal(lo, e);
for pass = 1:14                             % the interval becomes 16,000 times smaller
    mid = (from + to) / 2;
    past = H(mid) <= whole;
    to(past) = mid(past);
    from(~past) = mid(~past);
end
e(there) = to(there);
end

function m = rearNose(H, P, tight, in, r)
% What a nose behind the housing weighs at least [kg]. A thicker propeller shaft can do without it:
% its wider bearing reaches into the wall. Then its bearings weigh more by that much.
m = 0;
if ~tight || ~any(H.L_rear > 0, 'all')      % the least widths of many options say nothing
    return
end
with = gbd.arch.layout.housingVolume(H, r.joint(1), r);
L = H.L_rear;
H.L_rear = 0;
without = gbd.arch.layout.housingVolume(H, r.joint(1), r);
one = r.liner_drill + 2 * r.liner_land + r.running_clearance;
B = P.B + 2 * max(L - P.B - one, 0);        % the width whose seat ends at the wall
D = B / r.bearing_B_ratio;
d = (D - r.bearing_D_offset) / r.bearing_D_slope;
steel = r.bearing_fill * pi / 4 * (D.^2 - d.^2) .* (2 + r.bearing_kB_qj) .* B;
m = (L > 0) .* min(in.rho_al * (with - without), in.rho_steel * max(steel - P.bearings, 0));
end
