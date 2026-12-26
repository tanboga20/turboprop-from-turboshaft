function K = keys()
%KEYS The dimensions of the parallel keys of DIN 6885-1 (high form A and B).
%   K = gbd.calc.shafthub.keys() is the table data/keys.csv, one row per shaft diameter
%   step, with the columns
%     d_lo, d_hi   the step: shaft diameters over d_lo up to d_hi [mm], 8 to 230 mm: the
%                  range of the app's shafts (gbd.cad.edit.standard)
%     b, h         the width and height of the key [mm]
%     t1, t2       the depth of the keyway in the shaft and in the hub [mm]
%     source_url   the public table page the row was read from (string)
%     read_date    the date it was read, yyyy-MM-dd (string)
%   The sizes are dimensional facts of DIN 6885-1, read from a public page and cited
%   with it. The file is read once and kept for the MATLAB session ('clear functions'
%   reads it again).

persistent cached
if isempty(cached)
    file = fullfile(fileparts(fileparts(fileparts(fileparts(mfilename('fullpath'))))), ...
        'data', 'keys.csv');
    cached = gbd.lib.readLibrary(file, {'d_lo', 'd_hi', 'b', 'h', 't1', 't2'});
end
K = cached;
end
