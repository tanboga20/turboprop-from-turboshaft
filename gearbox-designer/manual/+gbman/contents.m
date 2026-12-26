function P = contents(pdf)
%CONTENTS Where the headings and the linked places of a printed manual stand: their pages.
%   P = gbman.contents(pdf) reads a PDF printed by Microsoft Edge and gives a struct with
%   the fields
%     pages     the number of pages
%     anchors   a struct array name, page: the ids of the page that a link names (the
%               chapters, which the table of contents links)
%     outline   a struct array title, level, page: the bookmarks in their order, which
%               Edge makes from the headings
%   The objects are found by the cross-reference table at the end of the file; Edge
%   writes the page tree, the bookmarks and the named places as plain text. Error
%   gbman:pdf for a file that has none of them.

fid = fopen(pdf, 'r');
if fid < 0
    error('gbman:pdf', 'Cannot read %s.', pdf);
end
bytes = char(fread(fid, Inf, '*uint8').');
fclose(fid);
at = str2double(regexp(bytes(max(1, end - 200):end), 'startxref\s+(\d+)', 'tokens', 'once'));
if isempty(at) || isnan(at) || ~startsWith(bytes(at + 1:end), 'xref')
    error('gbman:pdf', '%s has no cross-reference table.', pdf);
end
offsets = regexp(bytes(at + 1:end), '(\d{10})(?= \d{5} n)', 'match');
offsets = sort(str2double(offsets));
trailer = regexp(bytes(at + 1:end), '/Root (\d+) 0 R', 'tokens', 'once');
where = zeros(1, numel(offsets) + 1);                   % where object n begins
for k = 1:numel(offsets)
    head = regexp(bytes(offsets(k) + (1:12)), '^(\d+) 0 obj', 'tokens', 'once');
    where(str2double(head{1})) = k;
end
offsets(end + 1) = at;
root = object(str2double(trailer{1}));

pages = pageList(ref(root, 'Pages'));
P = struct('pages', numel(pages), 'anchors', struct('name', {}, 'page', {}), ...
    'outline', struct('title', {}, 'level', {}, 'page', {}));
dests = ref(root, 'Dests');
if ~isnan(dests)
    t = regexp(object(dests), '/(\S+) \[(\d+) 0 R', 'tokens');
    for k = 1:numel(t)
        P.anchors(k) = struct('name', t{k}{1}, 'page', find(pages == str2double(t{k}{2}), 1));
    end
end
outlines = ref(root, 'Outlines');
if ~isnan(outlines)
    walk(ref(object(outlines), 'First'), 1);
end

    function s = object(n)
        % The text of object n.
        k = where(n);
        s = bytes(offsets(k) + 1:offsets(k + 1));
    end

    function n = ref(s, key)
        % The number of the object the entry key of a dictionary refers to; NaN for none.
        n = str2double(regexp(s, ['/' key ' (\d+) 0 R'], 'tokens', 'once'));
        if isempty(n)
            n = NaN;
        end
    end

    function list = pageList(n)
        % The page objects under the node n of the page tree, in order.
        s = object(n);
        kids = regexp(s, '/Kids \[([^\]]*)\]', 'tokens', 'once');
        if isempty(kids)
            list = n;
            return
        end
        kids = str2double(regexp(kids{1}, '\d+(?= 0 R)', 'match'));
        list = cell2mat(arrayfun(@pageList, kids, 'UniformOutput', false));
    end

    function walk(n, level)
        % The bookmark n, those under it and those after it.
        while ~isnan(n)
            s = object(n);
            page = str2double(regexp(s, '/Dest \[(\d+) 0 R', 'tokens', 'once'));
            P.outline(end + 1) = struct('title', titleOf(s), 'level', level, 'page', find(pages == page, 1));
            walk(ref(s, 'First'), level + 1);
            n = ref(s, 'Next');
        end
    end
end

function t = titleOf(s)
% The title of a bookmark: UTF-16 in hexadecimal digits, or plain characters.
hex = regexp(s, '/Title <FEFF([0-9A-Fa-f]*)>', 'tokens', 'once');
if ~isempty(hex)
    t = char(hex2dec(reshape(hex{1}, 4, []).')).';
    return
end
t = regexp(s, '/Title \(((?:\\.|[^\\()])*)\)', 'tokens', 'once');
t = regexprep(t{1}, '\\(.)', '$1');
end
