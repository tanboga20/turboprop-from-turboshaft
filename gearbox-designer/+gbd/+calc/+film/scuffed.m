function T = scuffed()
%SCUFFED Measured scuffing loads from 8 to 100 m/s and the contact temperature at them.
%   T = gbd.calc.film.scuffed() is the table data/film/scuffing_tests.csv, a row per test: the
%   gear pair (gear, its name; mn_mm, z1, z2, b_mm, alphan_deg, beta_deg, x1, x2, da1_mm,
%   da2_mm, Ra_um), the speed of the pitch circle v_ms [m/s], the torque on the wheel at which
%   it scuffed, T2_Nm [N·m], read off the drawing of the paper to about 30 N·m, and contact, the
%   temperature of the oil plus the flash temperature of that load (gbd.therm.flash) [°C]; with
%   source_url, read_date. The teeth were hotter than the oil and were not measured, so contact
%   is the least the temperature between them can have been.
%   The oil is a mineral oil ISO VG 68 at 90 °C. Its viscosity there, 9.3 mPa·s, is that of an
%   oil with 68 and 8.7 mm²/s at 40 and 100 °C and 0.88 kg/L at 15 °C: an assumption of the app,
%   the paper names the class only. It enters the friction with the power -0.05.
%   The table is read once.

persistent kept
if isempty(kept)
    root = fileparts(fileparts(fileparts(fileparts(mfilename('fullpath')))));
    kept = gbd.lib.readLibrary(fullfile(root, 'data', 'film', 'scuffing_tests.csv'), {'mn_mm', 'z1', 'z2', 'b_mm', ...
        'alphan_deg', 'beta_deg', 'x1', 'x2', 'da1_mm', 'da2_mm', 'Ra_um', 'v_ms', 'T2_Nm'});
    kept.contact = zeros(height(kept), 1);
    for k = 1:height(kept)
        m = meshOf(kept(k, :));
        kept.contact(k) = 90 + gbd.therm.flash(m, m.T1, m.n1, m.Ra, 9.3, 1).T;     % a mineral oil
    end
end
T = kept;
end

function m = meshOf(t)
% The mesh of a row, as gbd.calc.film.path takes it.
m = struct('z1', t.z1, 'z2', t.z2, 'mn', t.mn_mm, 'alpha_n', t.alphan_deg, 'beta', t.beta_deg, 'b', t.b_mm, 'x1', t.x1, ...
    'x2', t.x2, 'internal', false, 'da1', t.da1_mm, 'da2', t.da2_mm, 'T1', t.T2_Nm * t.z1 / t.z2, 'n1', 1000, 'K', 1, ...
    'Ra', t.Ra_um, 'relief', false, 'driver', 1);
c = gbd.calc.film.path(m);
m.n1 = 1000 * t.v_ms / c.v;
end
