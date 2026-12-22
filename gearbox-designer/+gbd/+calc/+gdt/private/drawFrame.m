function title = drawFrame(ax, lang, characteristic, cells)
%DRAWFRAME The first drawing of the geometric tolerance calculator: the frame, explained.
%   title = drawFrame(ax, lang, characteristic, cells) draws into the axes ax the
%   tolerance frame with the compartments of cells ({tr; en}, gbd.calc.gdt.frame; the
%   symbol alone with a note when they are empty) and under it what the characteristic
%   controls, how it is measured and what it is not; returns its title in lang 'tr' or
%   'en'. The symbol is drawn with lines, since fonts lack some of the fourteen. Its
%   texts come from data/strings/gdt.csv.

str = @(key) gbd.ui.str(key, lang);
ink = [0.10 0.13 0.18];
cells = cells{1 + strcmp(lang, 'en')};
hold(ax, 'on');
top = 100;
h = 13;
x = 0;
for k = 1:max(numel(cells), 1)
    w = 10;
    if k == 2
        w = 7 + 1.9 * numel(cells{2});
    end
    rectangle(ax, 'Position', [x, top - h, w, h], 'EdgeColor', ink, 'LineWidth', 1.4);
    if k == 1
        drawSymbol(ax, characteristic, x + w / 2, top - h / 2, 4.5, ink);
    else
        text(ax, x + w / 2, top - h / 2, cells{k}, 'HorizontalAlignment', 'center', 'FontSize', 13, ...
            'Color', ink, 'Interpreter', 'none');
    end
    x = x + w;
end
head = str(['choice_gdt_characteristic_' characteristic]);
if isempty(cells)
    head = [head ' ' str('gdt_fig_invalid')];
end
text(ax, x + 3, top - h / 2, head, 'FontSize', 12, 'FontWeight', 'bold', 'Color', ink, 'Interpreter', 'none');

y = top - h - 5;
for part = {'controls', 'measure', 'isnot'}
    lines = wrapped([str(['gdt_lead_' part{1}]) ' ' str(['gdt_' part{1} '_' characteristic])], 112);
    text(ax, 0, y, lines, 'VerticalAlignment', 'top', 'FontSize', 9.5, 'Color', ink, 'Interpreter', 'none');
    y = y - 7 * numel(lines) - 4;
end
hold(ax, 'off');
xlim(ax, [-1, 150]);
ylim(ax, [min(y, 0), top + 1]);
ax.Visible = 'off';
title = str('gdt_fig_frame');
end

function lines = wrapped(s, n)
% The text s in lines of at most n characters, broken between words.
lines = {''};
for w = strsplit(s, ' ')
    if isempty(lines{end})
        lines{end} = w{1};
    elseif numel(lines{end}) + 1 + numel(w{1}) <= n
        lines{end} = [lines{end} ' ' w{1}];
    else
        lines{end + 1} = w{1}; %#ok<AGROW>
    end
end
end
