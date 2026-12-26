function s = ringStress(r_o, n, rho)
%RINGSTRESS The largest hoop stress a turning gear or disc can have from its own mass.
%   s = gbd.calc.special.ringStress(r_o, n) [MPa] for the outer radius r_o [mm] and the speed n
%   [rpm], for steel; gbd.calc.special.ringStress(r_o, n, rho) for the density rho [kg/m³].
%     s = rho (omega r_o)^2
%   is the stress of a free thin ring at r_o. A disc of even thickness with a bore r_i has its
%   largest stress at the bore, rho omega^2 ((3 + nu) r_o^2 + (1 - nu) r_i^2)/4, which is at most
%   this for every bore. So s is on the safe side for a gear body with any bore. For a gear r_o is
%   the tip circle: the teeth are taken as part of the ring.
%   Source: the closed solutions for a turning ring and disc of elasticity (Timoshenko, Goodier).

if nargin < 3
    rho = 7850;
end
s = rho * (n * 2 * pi / 60 * r_o / 1000)^2 / 1e6;
end
