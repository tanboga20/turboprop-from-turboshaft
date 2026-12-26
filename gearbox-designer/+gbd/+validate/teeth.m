function H = teeth()
%TEETH The checks of the two calculations below and on the tooth flank, in words and numbers.
%   H = gbd.validate.teeth() runs gbd.calc.film.micropitting on published examples and
%   gbd.calc.film.fracture against an integration of the app's own (gbd.validate.shearBelow), and
%   has the texts for the page and the report of the validation, each a pair {tr, en}:
%     film, fracture    each a struct with title, intro (cell of paragraphs), heads, rows (a cell
%                       with a row per comparison: numbers and pairs) and classes ('pass' or
%                       'finding' per row)
%     points            the film at seven points of the first example: published and app
%     slow              a row per case of the test gear: the film without and with tip relief and
%                       the limit for an oil without a test
%     most              a row per gear pair of the fracture: the greatest exposure and its depth [mm]
%                       in the second calculation, then in the app
%   The allowed difference is that of a stage ratio (gbd.validate.band).
%
%   Published values: AGMA 22FTM23, Tables 1 and 3, and R. Olson, M. Michaud, J. Keller, Case Study
%   of ISO/TS 6336-22 Micropitting Method, NREL 2020 (osti.gov/biblio/1668850), Tables 1, 3, 4 and
%   6 and the graph below Table 1. The data of the first oil are those of its maker (ISO VG 32,
%   mineral). For flank fracture no worked example is known to the app.

limit = gbd.validate.band('ratio');
say = @(key, varargin) gbd.calc.shared.say(['design_val_' key], varargin{:});

% ---------------------------------------------------------------- the film
m = struct('z1', 37, 'z2', 163, 'mn', 5.9, 'alpha_n', 20, 'beta', 10, 'b', 280, 'x1', 0.2407, 'x2', -0.0876, ...
    'internal', false, 'da1', 236.3, 'da2', 987.29, 'T1', 12209.3, 'n1', 7582, 'K', 1.417, 'K_rest', 1, 'Ra', 0.405, ...
    'relief', false, 'driver', 1);
c = gbd.calc.film.path(m);
q = struct('oil', mineral(32, 5.3, 868), 'T_oil', 54, 'class', 'low', 'T_M', 60);
r = gbd.calc.film.micropitting(m, q, c);
H.points = [2.12, 2.97, 3.77, 3.83, 3.74, 3.67, 3.35; r.path(1:7)];
F = cell(0, 6);
state = {};
for v = [60, 82.93, 100; 2.12, 1.29, 0.95]
    q.T_M = v(1);
    r = gbd.calc.film.micropitting(m, q, c);
    add(say('teeth_fast', v(1)), v(2), r.lam);
end
m = struct('z1', 20, 'z2', 30, 'mn', 3.629, 'alpha_n', 20, 'beta', 0, 'b', 13.97, 'x1', 0.11012, 'x2', 0.11012, ...
    'internal', false, 'da1', 82.042, 'da2', 116.716, 'T1', 265, 'n1', 2250, 'K', 1.0826, 'K_rest', 1, 'Ra', 0.28, ...
    'relief', false, 'driver', 1);           % x1 and x2 give the printed centre distance, 91.5 mm
c = gbd.calc.film.path(m);
H.slow = cell(0, 3);
for v = [427.9, 211.9, 215.5, 68.2, 211.9, 211.9; 30.6, 18.7, 19.0, 8.5, 18.7, 18.7; 265, 265, 265, 265, 300, 400; ...
        0.331, 0.226, 0.237, 0.123, 0.201, 0.147]
    m.T1 = v(3);
    m.relief = true;
    q = struct('oil', mineral(v(1), v(2), 43.37 * log10(v(1)) + 805.5), 'T_oil', 80, 'class', 'low');
    r = gbd.calc.film.micropitting(m, q, c);
    relieved = r.lam;
    m.relief = false;
    r = gbd.calc.film.micropitting(m, q, c);
    add(say('teeth_test', v(1), v(3)), v(4), r.lam);
    H.slow(end + 1, :) = {r.lam, relieved, r.limit};
