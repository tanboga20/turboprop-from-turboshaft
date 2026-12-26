function enterStudy(app, typed)
%ENTERSTUDY Enter the values of the T700-class study in the app window, as a user would.
%   enterStudy(app) enters the values of studyRegistry into the GearboxDesigner window
%   app through its hooks: the library entries first (engine study_t700, propeller
%   study_pc12, applyLibrary), then every other input of steps 1 to 3 in their order
%   and shows them once (setValues). Each step opens as the steps before it are complete.
%   enterStudy(app, true) enters these inputs one by one, with the window refreshed after
%   each (setValue), as it is while a user types; it takes some twenty seconds longer.
%   AppTest.testStudyFlow compares the two.
%
%   Shared helper of the tests and make_screenshots (not a test itself).

S = studyRegistry().toStruct();
applyLibrary(app, 'study_t700', 'study_pc12');
fromLibrary = {'engine_id', 'P_TO_kW', 'P_MC_kW', 'n_out_rpm', 'K_transient', 'n_cruise_pct', ...
    'D_prop_m', 'prop_mass_kg', 'prop_Ip_kgm2', 'prop_blades'};
defs = gbd.params.definitions();
ids = setdiff({defs(~strcmp({defs.kind}, 'derived')).id}, fromLibrary, 'stable');
if nargin > 1 && typed
    for id = ids
        setValue(app, id{1}, S.(id{1}));
    end
else
    for id = ids
        own.(id{1}) = S.(id{1});
    end
    setValues(app, own);
end
end
