function [p, sized] = pinionPart(G, x)
%PINIONPART The input pinion, cut on its shaft.
%   [p, sized] = gbd.cad.plan.pinionPart(G, x), the part 'pinion' on the axis x.xy. G: the gear as
%   gbd.cad.part.gear takes it, with phase [deg]. Fields of x, lengths in mm in the frame of
%   the assembly:
%     z         the first face of the teeth
%     xy        the input axis
%     sh        the shaft of the design (L.inp.sh), bearings its bearings
%               (gbd.cad.plan.bearingRow)
%     src       the sources of the gear's parameters (gbd.cad.part.gear), group 1 or 2
%     mass      the pinion with its shaft in the mass model [kg]
%     rear      the rearmost face of the housing, 0 without a nose behind its rear wall
%     in        the inputs of the run in the form of the sizing functions
%   The shaft starts input_end behind the housing with a spline that ends before the bearings
%   (gbd.cad.plan.inputSpline, which gives sized as well).

b = x.bearings;
[z0, L, sized] = gbd.cad.plan.inputSpline('pinion', x.in, x.sh, x.rear - gbd.cad.rule('input_end'), ...
    b(1).z - gbd.cad.rule('running_clearance'));
st = [gbd.cad.plan.station(z0, z0 + L, 'spline'), ...
    gbd.cad.plan.station(b), gbd.cad.plan.station(x.z, x.z + G.b, 'teeth')];
p = gbd.cad.plan.shaftPart('pinion', struct('sh', x.sh, 'stations', st, 'flange', [], 'xy', x.xy, ...
    'src', 'L.inp.sh.', 'mass', x.mass), G, struct('group', x.group, 'src', x.src));
end
