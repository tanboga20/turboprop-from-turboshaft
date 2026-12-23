function html = itemHtml(item, lang, img)
%ITEMHTML The card of one FEA (T700) item as an HTML section, for the app's FEA tool.
%   html = gbd.fea.itemHtml(item, lang, img)
%
%   item is a row of D.items (gbd.fea.load), lang 'tr' or 'en' and img its figure as
%   gbd.fea.figureImage gives it: struct('src', data URI, 'width', pixels), or [] for
%   none; the image is fitted to the card's width. Like gbd.report.entryHtml the result
%   is a <section class="card"> part that the caller puts in a page with the style sheet
%   gbd.report.entryHtml('css'), whose classes it uses beside inline styles. In order:
%     the title, 'id · title' (the texts refer to each other by their ids);
%     the value (<p id="fea-value">): each ' | ' group of value with the same group of
%       unit in brackets, the numbers in the format of lang (gbd.ui.fmtNumbers), e.g.
%       '9 / 25 / 46 | 1.802 / 1.891 / 5.556 / 5.582 / 8.370 [Hz]' in Turkish, a pure
%       number (–) without a unit; under it what the numbers are (value_names);
%     the figure right under it and the caption, which explains the item in every card, in
%       paragraphs (two spaces in the text start a new one, in the audit note too);
%     the analytic counterpart (<div id="fea-analytic">): each group of analytic_value
%       is numbers and their own unit (the part after its last space), shown as the
%       value; a group '—' alone has no counterpart and keeps no unit; then the method;
%       only the method when analytic_value is empty;
%     the design state; the audit note (its verdict first);
%     the source notes, folded: value_source, analytic_source and figure_source as
%       written in English in both languages, without the drawing specification of
%       figure_source (from 'Drawing spec:' on, gbd.fea.drawFigure's).
%   The texts of the set are written in the number format of their language already;
%   only value and analytic_value are converted. Every text is HTML-escaped; the
%   caption, the method, the state and the audit note have their symbols typeset and
%   their names of stored results in code font (gbd.fea.prose), and each source note, a
%   reference to reproduce the number, is in code font whole.

T = gbd.ui.str(lang);                                   % gbd:ui:lang for another language
lang = char(lang);
text = @(name) char(item.([name '_' lang]));
label = @(id, s) sprintf('<span class="label">%s</span> %s', gbd.ui.esc(T.(id)), s);
parts = {sprintf('<section class="card">\n<h2>%s</h2>\n', gbd.ui.esc([char(item.id) ' · ' text('title')]))};
parts{end + 1} = sprintf('<p id="fea-value">%s</p>\n', ...
    label('ui_fea_value', gbd.ui.esc(valueGroups(item, lang))));
parts{end + 1} = sprintf('<p class="muted">%s</p>\n', gbd.fea.prose(text('value_names'), 'html', lang));
if ~isempty(img)
    parts{end + 1} = sprintf('<img src="%s" alt="%s" style="max-width:100%%;height:auto">\n', ...
        img.src, gbd.ui.esc([T.ui_fea_figure ': ' char(item.id)]));
end
parts{end + 1} = paragraphs(text('caption'), lang);
method = gbd.fea.prose(text('analytic_method'), 'html', lang);
if strlength(item.analytic_value) == 0
    analytic = sprintf('<p>%s</p>', label('ui_fea_analytic', method));
else
    analytic = sprintf('<p>%s</p><p>%s</p>', label('ui_fea_analytic', ...
        gbd.ui.esc(counterparts(item.analytic_value, lang))), method);
end
parts{end + 1} = sprintf('<div id="fea-analytic">%s</div>\n', analytic);
parts{end + 1} = sprintf('<p>%s</p>\n', label('ui_fea_state', gbd.fea.prose(text('design_state'), 'html', lang)));
caveat = strsplit(text('caveat'), '  ');
parts{end + 1} = sprintf('<p class="note">%s</p>\n', label('ui_fea_caveat', gbd.fea.prose(caveat{1}, 'html', lang)));
parts{end + 1} = paragraphs(strjoin(caveat(2:end), '  '), lang);
sources = {'ui_fea_value', item.value_source; 'ui_fea_analytic', item.analytic_source; ...
    'ui_fea_figure', extractBefore(item.figure_source + "Drawing spec:", "Drawing spec:")};
notes = '';
for j = 1:size(sources, 1)
    if strlength(strtrim(sources{j, 2})) > 0
        notes = [notes sprintf('<p class="ref">%s</p>\n', ...
            label(sources{j, 1}, ['<code>' gbd.ui.esc(strtrim(sources{j, 2})) '</code>']))]; %#ok<AGROW>
    end
end
parts{end + 1} = sprintf(['<details><summary class="label" style="cursor:pointer;margin-top:12px">' ...
    '%s</summary>\n%s</details>\n</section>\n'], gbd.ui.esc(T.ui_fea_sources), notes);
html = [parts{:}];
end

function s = paragraphs(text, lang)
% The text as paragraphs: two spaces in the set start a new one.
s = '';
for p = strsplit(text, '  ')
    if ~isempty(p{1})
        s = [s sprintf('<p>%s</p>\n', gbd.fea.prose(p{1}, 'html', lang))]; %#ok<AGROW>
    end
end
end

function s = valueGroups(item, lang)
% Each value group with the unit of the same group, in brackets.
v = split(item.value, " | ");
u = split(item.unit, " | ");
s = strjoin(arrayfun(@(j) withUnit(gbd.ui.fmtNumbers(v(j), lang), u(j)), 1:numel(v), ...
    'UniformOutput', false), ' | ');
end

function s = withUnit(numbers, unit)
% Numbers with their unit in brackets; a pure number (–) alone.
s = char(numbers);
if unit ~= "–"
    s = sprintf('%s [%s]', s, unit);
end
end

function s = counterparts(value, lang)
% Each analytic group: its numbers, then its own unit in brackets; '—' alone stays.
g = split(value, " | ");
for j = 1:numel(g)
    cut = find(char(g(j)) == ' ', 1, 'last');
    if strtrim(g(j)) ~= "—" && ~isempty(cut)
        g(j) = withUnit(gbd.ui.fmtNumbers(extractBefore(g(j), cut), lang), extractAfter(g(j), cut));
    end
end
s = char(strjoin(g, ' | '));
end
