function d = describe(L, lang)
%DESCRIBE Texts of an M1 design for the result views.
%   d = gbd.arch.m1.describe(L, lang)
%
%   The description of M1 in gbd.arch.catalog. L is one design of the M1 search (an
%   rgb_layout output such as res.R.best of gbd.run, or an element of R.best_N), lang
%   'tr' or 'en'. d is a struct with the fields
%     name     name of the architecture, the dictionary row arch_M1_name (data/strings.csv)
%              in lang: its code and both stages with the tooth type of the first
%     short    short name, the row arch_M1_short, without the tooth type
%     teeth    the tooth counts of both stages and the planet count, in symbols the
%              same in both languages: 'z₁/z₂ = 31/112 · z_s/z_p/z_r = 39/31/101 · N = 5'
%     modules  the normal module of the first stage and the module of the planetary
%              stage with two decimals in the number format of lang (gbd.ui.fmt):
%              'm_n = 2,00 mm · m = 2,25 mm' in Turkish
%     offset   the axis offset, the centre distance a_1 of the first stage [mm]
%     ratio    the overall ratio i of the design [–]
%     line     teeth and modules on one line, joined by ' · '
%   The summary, the report, the figures and the window describe a design only through
%   this function (and the describe of any other architecture of the catalog).
%   Error gbd:ui:lang for a language other than 'tr' and 'en'.

T = gbd.ui.str(lang);
t = L.t;
two = @(x) gbd.ui.fmt(x, lang, 'Decimals', 2);
teeth = sprintf('z₁/z₂ = %d/%d · z_s/z_p/z_r = %d/%d/%d · N = %d', t.z1, t.z2, t.zs, t.zp, t.zr, t.N);
modules = sprintf('m_n = %s mm · m = %s mm', two(L.s1.mn), two(L.s2.m));
d = struct('name', T.arch_M1_name, 'short', T.arch_M1_short, 'teeth', teeth, 'modules', modules, ...
    'offset', L.s1.g.a, 'ratio', t.i, 'line', [teeth ' · ' modules]);
end
