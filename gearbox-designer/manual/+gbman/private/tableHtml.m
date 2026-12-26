function html = tableHtml(heads, rows, right, cls)
%TABLEHTML A table: its column headings, its rows (cells of HTML), the columns set right.
%   html = tableHtml(heads, rows, right, cls); heads is a 1xm cellstr, rows an n x m one,
%   right 1xm logical, cls the class of the table. A row of which only the first cell is
%   filled and marked with '\group' is a heading over the whole width; one marked with
%   '\under' belongs to the row above it, and stays on its page.

m = numel(heads);
side = repmat({''}, 1, m);
side(right) = {' class="num"'};
h = cellfun(@(c, s) sprintf('<th%s>%s</th>', s, c), heads, side, 'UniformOutput', false);
body = '';
open = false;
for r = 1:size(rows, 1)
    first = rows{r, 1};
    if startsWith(first, '\group')
        if open
            body = [body sprintf('</tbody>\n')]; %#ok<AGROW>
        end
        body = [body sprintf('<tbody class="group"><tr><td colspan="%d">%s</td></tr></tbody>\n', m, first(7:end))]; %#ok<AGROW>
        open = false;
    elseif startsWith(first, '\under')
        body = [body sprintf('<tr class="under"><td colspan="%d">%s</td></tr>\n', m, first(7:end))]; %#ok<AGROW>
    else
        if open
            body = [body sprintf('</tbody>\n')]; %#ok<AGROW>
        end
        cells = cellfun(@(c, s) sprintf('<td%s>%s</td>', s, c), rows(r, :), side, 'UniformOutput', false);
        body = [body '<tbody><tr>' [cells{:}] sprintf('</tr>\n')]; %#ok<AGROW>
        open = true;
    end
end
if open
    body = [body sprintf('</tbody>\n')];
end
html = sprintf('<table class="%s">\n<thead><tr>%s</tr></thead>\n%s</table>\n', cls, [h{:}], body);
end
