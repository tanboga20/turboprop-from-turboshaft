function html = excludedHtml(D, lang)
%EXCLUDEDHTML The results not shown in the FEA (T700) tool, as an HTML section.
%   html = gbd.fea.excludedHtml(D, lang)    D of gbd.fea.load, lang 'tr' or 'en'
%
%   The results of the earlier project's final report that the tool does not show, with
%   the reason of each: a <section class="card"> part as gbd.fea.itemHtml gives one. Its
%   title 'Gösterilmeyen sonuçlar' / 'Results not shown', the line on the audit's own
%   estimates in the reasons, then per row its 'id · item', the report pages under the
%   label of the language ('EN 33, 49 | TR 35, 51' reads 'Rapor: EN s. 33, 49 · TR s.
%   35, 51' in Turkish, 'Report: EN p. 33, 49 · TR p. 35, 51' in English) and the reason.
%   Every text is HTML-escaped; the item and the reason have their symbols typeset
%   and their names of stored results in code font (gbd.fea.prose).

T = gbd.ui.str(lang);                                   % gbd:ui:lang for another language
lang = char(lang);
X = D.excluded;
rows = cell(1, height(X));
for k = 1:height(X)
    pages = regexp(char(X.report_ref(k)), '^EN (.+) \| TR (.+)$', 'tokens', 'once');
    rows{k} = sprintf(['<div style="border-top:1px solid #eef0f3;padding:8px 0 2px">\n' ...
        '<p class="label" style="margin:0">%s</p>\n<p class="muted" style="font-size:12.5px;margin:2px 0">%s</p>\n' ...
        '<p style="margin:4px 0">%s</p>\n</div>\n'], ...
        [gbd.ui.esc([char(X.id(k)) ' · ']) gbd.fea.prose(X.(['item_' lang])(k), 'html', lang)], ...
        gbd.ui.esc(sprintf(T.ui_fea_report, pages{:})), gbd.fea.prose(X.(['reason_' lang])(k), 'html', lang));
end
html = sprintf('<section class="card">\n<h2>%s</h2>\n<p class="note">%s</p>\n%s</section>\n', ...
    gbd.ui.esc(T.ui_fea_excluded), gbd.ui.esc(T.ui_fea_estimate), [rows{:}]);
end
