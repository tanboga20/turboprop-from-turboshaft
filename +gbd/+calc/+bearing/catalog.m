function T = catalog()
%CATALOG The rolling bearing catalogue (data/bearings.csv) as a table.
%   T = gbd.calc.bearing.catalog() has one row per bearing: seven series of fifteen
%   bores (30 to 100 mm), read from the public product pages of the manufacturer. The
%   columns, in order:
%     designation  the manufacturer's designation (string)
%     series       "62", "63", "NU 2 ECP", "NU 3 ECP", "QJ 2 N2MA", "QJ 3 N2MA",
%                  "72 BECBP" (string)
%     type         "deep_groove", "cyl_roller", "four_point" or "angular_40" (string);
%                  its load factors are in gbd.calc.bearing.factors().types
%     d, D, B      bore, outside diameter and width [mm]
%     C, C0        basic dynamic and static load ratings [N]
%     Pu           fatigue load limit [N]
%     mass         [kg]
%     n_ref, n_lim reference and limiting speed [rpm]
%     f0           calculation factor of a deep groove ball bearing [-]; NaN for the
%                  other types
%     source_url   the page the row was read from (string)
%     read_date    the date it was read, yyyy-MM-dd (string)
%   The file is read once and kept for the MATLAB session ('clear functions' reads it
%   again).

persistent cached
if isempty(cached)
    file = fullfile(fileparts(fileparts(fileparts(fileparts(mfilename('fullpath'))))), ...
        'data', 'bearings.csv');
    cached = gbd.lib.readLibrary(file, {'d', 'D', 'B', 'C', 'C0', 'Pu', 'mass', ...
        'n_ref', 'n_lim', 'f0'});
end
T = cached;
end
