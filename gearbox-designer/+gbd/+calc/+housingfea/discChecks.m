function [C, angle, each] = discChecks(K, in, n_prop, tilt)
%DISCCHECKS Whether the coupling with two thin discs holds, and how far its shaft may tilt.
%   [C, angle] = gbd.calc.housingfea.discChecks(K, in, n_prop, tilt): K the coupling of gbd.cad.plan.diaphragms, in the
%   inputs of the run, n_prop [rpm] the speed of the propeller, tilt [rad] the angle of a disc at the
%   rated load and, as a second value, at the largest one; left out: none. angle [rad] is the
%   largest tilt a disc bears for the whole life. each: that of the life alone at the rated load, and the
%   largest one at which the largest torque keeps the stress below the yield strength over 1.5.
%
%   Torque. The shear T/(2 π r² t) comes and goes with every flight, at the rated torque.
%   Tilt. The bending of the disc turns round once a turn, so it swings as long as the
%   propeller turns, at each part of the mission as at the rated load (on the safe side).
%   A shift of the propeller shaft to the side tilts both discs by the shift over their distance; tilt holds it.
%   Shift along the axis. The discs also hold the carrier along the axis, and nothing else does. K.shift [mm]
%   is what the fitting and the heat may leave between shaft and carrier (assumption of the app); each
%   disc takes half. It comes and goes with every flight.
%   All of it meets in one stress (von Mises), at each radius from the tube to the rim: a bending
%   stress σ along the radius with ν σ round it, and the shear. The notch factors at the tube and the rim are those
%   of the shafts (Kf, Kfs), over the life with gbd.calc.housingfea.fatigueSum. At the short-time torque the same
%   stress stays below the yield strength over 1.5.
%   Buckling under the torque: gbd.cad.plan.diaphragms; the tube and the flange of the hub bear the torque
%   in shear, the bolts of the rims in shear with 0.6 of their strength over 1.5.
%   C is a struct array as the checks of gbd.calc.housingfea.flexPin: id ('disc', 'buckling', 'tube', 'flange',
%   'bolts'), value, limit, unit, D, ok.

if nargin < 4
    tilt = [0 0];
end
margin = gbd.audit.limit('joint_yield', 'L');
yield = in.shaft_sy / margin;
nu = 0.3;
T = in.T_prop;
T_max = in.K_over * T;
D = K.disc;                                          % the stresses at T_max
cases = gbd.calc.housingfea.loadCases(in, n_prop, 0);
flights = cases(1, :);
turns = [60 * n_prop * in.L10_req, 1, 0, 2];
vm = @(s, tau) sqrt((1 - nu + nu^2) * s.^2 + 3 * tau.^2);
damage = @(phi) worst(phi);
steady = vm(D.axial_R * K.shift / 2 + D.bend_R * max(tilt), D.tau_R);

each = [largest(@(x) damage(x) <= 1), largest(@(x) max(vm(D.axial_R * K.shift / 2 + D.bend_R * x, D.tau_R)) <= yield)];
angle = min(each);

tubeA = pi / 2 * (K.tube(2)^4 - K.tube(1)^4) / K.tube(2);
size_ = sscanf(K.bolts.thread, 'M%d');
C = [checkOf('disc', max(steady), yield, damage(tilt(1))), ...
    checkOf('buckling', margin * D.tau, K.tau_cr, NaN), ...
    checkOf('tube', sqrt(3) * T_max * 1000 / tubeA, yield, NaN), ...
    checkOf('flange', sqrt(3) * T_max * 1000 / (2 * pi * K.hub_R^2 * K.flange_t), yield, NaN), ...
    checkOf('bolts', 2000 * T_max / (K.bolts.n * K.bolts.circle * pi / 4 * size_^2), 0.6 * 900 / margin, NaN)];

    function d = worst(phi)
        d = 0;
        for i = 1:numel(D.R)
            tau = D.tau_R(i) / in.K_over;
            ax = D.axial_R(i) * K.shift / 2;
            one = [flights(1), vm(in.Kf * ax / 2, in.Kfs * tau / 2), vm(ax / 2, tau / 2); ...
                turns(1), in.Kf * sqrt(1 - nu + nu^2) * D.bend_R(i) * phi, vm(ax, tau)];
            d = max(d, gbd.calc.housingfea.fatigueSum(in, one, 1));
        end
    end
end

function lo = largest(holds)
% The largest tilt up to 0.05 rad with which this holds, 0 for none.
[lo, hi] = deal(0, 0.05 * holds(0));
for k = 1:40 * (hi > 0)
    x = (lo + hi) / 2;
    if holds(x)
        lo = x;
    else
        hi = x;
    end
end
end

function c = checkOf(id, value, limit, D)
c = struct('id', id, 'value', value, 'limit', limit, 'unit', 'MPa', 'D', D, 'ok', value <= limit * (1 + 1e-9) && ~(D > 1 + 1e-6));
end
