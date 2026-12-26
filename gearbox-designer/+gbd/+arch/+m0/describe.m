function d = describe(L, lang)
%DESCRIBE Texts of an M0 design for the result views.
%   d = gbd.arch.m0.describe(L, lang)
%
%   The description of M0 in gbd.arch.catalog. L is one design of the M0 run (R.best of
%   gbd.arch.m0.run, res.R.best of gbd.run, or an element of R.best_N), lang 'tr' or
%   'en'. d is a struct with the fields
%     name     name of the architecture in lang: the dictionary row arch_M0_name
%              (data/strings)
%     short    short name, the row arch_M0_short, as the architecture's choice in the
%              app reads
%     teeth    the tooth counts of the pinion and the gear, in symbols the same in both
%              languages, as the first stage of M1 writes them: 'z_1/z_2 = 23/69'
%     modules  the normal module of the stage with two decimals in the number format of
%              lang (gbd.ui.fmt): 'm_n = 2,00 mm' in Turkish
%     offset   the axis offset, the centre distance a of the stage [mm]
%     ratio    the ratio i = z2/z1 of the design [–]
%     line     the gears in words on one line (gbd.arch.stage.lineText)
%     hunt     the hunting teeth of the set, only stated in M0: a struct with hunts
%              (true when gcd(z1, z2) = 1), divisor (gcd(z1, z2)), near (the nearest
%              hunting ratios of the search ranges below and above the target, NaN where
%              they hold none) and speed (the propeller speed each gives at the speed of
%              the pinion, the engine output speed [rpm]); the summary shows it for a set
%              without hunting teeth
%   Error gbd:ui:lang for a language other than 'tr' and 'en'.

T = gbd.ui.str(lang);
t = L.t;
teeth = sprintf('z_1/z_2 = %d/%d', t.z1, t.z2);
modules = sprintf('m_n = %s mm', gbd.ui.fmt(L.s.mn, lang, 'Decimals', 2));
hunt = struct('hunts', t.hunt, 'divisor', gcd(t.z1, t.z2), 'near', t.near, 'speed', L.inp.n ./ t.near);
line = gbd.arch.stage.lineText(lang, {[t.z1 t.z2], L.s.mn});
d = struct('name', T.arch_M0_name, 'short', T.arch_M0_short, 'teeth', teeth, 'modules', modules, ...
    'offset', L.s.g.a, 'ratio', t.u, 'line', line, 'hunt', hunt);
end
