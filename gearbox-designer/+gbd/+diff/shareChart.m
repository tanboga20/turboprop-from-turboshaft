function title_ = shareChart(ax, X, lang)
%SHARECHART The drawing of what each changed input does to the mass on its own.
%   title_ = gbd.diff.shareChart(ax, X, lang) draws the shares of the comparison X
%   (gbd.diff.explain, its field S) into the axes ax and returns the title in lang ('tr' or
%   'en'): one bar per input with a share, the largest at the top, then what the inputs do
%   together and the total. Inputs without a share in the mass, and those whose share is not
%   known, are not drawn; the table of the shares (gbd.diff.tables) names them.

S = X.S;
R = S.rows(strcmp({S.rows.status}, 'ok'));
[~, order] = sort(abs([R.mass]), 'descend');
R = R(order);
names = cell(1, numel(R));
for k = 1:numel(R)
    names{k} = R(k).(['label_' lang]);
    if isscalar(R(k).ids)
        label = labelOf(struct('id', R(k).ids{1}, 'label_tr', R(k).label_tr, 'label_en', R(k).label_en));
        names{k} = label{1 + strcmp(lang, 'en')};
    end
end
value = [R.mass];
if S.complete && numel(R) > 1
    value = [value, S.together.mass, S.total.mass];
    names = [names, {gbd.ui.str('diff_share_together', lang), gbd.ui.str('diff_share_total', lang)}];
end
title_ = gbd.ui.str('diff_fig_shares', lang);
bars(ax, value, names, numel(value) * (S.complete && numel(R) > 1), lang);
title(ax, title_, 'Interpreter', 'none', 'FontSize', 11);
end
