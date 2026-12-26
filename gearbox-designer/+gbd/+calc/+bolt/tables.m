function [Th, Fr, Cl] = tables()
%TABLES The source tables of the bolted joint calculator.
%   [Th, Fr, Cl] = gbd.calc.bolt.tables() reads three files of data/, each row with the
%   public page(s) it was read from (source_url; several pages separated by " | ") and
%   the date (read_date, yyyy-MM-dd), both strings:
%     Th  data/threads.csv, ISO metric coarse threads M5 to M24, one row each:
%           size       "M5" ... "M24" (string)
%           d, P       nominal diameter and pitch (ISO 261) [mm]
%           dw_min     minimum head bearing diameter of a hexagon head screw, ISO 4017,
%                      product grade A [mm]
%           e_min      minimum width across corners of the hexagon head, ISO 4017,
%                      product grade A [mm]
%           Dh_medium  clearance hole, ISO 273, medium series [mm]
%     Fr  data/bolt_friction.csv, the friction classes A to E of VDI 2230-1 from a
%         manufacturer's table:
%           class         "A" ... "E" (string)
%           mu_lo, mu_hi  the range of the friction coefficients of the thread and the
%                         head [-]; mu_hi is NaN for class E (open upwards)
%           example       typical surfaces and lubricants (string)
%     Cl  data/bolt_classes.csv, ISO 898-1 property classes:
%           class        "c8_8", "c10_9", "c12_9" (string)
%           d_lo, d_hi   the row holds for d_lo < d <= d_hi [mm] (class 8.8 has two rows)
%           Rp02, Rm     minimum 0.2 % proof strength and tensile strength [MPa]
%   The files are read once and kept for the MATLAB session ('clear functions' reads
%   them again).

persistent cached
if isempty(cached)
    folder = fullfile(fileparts(fileparts(fileparts(fileparts(mfilename('fullpath'))))), 'data');
    read = @(name, numericVars) gbd.lib.readLibrary(fullfile(folder, name), numericVars);
    cached = {read('threads.csv', {'d', 'P', 'dw_min', 'e_min', 'Dh_medium'}), ...
        read('bolt_friction.csv', {'mu_lo', 'mu_hi'}), ...
        read('bolt_classes.csv', {'d_lo', 'd_hi', 'Rp02', 'Rm'})};
end
[Th, Fr, Cl] = cached{:};
end
