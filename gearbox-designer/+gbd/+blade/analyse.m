function R = analyse(B, op)
%ANALYSE Thrust, torque and power of a propeller blade at one flight point.
%   R = gbd.blade.analyse(B, op)
%   B: the blade: .family, .blades, .D [m] and over the stations .r [m], .c [m], .beta [deg]
%      at the reference setting, .tc, .cld (see gbd.blade.form, gbd.blade.design).
%   op: .V [m/s], .rpm, .rho [kg/m³], .a [m/s] speed of sound, .mu [Pa·s], .turn [deg]: what
%      the whole blade is turned by from its reference setting. .turn may be a row of
%      angles: then every value of R has one column per angle.
%   R: .T [N] .Q [N·m] .P [W] .J .CT .CP .eta .tipMach, over the stations .cl .cd .alpha .M
%      .W [m/s] .dT [N/m] .dQ [N·m/m] .out (outside the section data) and .outShare, the share
%      of the thrust that such stations give.
%
%   Blade element and vortex theory: M. Drela, QPROP Formulation, MIT 2006, eqs. (17) to (32):
%   at each radius the angle psi gives the velocities, the swirl gives the circulation with
%   Prandtl's tip loss, and the section's lift must give the same circulation. Solved for psi
%   by halving, so it also works on the standing aircraft (V = 0). No induced speed from a
%   body; the shank inside the first station carries nothing.

r = B.r(:);
c = B.c(:);
n = numel(op.turn);
Om = op.rpm * pi / 30;
R0 = B.D / 2;
Ua = op.V;
Ut = Om * r;
U = hypot(Ua, Ut);
beta = B.beta(:) + op.turn(:)';
lo = repmat(atan2(Ua, Ut), 1, n);
[~, cl0] = residual(lo);
hi = repmat(pi / 2, numel(r), n);
down = cl0 < 0;
hi(down) = -lo(down);                               % there the air stands still; a false root lies beyond
for k = 1:26
    mid = (lo + hi) / 2;
    v = residual(mid);
    left = (v < 0) ~= down;                         % still on the undisturbed side
    lo(left) = mid(left);
    hi(~left) = mid(~left);
end
[~, cl, cd, al, W, phi, M, out] = residual((lo + hi) / 2);
q = 0.5 * op.rho * W.^2 .* c * B.blades;
dT = q .* (cl .* cos(phi) - cd .* sin(phi));
dQ = q .* (cl .* sin(phi) + cd .* cos(phi)) .* r;
R.T = trapz(r, dT);
R.Q = trapz(r, dQ);
R.P = R.Q * Om;
R.turn = op.turn(:)';
rev = op.rpm / 60;
R.J = op.V / (rev * B.D);
R.CT = R.T / (op.rho * rev^2 * B.D^4);
R.CP = R.P / (op.rho * rev^3 * B.D^5);
R.eta = R.T * op.V ./ R.P;
R.tipMach = hypot(op.V, Om * R0) / op.a;
R.cl = cl; R.cd = cd; R.alpha = al; R.M = M; R.W = W; R.dT = dT; R.dQ = dQ; R.out = out;
R.outShare = trapz(r, abs(dT) .* out) ./ max(trapz(r, abs(dT)), eps);

    function [v, cl, cd, al, W, phi, M, out] = residual(psi)
        Wa = 0.5 * Ua + 0.5 * U .* sin(psi);
        Wt = 0.5 * Ut + 0.5 * U .* cos(psi);
        phi = atan2(Wa, Wt);
        al = beta - phi * 180 / pi;
        W = hypot(Wa, Wt);
        M = W / op.a;
        [cl, cd, out] = gbd.blade.section(B.family, B.tc(:), B.cld(:), al, M, ...
            op.rho * W .* c / op.mu, c ./ r);
        lw = r / R0 .* abs(Wa) ./ max(Wt, 1e-6);
        f = B.blades / 2 * (1 - r / R0) ./ max(lw, 1e-6);
        F = 2 / pi * acos(min(exp(-max(f, 1e-4)), 1));
        vt = Ut - Wt;
        Gam = vt * 4 * pi .* r / B.blades .* F .* sqrt(1 + (4 * lw * R0 ./ (pi * B.blades * r)).^2);
        v = Gam - 0.5 * W .* c .* cl;
    end
end
