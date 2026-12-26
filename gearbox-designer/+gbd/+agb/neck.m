function k = neck(T_max, T_static, mat, T)
%NECK The shear neck of an accessory quill: the diameter that breaks before anything else.
%   k = gbd.agb.neck(T_max, T_static)
%   k = gbd.agb.neck(T_max, T_static, mat, T)
%
%   T_max [N·m] is the largest torque of the accessory in service (its overload torque
%   where one is known), T_static [N·m] the static torque of its drive; [] or NaN takes
%   five times T_max. mat is gbd.agb.quillSteel() when left out or []. T [N·m] is the torque
%   the accessory is rated at without end, T_max when left out. Where it is less, the overload
%   lasts for minutes only: k_fatigue T covers it (gbd.agb.duties sees to that).
%
%   The neck starts at the diameter whose nominal breaking torque pi d^3 tau_u/16 is
%   k_shear T_max, rounded up to its step and at least d_min. The strength and the diameter
%   scatter, so the neck breaks somewhere between T_lo (strength and diameter at their
%   lower ends) and T_hi (at their upper ends). While T_hi is above T_static the diameter
%   goes down by one step, to d_min at the least. The fatigue safety n_f is that of a steady
%   torque k_fatigue T with the alternating share ripple: Goodman's line on von Mises
%   stresses, K_fs on both parts, the endurance limit with the Marin factors of
%   shaft_check.
%
%   k has the fields
%     d                  diameter of the neck [mm]
%     T_lo, T_nom, T_hi  its breaking torque: lowest, nominal, highest [N·m]
%     n_f                fatigue safety [-], at least 1 asked for
%     T_max, T_static, T   the torques it was made for [N·m]
%     T_train            the static torque everything behind the neck has to carry, the
%                        larger of T_static and T_hi [N·m]: gears, shafts and splines
%                        rated at it hold when the neck breaks
%     findings           gbd.calc.warn list:
%       neck_conflict    T_lo is below k_fatigue T or T_max: the neck can break in service
%       neck_fatigue     n_f is below 1
%       neck_smallest    T_hi is above T_static, since the neck cannot be thinner than d_min
%   Sources: Goodman's criterion on von Mises stresses with Marin's factors, Shigley's
%   Mechanical Engineering Design; the step down to T_static is the app's.

if nargin < 3 || isempty(mat)
    mat = gbd.agb.quillSteel();
end
if nargin < 4 || isempty(T)
    T = T_max;
end
if isempty(T_static) || isnan(T_static)
    T_static = 5 * T_max;
end
tau_u = mat.tau_u_ratio * mat.su;
breaking = @(d, tau) pi * d^3 * tau / 16e3;
highest = @(d) breaking(d + mat.tol, tau_u * (1 + mat.scatter));

% the diameter, counted in whole steps
perMm = round(1 / mat.step);
least = round(mat.d_min * perMm);
n = max(ceil((16e3 * mat.k_shear * T_max / (pi * tau_u))^(1 / 3) * perMm - 1e-9), least);
while n > least && highest(n / perMm) > T_static
    n = n - 1;
end
d = n / perMm;
T_lo = breaking(d - mat.tol, tau_u * (1 - mat.scatter));
T_hi = highest(d);

% fatigue
n_f = fatigue(d);

w = gbd.calc.warn();
need = max(mat.k_fatigue * T, T_max);
if T_lo < need
    w(end + 1) = gbd.agb.finding('neck_conflict', 'T_static', 'warning', {T_lo, need}, {need * T_hi / T_lo});
end
if n_f < 1
    m = n;                                  % the first neck that lasts, and what it asks for
    while fatigue(m / perMm) < 1
        m = m + 1;
    end
    w(end + 1) = gbd.agb.finding('neck_fatigue', 'T_static', 'warning', {n_f}, {highest(m / perMm)});
end
if T_hi > T_static
    w(end + 1) = gbd.agb.finding('neck_smallest', '', 'info', {d, T_hi, T_static}, {});
end
k = struct('d', d, 'T_lo', T_lo, 'T_nom', breaking(d, tau_u), 'T_hi', T_hi, 'n_f', n_f, 'T_max', T_max, ...
    'T_static', T_static, 'T', T, 'T_train', max(T_static, T_hi), 'findings', w);

    function n_f = fatigue(d)
        % The fatigue safety of a neck of the diameter d.
        tau_m = 16e3 * mat.k_fatigue * T / (pi * d^3);
        if d <= 51
            kb = 1.24 * d^-0.107;
        else
            kb = 1.51 * d^-0.157;
        end
        S_e = min(0.5 * mat.su, 700) * mat.ka * kb * mat.ke;
        n_f = 1 / (sqrt(3) * mat.Kfs * tau_m * (mat.ripple / S_e + 1 / mat.su));
    end
end
