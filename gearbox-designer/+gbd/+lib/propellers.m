function T = propellers()
%PROPELLERS Propeller library (data/propellers.csv) as a table with string text.
%   An empty number cell is NaN (gbd.lib.applyPropeller resets its parameter). source
%   names the document of an entry's values in Turkish, source_en in English (the English
%   report shows it). cg_mm is the distance from the propeller flange to the centre of
%   gravity of the propeller, chord_mm the blade chord at 0.75 of the radius.
file = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'data', 'propellers.csv');
T = gbd.lib.readLibrary(file, {'blades', 'D_m', 'mass_kg', 'Ip_kgm2', 'cg_mm', 'chord_mm'});
end
