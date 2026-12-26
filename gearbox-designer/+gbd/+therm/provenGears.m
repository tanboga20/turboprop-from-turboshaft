function T = provenGears()
%PROVENGEARS Gears whose scuffing is known, and what the scuffing check says about them.
%   T = gbd.therm.provenGears() is the table data/thermal/proven_gears.csv, a row per published
%   gear test or gearbox, with
%     id, name_tr, name_en, source_tr, source_en, source_url
%     z1 to da2_mm, Ft_b_Nmm (tangential load on a millimetre of the face at the pitch circle),
%     n1_rpm, Ra_um, tip_relief, oil, Toil_C, Tteeth_C: its data
%     scuffed   true when the teeth scuffed
%   and, calculated with the functions every page uses (gbd.therm.flash, gbd.therm.scuff),
%     v         speed of the pitch circle [m/s]
%     flash     flash temperature [K]
%     contact   temperature between the teeth [°C]
%     limit     mean scuffing temperature of its oil [°C]
%     index     the older measure for comparison, the scoring index (gbd.calc.film.index) [°C],
%               whose high risk begins at 170 °C
%   The check is right about a gear when contact lies above limit for one that scuffed and below
%   it for one that ran sound.

number = {'z1', 'z2', 'mn_mm', 'alphan_deg', 'beta_deg', 'b_mm', 'da1_mm', 'da2_mm', 'Ft_b_Nmm', 'n1_rpm', 'Ra_um', ...
    'Toil_C', 'Tteeth_C'};
T = gbd.lib.readLibrary(fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'data', 'thermal', ...
    'proven_gears.csv'), number);
T.scuffed = T.scuffed == "yes";
[T.v, T.flash, T.contact, T.limit, T.index] = deal(NaN(height(T), 1));
for k = 1:height(T)
    r = T(k, :);
    d = r.z1 * r.mn_mm / cosd(r.beta_deg);
    m = struct('z1', r.z1, 'z2', r.z2, 'mn', r.mn_mm, 'alpha_n', r.alphan_deg, 'beta', r.beta_deg, 'b', r.b_mm, 'x1', 0, ...
        'x2', 0, 'internal', false, 'da1', r.da1_mm, 'da2', r.da2_mm, 'T1', r.Ft_b_Nmm * r.b_mm * d / 2000, ...
        'n1', r.n1_rpm, 'K', 1, 'Ra', r.Ra_um, 'relief', r.tip_relief == "yes", 'driver', 1);
    oil = char(r.oil);
    T.v(k) = pi * d * r.n1_rpm / 6e4;
    T.flash(k) = gbd.therm.flash(m, m.T1, m.n1, m.Ra, gbd.calc.shared.oil(oil, r.Toil_C).eta).T;
    T.limit(k) = gbd.therm.oilLimits(oil).T_scuff;
    T.contact(k) = gbd.therm.scuff(T.flash(k), r.Tteeth_C, T.limit(k)).contact(1);
    T.index(k) = gbd.calc.film.index(m, r.Toil_C).T;
end
end
