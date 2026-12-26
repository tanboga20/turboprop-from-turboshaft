function C = controls(app, id)
%CONTROLS What a user can press, fill, choose or read by a heading on the page of a tool.
%   C = gbman.controls(app, id) opens the tool id in the window app (GearboxDesigner, a
%   hidden one will do) and walks its page. C is a 1xN struct array, a control each, once
%   per kind and text, with the fields
%     kind   'button', 'check', 'field', 'list', 'tab', 'column' (the heading of a column
%            of a table), 'table' or 'tree' (one without headings)
%     text   its text in the language of the window: that of a button, a check box, a tab
%            or a column; that of the label beside or above a field or a list; '' when it
%            has none
%     keys   the ids of the dictionary whose text it is (gbd.ui.str; a text with parts the
%            app fills, '%s', matches any filling), those of its tooltip when it has no
%            text, and without a tooltip those of what the empty field or the list shows at
%            first; {} when it is none of them
%     tip    its tooltip, its lines joined; '' for none
%   Controls the page keeps hidden count too: another state of the page shows them.

lang = language(app);
openTool(app, id);
found = {};
for h = reshape(findall(pageRoot(app, id)), 1, [])
    switch class(h)
        case {'matlab.ui.control.Button', 'matlab.ui.control.StateButton'}
            found{end + 1} = {'button', char(strjoin(string(h.Text), ' ')), h}; %#ok<AGROW>
        case 'matlab.ui.control.CheckBox'
            found{end + 1} = {'check', char(h.Text), h}; %#ok<AGROW>
        case {'matlab.ui.control.EditField', 'matlab.ui.control.NumericEditField', 'matlab.ui.control.TextArea', ...
                'matlab.ui.control.Spinner', 'matlab.ui.control.Slider'}
            found{end + 1} = {'field', labelOf(h), h}; %#ok<AGROW>
        case {'matlab.ui.control.DropDown', 'matlab.ui.control.ListBox'}
            found{end + 1} = {'list', labelOf(h), h}; %#ok<AGROW>
        case 'matlab.ui.container.Tab'
            found{end + 1} = {'tab', char(h.Title), h}; %#ok<AGROW>
        case 'matlab.ui.container.Tree'
            found{end + 1} = {'tree', '', h}; %#ok<AGROW>
        case 'matlab.ui.control.Table'
            names = h.ColumnName;
            if ~iscell(names) || isempty(names)
                found{end + 1} = {'table', '', h}; %#ok<AGROW>
                continue
            end
            for n = reshape(names, 1, [])
                found{end + 1} = {'column', char(strjoin(string(n{1}), ' ')), h}; %#ok<AGROW>
            end
    end
end
C = struct('kind', {}, 'text', {}, 'keys', {}, 'tip', {});
seen = {};
for f = found
    [kind, text, h] = f{1}{:};
    text = strtrim(regexprep(text, '\s+', ' '));
    tip = '';
    if isprop(h, 'Tooltip')
        tip = char(strjoin(string(h.Tooltip), ' '));
    end
    if any(strcmp(seen, [kind '|' text]))
        continue
    end
    seen{end + 1} = [kind '|' text]; %#ok<AGROW>
    keys = keysOf(text, lang);
    if isempty(text)
        shown = tip;
        if isempty(tip) && strcmp(kind, 'field') && isprop(h, 'Placeholder')
            shown = char(h.Placeholder);
        elseif isempty(tip) && strcmp(kind, 'list') && ~isempty(h.Items)
            shown = char(h.Items{1});
        end
        keys = keysOf(strtrim(regexprep(shown, '\s+', ' ')), lang);
    end
    C(end + 1) = struct('kind', kind, 'text', text, 'keys', {keys}, 'tip', tip); %#ok<AGROW>
end
end

function s = labelOf(h)
% The text of the label a field belongs to: the nearest one left of it in its row, else
% the nearest above it in its column; '' when there is none. A sentence of the page is no
% label.
LONGEST = 80;               % characters of a label
s = '';
g = h.Parent;
if ~isa(g, 'matlab.ui.container.GridLayout')
    return
end
L = findobj(g.Children, 'flat', '-class', 'matlab.ui.control.Label');
best = Inf;
for k = 1:numel(L)
    text = strtrim(char(strjoin(string(L(k).Text), ' ')));
    if isempty(text) || numel(text) > LONGEST
        continue
    end
    row = L(k).Layout.Row(end);
    col = L(k).Layout.Column;
    if any(h.Layout.Row == row) && col(end) < h.Layout.Column(1)
        far = h.Layout.Column(1) - col(end);
    elseif row < h.Layout.Row(1) && any(h.Layout.Column(1) == col(1):col(end))
        far = 100 * (h.Layout.Row(1) - row);
    else
        continue
    end
    if far < best
        best = far;
        s = text;
    end
end
end

function keys = keysOf(text, lang)
% The ids of the dictionary with this text, a filled part standing for any text.
persistent words
if isempty(words) || ~isfield(words, lang)
    T = gbd.ui.str(lang);
    ids = fieldnames(T);
    texts = strtrim(regexprep(struct2cell(T), '\s+', ' '));
    fills = ~cellfun(@isempty, regexp(texts, '%[-+0-9.]*[sdfg]', 'once'));
    words.(lang) = struct('ids', {ids}, 'texts', {texts}, 'fills', fills);
end
keys = {};
if isempty(text)
    return
end
w = words.(lang);
keys = reshape(w.ids(~w.fills & strcmp(w.texts, text)), 1, []);
for k = reshape(find(w.fills), 1, [])
    fixed = regexprep(w.texts{k}, '%[-+0-9.]*[sdfg]', '');
    if numel(strtrim(fixed)) < 3                        % '%s: %s' would match every text
        continue
    end
    pattern = regexptranslate('escape', regexprep(w.texts{k}, '%[-+0-9.]*[sdfg]', char(1)));
    if ~isempty(regexp(text, ['^' strrep(strrep(pattern, char(1), '.*'), '%%', '%') '$'], 'once'))
        keys{end + 1} = w.ids{k}; %#ok<AGROW>
    end
end
end
