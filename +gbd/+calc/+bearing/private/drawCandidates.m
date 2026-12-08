function title = drawCandidates(ax, lang, cands, L10req)
%DRAWCANDIDATES The drawing of the bearing selector: its candidates by mass and life.
%   title = drawCandidates(ax, lang, cands, L10req) draws into the axes ax the
%   candidates cands of gbd.calc.bearing.select, mass against the modified life L_nm on
%   a logarithmic axis (filled: the bearings that fit; a life not known or not positive
%   has no point), and the line of the required life L10req [h] when it is known, and
%   returns its title in lang 'tr' or 'en'. Its texts come from
%   data/strings/bearing.csv.

mass = [cands.mass];
life = [cands.Lnm_h];
fits = [cands.pass];
known = isfinite(life) & life > 0;
handles = gobjects(0);
names = {};
hold(ax, 'on');
if any(known & ~fits)
    handles(end + 1) = scatter(ax, mass(known & ~fits), life(known & ~fits), 36, ...
        [0.55, 0.55, 0.55]);
    names{end + 1} = gbd.ui.str('bearing_fig_fails', lang);
end
if any(known & fits)
    handles(end + 1) = scatter(ax, mass(known & fits), life(known & fits), 48, ...
        [0.13, 0.55, 0.13], 'filled');
    names{end + 1} = gbd.ui.str('bearing_fig_fits', lang);
end
if isfinite(L10req)
    handles(end + 1) = yline(ax, L10req, '--', 'LineWidth', 1.2);
    names{end + 1} = gbd.ui.str('bearing_fig_req', lang);
end
hold(ax, 'off');
set(ax, 'YScale', 'log');
xlabel(ax, gbd.ui.str('bearing_fig_xlabel', lang));
ylabel(ax, gbd.ui.str('bearing_fig_ylabel', lang), 'Interpreter', 'tex');
legend(ax, handles, names, 'Location', 'best');
title = gbd.ui.str('bearing_fig_title', lang);
end
