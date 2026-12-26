function P = check(root, chapters, opts)
%CHECK What is wrong or missing in the texts of the manual, without the window of the app.
%   P = gbman.check(root) checks every chapter of root (the folder manual of the app when
%   not given); P = gbman.check(root, chapters) those named (a cellstr). P is a 1xN
%   struct array with the fields kind and text (a line that names the file). The kinds:
%     'list'         a tool of gbd.tools.catalog has no row in chapters.csv; a text has no row
%     'missing'      a chapter that is asked for is not written in both languages: a tool of
%                    the catalog, once a chapter of its group or of every part is there; a
%                    chapter that is no tool, once every part has one
%     'headings'     a chapter does not begin with its title, or the chapter of a tool does
%                    not have the seven headings of texts.csv in their order
%     'inputs'       the chapter of a calculator, or of the engine and mission, does not hold
%                    {{inputs <id>}}
%     'languages'    the two texts of a chapter differ in their blocks (headings, lists,
%                    tables, boxes) or in the placeholders and formulas of a block
%     'numbers'      a number with a unit typed under Example
%     'shots', 'examples'   a row of shots/ or examples/ the text does not use
%     'render'       a placeholder that cannot be filled, a text the format does not hold
%     'ids'          an id of the program, or a mark of the format, in the finished text
%   The checks of 'missing' are left out when chapters is given. Formulas and drawings are
%   not drawn; the numbers a chapter names are computed. P = gbman.check(..., 'Runs', false)
%   leaves out the design runs other than the example (gbman.design), which take most of the
%   time: a wrong name in their values is then found only when the manual is made.

arguments
    root = ''
    chapters = {}
    opts.Runs (1, 1) logical = true
end
if isempty(root)
    root = manualFolder();
end
P = struct('kind', {}, 'text', {});
C = gbman.chapters(root);
every = isempty(chapters);
if every
    chapters = {C([C.written]).name};
    listing();
end
heads = struct('tr', {headings('tr')}, 'en', {headings('en')});
for name = reshape(cellstr(chapters), 1, [])
    c = C(strcmp({C.name}, name{1}));
    if isempty(c) || ~c.written
        add('missing', '%s: the chapter is not listed or not written in both languages', name{1});
        continue
    end
    B = struct();
    whole = true;
    for lang = {'tr', 'en'}
        try
            B.(lang{1}) = gbman.blocks(fullfile(root, lang{1}, [c.name '.md']));
        catch err
            add('render', '%s', err.message);
            whole = false;
        end
    end
    if ~whole
        continue
    end
    for lang = {'tr', 'en'}
        form(c, B.(lang{1}), lang{1});
        finished(c, lang{1});
    end
    skeleton(c, B.tr, B.en);
    unused(c, B.tr);
