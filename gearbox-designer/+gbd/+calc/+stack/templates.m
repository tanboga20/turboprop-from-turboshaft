function [T, info] = templates(kind, g)
%TEMPLATES The contributors of the ready tolerance chains.
%   [T, info] = gbd.calc.stack.templates(kind, g) is the table T of
%   gbd.calc.stack.chain (name, nominal, upper, lower [mm], coef, dist) for the values g:
%
%   'backlash'  the normal backlash of a gear pair [mm],
%       j_bn = -(E_sn1 + E_sn2) cos(alpha_n) +- 2 da sin(alpha_wt) cos(beta_b),
%     + for an external and - for an internal pair. g: z1, z2, mn [mm], alpha_n, beta
%     [deg], x1, x2 (gbd.calc.gearpair.geometry), internal; Es1, Ts1, Es2, Ts2 [µm], the
%     upper deviation E_sns of the tooth thickness (normal plane, negative: thinner) and
%     its tolerance T_sn; Aa [µm], the centre distance within +-Aa; Fr1, Fr2 [µm], the
%     runouts, each an eccentricity of up to F_r/2 that moves the centre distance;
%     optional TH, TG [°C], alphaH, alphaG [1/K], the temperatures and expansion
%     coefficients of the housing (the part that holds the centre distance) and of the
%     gears: from 20 °C the centre distance changes by
%     a_w (alphaH (TH - 20) - alphaG (TG - 20)), a row of its own when it is not zero.
%     (The gears' working radii, their difference in an internal pair, make up a_w.)
%     info: kj (backlash per unit of centre distance), aw [mm], thermal [mm] (the change
%     of the backlash with temperature); aw is NaN when the shifts give no mesh
%   'axial'  the clearance of a shaft on two bearings, g = L_H - L_S - 2 B [mm]: g.LH,
%     tLH the housing length between the shoulders and its +- tolerance, LS, tLS the same
%     of the parts between the bearings, B, tB the ring width (0/-tB), all mm; optional
%     temperatures as above (TG, alphaG the shaft and the rings). info.thermal [mm]
%   'shim'   the thickness of the shim that sets the clearance to g.gset [mm], the axial
%     chain at 20 °C less gset. info: tmin, tmax [mm], the worst-case range of the
%     thickness needed; n, the number of thicknesses one step (g.step [mm]) apart that
%     covers it, both ends included
%   'custom' g is a table nominal, upper, lower, coef, dist with dist 1 (normal) or 2
%     (uniform); the rows left blank are skipped, the others are named row1, row2, ... by
%     their place
%
%   Sources: the backlash of thinner teeth and of a larger centre distance, B. Dengel, "A
%   primer on backlash, its purpose in gear designs", Gear Solutions / KHK-USA, with the
%   helix and the working pressure angle as in the earlier project's
%   calc/tolerances/tl_backlash.m, whose chain and expansion terms these are.

info = struct();
switch kind
    case 'backlash'
        G = gbd.calc.gearpair.geometry(struct('z1', g.z1, 'z2', g.z2, 'mn', g.mn, 'alpha_n', g.alpha_n, ...
            'beta', g.beta, 'b', g.mn, 'x1', g.x1, 'x2', g.x2, 'internal', g.internal, 'haP', 1, ...
            'hfP', 1.25, 'rhofP', 0.38, 'aw', [], 'da1', [], 'da2', []));
        kj = 2 * sin(G.alpha_wt) * cos(G.beta_b);
        cs = -cosd(g.alpha_n);
        ca = (1 - 2 * g.internal) * kj;
        middle = [g.Es1 - g.Ts1 / 2, g.Es2 - g.Ts2 / 2, 0, 0, 0] / 1000;
        half = [g.Ts1 / 2, g.Ts2 / 2, g.Aa, g.Fr1 / 2, g.Fr2 / 2] / 1000;
        T = tableOf({'Esn1', 'Esn2', 'a', 'Fr1', 'Fr2'}, middle, half, -half, [cs, cs, ca, ca, ca]);
        da = G.aw * (expansion(g, 'H') - expansion(g, 'G'));
        if da ~= 0
            T = [T; tableOf({'thermal'}, da, 0, 0, ca)];
        end
        info = struct('kj', kj, 'aw', G.aw, 'thermal', ca * da);
    case {'axial', 'shim'}
        T = tableOf({'LH', 'LS', 'B1', 'B2'}, [g.LH, g.LS, g.B, g.B], [g.tLH, g.tLS, 0, 0], ...
            [-g.tLH, -g.tLS, -g.tB, -g.tB], [1 -1 -1 -1]);
        if strcmp(kind, 'axial')
            dg = g.LH * expansion(g, 'H') - (g.LS + 2 * g.B) * expansion(g, 'G');
            if dg ~= 0
                T = [T; tableOf({'thermal'}, dg, 0, 0, 1)];
            end
            info.thermal = dg;
        else
            T = [T; tableOf({'gset'}, g.gset, 0, 0, -1)];
            limits = T.coef .* (T.nominal + [T.lower, T.upper]);
            info.tmin = sum(min(limits, [], 2));
            info.tmax = sum(max(limits, [], 2));
            info.n = ceil((info.tmax - info.tmin) / g.step - 1e-9) + 1;
        end
    case 'custom'
        rows = find(~all(isnan(g{:, :}), 2)).';
        T = tableOf(arrayfun(@(k) sprintf('row%d', k), rows, 'UniformOutput', false), ...
            g.nominal(rows), g.upper(rows), g.lower(rows), g.coef(rows));
        T.dist(g.dist(rows) == 2) = {'uniform'};
    otherwise
        error('gbd:calc:stack', 'Unknown chain template ''%s''.', kind);
end
end

function T = tableOf(names, nominal, upper, lower, coef)
% The chain table of these columns, every contributor normal.
T = table(names(:), nominal(:), upper(:), lower(:), coef(:), repmat({'normal'}, numel(names), 1), ...
    'VariableNames', {'name', 'nominal', 'upper', 'lower', 'coef', 'dist'});
end

function e = expansion(g, part)
% The relative expansion alpha (T - 20 °C) of part 'H' or 'G'; 0 when g gives none.
e = 0;
if isfield(g, ['T' part]) && isfield(g, ['alpha' part])
    e = g.(['alpha' part]) * (g.(['T' part]) - 20);
end
end
