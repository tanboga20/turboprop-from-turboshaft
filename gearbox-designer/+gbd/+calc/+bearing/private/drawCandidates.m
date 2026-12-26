function title = drawCandidates(ax, lang, cands, L10req)
%DRAWCANDIDATES The drawing of the bearing selector: its candidates by mass and life.
%   title = drawCandidates(ax, lang, cands, L10req) draws into the axes ax the
%   candidates cands of gbd.calc.bearing.select, mass against the modified life L_nm on
%   a logarithmic axis (filled: the bearings that fit, in a second colour the catalogue sizes
%   that would have to be made for aircraft; a life not known or not positive has no point),
%   and the line of the required life L10req [h] when it is known, and returns its title in
%   lang 'tr' or 'en'. An aircraft roller has no mass and so no point: those that fit are
%   named under the drawing. Its texts come from data/strings/bearing.csv.

mass = [cands.mass];
life = [cands.Lnm_h];
known = isfinite(life) & life > 0 & isfinite(mass);
kinds = {~[cands.pass] & ~[cands.order], 36, [0.55, 0.55, 0.55], {}, 'bearing_fig_fails'
    [cands.order], 48, [0.85, 0.45, 0.05], {'filled'}, 'bearing_fig_order'
    [cands.pass], 48, [0.13, 0.55, 0.13], {'filled'}, 'bearing_fig_fits'};
handles = gobjects(0);
names = {};
hold(ax, 'on');
for k = 1:size(kinds, 1)
    [of, area, colour, fill, key] = kinds{k, :};
    if any(known & of)
        handles(end + 1) = scatter(ax, mass(known & of), life(known & of), area, colour, fill{:}); %#ok<AGROW>
        names{end + 1} = gbd.ui.str(key, lang); %#ok<AGROW>
    end
end
if isfinite(L10req)
    handles(end + 1) = yline(ax, L10req, '--', 'LineWidth', 1.2);
    names{end + 1} = gbd.ui.str('bearing_fig_req', lang);
end
hold(ax, 'off');
set(ax, 'YScale', 'log');
label = gbd.ui.str('bearing_fig_xlabel', lang);
unknown = {cands([cands.order] & isnan(mass)).designation};
if ~isempty(unknown)
    label = {label, sprintf(gbd.ui.str('bearing_fig_nomass', lang), strjoin(unknown, ', '))};
end
xlabel(ax, label);
ylabel(ax, gbd.ui.str('bearing_fig_ylabel', lang), 'Interpreter', 'tex');
legend(ax, handles, names, 'Location', 'best');
title = gbd.ui.str('bearing_fig_title', lang);
end