end
worst = 100 * max(abs(H.points(2, :) ./ H.points(1, :) - 1));
ratio = cell2mat(H.slow(:, 1)) ./ cell2mat(F(4:end, 2));
relieved = cell2mat(H.slow(:, 2)) ./ cell2mat(F(4:end, 2));
failed = sum(cell2mat(H.slow(:, 1)) < cell2mat(H.slow(:, 3)));
H.film = struct('title', {say('teeth_film_title')}, 'intro', {{say('teeth_film_1'), ...
    say('teeth_film_2', ceil(worst)), say('teeth_film_3', round(min(ratio), 2), round(max(ratio), 2)), ...
    say('teeth_film_5', round(min(relieved), 2), round(max(relieved), 2)), say('teeth_film_4'), ...
    say('teeth_film_6', size(H.slow, 1), failed)}}, ...
    'heads', {heads({'case', 'published', 'app', 'difference', 'limit', 'state'})}, 'rows', {F}, 'classes', {state});

% ---------------------------------------------------------------- the fracture
F = cell(0, 6);
state = {};
H.most = zeros(0, 4);
for big = [true, false]
    if big
        m = struct('z1', 60, 'z2', 90, 'mn', 6, 'beta', 0, 'b', 100, 'T1', 9000);
        layer = struct('process', 'carburized', 'CHD', 1.2, 'HV_surface', 700, 'HV_core', 400);
    else
        m = struct('z1', 39, 'z2', 31, 'mn', 2.25, 'beta', 0, 'b', 56, 'T1', 400);
        layer = struct('process', 'carburized', 'CHD', 0.5, 'HV_surface', 700, 'HV_core', 400);
    end
    m.alpha_n = 20;
    [m.x1, m.x2, m.internal, m.n1, m.K, m.K_rest, m.Ra, m.relief, m.driver] = deal(0, 0, false, 5000, 1.6, 1, 0.3, false, 1);
    [m.da1, m.da2] = deal(m.mn * (m.z1 + 2), m.mn * (m.z2 + 2));
    r = gbd.calc.film.fracture(m, layer);
    b = 4 * r.rho * r.p / r.P.Er;
    y = [linspace(b, 3 * layer.CHD, 40), [0.5, 1, 1.5, 2] * layer.CHD];
    at = @(x) interp1(r.curve.y, x, y);
    res = -1.25 * (at(r.curve.HV) - layer.HV_core);     % the residual stress up to 300 HV above the core
    own = r.p * gbd.validate.shearBelow(y / b, res / r.p) - sqrt(2 / 15) * abs(res);
    own = own ./ at(r.curve.per) + 0.04;
    app = at(r.curve.A);
    [A, k] = max(own);
    H.most(end + 1, :) = [A, y(k), r.A, r.y];
    add(say('teeth_most', m.mn), A, r.A);
    for k = 41:44
        add(say('teeth_depth', m.mn, y(k)), own(k), app(k));
    end
end
gap = 100 * max(abs(H.most(:, 3) ./ H.most(:, 1) - 1));
H.fracture = struct('title', {say('teeth_fracture_title')}, 'intro', {{say('teeth_fracture_1'), say('teeth_fracture_2'), ...
    say('teeth_fracture_3', ceil(gap)), say('teeth_fracture_4')}}, ...
    'heads', {heads({'place', 'own', 'app', 'difference', 'limit', 'state'})}, 'rows', {F}, 'classes', {state});

    function add(name, wanted, value)
        % A row of the table with its difference and its state.
        off = 100 * (value / wanted - 1);
        state{end + 1} = 'finding';
        if abs(off) <= limit
            state{end} = 'pass';
        end
        F(end + 1, :) = {name, round(wanted, 3), round(value, 3), round(off, 1), limit, ...
            {gbd.ui.str(['design_val_teeth_' state{end}], 'tr'), gbd.ui.str(['design_val_teeth_' state{end}], 'en')}};
    end

    function h = heads(ids)
        % The headings of a table, each {tr, en}.
        h = cellfun(@(id) say(['teeth_col_' id]), ids, 'UniformOutput', false);
    end
end

function oil = mineral(nu40, nu100, rho15)
% A mineral oil as gbd.calc.film.micropitting takes it; its pressure-viscosity coefficient follows
% from the viscosity at 38 °C (ISO/TS 6336-22:2018, Table 2).
eta38 = gbd.calc.shared.walther(nu40, nu100, 38) * (rho15 - 0.7 * 23) * 1e-6;   % N·s/m²
oil = struct('nu40', nu40, 'nu100', nu100, 'rho15', rho15, 'alpha_rho', 0.7 / rho15, 'cp', 2000, ...
    'alpha38', 26.57 * eta38^0.1348);
end
