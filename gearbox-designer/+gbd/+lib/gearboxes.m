function T = gearboxes()
%GEARBOXES Published gearboxes of the examples (data/gearboxes.csv), one row per number.
%   T = gbd.lib.gearboxes() has the columns example, arch (the architecture code the
%   gearbox has: M1 to M4), stage (1, 2; NaN for a number of the whole gearbox),
%   quantity, value, unit, source and source_en. The quantities are the numbers a
%   comparison with a design needs: ratio and ratio_total, planets and paths, the teeth
%   z_s, z_p and z_r of a planetary stage, module (mm), pressure_angle, face_width (mm)
%   and helix_angle (deg). A number a document does not publish has no row. The sources
%   name the document and page in Turkish and in English.
file = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'data', 'gearboxes.csv');
T = gbd.lib.readLibrary(file, {'stage', 'value'});
end
