function d = describe(L, lang)
%DESCRIBE Texts of an M2 design for the result views.
%   d = gbd.arch.m2.describe(L, lang)
%
%   The description of M2 in gbd.arch.catalog. L is one design of the M2 run (R.best of
%   gbd.arch.m2.run, res.R.best of gbd.run, or an element of R.best_N), lang 'tr' or
%   'en'. d is a struct with the fields
%     name     name of the architecture in lang: the dictionary row arch_M2_name
%              (data/strings)
%     short    short name, the row arch_M2_short, as the architecture's choice in the
%              app reads
%     teeth    the tooth counts of each planetary stage with its planet count after
%              them, the first stage first, in symbols the same in both languages:
%              'z_s/z_p/z_r = 27/45/117 · N_1 = 3 · 46/19/84 · N_2 = 5'
%     modules  the module of each stage with two decimals in the number format of lang
%              (gbd.ui.fmt): 'm_1 = 2,50 mm · m_2 = 3,00 mm' in Turkish
%     offset   NaN: M2 is coaxial, it has no axis offset
%     ratio    the overall ratio i = i_1 i_2 of the design [–]
%     line     the gears in words on one line (gbd.arch.stage.lineText)
%   Error gbd:ui:lang for a language other than 'tr' and 'en'.

T = gbd.ui.str(lang);
[t1, t2] = deal(L.t1, L.t2);
teeth = sprintf('z_s/z_p/z_r = %d/%d/%d · N_1 = %d · %d/%d/%d · N_2 = %d', t1.zs, t1.zp, t1.zr, t1.N, ...
    t2.zs, t2.zp, t2.zr, t2.N);
modules = sprintf('m_1 = %s mm · m_2 = %s mm', gbd.ui.fmt(L.s1.m, lang, 'Decimals', 2), ...
    gbd.ui.fmt(L.s2.m, lang, 'Decimals', 2));
line = gbd.arch.stage.lineText(lang, {[t1.zs t1.zp t1.zr], t1.N, L.s1.m}, {[t2.zs t2.zp t2.zr], t2.N, L.s2.m});
d = struct('name', T.arch_M2_name, 'short', T.arch_M2_short, 'teeth', teeth, 'modules', modules, ...
    'offset', NaN, 'ratio', t1.i * t2.i, 'line', line);
end
