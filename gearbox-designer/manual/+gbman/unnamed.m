function P = unnamed(app, id, root)
%UNNAMED The controls of a page the chapter of its tool does not name.
%   P = gbman.unnamed(app, id, root) is a 1xN cellstr, a line per control of the page of
%   tool id in the window app (gbman.controls) that its chapter leaves out, in the language
%   of the window: its kind, its text and its dictionary keys. A control is named by a
%   placeholder {{ui <key>}} with one of its keys. The label of a field, a list or a check
%   box is often the name of a parameter, which the table of the inputs gives: that text in
%   the rendered chapter names it too, as it names a control whose text is no text of the
%   dictionary. One left out on purpose has a row in root/exceptions.csv
%   ('tool;control;reason') with its key or its text, or its kind when it has no text, and
%   a reason. root is the folder of the sources (manual of the app when not given).

if nargin < 3
    root = manualFolder();
end
lang = language(app);
chapter = strrep(id, '.', '_');
B = gbman.blocks(fullfile(root, lang, [chapter '.md']));
named = regexp([B.marks], '^\{\{ui (\w+)\}\}$', 'tokens', 'once');
named = cellfun(@(t) t{1}, named(~cellfun(@isempty, named)), 'UniformOutput', false);
text = regexprep(plainText(gbman.render(chapter, lang, 'Root', root, 'Draw', false)), '\s+', ' ');
X = gbd.lib.readLibrary(fullfile(root, 'exceptions.csv'), {});
X = X(X.tool == id & strlength(strtrim(fillmissing(X.reason, 'constant', ""))) > 0, :);
P = {};
for c = gbman.controls(app, id)
    own = [c.keys, {c.text}];
    if isempty(c.text)
        own = [c.keys, {c.kind}];
    end
    byText = isempty(c.keys) || any(strcmp(c.kind, {'field', 'list', 'check'}));
    if any(ismember(c.keys, named)) || any(ismember(own, cellstr(X.control))) ...
            || (byText && ~isempty(c.text) && contains(text, c.text))
        continue
    end
    P{end + 1} = sprintf('%s: %s ''%s'' (%s)', id, c.kind, c.text, strjoin(c.keys, ', ')); %#ok<AGROW>
end
end
