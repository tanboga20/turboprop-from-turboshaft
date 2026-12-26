function Q = places(res, sel, bolt, choice, lined)
%PLACES The parts of a design in their places, before gbd.cad.plan.finish numbers them.
%   Q = gbd.cad.plan.places(res, sel, bolt, choice, lined): res a gbd.run result with a design, sel the
%   selected bearings as gbd.cad.partPlan takes them, bolt thread and class of the bolts of
%   the housing joint (gbd.cad.plan.jointBolt); [] or left out for none and for M6 8.8.
%   choice: a struct with the fields wall_mm, walls, ribs, mount, coupling and carriers of the options of
%   gbd.cad.partPlan, [] for its defaults. lined
%   false for bearings that sit in the housing itself (true when left out). Q is
%   the output of gbd.cad.plan.m0 to m4 with the field prop_flange (gbd.cad.plan.propFlange),
%   what the propeller asks of the flange of its shaft.
%   Error gbd:cad:arch for an architecture without a part plan.

if nargin < 2
    sel = [];
end
if nargin < 3
    bolt = [];
end
if nargin < 4
    choice = [];
end
if nargin < 5
    lined = true;
end
in = res.R.in;
L = gbd.cad.plan.plates(res.R.best, in);
plan = struct('M0', @gbd.cad.plan.m0, 'M1', @gbd.cad.plan.m1, 'M2', @gbd.cad.plan.m2, 'M3', @gbd.cad.plan.m3, ...
    'M4', @gbd.cad.plan.m4);
if ~isfield(plan, char(res.arch))
    error('gbd:cad:arch', '%s', strjoin(gbd.calc.shared.say('cadplan_no_arch', char(res.arch)), ' / '));
end
% the running state changes the planet bearings and the bore of a shaft alone
same = rmfield(in, intersect({'roller', 'least_bore'}, fieldnames(in)));
params = res.params;                        % a handle that holds the whole result takes long to make
in.prop_flange = gbd.calc.shared.remember('prop_flange', {L.prop.sh.d_o, L.prop.sh.d_i, params, same}, ...
    @() gbd.cad.plan.endFlange(params, in, L.prop.sh.d_o, L.prop.sh.d_i));
in.joint_bolt = bolt;
in.cad = gbd.cad.plan.choices(choice, res);
stages = struct('M0', {{}}, 'M1', {{'s2'}}, 'M2', {{'s1', 's2'}}, 'M3', {{}}, 'M4', {{'s'}});
stages = stages.(char(res.arch));                    % the planetary stages in the order of gbd.arch.parts
for k = reshape(in.cad.carriers, 1, [])
    [L.(stages{k.stage}).plate_t, L.(stages{k.stage}).plate_from] = deal(k.t_mm, 'calc:gbd.calc.carrierfea.sizeCarriers');
end
in.axial = gbd.cad.plan.axialLoads(res);
in.liner_T = gbd.size.linerHeat(res);
Q = plan.(char(res.arch))(L, in, sel, lined);
Q.prop_flange = in.prop_flange;
Q.liner_T = in.liner_T;
end
