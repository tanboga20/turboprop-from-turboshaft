function ids = unusedInputs(S)
%UNUSEDINPUTS Required inputs that no sizing of this version reads.
%   ids = gbd.arch.unusedInputs(S) lists the inputs of the parameter model that must be
%   filled before Compute opens but reach neither the run nor any architecture of
%   gbd.arch.catalog: gbd.run, the screening (gbd.arch.screen), the sizing inputs
%   (gbd.arch.baseInputs) and the architecture runs do not read them. prop_config is
%   read by nothing yet. MTOW_kg is read where the values S (gbd.params.Registry toStruct)
%   leave the category of the aircraft to it (gbd.lib.gyroCase: the loads of the propeller)
%   or the 1P moment to its estimate (gbd.arch.onePOf); it is listed when S holds both a
%   category and a 1P moment. Without S the defaults count, and they leave the category to
%   the mass. Later stages use them. P_MC_kW is not listed: the continuous mission sizes the
%   bearings at it (gbd.arch.missionOf), and the losses and the heat of a design are
%   computed at it (gbd.calc.efficiency.designLosses). The flat rating inputs are not listed:
%   none must be entered (each is optional or starts at a default), flat_pct reaches the
%   sizing through the flat-rated power and torque limit (P_rated_kW, T_lim_rated_Nm),
%   and P_req_kW, dT_hot_C, h_TO_m and T_corner_C bound it through the rules of
%   gbd.params.definitions. prop_blades is read: a two-bladed propeller doubles the
%   gyroscopic moment M_gyro_Nm (gbd.params.definitions).
%   axis_layout, prop_rotation and architecture are read: by the screening and by
%   gbd.run, which runs the architecture asked for or every one that passes. The app
%   says so in the tooltips of the listed inputs, and the note of the first trace entry
%   (derived.torque, gbd.arch.sharedEntries) names them.

ids = {'prop_config'};
if nargin > 0
    category = isfield(S, 'aircraft_category') && ~strcmp(S.aircraft_category, 'auto');
    estimate = strcmp(S.onep_mode, 'given') && isnan(S.M_1P_Nm);
    if category && ~estimate
        ids = {'MTOW_kg', 'prop_config'};
    end
end
end
