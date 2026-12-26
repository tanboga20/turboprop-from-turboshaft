function d = describe(L, lang)
%DESCRIBE Texts of an M1 design for the result views.
%   d = gbd.arch.m1.describe(L, lang)
%
%   The description of M1 in gbd.arch.catalog. L is one design of the M1 search (an
%   rgb_layout output such as res.R.best of gbd.run, or an element of R.best_N), lang
%   'tr' or 'en'. The tooth of its first stage is that of the design: spur when the
%   helix angle L.s1.g.beta of that stage is 0 (stage1_tooth 'spur'), else helical. d is
%   a struct with the fields
%     name     name of the architecture in lang, its code and both stages with the tooth
%              type of the first: the dictionary row arch_M1_name (data/strings) when
%              that stage is helical, arch_M1_name_spur when it is spur
%     short    short name: the row arch_M1_short when the first stage is helical, without
%              the tooth type, as the architecture's choice in the app reads; the row
%              arch_M1_short_spur, which names the spur stage, when it is spur
%     teeth    the tooth counts of both stages and the planet count, in symbols the
%              same in both languages: 'z_1/z_2 = 31/112 · z_s/z_p/z_r = 39/31/101 · N = 5'
%     modules  the normal module of the first stage and the module of the planetary
%              stage with two decimals in the number format of lang (gbd.ui.fmt):
%              'm_n = 2,00 mm · m = 2,25 mm' in Turkish
%     offset   the axis offset, the centre distance a_1 of the first stage [mm]
%     ratio    the overall ratio i of the design [–]
%     line     the gears in words on one line (gbd.arch.stage.lineText)
%     hunt_planet  the hunting teeth of the planetary stage, good to have but no condition
%              of the selection: a struct with hunts (true when gcd(z_s, z_p) =
%              gcd(z_p, z_r) = 1; the two are equal, as z_r = z_s + 2 z_p) and divisor
%              (that greatest common divisor); the summary shows it for a selected set
%              whose planetary meshes do not hunt
%   The summary, the report, the figures and the window describe a design only through
%   this function (and the describe of any other architecture of the catalog).
%   Error gbd:ui:lang for a language other than 'tr' and 'en'.

T = gbd.ui.str(lang);
t = L.t;
teeth = sprintf('z_1/z_2 = %d/%d · z_s/z_p/z_r = %d/%d/%d · N = %d', t.z1, t.z2, t.zs, t.zp, t.zr, t.N);
modules = sprintf('m_n = %s mm · m = %s mm', gbd.ui.fmt(L.s1.mn, lang, 'Decimals', 2), ...
    gbd.ui.fmt(L.s2.m, lang, 'Decimals', 2));
if L.s1.g.beta == 0
    [name, short] = deal(T.arch_M1_name_spur, T.arch_M1_short_spur);
else
    [name, short] = deal(T.arch_M1_name, T.arch_M1_short);
end
hunt = struct('hunts', gcd(t.zs, t.zp) == 1 && gcd(t.zp, t.zr) == 1, 'divisor', gcd(t.zs, t.zp));
line = gbd.arch.stage.lineText(lang, {[t.z1 t.z2], L.s1.mn}, {[t.zs t.zp t.zr], t.N, L.s2.m});
d = struct('name', name, 'short', short, 'teeth', teeth, 'modules', modules, ...
    'offset', L.s1.g.a, 'ratio', t.i, 'line', line, 'hunt_planet', hunt);
end
