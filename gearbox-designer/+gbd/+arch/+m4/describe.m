function d = describe(L, lang)
%DESCRIBE Texts of an M4 design for the result views.
%   d = gbd.arch.m4.describe(L, lang)
%
%   The description of M4 in gbd.arch.catalog. L is one design of the M4 run (R.best of
%   gbd.arch.m4.run, res.R.best of gbd.run, or an element of R.best_N), lang 'tr' or
%   'en'. d is a struct with the fields
%     name     name of the architecture in lang: the dictionary row arch_M4_name
%              (data/strings)
%     short    short name, the row arch_M4_short, as the architecture's choice in the
%              app reads
%     teeth    the tooth counts of the planetary stage and its planet count after them,
%              in symbols the same in both languages: 'z_s/z_p/z_r = 23/46/115 · N = 3'
%     modules  the module of the stage with two decimals in the number format of lang
%              (gbd.ui.fmt): 'm = 3,50 mm' in Turkish
%     offset   NaN: M4 is coaxial, it has no axis offset
%     ratio    the ratio i of the design [–]
%     line     the gears in words on one line (gbd.arch.stage.lineText)
%   Error gbd:ui:lang for a language other than 'tr' and 'en'.

T = gbd.ui.str(lang);
t = L.t;
teeth = sprintf('z_s/z_p/z_r = %d/%d/%d · N = %d', t.zs, t.zp, t.zr, t.N);
modules = sprintf('m = %s mm', gbd.ui.fmt(L.s.m, lang, 'Decimals', 2));
line = gbd.arch.stage.lineText(lang, {[t.zs t.zp t.zr], t.N, L.s.m});
d = struct('name', T.arch_M4_name, 'short', T.arch_M4_short, 'teeth', teeth, 'modules', modules, ...
    'offset', NaN, 'ratio', t.i, 'line', line);
end
