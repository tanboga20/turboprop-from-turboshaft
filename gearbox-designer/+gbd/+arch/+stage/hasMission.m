function tf = hasMission(in)
%HASMISSION Whether the gears are rated with a mission profile.
%   tf = gbd.arch.stage.hasMission(in) for the legacy-form inputs in (gbd.arch.baseInputs):
%   false when no mission is given, so that in.mission is full torque all the time
%   (in.origin.mission 'continuous'), and when no step of in.mission carries a torque (the
%   page of a planetary stage).

tf = any(prod(in.mission, 2) > 0) && ~(isfield(in, 'origin') && strcmp(in.origin.mission, 'continuous'));
end
