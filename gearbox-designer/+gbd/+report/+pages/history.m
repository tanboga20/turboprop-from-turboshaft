function [B, D] = history(H)
%HISTORY The report and the data of the calculations the app remembers.
%   [B, D] = gbd.report.pages.history(H) for the history H (gbd.history.rows gives its
%   table), newest first.

T = {gbd.history.rows(H, 'tr'), gbd.history.rows(H, 'en')};
cols = T{1}.Properties.VariableNames;
C = cell(height(T{1}), numel(cols));
for i = 1:size(C, 1)
    for j = 1:numel(cols)
        C{i, j} = {char(T{1}.(cols{j})(i)), char(T{2}.(cols{j})(i))};
    end
end
heads = cellfun(@(c) both(['ui_hist_col_' lower(c)]), cols, 'UniformOutput', false);
B = start('design.history', say('hist_lead', numel(H)), '', {say('hist_purpose')});
[b, D] = listed('history_rows', say('hist_title'), say('hist_note'), heads, C, 'Widths', [5 15 27 10 20 5 9 9]);
B = gbd.report.doc.add(B, 'results', b);
B = gbd.report.doc.add(B, 'inputs', paragraph('hist_inputs'));
B = gbd.report.doc.add(B, 'limits', paragraph('hist_limits'));
end
