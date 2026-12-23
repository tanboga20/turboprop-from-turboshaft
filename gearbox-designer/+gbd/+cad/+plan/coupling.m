function K = coupling(L, in, z0, tc)
%COUPLING The crowned spline coupling between the last planet carrier and the propeller shaft.
%   K = gbd.cad.plan.coupling(L, in, z0, tc): L the design, in its inputs, z0 [mm] the inner
%   face of the front plate of the carrier in the frame of the assembly and tc its thickness.
%
%   The propeller bends the housing, and the propeller shaft tilts with its bearings. A
%   carrier fixed on that shaft would tilt its planets in the ring. So a short hollow shaft
%   stands between the two. Its rear end carries crowned teeth in the hub of the carrier, its
%   front end is a mouth over the crowned teeth of the propeller shaft. Two such joints one
%   behind the other let the shaft tilt and move sideways; the carrier centres itself
%   between the sun and the ring.
%   Along z: the rear teeth from z0 on, as long as the torque needs
%   (gbd.cad.plan.crownedSpline) and at least to rule('coupling_hub_min') ahead of the plate,
%   and longer where the hub of the carrier has to be thin to stay between the holes of the
%   planet pins (gbd.cad.plan.splineHub);
%   running_clearance; the bottom of the mouth, as thick as its wall; running_clearance; the
%   front teeth, as long as the rear ones, where the propeller shaft begins. The inner
%   bearing of that shaft stands running_clearance ahead of the mouth.
%   K has the fields of gbd.cad.plan.crownedSpline and
%     type       'coupling', and part, its id
%     z0         the rear end; z_carrier and z_shaft, the middles of the two joints; arm,
%                the distance between them
%     shaft      [z0 z1] of the teeth on the propeller shaft
%     hub_L      the length of the hub of the carrier ahead of its plate
%     hub        that hub, of gbd.cad.plan.splineHub: D is its outer diameter
%     from       the first place of the inner bearing
%     D_out, t   outer diameter and wall of the mouth: coupling_outer_ratio d, or what the
%                strength of its toothed end needs where that is more
%     sized      the hub in the list of the sizes the app has set (gbd.size.record), empty when
%                a hub of hub_ratio d has room
%   gbd.cad.part.coupling builds the part from it.

c = gbd.cad.rule('running_clearance');
d = L.prop.sh.d_o;
K = gbd.cad.plan.crownedSpline(d, L.prop.sh.d_i, in.T_prop, in.K_over);
last = L.(char(intersect({'s', 's2'}, fieldnames(L))));        % the stage that drives the propeller
L0 = max(K.L, tc + gbd.cad.rule('coupling_hub_min'));
hub = gbd.cad.plan.splineHub(K.T_over, K, L0, gbd.cad.plan.hubRoom(last));
K = gbd.cad.plan.crowned(K, hub.L);
K.hub = hub;
carrier = 'carrier';
if isfield(L, 't2')                         % two planetary stages
    carrier = 'carrier2';
end
K.sized = gbd.cad.plan.hubSized(carrier, d, L0, hub);
K.type = 'coupling';
K.part = 'coupling';
mouth = gbd.cad.plan.splineHub(K.T_over, K, K.L, Inf);
K.D_out = max(gbd.cad.rule('coupling_outer_ratio') * d, mouth.least);
K.t = (K.D_out - d) / 2;
K.z0 = z0;
K.arm = K.L + 2 * c + K.t;
K.shaft = z0 + K.arm + [0, K.L];
K.z_carrier = z0 + K.L / 2;
K.z_shaft = K.z_carrier + K.arm;
K.hub_L = K.L - tc;
K.from = K.shaft(2) + c;
end
