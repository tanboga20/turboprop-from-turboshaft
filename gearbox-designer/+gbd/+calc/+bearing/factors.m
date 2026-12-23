function F = factors()
%FACTORS The life and load factor tables of rolling bearings, from manufacturer pages.
%   F = gbd.calc.bearing.factors() is a struct of five tables; each row carries the
%   pages its values were read from (source_url; several pages separated by " | ") and
%   the date (read_date, yyyy-MM-dd), both strings.
%     F.types  data/bearing_types.csv, one row per bearing type of the catalogue:
%              type  "deep_groove", "cyl_roller", "angular_40" or "four_point"
%              p     life exponent (3 for ball, 10/3 for roller bearings)
%              e     limit of Fa/Fr between the two pairs of factors; NaN for a deep
%                    groove bearing (it depends on f0 Fa/C0: see F.xy) and for a
%                    cylindrical roller bearing (it takes no axial load)
%              X1, Y1  P = X1 Fr + Y1 Fa for Fa/Fr <= e
%              X2, Y2  P = X2 Fr + Y2 Fa for Fa/Fr > e; Y2 of a deep groove bearing is
%                    NaN (see F.xy)
%              X0, Y0  static equivalent load P0 = X0 Fr + Y0 Fa, at least Fr
%              kind  "ball" or "roller"
%     F.xy     data/bearing_xy.csv, the deep groove ball bearing table: f0FaC0 (the
%              relative axial load f0 Fa/C0), e and Y (X is 0.56); interpolate linearly
%              between rows
%     F.a1     data/bearing_a1.csv: reliability_pct and the life modification factor a1
%     F.ec     data/bearing_ec.csv: the contamination factor of each cleanliness class
%              (class "extreme", "high", "normal", "slight", "typical", "severe",
%              "very_severe"), its lower and upper value for a pitch diameter below
%              100 mm (ec_small_lo, ec_small_hi) and from 100 mm (ec_large_lo,
%              ec_large_hi)
%     F.axial  data/bearing_axial.csv: the axial load each type may have. Fa_Fr_min, the
%              least F_a/F_r of a step (four_point, angular_40), or Fa_C0_max and
%              Fa_C0_light, the largest F_a/C0, in general and for small and light bearings
%              (0 for cyl_roller); NaN where the type has no such limit
%              (gbd.calc.bearing.axial)
%   The files are read once and kept for the MATLAB session ('clear functions' reads
%   them again).

persistent cached
if isempty(cached)
    folder = fullfile(fileparts(fileparts(fileparts(fileparts(mfilename('fullpath'))))), 'data');
    read = @(name, numericVars) gbd.lib.readLibrary(fullfile(folder, name), numericVars);
    cached = struct( ...
        'types', read('bearing_types.csv', {'p', 'e', 'X1', 'Y1', 'X2', 'Y2', 'X0', 'Y0'}), ...
        'xy', read('bearing_xy.csv', {'f0FaC0', 'e', 'Y'}), ...
        'a1', read('bearing_a1.csv', {'reliability_pct', 'a1'}), ...
        'ec', read('bearing_ec.csv', {'ec_small_lo', 'ec_small_hi', 'ec_large_lo', 'ec_large_hi'}), ...
        'axial', read('bearing_axial.csv', {'Fa_Fr_min', 'Fa_C0_max', 'Fa_C0_light'}));
end
F = cached;
end
