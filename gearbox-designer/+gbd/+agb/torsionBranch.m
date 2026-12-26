function b = torsionBranch(res, G, C_R)
%TORSIONBRANCH The accessory gearbox of a design as a branch of its torsion chain.
%   b = gbd.agb.torsionBranch(res, G, C_R) for a design with an accessory gearbox (res.agb of
%   gbd.agb.run), the shear modulus G [Pa] and the gear blank factor C_R of the mesh stiffness
%   gives what gbd.calc.torsion.designChain adds to the chain of the reducer:
%     host     the rotor of that chain the take-off turns with
%     rotors   rows {name, J}: 'agb_drive', 'agb_<k>' the shaft of accessory k, 'agb_i<j>' that
%              of an idler, each with its gears [kg·m²]; 'agb_acc_<k>' accessory k itself where
%              its inertia is known (res.agb.J)
%     links    rows {name, kind, i, j, carrier, k, rb_i, rb_j, z_i, Ta} as designChain has them,
%              Ta of a shaft NaN: its fatigue under this torque is not calculated here;
%              i and j are rows of rotors, 0 the host
%     open     numbers of the accessories without a known inertia: their branch ends at the pad
%   The gears are rings of the mass they have in the design, filled from the rim inwards. The
%   meshes have the stiffness of ISO 6336-1 (gbd.calc.shared.meshStiffness) at the force they
%   carry. The link to the reducer is the quill, over its two splines and 30 mm between them,
%   or, for a gear on the shaft of the reducer or on a sleeve, that shaft from the middle of its
%   span to the drive gear. The quill of an accessory is its neck, as long as it is thick, and a
%   bar of 40 mm. The own inertia of the shafts is left out: it is small beside the gears. The
%   lengths are assumptions of the app.

B = res.agb;
r = gbd.agb.rules();
rho = res.R.in.rho_steel;
W = B.W;
b = struct('host', hostOf(res.arch, B.takeoff), 'rotors', {cell(0, 2)}, 'links', {cell(0, 10)}, 'open', find(isnan(B.J)));
nS = numel(W.shafts);
for j = 1:nS
    J = 0;
    for g = W.gears([W.gears.shaft] == j)
        d = g.z * g.mn;
        m = gearMass(d, g.b, r, rho);
        fill = m / (rho * pi / 4 * d^2 * g.b);
        J = J + m * (d / 2000)^2 * (2 - fill) / 2;
    end
    if J == 0                               % an accessory on the end of the take-off shaft alone
        s = W.shafts(j);
        J = rho * pi / 32 * s.d^4 * B.depth * 1e-6;
    end
    b.rotors(end + 1, :) = {['agb_' nameOf(W.shafts(j))], J};
end

if isempty(B.quill)                         % the shaft of the reducer from its middle to the gear
    P = gbd.arch.parts(res);
    s = P.shafts(strcmp({P.shafts.key}, B.takeoff.part));
    k = twist(G, s.d_o, s.d_i, s.crit.L / 2 + 2 * r.wall + B.planes.x(1));
else
    k = twist(G, B.quill.D_ie, 0, B.quill.L + B.quill.big.L + 30);
end
b.links(end + 1, :) = {'agb_main', 'shaft', 0, 1, 0, k, 0, 0, 0, NaN};
for j = 1:numel(B.meshes)
    e = B.meshes(j);
    g = e.s.g;
    g.C_R = C_R;
    K = B.meshes(j).s.r.Ft * res.R.in.f.KA / e.s.b;
    c = gbd.calc.shared.meshStiffness(g, K);
    b.links(end + 1, :) = {sprintf('agb_mesh_%d', j), 'external', e.shafts(1), e.shafts(2), 0, ...
        c.c_ga * e.s.b * 1e6, g.db1 / 2, g.db2 / 2, g.z1, (res.R.in.f.KA - 1) * e.s.r.Ft * g.d2 / 2000};
end
for k = find(~isnan(B.J))
    q = B.duties(k).q;
    s = find([W.shafts.acc] == k, 1);
    n = size(b.rotors, 1) + 1;
    b.rotors(n, :) = {sprintf('agb_acc_%d', k), B.J(k)};
    soft = 1 / twist(G, q.neck.d, 0, q.neck.d) + 1 / twist(G, q.d_body, 0, 40);
    b.links(end + 1, :) = {sprintf('agb_quill_%d', k), 'shaft', s, n, 0, 1 / soft, 0, 0, 0, NaN};
end
end

function k = twist(G, d_o, d_i, L)
% A shaft of the length L [mm] in torsion [N·m/rad].
k = G * pi / 32 * (d_o^4 - d_i^4) * 1e-12 / (L / 1000);
end

function s = nameOf(w)
s = 'drive';
if startsWith(w.name, 'idler_')
    s = ['i' extractAfter(w.name, 'idler_')];
elseif ~strcmp(w.name, 'drive')
    s = sprintf('%d', w.acc);
end
end

function h = hostOf(arch, t)
% The rotor of the reducer's chain that the take-off turns with.
switch t.id
    case 'in'
        h = 'pinion';
        if t.floating
            h = 'coupling';
        end
    case 'mid'
        h = 'gear';
    case {'idler_a', 'idler_b'}
        h = 'idler_gears';
    otherwise
        h = struct('M0', 'gear', 'M3', 'gear', 'M2', 'carrier2', 'M4', 'carrier').(arch);
end
end
