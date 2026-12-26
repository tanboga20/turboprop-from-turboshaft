function T = propellers()
%PROPELLERS Propeller library (data/propellers.csv) as a table with string text.
%   An empty number cell is NaN (gbd.lib.applyPropeller resets its parameter; the app then
%   estimates the value or asks for it). source names the document of an entry's values in
%   Turkish, source_en in English (the English report shows it). D_m is the largest diameter of
%   the type and D_min_m the smallest, cg_mm the distance from the propeller flange to the centre
%   of gravity of the propeller, chord_mm the blade chord at 0.75 of the radius. P_TO_kW, P_MC_kW
%   and n_max_rpm are the largest take-off power, continuous power and speed its document
%   allows (gbd.lib.propellerFit). blade_material is 'aluminium', 'composite', 'steel' or ''.
%   rotation is 'cw' for a type that only turns clockwise seen in the direction of flight, 'ccw'
%   for one that only turns the other way,
%   'any' for one made in both directions, '' where nothing is given.
file = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'data', 'propellers.csv');
T = gbd.lib.readLibrary(file, {'blades', 'D_m', 'mass_kg', 'Ip_kgm2', 'cg_mm', 'chord_mm', ...
    'P_TO_kW', 'P_MC_kW', 'n_max_rpm', 'D_min_m'});
for name = {'blade_material', 'rotation'}
    T.(name{1})(ismissing(T.(name{1}))) = "";
end
end
