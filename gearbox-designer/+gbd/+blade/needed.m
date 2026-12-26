function T = needed(craft, V, h, climb)
%NEEDED Thrust one propeller has to give so that the aircraft flies or climbs steadily.
%   T = gbd.blade.needed(craft, V, h, climb) at the airspeed V [m/s], the altitude h [m] and
%   the climb rate climb [m/s] (0 when left out), with
%     craft.m       mass [kg]
%     craft.LD      lift over drag in cruise, at the point craft.Vc [m/s], craft.hc [m]
%     craft.b       wing span [m], NaN when it is not known
%     craft.engines number of propellers
%   Drag has two parts: the one of the lift, W²/(q pi b² e) with e = 0.8 (assumption), and the
%   rest, which grows with the dynamic pressure q and follows from LD in cruise. Without a span
%   only the cruise point itself is known: NaN elsewhere. NaN also where the drag of the lift
%   alone is more than LD allows: then the mass, LD and the span do not fit together.

if nargin < 4
    climb = 0;
end
W = craft.m * 9.80665;
qc = 0.5 * gbd.blade.air(craft.hc).rho * craft.Vc^2;
q = 0.5 * gbd.blade.air(h).rho * V^2;
D = W / craft.LD;
if ~isnan(craft.b)
    lift = @(q) W^2 / (q * pi * craft.b^2 * 0.8);
    rest = (D - lift(qc)) / qc;
    D = rest * q + lift(q);
    if rest <= 0
        D = NaN;
    end
elseif abs(q / qc - 1) > 1e-6
    D = NaN;
end
T = (D + W * climb / V) / craft.engines;
end
