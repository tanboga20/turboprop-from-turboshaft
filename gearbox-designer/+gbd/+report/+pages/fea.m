function [B, D] = fea(F)
%FEA The report and the data of the stored finite element results of the T700 example.
%   [B, D] = gbd.report.pages.fea(F) for the set F of gbd.fea.load: each result with its
%   value, the value of the hand calculation beside it and its drawing, and in the appendix
%   the notes of the check on each and the results that are not shown with the reason. They are stored results, not those of the
%   design of the user, and the report says so.

T = F.items;
n = height(T);
B = start('design.fea', say('fea_lead', n), '', {say('fea_purpose_1'), say('fea_purpose_2')});
% a file of the earlier study in words; the report typesets the symbols
pair = @(v, k) {gbd.report.citationWords(char(T.([v '_tr'])(k)), 'tr'), gbd.report.citationWords(char(T.([v '_en'])(k)), 'en')};
C = cell(n, 6);
for k = 1:n
    C(k, :) = {T.order(k), pair('title', k), numbers(T.value(k)), dash(T.unit(k)), numbers(T.analytic_value(k)), ...
        pair('analytic_method', k)};
end
[~, D] = listed('fea_items', say('fea_title'), say('fea_note'), {say('col_no'), say('col_result'), say('col_value'), ...
    say('col_unit'), say('col_hand'), say('col_hand_how')}, C);
b = listed('x', {'', ''}, {'', ''}, {say('col_no'), say('col_result'), say('col_value'), say('col_unit'), say('col_hand')}, ...
    C(:, 1:5), 'Widths', [6 46 18 12 18]);
B = gbd.report.doc.add(B, 'inputs', paragraph('fea_inputs'));
B = gbd.report.doc.add(B, 'method', paragraph('fea_method'));
B = gbd.report.doc.add(B, 'results', {paragraph('fea_results'), b});
for k = 1:n
    if T.figure(k) ~= "none"
        B = gbd.report.doc.add(B, 'figures', gbd.report.doc.figure(@(lang) copied(F, k, lang), pair('title', k), pair('caption', k)));
    end
end
B = gbd.report.doc.add(B, 'limits', {paragraph('fea_limits'), paragraph('fea_appendix', height(F.excluded))});
noted = find(strlength(T.caveat_tr) > 0 & ~ismissing(T.caveat_tr));
if ~isempty(noted)
    C = arrayfun(@(k) {pair('title', k), pair('caveat', k)}, noted, 'UniformOutput', false);
    [b, d] = listed('fea_notes', say('fea_notes_title'), say('fea_notes_note'), {say('col_result'), say('col_note')}, ...
        vertcat(C{:}), 'Widths', [30 70]);
    B = gbd.report.doc.add(B, 'appendix', b);
    D(end + 1) = d;
end
X = F.excluded;
if height(X) > 0
    C = arrayfun(@(k) cellfun(@(v) {gbd.report.citationWords(char(X.([v '_tr'])(k)), 'tr'), ...
        gbd.report.citationWords(char(X.([v '_en'])(k)), 'en')}, {'item', 'reason'}, 'UniformOutput', false), ...
        (1:height(X)).', 'UniformOutput', false);
    [b, d] = listed('fea_excluded', say('fea_excluded_title'), say('fea_excluded_note'), {say('col_result'), say('col_why')}, ...
        vertcat(C{:}), 'Widths', [40 60]);
    B = gbd.report.doc.add(B, 'appendix', b);
    D(end + 1) = d;
end
B = gbd.report.doc.add(B, 'sources', paragraph('fea_source'));
end

function file = copied(F, k, lang)
% The figure of a result in a file of its own, which the report deletes after reading.
img = gbd.fea.figureImage(F, k, lang);
file = [tempname '.png'];
bytes = matlab.net.base64decode(extractAfter(img.src, 'base64,'));
fid = fopen(file, 'w');
fwrite(fid, bytes);
fclose(fid);
end

function t = numbers(v)
% The numbers of a value of the set in the format of each language.
t = {dash(v), dash(v)};
langs = {'tr', 'en'};
for j = 1:2
    [n, words] = regexp(t{j}, '\d+(?:\.\d+)?(?:e\d+)?', 'match', 'split');
    for k = 1:numel(n)
        if contains(n{k}, 'e')
            n{k} = gbd.ui.fmt(str2double(n{k}), langs{j});
        elseif j == 1
            n{k} = strrep(n{k}, '.', ',');
        end
    end
    t{j} = strjoin(words, n);
end
end

function s = dash(v)
s = '–';
if ~ismissing(v) && strlength(v) > 0
    s = gbd.ui.prose(char(v), 'plain');
end
end