end

    function add(kind, varargin)
        P(end + 1) = struct('kind', kind, 'text', sprintf(varargin{:}));
    end

    function listing()
        % The tools without a row, the files without a row, the chapters asked for.
        T = gbd.tools.catalog();
        for id = reshape(setdiff({T.id}, {C.tool}, 'stable'), 1, [])
            add('list', 'chapters.csv lists no chapter of the tool %s', id{1});
        end
        for l = {'tr', 'en'}
            f = dir(fullfile(root, l{1}, '*.md'));
            for n = reshape(setdiff(strrep({f.name}, '.md', ''), {C.name}), 1, [])
                add('list', '%s/%s.md: chapters.csv does not list it', l{1}, n{1});
            end
        end
        done = [C.written];
        whole = all(ismember(1:5, [C(done).part]));
        group = regexprep({C.tool}, '\..*$', '');
        for q = find(~done)
            if isempty(C(q).tool)
                asked = whole;
            else
                asked = any(strcmp({T.id}, C(q).tool)) && (whole || any(strcmp(group(done), group{q})));
            end
            if asked || isfile(fullfile(root, 'tr', [C(q).name '.md'])) || isfile(fullfile(root, 'en', [C(q).name '.md']))
                add('missing', '%s: the chapter is not written in both languages', C(q).name);
            end
        end
    end

    function form(c, b, lang)
        % The title, the seven headings, the table of the inputs, the example.
        at = @(k) sprintf('%s/%s.md:%d', lang, c.name, b(k).line);
        level = [b.level];
        if isempty(b) || level(1) ~= 1 || sum(level == 1) ~= 1
            add('headings', '%s/%s.md: the title, # ..., is the first line and the only one', lang, c.name);
            return
        end
        if isempty(c.tool)
            return
        end
        if ~strcmp(b(1).text, ['{{tool ' c.tool '}}'])
            add('headings', '%s: the title is # {{tool %s}}', at(1), c.tool);
        end
        second = find(level == 2);
        if ~isequal({b(second).text}, heads.(lang))
            add('headings', '%s/%s.md: the headings are %s, not %s', lang, c.name, strjoin(heads.(lang), ' · '), ...
                strjoin({b(second).text}, ' · '));
            return
        end
        if hasInputs(c.tool) && ~any(strcmp([b.marks], ['{{inputs ' c.tool '}}']))
            add('inputs', '%s/%s.md: {{inputs %s}} is missing', lang, c.name, c.tool);
        end
        for k = second(6) + 1:second(7) - 1
            typed = typedNumbers(b(k));
            if ~isempty(typed)
                add('numbers', '%s: typed under %s: %s', at(k), heads.(lang){6}, strjoin(typed, ', '));
            end
        end
    end

    function finished(c, lang)
        % The chapter rendered: nothing unknown, no id and no mark left in its text.
        try
            text = plainText(gbman.render(c.name, lang, 'Root', root, 'Draw', false, 'Runs', opts.Runs));
        catch err
            add('render', '%s', err.message);
            return
        end
        text = regexprep(text, 'https?://\S+', '');
        left = unique(regexp(text, '\w*[A-Za-z0-9]_\w+|\{\{|\}\}|%[sd]\>|\$|\*\*|\\[A-Za-z]+|\<NaN\>|\<Inf\>', 'match'), 'stable');
        if ~isempty(left)
            add('ids', '%s/%s.md: %s in the finished text', lang, c.name, strjoin(left, ', '));
        end
    end

    function skeleton(c, a, b)
        % The two texts block by block.
        for k = 1:min(numel(a), numel(b))
            why = '';
            if ~strcmp(shapeOf(a(k)), shapeOf(b(k)))
                why = sprintf('%s against %s', shapeOf(a(k)), shapeOf(b(k)));
            elseif ~isequal(a(k).marks, b(k).marks)
                why = sprintf('the placeholders and formulas %s against %s', strjoin(setdiff(a(k).marks, b(k).marks), ' '), ...
                    strjoin(setdiff(b(k).marks, a(k).marks), ' '));
            end
            if ~isempty(why)
                add('languages', 'tr/%s.md:%d and en/%s.md:%d: %s', c.name, a(k).line, c.name, b(k).line, why);
                return                                  % what follows is out of step
            end
        end
        if numel(a) ~= numel(b)
            add('languages', '%s: %d blocks in Turkish, %d in English', c.name, numel(a), numel(b));
        end
    end

    function unused(c, b)
        % The rows of shots/ and examples/ the text does not name.
        marks = strjoin([b.marks], ' ');
        for s = {'shots', 'shot'; 'examples', 'example'}'
            file = fullfile(root, s{1}, [c.name '.csv']);
            if ~isfile(file)
                continue
            end
            for n = unique(reshape(cellstr(gbd.lib.readLibrary(file, {}).(s{2})), 1, []), 'stable')
                used = contains(marks, ['{{shot ' n{1} '}}']);
                if strcmp(s{1}, 'examples')
                    used = ~isempty(regexp(marks, ['\{\{(value ' n{1} '\.|given ' n{1} '\}|(results|drawing) \S+ ' n{1} '[ }])'], 'once'));
                    used = used || usedAsSetup(root, c.name, n{1});
                end
                if ~used
                    add(s{1}, '%s/%s.csv: the text does not use %s', s{1}, c.name, n{1});
                end
            end
        end
    end
end

function h = headings(lang)
% The seven headings of the chapter of a tool.
T = gbman.texts(lang);
h = arrayfun(@(k) T.(sprintf('head_%d', k)), 1:7, 'UniformOutput', false);
end

function tf = hasInputs(id)
% Whether the tool's inputs come from a definition: a calculator, the engine and mission.
T = gbd.tools.catalog('All');
e = T(strcmp({T.id}, id));
tf = strcmp(id, 'design.engine') || (~isempty(e) && ~isempty(e.calc));
end

function s = shapeOf(b)
% A block without its words: its kind, the level of a heading, the items of a list, the
% size of a table.
s = b.type;
switch b.type
    case 'heading'
        s = sprintf('heading %d', b.level);
    case 'list'
        s = ['list ' strjoin(arrayfun(@(i) sprintf('%d%s', i.level, char('-' + ('1' - '-') * i.ordered)), b.items, ...
            'UniformOutput', false), ' ')];
    case 'table'
        s = sprintf('table %d x %d', size(b.rows, 1), size(b.rows, 2));
end
end

function typed = typedNumbers(b)
% The numbers with a unit typed in a block of an example, its placeholders left out.
UNITS = ['N·m|N\.m|Nm|kN|MPa|GPa|N/mm²|N|kW|W|kg|g|µm|μm|mm|cm|m/s|km/h|m|rpm|d/dk|rad/s|Hz|°C|°|K|%|h|saat|hours|' ...
    'L/min|mm²/s|cSt|kJ|J|newton|milimetre|millimetres'];
s = strjoin([{b.text}, reshape(b.rows', 1, []), reshape({b.items.text}, 1, [])], newline);
s = regexprep(s, '\{\{[^{}]*\}\}|\$[^$\n]+\$|`[^`]*`', ' ');
typed = regexp(s, ['(?<![\w.,])[-−]?\d[\d.,]*\s?(?:' UNITS ')(?![\wçğıöşü])|%\d[\d.,]*'], 'match');
end

function tf = usedAsSetup(root, chapter, name)
% Whether a screenshot of the chapter shows the example.
file = fullfile(root, 'shots', [chapter '.csv']);
tf = isfile(file) && any(gbd.lib.readLibrary(file, {}).setup == name);
end
