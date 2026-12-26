function F = factors()
%FACTORS The life and load factors of rolling bearings.
%   F = gbd.calc.bearing.factors() is a struct of five tables; each row carries the pages or
%   the formula its values come from (source_url; several pages separated by " | ") and the
%   date (read_date, yyyy-MM-dd), both strings.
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
%     F.xy     the deep groove ball bearing: e and Y (X is 0.56) at nine relative axial
%              loads f0FaC0 = f0 Fa/C0, computed by gbd.std.iso281.axialFactors;
%              interpolate linearly between rows. The loads are those between which
%              ISO 281:2007, Table 3 interpolates, 0.17 to 6.9 N/mm². With them the life stays
%              within 1.5 % of that by the standard's own factors
%              (BearingCatalogTest)
%     F.a1     data/bearing_a1.csv: reliability_pct and the life modification factor a1
%     F.ec     the contamination factor of each cleanliness class
%              (class "extreme", "high", "normal", "slight", "typical", "severe",
%              "very_severe"), its lower value for a pitch diameter below 100 mm
%              (ec_small_lo) and from 100 mm (ec_large_lo), from
%              gbd.std.iso281.contamination
%     F.axial  data/bearing_axial.csv: the axial load each type may have. Fa_Fr_min, the
%              least F_a/F_r of a step (four_point, angular_40), or Fa_C0_max and
%              Fa_C0_light, the largest F_a/C0, in general and for small and light bearings
%              (0 for cyl_roller); NaN where the type has no such limit
%              (gbd.calc.bearing.axial)
%     F.types_of, F.axial_of, F.ec_of   the rows of these tables as structs, by the name of the
%              type or of the class: the sizing of a design asks for them thousands of times
%   The files of types, a1 and axial are read once and kept for the MATLAB session ('clear functions' reads
%   them again).

persistent cached
if isempty(cached)
    folder = fullfile(fileparts(fileparts(fileparts(fileparts(mfilename('fullpath'))))), 'data');
    read = @(name, numericVars) gbd.lib.readLibrary(fullfile(folder, name), numericVars);
    cached = struct( ...
        'types', read('bearing_types.csv', {'p', 'e', 'X1', 'Y1', 'X2', 'Y2', 'X0', 'Y0'}), ...
        'xy', axial(), ...
        'a1', read('bearing_a1.csv', {'reliability_pct', 'a1'}), ...
        'ec', cleanliness(), ...
        'axial', read('bearing_axial.csv', {'Fa_Fr_min', 'Fa_C0_max', 'Fa_C0_light'}));
    for f = {'types', 'axial', 'ec'; 'type', 'type', 'class'}
        for row = reshape(table2struct(cached.(f{1})), 1, [])
            cached.([f{1} '_of']).(char(row.(f{2}))) = row;
        end
    end
end
F = cached;
end

function T = axial()
% e and Y of a deep groove ball bearing at the nine relative axial loads.
f0FaC0 = 6.894757e-3 * [25 50 100 150 200 300 500 750 1000]';     % 1 lbf/in² is 6.894757e-3 N/mm²
[e, Y] = gbd.std.iso281.axialFactors(f0FaC0);
T = sourced(table(f0FaC0, e, Y), "https://www.iso.org/standard/73879.html");      % ISO/TR 1281-1:2021, 7.2.2.2, (77)
end

function T = cleanliness()
% The contamination factor of the seven cleanliness classes, for small and large bearings.
class = ["extreme"; "high"; "normal"; "slight"; "typical"; "severe"; "very_severe"];
step = (0:6)';
ec_small_lo = gbd.std.iso281.contamination(step, false);
ec_large_lo = gbd.std.iso281.contamination(step, true);
T = sourced(table(class, ec_small_lo, ec_large_lo), "https://www.iso.org/standard/38102.html");      % ISO 281:2007, Table 13
end

function T = sourced(T, source)
% The page of the standard and the date the values were compared with it.
T.source_url = repmat(source, height(T), 1);
T.read_date = repmat("2026-12-23", height(T), 1);
end
