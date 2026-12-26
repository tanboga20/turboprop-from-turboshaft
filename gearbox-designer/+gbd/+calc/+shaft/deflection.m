function D = deflection(model, d_o, d_i, L, F, x, a, E)
%DEFLECTION The deflection, slopes and bending moment of a shaft under one transverse load.
%   D = gbd.calc.shaft.deflection(model, d_o, d_i, L, F, x, a, E): a hollow shaft of
%   diameters d_o, d_i [mm] on two simple supports L apart [mm], elastic modulus E [MPa],
%   loaded by the force F [N]:
%     'simply_supported'  F at x from the left support (x empty: L/2)
%     'overhung'          F at the end of an overhang a beyond the right support
%   (Shigley 10th ed., Table A-9: simple supports with an intermediate load, and with an
%   overhanging load). D has the fields, magnitudes in the direction of the load:
%     y_load    deflection under the load [mm]
%     y_max     largest deflection [mm] and x_max its place from the left support [mm]:
%               between the supports it lies in the longer segment, between the load
%               and mid-span; overhung it is the tip
%     theta_A   slope at the left support, theta_B at the right one [rad]
%     y_tip     deflection at the end of the overhang [mm] (NaN between supports)
%     M_max     largest bending moment [N·m]: F x (L - x)/L, or F a overhung
%     xs, ys    the deflection curve for a drawing [mm], signed: + in the direction of
%               the load (an overhung shaft bends the other way between its supports)
%     Ms        the bending moment along xs [N·m], + sagging

EI = E * pi / 64 * (d_o^4 - d_i^4);          % N·mm²
switch model
    case 'simply_supported'
        if isempty(x)
            x = L / 2;
        end
        p = x;
        q = L - x;
        D.y_load = F * p^2 * q^2 / (3 * EI * L);
        if p >= q                            % the longer segment before the load
            D.x_max = sqrt((L^2 - q^2) / 3);
            D.y_max = F * q * (L^2 - q^2)^1.5 / (9 * sqrt(3) * EI * L);
        else                                 % the longer segment beyond it
            D.x_max = L - sqrt((L^2 - p^2) / 3);
            D.y_max = F * p * (L^2 - p^2)^1.5 / (9 * sqrt(3) * EI * L);
        end
        D.theta_A = F * p * q * (L + q) / (6 * EI * L);
        D.theta_B = F * p * q * (L + p) / (6 * EI * L);
        D.y_tip = NaN;
        D.M_max = F * p * q / L / 1000;
        s = unique([linspace(0, L, 201), p]);
        before = s <= p;
        ys = zeros(size(s));
        Ms = zeros(size(s));
        ys(before) = F * q * s(before) .* (L^2 - q^2 - s(before).^2) / (6 * EI * L);
        ys(~before) = F * p * (L - s(~before)) .* (2 * L * s(~before) - s(~before).^2 - p^2) / (6 * EI * L);
        Ms(before) = F * q * s(before) / L / 1000;
        Ms(~before) = F * p * (L - s(~before)) / L / 1000;
    case 'overhung'
        D.y_tip = F * a^2 * (L + a) / (3 * EI);
        D.y_load = D.y_tip;
        D.y_max = D.y_tip;
        D.x_max = L + a;
        D.theta_A = F * a * L / (6 * EI);
        D.theta_B = F * a * L / (3 * EI);
        D.M_max = F * a / 1000;
        s = unique([linspace(0, L, 151), linspace(L, L + a, 76)]);
        span = s <= L;
        u = s(~span) - L;
        ys = zeros(size(s));
        Ms = zeros(size(s));
        ys(span) = -F * a * s(span) .* (L^2 - s(span).^2) / (6 * EI * L);
        ys(~span) = F * u .* (a * (2 * L + 3 * u) - u.^2) / (6 * EI);
        Ms(span) = -F * a * s(span) / L / 1000;
        Ms(~span) = -F * (a - u) / 1000;
    otherwise
        error('gbd:calc:shaftModel', 'Unknown shaft model ''%s''.', model);
end
D.xs = s;
D.ys = ys;
D.Ms = Ms;
D = orderfields(D, {'y_load', 'y_max', 'x_max', 'theta_A', 'theta_B', 'y_tip', 'M_max', 'xs', 'ys', 'Ms'});
end
