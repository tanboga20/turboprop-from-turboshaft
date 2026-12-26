function P = pipe(Q, d, L, eps, nu, rho)
%PIPE The speed and the pressure loss of the oil in a straight round pipe.
%   P = gbd.calc.lube.pipe(Q, d, L, eps, nu, rho) for the flow Q [L/min] in the bore d [mm]
%   over the length L [m], roughness eps [mm], oil of nu [mm²/s] and rho [kg/m³]:
%     v       mean speed [m/s]
%     Re      Reynolds number [-]
%     f       Darcy friction factor [-]: 64/Re below Re 2300, the Colebrook equation above
%             4000, the larger of the two between them; NaN without flow
%     dp      pressure loss f L/d rho v²/2 [kPa]
%     regime  'laminar', 'transition' (2300 to 4000, where f is uncertain) or 'turbulent'
%   Source: C. Wassgren, Notes on Thermodynamics, Fluid Mechanics, and Gas Dynamics
%   (Purdue University, 2021), pp. 1031-1038, for 64/Re, the limits 2300 and 4000 and the
%   Colebrook equation, (11.38). Taking the larger one between the limits is an assumption
%   of the app, on the safe side.

v = Q / 6e4 / (pi / 4 * (d * 1e-3)^2);
Re = v * d * 1e-3 / (nu * 1e-6);
P = struct('v', v, 'Re', Re, 'f', NaN, 'dp', 0 * Re, 'regime', 'laminar');
if ~(Re > 0)
    return
end
P.f = 64 / Re;
if Re >= 2300
    x = 8;                                                  % 1/sqrt(f)
    for k = 1:100
        x = -2 * log10(eps / d / 3.7 + 2.51 * x / Re);
    end
    if Re > 4000
        P.f = 1 / x^2;
        P.regime = 'turbulent';
    else
        P.f = max(P.f, 1 / x^2);
        P.regime = 'transition';
    end
end
P.dp = P.f * L / (d * 1e-3) * rho * v^2 / 2 / 1000;
end
