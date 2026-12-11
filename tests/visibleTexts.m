function texts = visibleTexts(root)
%VISIBLETEXTS The texts the components under a root show (the typeset symbols aside).
%   texts = visibleTexts(root) is a 1xN cellstr of the texts of the uicontrols under root
%   (a page or a window): labels (those typeset by TeX aside), buttons, the items of
%   drop-downs, edit fields with their placeholders, the column names and cells of
%   tables, the titles of tabs, the text of HTML parts (textOf) and every tooltip; the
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
            if iscell(h.Data)
                texts = [texts, reshape(cellstr(h.Data), 1, [])]; %#ok<AGROW>
            end
        case 'matlab.ui.container.Tab'
            texts = [texts, cellstr(h.Title)]; %#ok<AGROW>
        case 'matlab.ui.control.HTML'
            texts = [texts, {textOf(h.HTMLSource)}]; %#ok<AGROW>
        otherwise
            continue
    end
    if isprop(h, 'Tooltip')
        texts = [texts, reshape(cellstr(h.Tooltip), 1, [])]; %#ok<AGROW>
    end
end
texts = texts(~cellfun(@isempty, texts));
end
