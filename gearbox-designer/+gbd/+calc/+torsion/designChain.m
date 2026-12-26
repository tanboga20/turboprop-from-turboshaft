function c = designChain(res, op)
%DESIGNCHAIN The drive train of a design, from the turbine to the propeller.
%   c = gbd.calc.torsion.designChain(res)
%   c = gbd.calc.torsion.designChain(res, op) gives the two tables c.rotors and c.links of
%   gbd.calc.torsion.assemble for the design of a gbd.run result res (M0 to M4), both
%   without rows when there is none. op may replace the values the design does not have:
%     J_PT_kgm2, J_hub_kgm2, k_input_Nmrad   turbine, coupling and the line between them
%                   (default: the T700's, gbd.calc.torsion.inputLine)
%     C_R           gear blank factor of the mesh stiffness (default 1, solid blanks)
%   Inertias: gbd.calc.torsion.partInertias, and that of the propeller (NaN when the design
%   has none). Meshes: k = c_γα b times the meshes in parallel, c_γα by ISO 6336-1
%   (gbd.calc.shared.meshStiffness) under F_t K_A K_γ/b, along the line of action. Shafts:
%   k = G π (d_o⁴ - d_i⁴)/(32 L) with the length L between the parts they join as the
%   design has it: the bearing span on an input or intermediate shaft, the distance of its
%   two gears on an idler shaft, and on the propeller shaft from the propeller to the inner
%   end (carrier) or to mid-span (gear). links has the further column z_i, the teeth of
%   gear i (0: a shaft), and Ta_Nm, the alternating torque the link stands [N·m]: a shaft by its
%   fatigue (gbd.calc.torsion.shaftAmplitude), a mesh K_A - 1 of its steady torque, because K_A is
%   the overload its teeth are calculated with. It is NaN for the line of the engine.
%   A design with an accessory gearbox (res.agb of gbd.agb.run) gets it as a branch from the
%   rotor its take-off turns with (gbd.agb.torsionBranch). Its rotors stand before the
%   propeller, which stays the last one, its links before the propeller shaft.

p = gbd.calc.torsion.inputLine();
p.C_R = 1;
if nargin > 1
    for f = reshape(fieldnames(op), 1, [])
        p.(f{1}) = op.(f{1});
    end
end
P = gbd.arch.parts(res);
J = gbd.calc.torsion.partInertias(res);
rotors = cell(0, 2);
links = cell(0, 10);
if isempty(P.arch)
    c = tables(rotors, links);
    return
end
in = res.R.in;
J.turbine = p.J_PT_kgm2;
J.coupling = p.J_hub_kgm2;
J.propeller = NaN;
if isfield(in, 'Ip_prop') && isscalar(in.Ip_prop) && in.Ip_prop > 0
    J.propeller = in.Ip_prop;
end
switch P.arch
    case 'M0'
        order = {'pinion', 'gear'};
    case 'M1'
        order = {'pinion', 'gear', 'sun', 'planets', 'carrier'};
    case 'M2'
        order = {'sun1', 'planets1', 'carrier1', 'sun2', 'planets2', 'carrier2'};
    case 'M3'
        order = {'pinion', 'idler_gears', 'idler_pinions', 'gear'};
    case 'M4'
        order = {'sun', 'planets', 'carrier'};
end
order = [{'turbine', 'coupling'}, order, {'propeller'}];
for name = order
    rotors(end + 1, :) = {name{1}, J.(name{1})}; %#ok<AGROW>
end
at = @(name) find(strcmp(order, name));

add('input_line', 'shaft', 1, 2, 0, p.k_input_Nmrad, 0, 0, 0, NaN);
first = P.shafts(1);
stands = @(s) gbd.calc.torsion.shaftAmplitude(s, in);
add('input_shaft', 'shaft', 2, 3, 0, shaftStiffness(p.G, first, first.crit.L), 0, 0, 0, stands(first));
last = P.shafts(end);
switch P.arch
    case 'M0'
        parallel('mesh1', P.meshes(1), 'pinion', 'gear', 1);
    case 'M1'
        parallel('mesh1', P.meshes(1), 'pinion', 'gear', 1);
        between('mid_shaft', 'gear', 'sun');
        planetary('', P.planetary(1), P.meshes(2), P.meshes(3));
    case 'M2'
        planetary('1', P.planetary(1), P.meshes(1), P.meshes(2));
        between('mid_shaft', 'carrier1', 'sun2');
        planetary('2', P.planetary(2), P.meshes(3), P.meshes(4));
    case 'M3'
        parallel('mesh1', P.meshes(1), 'pinion', 'idler_gears', 2);
        both = 2 * shaftStiffness(p.G, P.shafts(2), abs(diff(res.R.best.idler.x)));
        add('idler_shaft', 'shaft', at('idler_gears'), at('idler_pinions'), 0, both, 0, 0, 0, 2 * stands(P.shafts(2)));
        parallel('mesh2', P.meshes(2), 'idler_pinions', 'gear', 2);
    case 'M4'
        planetary('', P.planetary(1), P.meshes(1), P.meshes(2));
end
n = numel(order);
long = last.crit.L + last.crit.a;
if any(strcmp(P.arch, {'M0', 'M3'}))
    long = last.crit.L / 2 + last.crit.a;   % the gear sits at mid-span
end
add('prop_shaft', 'shaft', n - 1, n, 0, shaftStiffness(p.G, last, long), 0, 0, 0, stands(last));
if isfield(res, 'agb') && ~isempty(res.agb) && res.agb.found
    branch(gbd.agb.torsionBranch(res, p.G, p.C_R));
end
c = tables(rotors, links);

    function add(varargin)
        links(end + 1, :) = varargin;
    end

    function branch(b)
        % the accessory gearbox: its rotors before the propeller, its links before the last
        k = size(b.rotors, 1);
        rotors = [rotors(1:n - 1, :); b.rotors; rotors(n, :)];
        links{end, 4} = n + k;
        for q = [3 4]
            row = cell2mat(b.links(:, q));
            to = n - 1 + row;
            to(row == 0) = at(b.host);
            b.links(:, q) = num2cell(to);
        end
        links = [links(1:end - 1, :); b.links; links(end, :)];
    end

    function between(name, a, b)
        % the intermediate shaft from rotor a to rotor b, over its span
        x = P.shafts(2);
        add(name, 'shaft', at(a), at(b), 0, shaftStiffness(p.G, x, x.crit.L), 0, 0, 0, stands(x));
    end

    function parallel(name, e, a, b, count)
        % the mesh e of the gears a and b, count of them in parallel
        g = e.ref.g;
        add(name, 'external', at(a), at(b), 0, count * meshStiffness(e, p.C_R), g.db1 / 2, g.db2 / 2, g.z1, ...
            count * overload(e, g.d2));
    end

    function planetary(number, s, sp, pr)
        % the sun-planet meshes sp and the planet-ring meshes pr of stage s
        g = sp.ref.g;
        [db, d] = deal([g.db1 g.db2], g.d1);
        if g.z1 ~= s.zs                     % gear 1 is the smaller one
            [db, d] = deal(fliplr(db), g.d2);
        end
        [sun, planets, carrier] = deal(at(['sun' number]), at(['planets' number]), at(['carrier' number]));
        add(['sun_mesh' number], 'sun', sun, planets, carrier, s.N * meshStiffness(sp, p.C_R), ...
            db(1) / 2, db(2) / 2, s.zs, s.N * overload(sp, d));
        g = pr.ref.g;
        add(['ring_mesh' number], 'ring', planets, 0, carrier, s.N * meshStiffness(pr, p.C_R), ...
            g.db1 / 2, g.db2 / 2, s.zp, s.N * overload(pr, g.d2));
    end
end

function k = meshStiffness(e, C_R)
% One mesh e along its line of action [N/m], with the gear blank factor C_R.
g = e.ref.g;
g.C_R = C_R;
s = gbd.calc.shared.meshStiffness(g, e.ref.r.Ft * e.f.KA * e.f.Kgam / e.b);
k = s.c_ga * e.b * 1e6;
end

function T = overload(e, d)
% The alternating torque [N·m] on the gear of the diameter d [mm] that one mesh e stands.
T = (e.f.KA - 1) * e.ref.r.Ft * d / 2000;
end

function k = shaftStiffness(G, x, L)
% The shaft x of shear modulus G [Pa] over the length L [mm], N·m/rad.
k = G * pi / 32 * (x.d_o^4 - x.d_i^4) * 1e-12 / (L / 1000);
end

function c = tables(rotors, links)
c = struct('rotors', chainTable('rotors', rotors), 'links', chainTable('links', links));
end
