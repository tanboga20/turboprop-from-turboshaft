function enterStudy(app)
%ENTERSTUDY Enter the values of the T700-class study in the app window, as a user would.
%   enterStudy(app) enters the values of studyRegistry into the GearboxDesigner window
%   app through its hooks: the library entries first (engine study_t700, propeller
%   study_pc12, applyLibrary), then every other input of steps 1 to 3 in their order
%   (setValue). Each step opens as the steps before it are complete.
%
%   Shared helper of the tests and make_screenshots (not a test itself).

S = studyRegistry().toStruct();
applyLibrary(app, 'study_t700', 'study_pc12');
fromLibrary = {'engine_id', 'P_TO_kW', 'P_MC_kW', 'n_out_rpm', 'K_transient', 'n_cruise_pct', ...
    'D_prop_m', 'prop_mass_kg', 'prop_Ip_kgm2', 'prop_blades'};
defs = gbd.params.definitions();
for d = defs(~strcmp({defs.kind}, 'derived'))
    if ~any(strcmp(d.id, fromLibrary))
        setValue(app, d.id, S.(d.id));
    end
end
end
