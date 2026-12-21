function [F, R] = ratingRows(r, rs, internal, YX)
%RATINGROWS The result rows of a rating: F the forces of r, R the factors, stresses and
%   safeties of r and of the static rating rs, each with its source; YX the size factor
%   of the rated bending safeties (the static ones take 1).
%   The root method follows from r (gbd.calc.gearpair.rate): Method B of ISO 6336-3:2019
%   when r has Y_F1, the design's root model otherwise. The design's root model, of the
%   DIN 3990-3 method C type, with Y_FS and Y_eps (turboprop-from-turboshaft
%   calc/rgb_sizing/iso6336_lite.m:43-45, 90-104), and the design's Z_B = 1 for the pinion
%   of an internal pair: a row has one source for both languages, so these citations are
%   kept free of words (the sources panel says them in full). Under Method B the ring of
%   an internal pair keeps the design's root model.
design = 'DIN 3990-3, C (YFS·Yε); turboprop-from-turboshaft calc/rgb_sizing/iso6336_lite.m:43-45, 90-104';
srcB = 'ISO 6336-2:2019, (17)–(23)';
srcD = srcB;
if internal
    srcB = 'turboprop-from-turboshaft';
    srcD = 'ISO 6336-2:2019, 6.3';
end
F = [row('Ft', 'F_t', r.Ft, 'N', 'Ft', 'ISO 6336-1:2019, (1)')
    row('Fr', 'F_r', r.Fr, 'N', 'Fr', 'ISO 6336-1:2019, (1); ISO 21771-1:2024, (67)')
    row('Fa', 'F_a', r.Fa, 'N', 'Fa', 'ISO 6336-1:2019, (1); ISO 21771-1:2024, (71)')].';
contact = {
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
    };
if ~isfield(r, 'Y_F1')
    bending = {
        'Y_eps',    'Y_\epsilon',        r.Y_eps,     '–',   'Y_eps',    design
        'Y_beta',   'Y_\beta',           r.Y_beta,    '–',   'Y_beta',   'ISO 6336-3:2019, (66), (67)'
        'Y_FS1',    'Y_{FS1}',           r.Y_FS1,     '–',   'Y_FS',     design
        'Y_FS2',    'Y_{FS2}',           r.Y_FS2,     '–',   'Y_FS',     design
        'sigma_F1', '\sigma_{F1}',       r.sigma_F1,  'MPa', 'sigma_F',  design
        'sigma_F2', '\sigma_{F2}',       r.sigma_F2,  'MPa', 'sigma_F',  design
        };
else
    b = 'ISO 6336-3:2019, ';
    bending = {
        'Y_beta',     'Y_\beta',             r.Y_beta,                '–',   'Y_beta',     [b '(66), (67)']
        'eps_alphan', '\epsilon_{\alpha n}', r.eps_alphan,            '–',   'eps_alphan', [b '(15), (17)']
        'f_eps',      'f_\epsilon',          r.f_eps,                 '–',   'f_eps',      [b '(10)–(14)']
        };
    for k = 1:2 - internal
        n = sprintf('%d', k);
        bending = [bending
            {['s_Fn' n],      ['s_{Fn' n '}'],      r.(['s_Fn' n]),               'mm', 's_Fn',      [b '(26)–(30)']
             ['rho_F' n],     ['\rho_{F' n '}'],    r.(['rho_F' n]),              'mm', 'rho_F',     [b '(31)']
             ['h_Fe' n],      ['h_{Fe' n '}'],      r.(['h_Fe' n]),               'mm', 'h_Fe',      [b '(18)–(25), (32)']
             ['alpha_Fen' n], ['\alpha_{Fen' n '}'], rad2deg(r.(['alpha_Fen' n])), '°',  'alpha_Fen', [b '(23)–(25)']
             ['Y_F' n],       ['Y_{F' n '}'],       r.(['Y_F' n]),                '–',   'Y_F',       [b '(9)']
             ['Y_S' n],       ['Y_{S' n '}'],       r.(['Y_S' n]),                '–',   'Y_S',       [b '(62)–(64)']}]; %#ok<AGROW>
    end
    if internal
        bending = [bending
            {'Y_eps', 'Y_\epsilon', r.Y_eps, '–', 'Y_eps', design
             'Y_FS2', 'Y_{FS2}',    r.Y_FS2, '–', 'Y_FS',  design}];
    end
    sigma2 = {'sigma_F2', '\sigma_{F2}', r.sigma_F2, 'MPa', 'sigma_F_B', [b '(3), (4)']};
    if internal
        sigma2 = {'sigma_F2', '\sigma_{F2}', r.sigma_F2, 'MPa', 'sigma_F', design};
    end
    bending = [bending
        {'Y_B',      'Y_B',          r.Y_B,      '–',   'Y_B',       [b '(68)']
         'Y_DT',     'Y_{DT}',       r.Y_DT,     '–',   'Y_DT',      [b '(72)']
         'sigma_F1', '\sigma_{F1}',  r.sigma_F1, 'MPa', 'sigma_F_B', [b '(3), (4)']}
        sigma2];
end
safety = {
    'Y_X',      'Y_X',               YX,          '–',   'Y_X',      'ISO 6336-3:2019, YX (case-hardened steel)'
    'S_F1',     'S_{F1}',            r.S_F1,      '–',   'S_F_YX',   'ISO 6336-3:2019, (1), (5)'
    'S_F2',     'S_{F2}',            r.S_F2,      '–',   'S_F_YX',   'ISO 6336-3:2019, (2), (5)'
    'S_H_st',   'S_{H,st}',          rs.S_H,      '–',   'S_H_st',   'ISO 6336-2:2019, (1), (2)'
    'S_F1_st',  'S_{F1,st}',         rs.S_F1,     '–',   'S_F_st',   'ISO 6336-3:2019, (1), (5)'
    'S_F2_st',  'S_{F2,st}',         rs.S_F2,     '–',   'S_F_st',   'ISO 6336-3:2019, (2), (5)'
    };
list = [contact; bending; safety];
R = gbd.calc.row();
for k = 1:size(list, 1)
    R(end + 1) = row(list{k, :}); %#ok<AGROW>
end
end
