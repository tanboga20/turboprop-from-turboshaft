function texts = shownTexts(fig)
%SHOWNTEXTS Every text the visible components of a figure show, their tooltips too.
%   texts = shownTexts(fig) is a 1xN cellstr; of an HTML part its source without styles,
%   scripts and pictures.

texts = {fig.Name};
C = findall(fig);
for h = reshape(C(arrayfun(@isShown, C)), 1, [])
    for prop = {'Text', 'Title', 'Value', 'Placeholder', 'Items', 'ColumnName', 'Data', 'HTMLSource', 'String', 'Tooltip'}
        if ~isprop(h, prop{1})
            continue
        end
        t = h.(prop{1});
        if istable(t)
            t = table2cell(t);
        end
        if iscell(t)
            t = t(cellfun(@(x) ischar(x) || isstring(x), t));
        elseif ~ischar(t) && ~isstring(t)
            continue
        end
        t = string(t);
        t = cellstr(reshape(t(~ismissing(t)), 1, []));
        texts = [texts, regexprep(t, {'<(style|script)[^>]*>.*?</\1>', 'data:[\w/+-]+;base64,[\w+/=]*'}, '')]; %#ok<AGROW>
    end
end
texts = unique(texts(~cellfun(@isempty, texts)), 'stable');
end
