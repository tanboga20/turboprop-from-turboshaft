function J = jets(heat_W, n, kind, p)
%JETS The oil flow and the jets of one component from the heat it makes.
%   J = gbd.calc.lube.jets(heat_W, n, kind, p) for the heat heat_W [W] of n alike feeds:
%     'mesh'     a gear mesh with a jet on each side, the share p.into_mesh of its flow on
%                the into-mesh side and the rest out of mesh (a share of 0 has no jet)
%     'mesh1'    a gear mesh with one jet
%     'bearing'  a bearing with one jet
%     'spline'   a spline with one feed of p.Q_spline, whatever its heat
%   each with at least the flow p.Q_min.
%   p has the fields rho [kg/m³], cp [J/(kg K)] and dT [K], the temperature rise of the oil;
%   dp_jet [kPa], the pressure drop of a jet, and Cd [-], its discharge coefficient; d_min
%   and d_max [mm], the smallest and largest jet; into_mesh [-]; Q_min and Q_spline
%   [L/min], per feed. J has the fields
%     need    flow that carries the heat, heat/(rho cp dT), not below the smallest [L/min]
%     flow    flow the chosen jets pass [L/min]: more than need when a jet is raised to
%             d_min
%     jets    number of jets; a feed that would need more than d_max gets several
%     d       diameter of the largest of them [mm]
%     d_side  their diameters [mm] by side: into and out of mesh for a mesh, else one
%     n_side  the number of jets of one feed, by side
%     v       mean speed of the jet, Cd sqrt(2 dp/rho) [m/s]
%   Relations: the flow from the heat as in NASA TM-87096 (Townsend, 1985), which also
%   puts the bulk of the oil out of mesh; the orifice equation Q = Cd pi/4 d²
%   sqrt(2 dp/rho). The sizing rules are those of the earlier project
%   (calc/lubrication/lb_flows.m).

v = p.Cd * sqrt(2 * p.dp_jet * 1000 / p.rho);
flowOf = @(d) pi / 4 * (d * 1e-3)^2 * v * 6e4;              % L/min through a jet of d [mm]
diameterOf = @(q) sqrt(4 * q / 6e4 / (pi * v)) * 1e3;       % jet [mm] for q [L/min]
need = heat_W / (p.rho * p.cp * p.dT) * 6e4;
shares = 1;
switch kind
    case 'mesh'
        shares = [p.into_mesh, 1 - p.into_mesh];
    case {'mesh1', 'bearing'}
    case 'spline'
        need = n * p.Q_spline;
    otherwise
        error('gbd:calc:lube', 'Unknown kind of feed ''%s''.', kind);
end
need = max(need, n * p.Q_min);
J = struct('need', need, 'flow', 0, 'jets', 0, 'd', 0, 'd_side', zeros(size(shares)), ...
    'n_side', zeros(size(shares)), 'v', v);
for k = find(shares > 0)
    q = need * shares(k) / n;
    m = 1;
    if diameterOf(q) > p.d_max
        m = ceil((diameterOf(q) / p.d_max)^2);
    end
    d = max(diameterOf(q / m), p.d_min);
    J.flow = J.flow + n * m * flowOf(d);
    J.jets = J.jets + n * m;
    J.d_side(k) = d;
    J.n_side(k) = m;
end
J.d = max(J.d_side);
end
