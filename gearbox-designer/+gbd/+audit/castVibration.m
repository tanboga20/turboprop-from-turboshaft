function v = castVibration(in, sigma, f)
%CASTVIBRATION What the largest vibration an engine is accepted with does to a casting that is loaded already.
%   v = gbd.audit.castVibration(in, sigma, f): in are the inputs of the page of the housing, with E_MPa, rho_kgm3,
%   the amplitude Sa_MPa the casting bears for 10^7 cycles between zero and a peak, its tensile strength Rm_MPa,
%   the casting factor Cf and the safety Smin it needs; sigma is the steady stress [MPa], f are the frequencies
%   at which the running gearbox shakes the housing [Hz], [] for none. v has the fields
%     velocity   the largest vibration velocity a casing of an accepted engine has [mm/s]
%     amplitude  the stress amplitude of that velocity [MPa]
%     borne      the amplitude the casting bears about a mean of zero, for the whole life [MPa]
%     safety     by which the steady stress and that amplitude may grow together
%     allowed    the velocity at which the safety is in.Smin [mm/s], 0 when the steady stress leaves nothing
%     test       the same as the engine test measures it, a struct: f_Hz, the one of f at which an accepted engine
%                may move fastest; stands, the vibration the housing stands there, and limit, the largest one of
%                an accepted engine, both in unit, 'mm' peak to peak or, where the acceleration decides, 'g'.
%                Where the housing stands the limit at all of f, f_Hz is the frequency at which both limits meet:
%                there the vibration is fastest
%
%   Neither the forces of the running gearbox nor the stiffness of the engine's mounts are needed: how much a
%   casing may vibrate is measured on every engine before it is accepted, and the stress follows from the
%   velocity alone, whatever the frequency, the mode and the damping.
%     LIMIT     0.006 inch peak to peak and 20 g, the limits of engines so far (MIL-HDBK-1783B, Change 2,
%               A.4.13.1). A vibration within both is fastest where both are reached, sqrt(x a), at 255 Hz
%     C         sigma = C v sqrt(E rho), NASA-HDBK-7005 (2001), 8.2.1.1, Eq. (8.3a): 8 is on the safe side for
%               most shapes, with their stress concentrations; 4 would do for simple ones. It holds for the
%               bending of walls
%     MORE      the life in vibration is longer than the 10^7 cycles of the measured strength: 10^10 cycles are
%               11,000 hours at 255 Hz. Assumption of the app: a tenth less per tenfold number of cycles
%   Mean stress: the line of Goodman through the amplitude at R = 0 and the tensile strength, the latter with
%   the casting factor where the steady stress stands against it.

LIMIT = struct('peak', 0.5 * 0.006 * 25.4, 'a', 20 * 9806.65);      % mm, mm/s^2
C = 8;
MORE = 0.9 ^ 3;
v.velocity = sqrt(LIMIT.peak * LIMIT.a);
perSpeed = C * sqrt(in.E_MPa * 1e6 * in.rho_kgm3) * 1e-9;           % MPa per mm/s
v.amplitude = perSpeed * v.velocity;
Sa = MORE * in.Sa_MPa;
v.borne = Sa / (1 - Sa / in.Rm_MPa);
steady = in.Cf * sigma / in.Rm_MPa;
v.safety = 1 / (v.amplitude / v.borne + steady);
v.allowed = max(0, 1 / in.Smin - steady) * v.borne / perSpeed;
corner = sqrt(LIMIT.a / LIMIT.peak);                                % 2 pi f where both limits meet, 1/s
w = 2 * pi * reshape(f, 1, []);
[fastest, j] = max(min(w * LIMIT.peak, LIMIT.a ./ w));
if isempty(w) || fastest <= v.allowed
    w = corner;
else
    w = w(j);
end
v.test = struct('f_Hz', w / (2 * pi), 'stands', 2 * v.allowed / w, 'limit', 2 * LIMIT.peak, 'unit', 'mm');
if w >= corner
    [v.test.stands, v.test.limit, v.test.unit] = deal(w * v.allowed / 9806.65, LIMIT.a / 9806.65, 'g');
end
end
