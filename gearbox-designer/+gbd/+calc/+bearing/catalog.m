function T = catalog()
%CATALOG The rolling bearing catalogue (data/bearings.csv) as a table.
%   T = gbd.calc.bearing.catalog() has one row per bearing: twelve kinds of bearing in
%   bores 10 to 200 mm, where the maker publishes the size, read from the public product
%   pages of the manufacturers. Below 20 mm it holds deep groove ball and cylindrical roller
%   bearings only, for the shafts of the accessory gearbox. The columns:
%     designation  the manufacturer's designation (string)
%     series       "60", "62", "63", "NU 2 ECP", "NU 3 ECP", "NU 10 XL M1", "NU 2 ECML" (the
%                  last two with a brass cage, for fast shafts), "NU 2 ECM", "NU 3 ECM" (brass
%                  cage, the bores above 130 mm), "72 BECBP", "72 BCBM" (string);
%                  the four-point bearings of diameter series 2 and 3 are "QJ 2 N2MA" and
%                  "QJ 3 N2MA" when the outer ring has two locating slots (N2 in the
%                  designation) and "QJ 2 MPA" and "QJ 3 MPA" when it has none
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
%   Within a series the ratings need not rise with the bore: a series may mix grades
%   (X-life and standard four-point bearings, e.g. QJ218-XL has a higher Pu than QJ219).
%   The rollers made to order for aircraft are in gbd.calc.bearing.aero.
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
