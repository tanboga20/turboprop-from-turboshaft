function texts = visibleTexts(root)
%VISIBLETEXTS The texts the components under a root show (the typeset symbols aside).
%   texts = visibleTexts(root) is a 1xN cellstr of the texts of the uicontrols under root
%   (a page or a window): labels (those typeset by TeX aside), buttons, the items of
%   drop-downs, edit fields with their placeholders, the column names and the text
%   cells of tables (a cell array, a string array or a table), the titles of tabs, the text of HTML parts (textOf, without their style, script and code font) and every tooltip; the
%   empty ones left out. CalcPageTest checks the pages with it for underscores and raw
%   ids, NotationTest for underscores and Inf.
%
%   Shared helper of the tests (not a test itself).

texts = {};
for h = reshape(findall(root), 1, [])
    switch class(h)
        case 'matlab.ui.control.Label'
            if ~strcmp(h.Interpreter, 'tex')
                texts = [texts, reshape(cellstr(h.Text), 1, [])]; %#ok<AGROW>
            end
        case 'matlab.ui.control.Button'
            texts = [texts, cellstr(h.Text)]; %#ok<AGROW>
        case 'matlab.ui.control.DropDown'
            texts = [texts, cellstr(h.Items)]; %#ok<AGROW>
        case 'matlab.ui.control.EditField'
            texts = [texts, cellstr(h.Value), cellstr(h.Placeholder)]; %#ok<AGROW>
        case 'matlab.ui.control.Table'
            texts = [texts, cellstr(h.ColumnName(:)')]; %#ok<AGROW>
            data = h.Data;
            if istable(data)                % a table of the page (the summary of a result)
                data = table2cell(data);
            elseif isstring(data)
                data = cellstr(data);
            end
            if iscell(data)                 % its texts; numbers show as numbers
                data = data(cellfun(@(x) ischar(x) || (isstring(x) && isscalar(x)), data));
                texts = [texts, reshape(cellfun(@char, data, 'UniformOutput', false), 1, [])]; %#ok<AGROW>
            end
        case 'matlab.ui.container.Tab'
            texts = [texts, cellstr(h.Title)]; %#ok<AGROW>
        case 'matlab.ui.control.HTML'
            % its text as a reader sees it: no style sheet, no script, and its code font
            % (file citations and names of stored results, written as they are) left out
            html = regexprep(char(h.HTMLSource), '<(style|script|code)[^>]*>.*?</\1>', '');
            % the cells of a table and the paragraphs of a card are texts of their own
            html = regexprep(html, '</(td|th|tr|p|div|li|h\d|button)>', newline);
            texts = [texts, strtrim(strsplit(textOf(html), newline))]; %#ok<AGROW>
        otherwise
            continue
    end
    if isprop(h, 'Tooltip')
        texts = [texts, reshape(cellstr(h.Tooltip), 1, [])]; %#ok<AGROW>
    end
end
texts = texts(~cellfun(@isempty, texts));
end
