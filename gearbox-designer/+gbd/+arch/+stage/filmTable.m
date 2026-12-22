function K = filmTable()
%FILMTABLE The film of a full journal bearing by relative width and eccentricity.
%   K = gbd.arch.stage.filmTable() reads data/plain_film.csv, the app's own solution of
%   the Reynolds equation (gbd.calc.plainbearing.reynolds, written by make_film_table),
%   once in a MATLAB session. K has the fields
%     BD         relative widths B/D, 0.25 to 1.50 in steps of 0.125 (11 x 1)
%     eps        relative eccentricities, 0.05 to 0.98 (1 x 22)
%     logSo      ln of the Sommerfeld number                          (11 x 22)
%     beta_deg   attitude angle [°]                                   (11 x 22)
%     fpsi       coefficient of friction f'/psi, the whole gap filled (11 x 22)
%     Q3         flow coefficient of the side flow Q3*                (11 x 22)
%     fine       ln So, beta_deg and Q3 at closely spaced eccentricities, by pchip in eps:
%                a struct with eps (1 x n), logSo, beta_deg and Q3 (11 x n), which
%                gbd.arch.stage.plainPlanet reads by linear interpolation

persistent kept
if isempty(kept)
    root = fileparts(fileparts(fileparts(fileparts(mfilename('fullpath')))));
    file = fullfile(root, 'data', 'plain_film.csv');
    M = readmatrix(file, 'Delimiter', ';', 'NumHeaderLines', 1, 'DecimalSeparator', '.');
    BD = unique(M(:, 1));                   % columns BD;eps;So;beta_deg;fpsi;Q3
    e = unique(M(:, 2))';
    grid = @(k) reshape(M(:, k), numel(e), numel(BD))';
    K = struct('BD', BD, 'eps', e, 'logSo', log(grid(3)), 'beta_deg', grid(4), ...
        'fpsi', grid(5), 'Q3', grid(6));
    x = linspace(e(1), e(end), 466);        % steps of 0.002
    K.fine = struct('eps', x, 'logSo', pchip(e, K.logSo, x), ...
        'beta_deg', pchip(e, K.beta_deg, x), 'Q3', pchip(e, K.Q3, x));
    kept = K;
end
K = kept;
end
