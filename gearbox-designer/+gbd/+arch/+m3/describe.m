function d = describe(L, lang)
%DESCRIBE Texts of an M3 design for the result views.
%   d = gbd.arch.m3.describe(L, lang)
%
%   The description of M3 in gbd.arch.catalog. L is one design of the M3 run (R.best of
%   gbd.arch.m3.run, res.R.best of gbd.run, or an element of R.best_N), lang 'tr' or
%   'en'. d is a struct with the fields
%     name     name of the architecture in lang: the dictionary row arch_M3_name
%              (data/strings)
%     short    short name, the row arch_M3_short, as the architecture's choice in the
%              app reads
%     teeth    the tooth counts of the two stages, the first (input pinion, idler gear)
%              first, in symbols the same in both languages: 'z_1/z_2 = 23/61 · z_3/z_4 =
%              19/77'
%     modules  the normal module of each stage with two decimals in the number format of
%              lang (gbd.ui.fmt): 'm_1 = 2,00 mm · m_2 = 3,00 mm' in Turkish
%     offset   the axis offset e of the propeller axis from the engine axis [mm]
%              (gbd.arch.m3.offset)
%     ratio    the overall ratio i = (z2/z1)(z4/z3) of the design [–]
%     line     the gears in words on one line (gbd.arch.stage.lineText)
%   Error gbd:ui:lang for a language other than 'tr' and 'en'.

T = gbd.ui.str(lang);
t = L.t;
teeth = sprintf('z_1/z_2 = %d/%d · z_3/z_4 = %d/%d', t.z1, t.z2, t.z3, t.z4);
modules = sprintf('m_1 = %s mm · m_2 = %s mm', gbd.ui.fmt(L.s1.mn, lang, 'Decimals', 2), ...
    gbd.ui.fmt(L.s2.mn, lang, 'Decimals', 2));
line = gbd.arch.stage.lineText(lang, {[t.z1 t.z2], L.s1.mn}, {[t.z3 t.z4], L.s2.mn});
d = struct('name', T.arch_M3_name, 'short', T.arch_M3_short, 'teeth', teeth, 'modules', modules, ...
    'offset', L.g.e, 'ratio', t.i, 'line', line);
end
