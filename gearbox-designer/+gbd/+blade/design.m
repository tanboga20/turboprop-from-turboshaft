function B = design(in)
%DESIGN A propeller blade with the least induced loss for one flight point.
%   B = gbd.blade.design(in) with
%     .P [W] shaft power (or .T [N] thrust), .rpm, .D [m], .blades, .V [m/s], .rho [kg/m³],
%     .a [m/s], .mu [Pa·s], .cl lift coefficient of the sections at this point, one value or
%     one per station, .family 'naca16' or 'clarky',
%     .x stations r/R (default 0.2 to 0.995), .tc thickness ratio at them (default: that
%     of the blade 5868-9 of NACA TR 640, and where this blade is wider, no thicker than
%     that one at the same diameter, but at least 0.05: assumptions),
%     .dragToLift (optional) a given drag over lift instead of the section data, for examples.
%   B is a blade for gbd.blade.analyse, and .point holds the design point's .T .P .eta
%   .etaInduced (the same along the blade) .cl .cd .phi [deg] .Gamma [m²/s].
%
%   Betz: the induced loss of a given load is least when every radius has the same induced
%   efficiency V Wt / (omega r Wa). M. Drela, QPROP Formulation, MIT 2006, eqs. (77) to (80),
%   with the same velocities and the same tip loss as gbd.blade.analyse, so an analysis at
%   the design point gives the design point back.

if ~isfield(in, 'x'), in.x = 1 - 0.005 - 0.795 * (1 + cos(linspace(0, pi, 41)')) / 2; end
x = in.x(:);
if isfield(in, 'tc')
    ratio = @(c) in.tc(:) + 0 * c;
else
    F = gbd.blade.form("5868-9", in.D, in.blades);
    at = @(v) interp1(F.r / (in.D / 2), v, x, 'linear', 'extrap');
    [likeIt, thick] = deal(at(F.tc), at(F.tc .* F.c));
    ratio = @(c) min(likeIt, max(thick ./ c, 0.05));
end
R0 = in.D / 2;
r = x * R0;
Om = in.rpm * pi / 30;
Ut = Om * r;
cl = in.cl(:) + 0 * x;
cld = min(max(cl, 0.3), 0.5);
byPower = isfield(in, 'P') && ~isempty(in.P);

lo = 0.05;                                          % induced efficiency: more load at less
hi = 0.9999;
for k = 1:32
    e = (lo + hi) / 2;
    Q = load(e);
    if byPower, more = Q.P > in.P; else, more = Q.T > in.T; end
    if more, lo = e; else, hi = e; end
end
Q = load((lo + hi) / 2);

B = struct('id', 'own', 'family', in.family, 'blades', in.blades, 'D', in.D, 'r', r, ...
    'c', Q.c, 'beta', Q.phi + Q.alpha, 'tc', Q.tc, 'cld', cld);
B.point = struct('T', Q.T, 'P', Q.P, 'eta', Q.T * in.V / Q.P, 'etaInduced', e, 'cl', cl, ...
    'cd', Q.cd, 'phi', Q.phi, 'Gamma', Q.Gam, 'V', in.V, 'rpm', in.rpm);

    function Q = load(e)
        phi = atan2(in.V, e * Ut);                  % eq. (77)
        W = hypot(in.V, Ut) .* cos(phi - atan2(in.V, Ut));
        vt = Ut - W .* cos(phi);
        lw = x .* tan(phi);
        f = in.blades / 2 * (1 - x) ./ lw;
        F = 2 / pi * acos(min(exp(-f), 1));
        Gam = vt * 4 * pi .* r / in.blades .* F .* sqrt(1 + (4 * lw ./ (pi * in.blades * x)).^2);
        c = 2 * Gam ./ (W .* cl);
        tc = ratio(c);
        M = W / in.a;
        if isfield(in, 'dragToLift')
            cd = in.dragToLift(:) .* cl;
            al = 0 * r;
        else
            Re = in.rho * W .* c / in.mu;
            al = gbd.blade.angleFor(in.family, tc, cld, cl, M, Re);
            [~, cd] = gbd.blade.section(in.family, tc, cld, al, M, Re, c ./ r);
        end
        dT = in.rho * W .* Gam * in.blades .* (cos(phi) - cd ./ cl .* sin(phi));
        dQ = in.rho * W .* Gam * in.blades .* (sin(phi) + cd ./ cl .* cos(phi)) .* r;
        Q = struct('T', trapz(r, dT), 'P', trapz(r, dQ) * Om, 'c', c, 'tc', tc, 'cd', cd, 'alpha', al, ...
            'phi', phi * 180 / pi, 'Gam', Gam);
    end
end
