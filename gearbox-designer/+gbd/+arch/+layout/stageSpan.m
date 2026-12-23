function L = stageSpan(in, T)
%STAGESPAN The bearing span of the first-stage shafts beyond the face width of their gear [mm].
%   L = gbd.arch.layout.stageSpan(in, T) with the legacy-form inputs in and the largest
%   torque T [N·m] of a shaft of the stage; T is the propeller shaft torque in.T_prop when
%   it is left out, which no shaft of a first stage exceeds.
%   L = B(d) + 2·5: half a bearing on each side and a gap of 5 mm between gear and bearing,
%   an assumption of the app: room for a shoulder and a spacer. d is the smallest shaft that
%   carries T in torsion alone (legacy size_shaft), B its bearing's width
%   (gbd.arch.layout.bearingWidth). Rounded up to a whole millimetre.

if nargin < 2
    T = in.T_prop;
end
sh = size_shaft(T, 0, 0, in.K_over * T, 0, 0, in.shaft_d0_stage1, in);
d = in.shaft_d_max;
if ~isempty(sh)
    d = sh.d_o;
end
L = ceil(gbd.arch.layout.bearingWidth(d) + 2 * 5);
end
