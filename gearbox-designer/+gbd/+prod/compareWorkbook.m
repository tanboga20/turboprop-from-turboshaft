function D = compareWorkbook(Q, R)
%COMPAREWORKBOOK Where a production workbook read back differs from its plan.
%   D = gbd.prod.compareWorkbook(Q, R) compares the production plan Q (gbd.prod.plan) with R,
%   its workbook read back (gbd.prod.readWorkbook), table by table and part by part. D is a
%   struct array, empty when both hold the same:
%     sheet, column   ids of gbd.prod.columns; column is '' for a part with another number of
%                     rows than written
%     part            the number of the part, '' for the total and the rule files
%     row             the row within the rows of this part, NaN for column ''
%     written, read   both values as texts in the language of the workbook
%     text_tr, text_en   a sentence that names the place and both values
%   Numbers count as equal to 1e-12 of their size, texts without the spaces at their ends.

D = struct('sheet', {}, 'column', {}, 'part', {}, 'row', {}, 'written', {}, 'read', {}, ...
    'text_tr', {}, 'text_en', {});
for w = gbd.prod.columns()
    C = gbd.prod.rows(Q, w.id, R.lang);
    T = R.(w.id);
    columns = gbd.prod.columns(w.id);
    mine = string(C(:, 1));
    for part = reshape(unique([mine; T.part_no], 'stable'), 1, [])
        a = find(mine == part);
        b = find(T.part_no == part);
        who = {char(part), char(part)};
        if part == ""
            who = gbd.calc.shared.say('readback_no_part');
        end
        if numel(a) ~= numel(b)
            t = gbd.calc.shared.say('readback_diff_rows', both(w), who, numel(a), numel(b));
            D(end + 1) = struct('sheet', w.id, 'column', '', 'part', char(part), 'row', NaN, ...
                'written', sprintf('%d', numel(a)), 'read', sprintf('%d', numel(b)), 'text_tr', t{1}, ...
                'text_en', t{2}); %#ok<AGROW>
            continue
        end
        for j = 2:numel(columns)
            for k = 1:numel(a)
                x = C{a(k), j};
                y = T.(columns(j).id)(b(k));
                if same(x, y)
                    continue
                end
                [x, y] = deal(shown(x, columns(j), R.lang), shown(y, columns(j), R.lang));
                t = gbd.calc.shared.say('readback_diff', both(w), who, k, both(columns(j)), x, y);
                D(end + 1) = struct('sheet', w.id, 'column', columns(j).id, 'part', char(part), 'row', k, ...
                    'written', x, 'read', y, 'text_tr', t{1}, 'text_en', t{2}); %#ok<AGROW>
            end
        end
    end
end
end

function yes = same(x, y)
if isnumeric(x)
    yes = isequaln(x, y) || abs(x - y) <= 1e-12 * max(abs(x), abs(y));
else
    yes = strtrim(string(x)) == strtrim(y);
end
end

function s = shown(x, column, lang)
% A value as a text: a number with every digit it needs, a state as its word.
if isnumeric(x) && ~isnan(x)
    s = gbd.ui.valueText(x, lang, 'Significant', 15);
elseif isnumeric(x) || strlength(x) == 0
    s = gbd.ui.str('readback_blank', lang);
elseif strcmp(column.type, 'state') && ~contains(x, ' ') && isfield(gbd.ui.str(lang), ['production_state_' char(x)])
    s = gbd.ui.str(['production_state_' char(x)], lang);
else
    s = char(x);
end
end

function t = both(w)
t = {w.label_tr, w.label_en};
end
