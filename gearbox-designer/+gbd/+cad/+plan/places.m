function Q = places(res, sel, bolt)
%PLACES The parts of a design in their places, before gbd.cad.plan.finish numbers them.
%   Q = gbd.cad.plan.places(res, sel, bolt): res a gbd.run result with a design, sel the
%   selected bearings as gbd.cad.partPlan takes them, bolt thread and class of the bolts of
%   the housing joint (gbd.cad.plan.jointBolt); [] or left out for none and for M6 8.8. Q is
%   the output of gbd.cad.plan.m0 to m4 with the field prop_flange (gbd.cad.plan.propFlange),
%   what the propeller asks of the flange of its shaft.
%   Error gbd:cad:arch for an architecture without a part plan.

if nargin < 2
    sel = [];
end
if nargin < 3
    bolt = [];
end
L = res.R.best;
in = res.R.in;
plan = struct('M0', @gbd.cad.plan.m0, 'M1', @gbd.cad.plan.m1, 'M2', @gbd.cad.plan.m2, 'M3', @gbd.cad.plan.m3, ...
    'M4', @gbd.cad.plan.m4);
if ~isfield(plan, char(res.arch))
    error('gbd:cad:arch', '%s', strjoin(gbd.calc.shared.say('cadplan_no_arch', char(res.arch)), ' / '));
end
holds = @(d) gbd.cad.plan.flangeNose(in, L.prop.sh.d_o, L.prop.sh.d_i, d) == d;
in.prop_flange = gbd.cad.plan.propFlange(res.params, L.prop.sh.d_o, struct('T', in.K_over * in.T_prop, ...
    'M', gbd.arch.layout.limitMoment(in) + in.nz_gyro * in.m_prop * in.g * in.prop_overhang / 1000, ...
    'F', in.thrust, 'sy', in.shaft_sy, 'T0', in.T_prop, 'su', in.shaft_su, 'holds', holds));
in.joint_bolt = bolt;
Q = plan.(char(res.arch))(L, in, sel);
Q.prop_flange = in.prop_flange;
end
