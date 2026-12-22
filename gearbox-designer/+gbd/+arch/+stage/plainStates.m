function o = plainStates(o, F_gear, F_c, n_rel, D, in, k_lo)
%PLAINSTATES The loads and speeds at which the film of a plain planet bearing is checked.
%   o = gbd.arch.stage.plainStates(o, F_gear, F_c, n_rel, D, in)
%   o = gbd.arch.stage.plainStates(o, F_gear, F_c, n_rel, D, in, k_lo)
%
%   o are the options of gbd.arch.stage.plainPlanet, F_gear and F_c the gear load and the
%   centrifugal load of the planet at its rated speed n_rel [N, rpm], D the bore [mm] and
%   in the legacy-form inputs (in.K_over, in.overspeed). A state at k times the rated
%   speed has the centrifugal load k^2 F_c. o comes back with
%     F_st, n_st   the transient states, at in.K_over times the gear load: from the running
%                  speed (k = 1) to the overspeed (k = in.overspeed), both ends and just
%                  above every step of the film limit between them
%                  (gbd.calc.plainbearing.filmSteps)
%     F_lo, n_lo   [] for a stage that runs at its rated speed only. k_lo (1 by default) is
%                  the lowest speed of a stage sized once for several speeds, as a share of
%                  the rated one, the highest: then the running states at the gear load from
%                  k_lo on, k_lo and just above every step below the rated speed; the
%                  transient states start at k_lo too

if nargin < 7
    k_lo = 1;
end
U = pi * D / 60000 * n_rel;
steps = @(to) gbd.calc.plainbearing.filmSteps(k_lo * U, to * U) / U;
k = [k_lo, steps(in.overspeed), in.overspeed];
o.F_st = hypot(in.K_over * F_gear, k.^2 * F_c);
o.n_st = k * n_rel;
[o.F_lo, o.n_lo] = deal([]);
if k_lo < 1
    k = [k_lo, steps(1)];
    o.F_lo = hypot(F_gear, k.^2 * F_c);
    o.n_lo = k * n_rel;
end
end
