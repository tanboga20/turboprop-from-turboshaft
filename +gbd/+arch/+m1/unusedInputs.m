function ids = unusedInputs()
%UNUSEDINPUTS Required inputs that the M1 sizing of this version does not read.
%   ids = gbd.arch.m1.unusedInputs() lists the inputs of the parameter model that must be
%   filled before Compute opens but do not reach the M1 sizing of Plan 1: neither
%   gbd.arch.m1.toLegacyInputs nor gbd.arch.m1.run reads them. P_MC_kW gives only the
%   derived T_MC_Nm and its own rule (P_MC_kW <= P_TO_kW), prop_blades only its whole-
%   number rule; aircraft_type, MTOW_kg and prop_config nothing yet. Later stages use
%   them. The app says so in their tooltips, and the note of the first trace entry
%   (derived.torque) names them.

ids = {'P_MC_kW', 'aircraft_type', 'MTOW_kg', 'prop_config', 'prop_blades'};
end
