function K = diaphragms(K, L, in, room, tc)
%DIAPHRAGMS The coupling with two thin diaphragms in the place of the crowned spline coupling.
%   K = gbd.cad.plan.diaphragms(K, L, in, room, tc): K the coupling of gbd.cad.plan.coupling with crowned
%   splines, L the design, in its inputs, room [mm] the radius that is free round it, inside the housing
%   and on the plate of the carrier, tc how high the front plate of the carrier stands under the rim. The new K keeps the ends of the
%   old one along z, so that nothing else moves.
%
%   The front plate of the carrier and a flange on the propeller shaft each hold the rim of a
%   disc. The flange has a hub that sits on the spline at the end of that shaft and reaches back
%   into the coupling. The discs reach inwards to a short tube that joins them. The torque runs through the
%   first disc into the tube and through the second one out again. Each disc takes the tilt by
%   flexing, so nothing slides, nothing wears, and only a small moment goes on to the carrier.
%   The General Motors gearbox of 1987 keeps the propeller's bending away from its gears with such
%   a diaphragm (NASA CR-179625, pages 38 and 69 of the file).
%   The tube stands running_clearance outside the hub, whose wall is a quarter of the radius of
%   the shaft. The discs reach as far out as the room allows, at most to twice the radius of
%   the tube, and thin out with 1/r². Their thickness is the least one with which
%     the shear of the short-time torque stays below the yield strength over sqrt(3) and 1.5,
%     the disc does not buckle under it, with the same 1.5: tau_cr = 8.98 pi² E/(12 (1 - nu²)) (t/w)²,
%     the long plate with held edges, w its width and t its thickness at the rim,
%     and which is at least 0.8 mm at the rim (assumption: what can be made).
%   How far a disc may tilt, and whether every part of the coupling holds: gbd.calc.housingfea.discChecks.
%   Close-fitting bolts of class 10.9 hold each rim, as many as pass the short-time torque in shear
%   with the margin 1.5, at least eight, in a number that leaves the same gap at every planet and between
%   two of them: there the oil drillings of the plate go through (gbd.cad.oil.system).
%   Fields besides those of the old K: type 'diaphragm', k [N m/rad] of one disc, angle [rad] it
%   may take, t_disc [hub rim], r [tube rim] of the disc, tube [inner outer] radius, rim_R and
%   rim_t the outer radius and the thickness of the rims, hub_R and flange_t of the flange on the
%   shaft, z1 and z2 the middle planes of the discs, bolts (n, thread, circle and
%   grip, what they go through at the shaft and at the carrier), tau and tau_cr [MPa], shift [mm] along the axis,
%   disc, the stresses of gbd.calc.housingfea.diaphragm, checks, ok, and why, the ids of what does not hold
%   (gbd.calc.housingfea.partNames).

c0 = gbd.cad.rule('running_clearance');
d = L.prop.sh.d_o;
ends = [K.z0, K.shaft(2)];
hub = K.D_out / 2;                                   % round the teeth on the shaft (gbd.cad.plan.splineHub)
inner = hub + c0;
c = inner + 5;                                       % the tube, 5 mm thick (assumption)
rim = 12;                                            % for the bolts of the rim (assumption)
a = min(2 * c, room - c0 - rim);
T = in.K_over * in.T_prop;
margin = gbd.audit.limit('joint_yield', 'L');
tau = in.shaft_sy / sqrt(3) / margin;
E = in.shaft_E;
t_min = 0.8;
t = max(T * 1000 / (2 * pi * c^2 * tau), t_min * (a / c)^2);
for k = 1:200
    tau_T = T * 1000 / (2 * pi * c^2 * t);
    cr = 8.98 * pi^2 * E / (12 * (1 - 0.3^2)) * (t * (c / a)^2 / (a - c))^2;
    if cr >= margin * tau_T
        break
    end
    t = t * 1.02;
end
D = gbd.calc.housingfea.diaphragm(T, c, a, struct('tau', T * 1000 / (2 * pi * c^2 * t), 't_min', t_min));
[K.type, K.part] = deal('diaphragm', 'coupling_disc');
K.on = 'coupling_hub';
K.k = D.k;
K.t_disc = D.t;
K.r = [c a];
K.tube = [inner c];
K.rim_R = a + rim;
K.hub_R = hub;
K.tau = D.tau;
[K.disc, K.tau_cr, K.shift] = deal(D, cr, 0.5);        % the shift: assumption
[K.rim_t, K.flange_t] = deal(8, 6);                  % assumption
[K.z1, K.z2] = deal(ends(1) + tc + K.rim_t / 2, ends(2) - K.flange_t - K.rim_t / 2);
[K.z_carrier, K.z_shaft, K.arm] = deal(K.z1, K.z2, K.z2 - K.z1);
[K.hub_L, K.sized] = deal(0, gbd.size.record());     % the carrier needs no hub
size_ = [6 8 10 12];                                 % mm
area = pi / 4 * size_.^2;
circle = 2 * a + rim;
n = max(8, ceil(2000 * T / circle ./ (area * 0.6 * 900 / margin)));
stage = {'t', 't2'};
stage = stage(isfield(L, stage));
if ~isempty(stage)
    N = L.(stage{end}).N;                            % the planets of the stage that drives the propeller
    n = ceil(n / (2 * N)) * 2 * N;
end
k = find(n .* size_ * 3 <= pi * circle, 1);          % three diameters apart
if isempty(k)
    k = numel(size_);
end
K.bolts = struct('n', n(k), 'thread', sprintf('M%d', size_(k)), 'circle', circle, 'grip', K.rim_t + [K.flange_t, tc]);
[K.checks, K.angle] = gbd.calc.housingfea.discChecks(K, in, in.n_prop);
why = {K.checks(~[K.checks.ok]).id};
if a <= 1.3 * c
    why{end + 1} = 'width';
end
if n(k) * size_(k) * 3 > pi * circle
    why{end + 1} = 'bolts';
end
K.why = unique(why, 'stable');
K.ok = isempty(why);
end
