function in = fullTorque(in)
%FULLTORQUE The legacy-form inputs without a mission, for the stage functions.
%   in = fullTorque(in) marks the mission of the inputs in (rgb_inputs, gbd.arch.baseInputs)
%   as absent, as an engine without a published one does: gbd.arch.stage.gearLife then rates
%   the gears at the full torque for the whole life, with the factors in.f.ZNT and in.f.YNT,
%   which is the rating of legacy size_stage1, size_stage2 and planet_stage. It is for a
%   comparison with these; the entry builders read more of in.origin than it writes.
%
%   Shared helper of the tests (not a test itself).

in.origin.mission = 'continuous';
end
