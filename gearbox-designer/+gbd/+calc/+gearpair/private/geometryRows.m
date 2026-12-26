function R = geometryRows(G, internal)
%GEOMETRYROWS The result rows of the geometry G (gbd.calc.gearpair.geometry): diameters,
%   pressure angles, centre distances, contact ratios, undercut limits, start of contact,
%   root form and tip thickness, each with its formula of ISO 21771-1:2024. The second
%   gear's undercut limit, start of contact and root form only in an external pair.
src = 'ISO 21771-1:2024, ';
list = {
    'd1',        'd_1',              G.d1,                'mm', 'd',         '(1), (2)'
    'd2',        'd_2',              G.d2,                'mm', 'd',         '(1), (2)'
    'db1',       'd_{b1}',           G.db1,               'mm', 'db',        '(6)'
    'db2',       'd_{b2}',           G.db2,               'mm', 'db',        '(6)'
    'da1',       'd_{a1}',           G.da1,               'mm', 'da',        '(36)'
    'da2',       'd_{a2}',           G.da2,               'mm', 'da',        '(36)'
    'df1',       'd_{f1}',           G.df1,               'mm', 'df',        '(37)'
    'df2',       'd_{f2}',           G.df2,               'mm', 'df',        '(37)'
    'dw1',       'd_{w1}',           G.dw1,               'mm', 'dw',        '(67)'
    'dw2',       'd_{w2}',           G.dw2,               'mm', 'dw',        '(68)'
    'alpha_t',   '\alpha_t',         rad2deg(G.alpha_t),  '°',  'alpha_t',   '(8)'
    'alpha_wt',  '\alpha_{wt}',      rad2deg(G.alpha_wt), '°',  'alpha_wt',  '(65), (66)'
    'a',         'a',                G.a,                 'mm', 'a',         '(76)'
    'aw',        'a_w',              G.aw,                'mm', 'aw',        '(65)'
    'y',         'y',                G.y,                 '–',  'y',         '(76)'
    'xsum_aw',   'x_2 \pm x_1',      round(G.xsum_aw, 9), '–',  'xsum',      '(77)'
    'eps_alpha', '\epsilon_\alpha',  G.eps_alpha,         '–',  'eps_alpha', '(94), (113)'
    'eps_beta',  '\epsilon_\beta',   G.eps_beta,          '–',  'eps_beta',  '(116)'
    'eps_gamma', '\epsilon_\gamma',  G.eps_gamma,         '–',  'eps_gamma', '(120)'
    'x_min1',    'x_{1,min}',        G.x_min1,            '–',  'x_min',     '(263)'
    'x_min2',    'x_{2,min}',        G.x_min2,            '–',  'x_min',     '(263)'
    'g_f1',      'g_{f1}',           G.g_f1,              'mm', 'g_f1',      '(101), (104)'
    'dNf1',      'd_{Nf1}',          G.dNf1,              'mm', 'dNf',       '(79)'
    'dFf1',      'd_{Ff1}',          G.dFf1,              'mm', 'dFf',       '(256)'
    'g_f2',      'g_{f2}',           G.g_f2,              'mm', 'g_f2',      '(101), (104)'
    'dNf2',      'd_{Nf2}',          G.dNf2,              'mm', 'dNf',       '(86)'
    'dFf2',      'd_{Ff2}',          G.dFf2,              'mm', 'dFf',       '(256)'
    's_an1',     's_{an1}',          G.s_an1,             'mm', 's_an',      '(16), (43), (53)'
    's_an2',     's_{an2}',          G.s_an2,             'mm', 's_an',      '(16), (43), (53)'
    };
if internal
    list = list(~ismember(list(:, 1), {'x_min2', 'g_f2', 'dNf2', 'dFf2'}), :);
end
R = gbd.calc.row();
for k = 1:size(list, 1)
    R(end + 1) = row(list{k, 1}, list{k, 2}, list{k, 3}, list{k, 4}, list{k, 5}, ...
        [src list{k, 6}]); %#ok<AGROW>
end
end
