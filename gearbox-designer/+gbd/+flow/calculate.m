function A = calculate(B, point)
%CALCULATE The app's own result for a blade at one flight point, as the flow analysis takes it.
%   A = gbd.flow.calculate(B, point) with the blade B (gbd.blade.form, gbd.blade.design) and
%     point.V [m/s] (more than 0), .h altitude [m], .rpm, and either .P [W] shaft power of the
%     propeller, for which the blade angle is found, or .beta75, the blade angle at 75 % of the
%     radius [deg].
%   A: .B, .V, .h, .rpm, .air (gbd.blade.air), .turn what the blade is turned by [deg], .beta75,
%     .found (false: no angle takes the power, and .turn is the one that takes the most), .R
%     (gbd.blade.analyse at that angle), .first the height of the first mesh layer for one wall
%     unit [m], .Re and .M of the section at 75 % of the radius.
%   First layer: the friction of a turbulent flat plate, cf = 0.0594 Re^-0.2 (C. Wassgren, Purdue
%   University, ME 308 notes, Turbulent Boundary Layers, eq. (82)), with the speed and the chord at
%   75 % of the radius. It only sets the mesh; Fluent reports the wall units it really had.
if ~(point.V > 0)
    error('gbd:flow:speed', 'The flow analysis needs a flight speed above zero.');
end
air = gbd.blade.air(point.h);
op = struct('V', point.V, 'rpm', point.rpm, 'rho', air.rho, 'a', air.a, 'mu', air.mu);
b75 = interp1(B.r / (B.D / 2), B.beta, 0.75);
A = struct('B', B, 'V', point.V, 'h', point.h, 'rpm', point.rpm, 'air', air, 'found', true);
if isfield(point, 'beta75')
    op.turn = point.beta75 - b75;
    A.R = gbd.blade.analyse(B, op);
else
    op.P = point.P;
    A.R = gbd.blade.atPower(B, op);
    A.found = A.R.found;
end
A.turn = A.R.turn;
A.beta75 = b75 + A.turn;
c = interp1(B.r / (B.D / 2), B.c, 0.75);
W = hypot(point.V, point.rpm * pi / 30 * 0.375 * B.D);
A.Re = air.rho * W * c / air.mu;
A.M = W / air.a;
A.first = air.mu / (air.rho * W * sqrt(0.0594 / 2 * A.Re^-0.2));
end
