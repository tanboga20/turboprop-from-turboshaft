function P = propEnd(d, in, r, d_i, F_a)
%PROPEND What the end of a propeller shaft hangs on it: bearings, flange, shoulder, spline.
%   P = gbd.arch.layout.propEnd(d, in, r): d is the outer diameter of the shaft [mm], one number
%   or an array, in the inputs of the calculation (gbd.arch.baseInputs) and r
%   gbd.arch.layout.drawnRules.
%   P = gbd.arch.layout.propEnd(d, in, r, d_i, F_a): the bores d_i [mm], in.shaft_bore times d where
%   left out or empty, and the axial force F_a [N] of a gear on the shaft at limit load, 0 where
%   left out. P has the fields, each as large as d,
%     d, d_i     the diameters of the shaft [mm]
%     D, B, B_qj, bearings   outer diameter and widths of its bearings [mm] and the steel of the
%                three [mm^3]
%     lined      their liners (gbd.arch.layout.lined), in a cell
%     D_nose     outer diameter of the nose of the housing [mm]
%     collar, flange   their volumes [mm^3]; the flange is that of the propeller
%                (gbd.cad.plan.endFlange), less its holes and what the shaft loses before it
%     gap, t     what lies between the bearing and the flange, and its thickness [mm]
%     step, ring, screws, cast   what holds the liner of the outer bearings against the thrust
%                (gbd.arch.layout.pushed): the step along the axis [mm], the volumes of the ring and
%                of its screws, and what the housing gets for them [mm^3]
%     K, spline, hub   the length of the spline of the coupling [mm], the spline
%                (gbd.cad.plan.crownedSpline) and its hubs (gbd.cad.plan.hubNeed), in cells
%   NaN throughout where d is not finite.

if nargin < 4 || isempty(d_i)
    d_i = in.shaft_bore * d;
end
if isscalar(d)
    P = one(d, d_i, in, r);
    if nargin > 4 && F_a > 0
        P = held(P, in.thrust + F_a, in, r);
    end
    return
end
[own, first, at] = unique(d);
for k = numel(own):-1:1
    Q(k) = one(own(k), d_i(first(k)), in, r);
end
P = struct();
for f = reshape(fieldnames(Q), 1, [])
    x = [Q.(f{1})];
    P.(f{1}) = reshape(x(at), size(d));
end
end

function P = one(d, d_i, in, r)
% One diameter. The end hangs only on it and on the inputs of the run, so the ends found are kept:
% the weighing tries the same diameters for one design after the other.
persistent known
names = {'d', 'd_i', 'D', 'B', 'B_qj', 'bearings', 'lined', 'D_nose', 'collar', 'pattern', 'flange', 't', 'K', 'spline', ...
    'hub', 'gap', 'step', 'ring', 'screws', 'cast', 'D_pad', 'L_pad'};
if ~isfinite(d)
    P = cell2struct(repmat({NaN}, numel(names), 1), names);
    [P.pattern, P.spline, P.hub] = deal({[]});
    P.lined = {gbd.arch.layout.lined(NaN, NaN, NaN, NaN, r)};
    return
end
key = [d, d_i, in.T_prop, in.K_over, gbd.arch.layout.limitMoment(in), in.nz_gyro, in.m_prop, in.g, in.prop_overhang, ...
    in.thrust, in.shaft_sy, in.shaft_su, in.M_1P, NaN(1, 3)];
params = struct();
if isfield(in, 'propeller')
    key(end - 2:end) = in.propeller;
    params = struct('D_prop_m', in.propeller(1), 'prop_mass_kg', in.propeller(2), 'prop_blades', in.propeller(3));
end
key = [char(typecast(key, 'uint16')), gbd.mat.of(in, 'housing')];      % the screws hold in this alloy
if isempty(known) || known.Count >= 2000
    known = containers.Map();
elseif isKey(known, key)
    P = known(key);
    return
end
F = gbd.cad.plan.endFlange(params, in, d, d_i);
[P.d, P.d_i] = deal(d, d_i);
P.D = r.bearing_D_slope * d + r.bearing_D_offset;
P.B = r.bearing_B_ratio * P.D;
P.B_qj = r.bearing_kB_qj * P.B;
P.bearings = r.bearing_fill * pi / 4 * (P.D^2 - d^2) * (2 * P.B + P.B_qj);
P.lined = {gbd.arch.layout.lined(d, P.D, P.B_qj, P.B, r)};
P.D_nose = P.lined{1}.D_o + 2 * r.running_clearance + 2 * r.housing_wall;
h = r.shoulder_ratio * (P.D - d) / 2;
P.collar = pi / 4 * ((d + 2 * h)^2 - d^2) * h;
P.pattern = {F};
holes = [F.holes; F.dowel_holes];
P.flange = (pi / 4 * (F.d^2 - d^2) - pi / 4 * sum(holes(:, 3).^2)) * F.t - pi / 4 * (d^2 - F.nose^2) * F.gap;
P.t = F.t;
K = gbd.cad.plan.crownedSpline(d, d_i, in.T_prop, in.K_over);
[P.K, P.spline, P.hub] = deal(K.L, {K}, {gbd.cad.plan.hubNeed(K.T_over, K)});
P = orderfields(held(P, in.thrust, in, r), names);
known(key) = P;
end

function P = held(P, thrust, in, r)
% What the axial load asks of the end: the step and the ring of the liner, and the place of the
% flange before the ring and the heads of its screws (gbd.cad.plan.propShaft).
[~, M] = gbd.arch.layout.propMoments(in);
h = gbd.arch.layout.pushed(P.d, P.D, P.lined{1}.D_o, 1, struct('P', thrust, 'M', M, 'way', 1), r);
[F, c, circle] = deal(P.pattern{1}, r.running_clearance, @(D) pi / 4 * D^2);
heads = Inf;                                   % from the axis to the heads of the propeller bolts
if ~isempty(F.holes)
    heads = (F.circle - r.prop_bolt_head * F.d_bolt) / 2;
end
P.gap = F.gap;
if h.front > 0 && heads < h.D_ring / 2 + c
    P.gap = P.gap + h.front;
elseif h.front > 0
    P.gap = max(P.gap, h.front + c);
end
collar = r.shoulder_ratio * (P.D - P.d) / 2;
if heads < P.d / 2 + collar + c
    P.gap = P.gap + collar;                    % the heads of the bolts clear the shoulder
end
[P.step, P.ring, P.screws, P.D_pad, P.L_pad] = deal(h.t, h.ring, h.screws, h.D_pad, h.L_pad);
P.cast = (circle(P.D_nose - 2 * r.housing_wall) - circle(h.D_step)) * h.t * (h.t > 0) ...
    + max(circle(h.D_pad) - circle(P.D_nose), 0) * h.L_pad - h.taps;
end
