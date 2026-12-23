function J = partInertias(res)
%PARTINERTIAS The inertias of the gears and carriers of a design [kg·m²].
%   J = gbd.calc.torsion.partInertias(res) has one field per rotor of the design res (a
%   gbd.run result), named as gbd.calc.torsion.designChain names it: pinion, gear,
%   idler_gears, idler_pinions, sun, planets, carrier (sun1, ..., carrier2 with two
%   planetary stages); a struct without fields when there is no design. Parts that move
%   alike (the planets of a stage, the two idler shafts) are summed.
%     gears      their mass is that of the mass model (legacy rgb_mass), a disc of the pitch
%                diameter filled to the share φ. The missing steel is taken from the
%                middle, which leaves a ring of J = m r² (2 - φ)/2
%     planets    each a ring from its pitch radius to its bore, with its mass in the design
%                (the rollers included): J = m (r² + r_bore²)/2 about its own axis
%     carrier    its two plates (filled to φ, as above), its pins and the mass of the
%                planets at the radius of their centres
%   The shafts' own inertia is left out: it is small beside the gears on them.
%   Assumption of the app: the mass model gives no shape, only masses and diameters.

J = struct();
P = gbd.arch.parts(res);
for e = P.meshes(~ismember({P.meshes.tag}, {'sp', 'pr'}))
    names = {'pinion', 'gear'};
    count = [1 1];
    if strcmp(P.arch, 'M3')
        names = {'pinion', 'idler_gears'};
        count = [1 2];
        if strcmp(e.key, 'stage2')
            names = {'idler_pinions', 'gear'};
            count = [2 1];
        end
    end
    J.(names{1}) = count(1) * gearInertia('pinion', e.ref.g.d1, e.b, e.in);
    J.(names{2}) = count(2) * gearInertia('gear2', e.ref.g.d2, e.b, e.in);
end
for s = 1:numel(P.planetary)
    e = P.planetary(s);
    number = '';
    if numel(P.planetary) > 1
        number = sprintf('%d', s);
    end
    [d_s, d_p, d_pin, b] = deal(e.ref.ds, e.ref.dp, e.ref.brg.d_pin, e.b);
    J.(['sun' number]) = gearInertia('sun', d_s, b, e.in);
    J.(['planets' number]) = e.N * e.ref.m_planet * (d_p^2 + e.ref.brg.D_or^2) / 8e6;
    [m, t] = rgb_mass('carrier', e.in, d_s, d_p, d_pin, e.N, b);
    pins = e.N * rgb_mass('shaft', e.in, d_pin, 0.5 * d_pin, b + 2 * t);
    r_c = (d_s + d_p) / 2000;
    J.(['carrier' number]) = ring(m - pins, d_s + 2 * d_p, 2 * t, e.in) + (pins + e.N * e.ref.m_planet) * r_c^2;
end
end

function J = gearInertia(part, d, b, in)
% A gear of the mass model: part, its pitch diameter d and face width b [mm].
J = ring(rgb_mass(part, in, d, b), d, b, in);
end

function J = ring(m, d, b, in)
% The inertia of a mass m [kg] that fills a disc d x b [mm] of steel from its rim inwards.
fill = m / (in.rho_steel * pi / 4 * d^2 * b);
J = m * (d / 2000)^2 * (2 - fill) / 2;
end
