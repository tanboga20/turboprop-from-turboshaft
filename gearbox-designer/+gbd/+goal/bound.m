function B = bound(code, in, x, o, tight)
%BOUND What a design cannot be lighter or smaller than, from its stages alone, for arrays.
%   B = gbd.goal.bound(code, in, x, o, tight)
%
%   code is the architecture, in its legacy-form inputs and x what gbd.goal.shaftFloor gives
%   for its tooth sets: d_in and d_mid, the smallest diameters of the input and the
%   intermediate shaft [mm], and prop, the masses of the propeller shaft with its bearings
%   (propShaft, propBearings) [kg]. o is a cell with one struct per stage: the fields mass, b,
%   D (the largest diameter of the stage: the ring's, or the gear's tip circle, d + 2 m_n
%   without profile shift), t_c (planetary), a, da1, da2 and mn (parallel) and, where they
%   follow from the stage alone, d_in and d_mid as gbd.goal.grid gives them, arrays that
%   expand against each other: the options of one tooth set (a column for the first stage, a
%   row for the second), or the smallest value of each field for many tooth sets.
%   tight is true for real options; for the smallest value of each field, which come from
%   different options, false leaves out the rules that do not only rise with their fields.
%   B has the fields mass [kg], D_z, L_g and offset [mm] (the envelope of the housing and the
%   axis offset, NaN for a coaxial architecture).
%
%   Why they are bounds: the masses of the gears are exact; so are the shafts of M1 and the
%   input shaft of M0, whose loads follow from the first stage (gbd.goal.gearShafts). Any
%   other shaft is not thinner than one that carries its torque alone, since every bending
%   moment and axial force only asks for more; the propeller shaft is taken without the loads of a gear on it; the housing grows
%   with each of a, D_z and L_g. In M2 and M4 the shafts carry torque alone and the bound is
%   the mass of the design. In M3 the offset is at least that at which its tips clear
%   (gbd.arch.m3.offset, lo), and the idlers lie at least as far from the plane of the axes
%   as they need to clear each other. The relations are those of the build functions of
%   gbd.arch (gbd.arch.m1.build, ...); GoalMeasureTest compares them.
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
rho = in.rho_steel * pi / 4;
shaft = @(d, L) rho * (1 - in.shaft_bore^2) * d.^2 .* L;
seat = @(d) 3 * bearing(rho, d);            % two rollers and a QJ
B.offset = NaN;
gears = s1.mass;
a = 0;
switch code
    case 'M0'
        a = s1.a;
        B.offset = a;
        own = shaft(d_in, s1.b + in.span1_extra + 60) + seat(d_in);
        B.D_z = s1.D + 30;
        B.L_g = (s1.b + 60) + 200;
    case 'M1'
        s2 = o{2};
        gears = gears + s2.mass;
        a = s1.a;
        B.offset = a;
        L = s1.b + in.span1_extra + 60;
        own = shaft(d_in, L) + shaft(d_mid, L) + seat(d_in) + seat(d_mid);
        B.D_z = max(s1.D, s2.D) + 30;
        B.L_g = (s1.b + 60) + (s2.b + 2 * s2.t_c + 30) + 200;
    case 'M2'
        s2 = o{2};
        gears = gears + s2.mass;
        own = shaft(d_in, s1.b + 60) + shaft(d_mid, s2.b + s2.t_c + 30);
        B.D_z = max(s1.D, s2.D) + 30;
        B.L_g = (s1.b + 2 * s1.t_c + 30) + (s2.b + 2 * s2.t_c + 30) + 200;
    case 'M3'
        s2 = o{2};
        gears = gears + s2.mass;
        c = in.tip_clear_min;               % modules between two tips
        y = max(s1.da2 + c * s1.mn, s2.da1 + c * s2.mn) / 2;
        a = max((s1.da1 + s2.da2) / 2 + c * s2.mn, x.e_min);
        if tight
            [y1, y2] = deal(sqrt(max(s1.a.^2 - y.^2, 0)), sqrt(max(s2.a.^2 - y.^2, 0)));
            a = max(max(a, abs(y1 - y2)), sqrt(abs(s1.a.^2 - s2.a.^2)));
            a(y >= min(s1.a, s2.a) | a > (y1 + y2) * (1 + 1e-12)) = Inf;     % no offset
        end
        B.offset = a;
        own = shaft(d_in, s1.b + in.span1_extra + 60) + seat(d_in) ...
            + 2 * (shaft(d_mid, s1.b + s2.b + 20 + in.span1_extra + 60) + seat(d_mid));
        B.D_z = max(s2.da2, 2 * y + max(s1.da2, s2.da1)) + 30;
        B.L_g = (s1.b + 60) + (s2.b + 60) + 200;
    case 'M4'
        own = shaft(d_in, s1.b + 60);
        B.D_z = s1.D + 30;
        B.L_g = (s1.b + 2 * s1.t_c + 30) + 200;
    otherwise
        error('gbd:goal:bound', 'No bound is known for the architecture %s.', code);
end
housing = in.rho_al * ((2 * a + pi * B.D_z) .* B.L_g + 2 * (pi / 4 * B.D_z.^2 + a .* B.D_z)) ...
    * in.housing_wall * in.housing_factor;
B.mass = (1 + in.misc_share) * (gears + own + x.prop + housing + in.m_accessory);
B.mass(isnan(B.mass)) = Inf;                % a shaft no diameter is enough for
B.refused = false;
if ~tight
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

function m = bearing(rho, d)
% Legacy rgb_mass('bearing', in, d, 1).
D = 1.6 * d + 20;
m = 0.55 * rho * (D.^2 - d.^2) .* (0.22 * D);
end
