function T = aero()
%AERO The cylindrical roller bearings a maker publishes for aircraft (data/bearings_aero.csv).
%   T = gbd.calc.bearing.aero() has the columns of gbd.calc.bearing.catalog(), one row per
%   size of the Timken Aerospace Design Guide, pages 17 to 21 (bores 10 to 220 mm), and
%     r_max   the largest fillet of shaft or housing its corner clears [mm]
%     page    the page of the guide
%   They are made to order, so they stand in a table of their own. designation is 'RU 308':
%   type RU (two ribs on the outer ring, none on the inner one, like an NU bearing) and the
%   size. The letter of the cage follows RU in the part number, 'RUB 308' for a brass cage
%   (page 16; gbd.calc.bearing.speed gives it).
%   The guide gives no mass, no fatigue load limit and no catalogue speed: mass, Pu, n_ref
%   and n_lim are NaN, which means not known. Its speed follows from the cage.
%   The file is read once and kept for the MATLAB session.

persistent cached
if isempty(cached)
    file = fullfile(fileparts(fileparts(fileparts(fileparts(mfilename('fullpath'))))), ...
        'data', 'bearings_aero.csv');
    A = gbd.lib.readLibrary(file, {'d', 'D', 'B', 'r_max', 'C', 'C0', 'page'});
    unknown = nan(height(A), 1);
    cached = table("RU " + A.size, repmat("RU", height(A), 1), repmat("cyl_roller", height(A), 1), ...
        A.d, A.D, A.B, A.C, A.C0, unknown, unknown, unknown, unknown, unknown, A.source_url, A.read_date, ...
        A.r_max, A.page, 'VariableNames', [gbd.calc.bearing.catalog().Properties.VariableNames, {'r_max', 'page'}]);
end
T = cached;
end
