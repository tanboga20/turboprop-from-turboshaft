function B = blocks(file)
%BLOCKS The blocks of a chapter of the manual: headings, paragraphs, lists, tables, placeholders.
%   B = gbman.blocks(file) reads a chapter (UTF-8, the format of manual/README.md) as a
%   1xN struct array, a block each, in their order, with the fields
%     type    'heading', 'para', 'list', 'table', 'note', 'caution', 'formula' (a $...$
%             alone on its line) or 'block' (a placeholder of BLOCKS alone on its line)
%     level   1 to 3 of a heading, 0 otherwise
%     line    the line of the file it starts on
%     text    its text, the line breaks of a paragraph as spaces; '' of a list or table;
%             the formula without its $; the placeholder without its braces
%     items   of a list: a struct array with text, level (1 or 2), ordered, number (the
%             number typed) and line
%     rows    of a table: a cellstr, a row per line, the first the column headings
%     right   of a table: which columns are set to the right (logical)
%     marks   the placeholders and the $...$ formulas in it, as written, sorted
%   Error gbman:format, naming the file and the line, for what the format does not hold.

raw = cellstr(readlines(file, 'Encoding', 'UTF-8'));
n = numel(raw);
B = newBlock('', 0, 0, '');
B(1) = [];
k = 1;
while k <= n
    s = strtrim(raw{k});
    first = k;
    if isempty(s)
        k = k + 1;
    elseif startsWith(s, '<!--')
        while k <= n && ~contains(raw{k}, '-->')
            k = k + 1;
        end
        if k > n
            fail(file, first, 'the comment has no end (-->)');
        end
        k = k + 1;
    elseif s(1) == '#'
        t = regexp(s, '^(#{1,3})\s+(\S.*)$', 'tokens', 'once');
        if isempty(t)
            fail(file, k, 'a heading is #, ## or ### and its text');
        end
        B(end + 1) = newBlock('heading', numel(t{1}), k, t{2}); %#ok<AGROW>
        k = k + 1;
    elseif isBlockPlaceholder(s)
        B(end + 1) = newBlock('block', 0, k, strtrim(s(3:end - 2))); %#ok<AGROW>
        k = k + 1;
    elseif ~isempty(regexp(s, '^\$[^$]+\$$', 'once'))
        B(end + 1) = newBlock('formula', 0, k, strtrim(s(2:end - 1))); %#ok<AGROW>
        k = k + 1;
    elseif s(1) == '|'
        while k <= n && startsWith(strtrim(raw{k}), '|')
            k = k + 1;
        end
        B(end + 1) = tableBlock(file, first, raw(first:k - 1)); %#ok<AGROW>
    elseif s(1) == '>'
        while k <= n && startsWith(strtrim(raw{k}), '>')
            k = k + 1;
        end
        text = strjoin(strtrim(regexprep(strtrim(raw(first:k - 1)), '^>', '')), ' ');
        t = regexp(text, '^(Not|Note|Dikkat|Caution):\s*(\S.*)$', 'tokens', 'once');
        if isempty(t)
            fail(file, first, 'a box starts with Not:, Note:, Dikkat: or Caution:');
        end
        type = 'note';
        if any(strcmp(t{1}, {'Dikkat', 'Caution'}))
            type = 'caution';
        end
        B(end + 1) = newBlock(type, 0, first, t{2}); %#ok<AGROW>
    elseif isItem(raw{k})
        while k <= n && ~isempty(strtrim(raw{k})) && (isItem(raw{k}) || raw{k}(1) == ' ')
            k = k + 1;
        end
        B(end + 1) = listBlock(first, raw(first:k - 1)); %#ok<AGROW>
    else
        k = k + 1;
        while k <= n && ~endsParagraph(raw{k})
            k = k + 1;
        end
        B(end + 1) = newBlock('para', 0, first, strjoin(strtrim(raw(first:k - 1)), ' ')); %#ok<AGROW>
    end
end
for k = 1:numel(B)
    B(k).marks = marksOf(B(k));
    if any(contains(regexprep([{B(k).text}, reshape(B(k).rows, 1, []), itemTexts(B(k))], ...
            '\{\{[^{}]*\}\}|\$[^$]+\$|`[^`]*`', ''), {'{{', '}}'}))
        fail(file, B(k).line, 'a placeholder without its two braces at both ends');
    end
