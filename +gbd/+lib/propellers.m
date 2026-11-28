function T = propellers()
%PROPELLERS Propeller library (data/propellers.csv) as a table with string text.
file = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'data', 'propellers.csv');
T = gbd.lib.readLibrary(file, {'blades', 'D_m', 'mass_kg', 'Ip_kgm2'});
end
