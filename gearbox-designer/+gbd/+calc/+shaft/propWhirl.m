function r = propWhirl(res)
%PROPWHIRL The critical speeds of a design's propeller shaft with a propeller that tilts.
%   r = gbd.calc.shaft.propWhirl(res) for a gbd.run result res with a design. The trace's
%   n_crit,prop takes the propeller as a point; here it is a turning disc as well
%   (gbd.calc.shaft.whirl). r has the fields, all speeds in rpm
%     n_fwd    the critical speed of the whirl in the direction of the shaft
%     n_bwd    that of the whirl against it
%     n        the speed of the propeller, n_max its highest continuous speed
%     n_lim    the least n_fwd: the margin of the design on n_max (in.ncr_margin)
%     away     how far n_bwd lies outside n ... n_max [%] of the nearer end, 0 within
%     label_tr, label_en  the name of the shaft
%     missing  true without the mass or the moment of inertia of the propeller; the critical
%              speeds and away are then NaN
%
%   The model: the shaft with its section all along, on the two roller bearings of the design,
%   both rigid; the propeller at its overhang with half its polar moment of inertia about a
%   diameter (a flat body: the polar moment is the sum of the two about the diameters, alike
%   for three blades and more); a gear on the shaft (M0, M3) as a point at mid-span, its own
%   inertia left out next to that of the propeller. Poisson's ratio 0.3, that of steel: it acts
%   on the shear only.

P = gbd.arch.parts(res);
p = P.shafts(strcmp({P.shafts.key}, 'prop'));
in = p.in;
r = struct('n_fwd', NaN, 'n_bwd', NaN, 'n', p.n, 'n_max', in.n_cont_max * p.n, 'n_lim', p.ref.n_lim, ...
    'away', NaN, 'label_tr', p.label_tr, 'label_en', p.label_en, 'missing', ~(in.m_prop > 0 && in.Ip_prop > 0));
if r.missing
    return
end
a = p.crit.a;
L = p.crit.L;
% gbd.arch.parts keeps the gear as its share of the overhung mass
m_gear = (p.crit.m_d - in.m_prop) * 16 * a^2 * (L + a) / L^3;
discs = [L + a, in.m_prop, in.Ip_prop / 2, in.Ip_prop];
if m_gear > 1e-6
    discs = [L / 2, m_gear, 0, 0; discs];
end
[r.n_fwd, r.n_bwd] = gbd.calc.shaft.whirl(struct('x', [0, L + a], 'd_o', p.d_o, 'd_i', p.d_i, 'E', in.shaft_E, ...
    'nu', 0.3, 'rho', gbd.mat.rho(in, 'shaft'), 'discs', discs, 'supports', [0, Inf; L, Inf]));
r.away = 100 * max([0, 1 - r.n_bwd / r.n, r.n_bwd / r.n_max - 1]);
end
