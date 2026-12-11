function ids = unusedInputs()
%UNUSEDINPUTS Required inputs that no sizing of this version reads.
%   ids = gbd.arch.unusedInputs() lists the inputs of the parameter model that must be
%   filled before Compute opens but reach neither the run nor any architecture of
%   gbd.arch.catalog: gbd.run, the screening (gbd.arch.screen), the legacy-form inputs
%   (gbd.arch.baseInputs) and the architecture runs do not read them. P_MC_kW gives only
%   the derived T_MC_Nm and its own rule (P_MC_kW <= P_TO_kW); prop_config nothing yet;
%   MTOW_kg only the notice of the views on the study's fixed assumptions
%   (gbd.lib.studyNotice). Later stages use them. The flat rating inputs are not listed:
%   none must be entered (each is optional or starts at a default), flat_pct reaches the
%   sizing through the flat-rated power and torque limit (P_rated_kW, T_lim_rated_Nm),
%   and P_req_kW, dT_hot_C, h_TO_m and T_corner_C bound it through the rules of
%   gbd.params.definitions. prop_blades is read: a two-bladed propeller doubles the
%   gyroscopic moment M_gyro_Nm (gbd.params.definitions).
%   axis_layout, prop_rotation and architecture are read: by the screening and by
%   gbd.run, which runs the architecture asked for or every one that passes. The app
%   says so in the tooltips of the listed inputs, and the note of the first trace entry
%   (derived.torque, gbd.arch.sharedEntries) names them.

ids = {'P_MC_kW', 'MTOW_kg', 'prop_config'};
end