end
end

function b = newBlock(type, level, line, text)
b = struct('type', type, 'level', level, 'line', line, 'text', text, 'items', ...
    struct('text', {}, 'level', {}, 'ordered', {}, 'number', {}, 'line', {}), ...
    'rows', {cell(0, 0)}, 'right', false(1, 0), 'marks', {cell(1, 0)});
end

function tf = isBlockPlaceholder(s)
% Whether the line is a placeholder that makes a block of its own.
t = regexp(s, '^\{\{\s*(\w+)[^{}]*\}\}$', 'tokens', 'once');
tf = ~isempty(t) && any(strcmp(t{1}, blockNames()));
end

function tf = isItem(s)
tf = ~isempty(regexp(s, '^\s*(-|\d+\.)\s+\S', 'once'));
end

function tf = endsParagraph(s)
% Whether a line cannot belong to the paragraph above it.
t = strtrim(s);
tf = isempty(t) || any(t(1) == '#|>') || startsWith(t, '<!--') || isBlockPlaceholder(t) ...
    || ~isempty(regexp(t, '^(-|1\.)\s+\S', 'once'));
end

function b = tableBlock(file, line, raw)
% The rows of a table; its second line gives the sides of the columns.
b = newBlock('table', 0, line, '');
cells = cellfun(@cellsOf, raw(:), 'UniformOutput', false);
wide = numel(cells{1});
rule = numel(cells) > 1 && all(~cellfun(@isempty, regexp(cells{2}, '^:?-+:?$', 'once')));
if numel(cells) < 3 || ~rule
    fail(file, line, 'a table has its headings, a line | --- | and at least one row');
end
for r = 1:numel(cells)
    if numel(cells{r}) ~= wide
        fail(file, line + r - 1, sprintf('the row has %d cells, the table %d columns', numel(cells{r}), wide));
    end
end
b.right = endsWith(cells{2}, ':');
cells(2) = [];
b.rows = vertcat(cells{:});
end

function c = cellsOf(s)
% The cells of a line of a table; \| is a bar in the text.
s = regexprep(strtrim(s), '^\||(?<!\\)\|$', '');
c = strrep(strtrim(regexp(s, '(?<!\\)\|', 'split')), '\|', '|');
end

function b = listBlock(line, raw)
% The items of a list, a line that starts none joined to the item above it.
b = newBlock('list', 0, line, '');
for k = 1:numel(raw)
    t = regexp(raw{k}, '^(\s*)(-|\d+\.)\s+(\S.*)$', 'tokens', 'once');
    if isempty(t)
        b.items(end).text = [b.items(end).text ' ' strtrim(raw{k})];
        continue
    end
    ordered = ~strcmp(t{2}, '-');
    number = 0;
    if ordered
        number = str2double(t{2}(1:end - 1));
    end
    b.items(end + 1) = struct('text', strtrim(t{3}), 'level', 1 + (numel(t{1}) >= 2), ...
        'ordered', ordered, 'number', number, 'line', line + k - 1);
end
end

function t = itemTexts(b)
t = reshape({b.items.text}, 1, []);
end

function m = marksOf(b)
% The placeholders and formulas of a block, their inner spaces single, sorted.
if strcmp(b.type, 'block')
    m = {['{{' strjoin(strsplit(b.text), ' ') '}}']};
    return
elseif strcmp(b.type, 'formula')
    m = {['$' b.text '$']};
    return
end
all = strjoin([{b.text}, reshape(b.rows', 1, []), itemTexts(b)], newline);
m = regexp(all, '\{\{[^{}]*\}\}|\$[^$\n]+\$', 'match');
m = sort(regexprep(regexprep(m, '\{\{\s*|\s*\}\}', '${strtrim($0)}'), '\s+', ' '));
m = reshape(m, 1, []);
end

function fail(file, line, why)
[~, name, ext] = fileparts(file);
[~, lang] = fileparts(fileparts(file));
error('gbman:format', '%s/%s%s:%d: %s.', lang, name, ext, line, why);
end
