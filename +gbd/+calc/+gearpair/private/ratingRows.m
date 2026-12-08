function [F, R] = ratingRows(r, rs, internal)
%RATINGROWS The result rows of a rating: F the forces of r, R the factors, stresses and
%   safeties of r and of the static rating rs, each with its source.
%   The design's root model, DIN 3990-3 method C type with Y_FS and Y_eps from the
%   turboprop-from-turboshaft final report, IV.C, pp. 16-17, and the design's Z_B = 1 for
%   the pinion of an internal pair: a row has one source for both languages, so these
%   citations are kept free of words (the sources panel says them in full).
design = 'DIN 3990-3, C (YFS·Yε); turboprop-from-turboshaft, IV.C, 16–17';
srcB = 'ISO 6336-2:2019, (17)–(23)';
srcD = srcB;
if internal
    srcB = 'turboprop-from-turboshaft';
    srcD = 'ISO 6336-2:2019, 6.3';
end
F = [row('Ft', 'F_t', r.Ft, 'N', 'Ft', 'ISO 6336-1:2019, (1)')
    row('Fr', 'F_r', r.Fr, 'N', 'Fr', 'ISO 6336-1:2019, (1); ISO 21771-1:2024, (67)')
    row('Fa', 'F_a', r.Fa, 'N', 'Fa', 'ISO 6336-1:2019, (1); ISO 21771-1:2024, (71)')].';
list = {
    'Z_H',      'Z_H',               r.Z_H,       '–',   'Z_H',      'ISO 6336-2:2019, (16)'
    'Z_eps',    'Z_\epsilon',        r.Z_eps,     '–',   'Z_eps',    'ISO 6336-2:2019, (29)–(31)'
    'Z_beta',   'Z_\beta',           r.Z_beta,    '–',   'Z_beta',   'ISO 6336-2:2019, (41)'
    'Z_B',      'Z_B',               r.Z_B,       '–',   'Z_B',      srcB
    'Z_D',      'Z_D',               r.Z_D,       '–',   'Z_D',      srcD
    'sigma_H',  '\sigma_H',          r.sigma_H,   'MPa', 'sigma_H',  'ISO 6336-2:2019, (3)–(5)'
    'S_H1',     'S_{H1}',            r.S_H1,      '–',   'S_Hk',     'ISO 6336-2:2019, (1), (6)'
    'S_H2',     'S_{H2}',            r.S_H2,      '–',   'S_Hk',     'ISO 6336-2:2019, (2), (6)'
    'S_H',      'S_H',               r.S_H,       '–',   'S_H',      'ISO 6336-2:2019, (1), (2)'
    'K_Fbeta',  'K_{F\beta}',        r.K_Fbeta,   '–',   'K_Fbeta',  'ISO 6336-1:2019, (71), (72)'
    'Y_eps',    'Y_\epsilon',        r.Y_eps,     '–',   'Y_eps',    design
    'Y_beta',   'Y_\beta',           r.Y_beta,    '–',   'Y_beta',   'ISO 6336-3:2019, (66), (67)'
    'Y_FS1',    'Y_{FS1}',           r.Y_FS1,     '–',   'Y_FS',     design
    'Y_FS2',    'Y_{FS2}',           r.Y_FS2,     '–',   'Y_FS',     design
    'sigma_F1', '\sigma_{F1}',       r.sigma_F1,  'MPa', 'sigma_F',  design
    'sigma_F2', '\sigma_{F2}',       r.sigma_F2,  'MPa', 'sigma_F',  design
    'S_F1',     'S_{F1}',            r.S_F1,      '–',   'S_F',      'ISO 6336-3:2019, (1), (5)'
    'S_F2',     'S_{F2}',            r.S_F2,      '–',   'S_F',      'ISO 6336-3:2019, (2), (5)'
    'S_H_st',   'S_{H,st}',          rs.S_H,      '–',   'S_H_st',   'ISO 6336-2:2019, (1), (2)'
    'S_F1_st',  'S_{F1,st}',         rs.S_F1,     '–',   'S_F_st',   'ISO 6336-3:2019, (1), (5)'
    'S_F2_st',  'S_{F2,st}',         rs.S_F2,     '–',   'S_F_st',   'ISO 6336-3:2019, (2), (5)'
    };
R = gbd.calc.row();
for k = 1:size(list, 1)
    R(end + 1) = row(list{k, :}); %#ok<AGROW>
end
end
