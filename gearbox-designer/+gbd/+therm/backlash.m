function b = backlash(mesh, T, tol)
%BACKLASH The backlash of a gear pair at temperature.
%   b = gbd.therm.backlash(mesh, T, tol)
%     mesh   z1, z2, mn [mm], alpha_n, beta [deg], x1, x2, internal: the pair as
%            gbd.calc.stack.templates takes it, gear 2 the ring of an internal pair;
%            alpha_frame, alpha1, alpha2 [1/K]: expansion of the part that holds the two
%            axes and of the two gears. That part is the housing, and the carrier for the
%            meshes of a planet. Optional dD_ring [µm]: what its seat does to the diameter of
%            the ring (dD_in of gbd.therm.seat, negative: squeezed)
%     T      frame, gear1, gear2: their temperatures [°C], numbers or columns; for the gears
%            that of the body, which sets the size of the gear
%     tol    Es1, Ts1, Es2, Ts2, Aa, Fr1, Fr2 [µm]: tooth thickness, centre distance and
%            runouts as gbd.calc.stack.templates takes them; [] when they are not known
%   b has a row per temperature, all values in mm, normal to the teeth:
%     dj             the change of the backlash from 20 °C
%     j_min, j_max   the smallest and largest backlash, every tolerance at its worst; NaN
%                    without tol
%     j20            [smallest, largest] at 20 °C
%     terms          frame, gear1, gear2, ring: their parts of dj
%     kj, aw         the backlash per mm of centre distance and the centre distance
%     internal, alpha_n   as in mesh
%   Relation, from the working radii r_w:
%     external   dj = kj (a alpha_f dT_f - r_w1 alpha_1 dT_1 - r_w2 alpha_2 dT_2)
%     internal   dj = kj (r_w2 alpha_2 dT_2 + dD_ring/2 - a alpha_f dT_f - r_w1 alpha_1 dT_1)
%   with kj = 2 sin(alpha_wt) cos(beta_b) and dT from 20 °C. With one material and one
%   temperature the parts grow alike and dj is 0.
%   Left out: two gears of different temperature also have different pitches, p_n/2
%   (alpha_2 dT_2 - alpha_1 dT_1), 0.4 µm for a module of 2 mm and 10 K. The play of the
%   bearings is not counted, as the tooth force can press the axes together or apart.
%   Sources: B. Dengel, Gear Solutions / KHK-USA (gbd.calc.stack.templates); the tolerances by
%   gbd.calc.stack.chain (worst case).

T = columnsOf(T, {'frame', 'gear1', 'gear2'});
known = ~isempty(tol);
g = mesh;
for f = {'Es1', 'Ts1', 'Es2', 'Ts2', 'Aa', 'Fr1', 'Fr2'}
    g.(f{1}) = 0;
    if known
        g.(f{1}) = tol.(f{1});
    end
end
[chain, info] = gbd.calc.stack.templates('backlash', g);
S = gbd.calc.stack.chain(chain, struct('nMC', 1));

sense = 1 - 2 * mesh.internal;              % gear 2 pushes away outside, makes room inside
rw1 = info.aw * mesh.z1 / (mesh.z2 + sense * mesh.z1);
rw2 = info.aw * mesh.z2 / (mesh.z2 + sense * mesh.z1);
squeeze = 0;
if isfield(mesh, 'dD_ring') && ~isempty(mesh.dD_ring)
    squeeze = double(mesh.dD_ring(:)) / 2000;
end
none = zeros(size(T.frame));
b = struct('dj', none, 'j_min', none, 'j_max', none, 'j20', [NaN NaN], 'terms', struct( ...
    'frame', info.kj * sense * info.aw * mesh.alpha_frame * (T.frame - 20), ...
    'gear1', -info.kj * rw1 * mesh.alpha1 * (T.gear1 - 20), ...
    'gear2', -info.kj * sense * rw2 * mesh.alpha2 * (T.gear2 - 20), ...
    'ring', none + info.kj * mesh.internal * squeeze), 'kj', info.kj, 'aw', info.aw, ...
    'internal', logical(mesh.internal), 'alpha_n', mesh.alpha_n);
if known
    b.j20 = S.wc;
end
b.dj = b.terms.frame + b.terms.gear1 + b.terms.gear2 + b.terms.ring;
b.j_min = b.j20(1) + b.dj;
b.j_max = b.j20(2) + b.dj;
end
