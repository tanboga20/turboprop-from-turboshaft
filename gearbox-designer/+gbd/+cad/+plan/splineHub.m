function H = splineHub(T, S, L, room)
%SPLINEHUB The outer diameter of a hub round the teeth of a spline, from its strength.
%   H = gbd.cad.plan.splineHub(T, S, L, room): the torque T [N m] at the short-time load, the
%   teeth S (module m [mm], z), their load-bearing length L and the largest diameter room that has
%   space for the hub [mm], Inf where nothing limits it. H has the fields
%     least    the least whole millimetre at which the tension at the root of the teeth and the
%              torsion hold (gbd.calc.shafthub.splineHub), limits those of the shaft-hub page
%     D        the diameter of the hub: at least least, and rule('rim_modules') modules of
%              steel round the teeth, as in the other toothed parts, where there is room for them
%     L        the length: L, or the least whole millimetre more at which least has room. The
%              tension goes with 1/L, the torsion does not. At most the pitch diameter: over
%              a longer spline the load no longer spreads (assumption of the app)
%     sigma, sigma_all, tau, tau_all   the two stresses at D and L and their limits [MPa];
%              sigma_0, the tension at D and the length of the call
%     room, ok whether least has room
%   The fit of the teeth has clearance and centres on their flanks, so no fit pressure adds to these.

in = gbd.calc.shared.standard('shafthub');
g = gbd.calc.shafthub.spline(S.m, S.z, in.spline_root, in.esv_mm);
[all, twist] = deal(in.sigt_MPa, in.sigt_MPa / sqrt(3));
D = floor(g.D_ei) + 1:3 * ceil(g.D_ei);
[L0, longest] = deal(L, max(L, floor(g.D)));
while true
    h = gbd.calc.shafthub.splineHub(T, g, L, D);
    least = D(find(h.sigma_t <= all & h.tau_h <= twist, 1));
    fits = ~isempty(least) && least <= room;
    if fits || L >= longest || ~any(h.tau_h <= twist & D <= room)
        break                                        % it fits, or no length helps
    end
    L = min(floor(L) + 1, longest);
end
if isempty(least)
    least = NaN;
end
H = struct('least', least, 'D', max(least, min(ceil(g.D_ei + 2 * gbd.cad.rule('rim_modules') * S.m), floor(room))), ...
    'L', L, 'sigma', NaN, 'sigma_all', all, 'tau', NaN, 'tau_all', twist, 'room', room, 'ok', fits);
h = gbd.calc.shafthub.splineHub(T, g, L, H.D);
[H.sigma, H.tau] = deal(h.sigma_t, h.tau_h);
H.sigma_0 = gbd.calc.shafthub.splineHub(T, g, L0, H.D).sigma_t;
end
