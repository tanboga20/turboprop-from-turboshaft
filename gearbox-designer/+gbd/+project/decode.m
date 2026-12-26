function [P, notes] = decode(text, lang)
%DECODE A project from the text of a project file (.rgbproj.json).
%   [P, notes] = gbd.project.decode(text) reads the project text as
%   gbd.project.encode writes it: P has the fields schema, version, units, language,
%   design (inputs: per input id a struct of value and source, in a file of version 2 also
%   origin and choice where the file has them; version is that of the file), tools (a
%   containers.Map from the tool id, dots and all, to a struct with inputs) and ui
%   (lastTool). design has beside the inputs the fields limits, choice and settled of
%   gbd.project.encode when the file has them, and not otherwise. In them too a list is a
%   row, of numbers, texts or structs. A limit that is no number is left out with a note.
%   A vector is a row; null is [] (a value not given, a blank field) and
%   NaN inside an array; an array of row objects is a table, one column per member (a
%   column of numbers, null a NaN; else of texts). A missing part is empty: no inputs,
%   no tools, lastTool ''. language is 'tr' or 'en' ('tr' for any other).
%   A field the format does not know is left out, and notes says so: a struct array
%   with the fields code ('unknown_field'), msg_tr and msg_en, the message naming the
%   field ('extra', 'ui.theme', 'tools.calc.gearpair.extra'); notes is empty when there
%   is nothing to say. So is a tool or a design input whose entry is no object.
%   [P, notes] = gbd.project.decode(text, lang) gives the messages of the errors in
%   lang, 'tr' (default) or 'en':
%     gbd:project:json      the text is no JSON object
%     gbd:project:schema    schema is not 'rgbproj', or the version is no whole number
%     gbd:project:version   the version is newer than 2: the message names both versions
%                           and what to do
%     gbd:project:units     units is not 'SI-mm'
%     gbd:project:read      a value is an array of rows that hold objects or arrays,
%                           which no input takes: the message names the input

if nargin < 2
    lang = 'tr';
end
text = char(text);
try
    J = jsondecode(text);
catch
    J = [];
end
if ~(isstruct(J) && isscalar(J))
    error('gbd:project:json', '%s', gbd.ui.str('project_err_json', lang));
end
notes = struct('code', {}, 'msg_tr', {}, 'msg_en', {});
known = {'schema', 'version', 'units', 'language', 'design', 'tools', 'ui'};
if ~isfield(J, 'schema') || ~isText(J.schema) || ~strcmp(J.schema, 'rgbproj')
    error('gbd:project:schema', '%s', gbd.ui.str('project_err_schema', lang));
end
if ~isfield(J, 'version') || ~isnumeric(J.version) || ~isscalar(J.version) || ~isreal(J.version) ...
        || J.version ~= round(J.version) || J.version < 1
    error('gbd:project:schema', '%s', gbd.ui.str('project_err_schema', lang));
end
if J.version > 2
    error('gbd:project:version', '%s', sprintf(gbd.ui.str('project_err_version', lang), ...
        sprintf('%d', J.version), '2'));
end
if ~isfield(J, 'units') || ~isText(J.units) || ~strcmp(J.units, 'SI-mm')
    units = '?';
    if isfield(J, 'units') && isText(J.units)
        units = J.units;
    end
    error('gbd:project:units', '%s', sprintf(gbd.ui.str('project_err_units', lang), units));
end
notes = unknown(notes, J, known, '');

P = struct('schema', 'rgbproj', 'version', J.version, 'units', 'SI-mm', 'language', 'tr', ...
    'design', struct('inputs', struct()), 'tools', [], 'ui', struct('lastTool', ''));
P.tools = containers.Map('KeyType', 'char', 'ValueType', 'any');
if isfield(J, 'language') && isText(J.language) && any(strcmp(J.language, {'tr', 'en'}))
    P.language = J.language;
end

% the design: inputs by id, each its value and source
if isfield(J, 'design') && isstruct(J.design) && isscalar(J.design)
    notes = unknown(notes, J.design, {'inputs', 'limits', 'choice', 'settled'}, 'design.');
    if isfield(J.design, 'inputs') && isstruct(J.design.inputs) && isscalar(J.design.inputs)
        I = J.design.inputs;
        for id = reshape(fieldnames(I), 1, [])
            e = I.(id{1});
            if ~(isstruct(e) && isscalar(e) && isfield(e, 'value'))
                notes = note(notes, ['design.inputs.' id{1}]);
                continue
            end
            more = {};
            if J.version > 1
                more = {'origin', 'choice'};
            end
            notes = unknown(notes, e, [{'value', 'source'}, more], ['design.inputs.' id{1} '.']);
            source = '';
            if isfield(e, 'source') && isText(e.source)
                source = char(e.source);
            end
            P.design.inputs.(id{1}) = struct('value', {valueOf(e.value, id{1}, lang)}, 'source', emptied(source));
            for name = more(isfield(e, more))
                if isText(e.(name{1}))
                    P.design.inputs.(id{1}).(name{1}) = emptied(char(e.(name{1})));
                else
                    notes = note(notes, ['design.inputs.' id{1} '.' name{1}]);
                end
            end
        end
    end
    if isfield(J.design, 'limits') && isstruct(J.design.limits) && isscalar(J.design.limits)
        for id = reshape(fieldnames(J.design.limits), 1, [])
            e = J.design.limits.(id{1});
            if ~(isstruct(e) && isscalar(e) && isfield(e, 'value') && isnumeric(e.value) && isscalar(e.value))
                notes = note(notes, ['design.limits.' id{1}]);
                continue
            end
            source = '';
            if isfield(e, 'source') && isText(e.source)
                source = char(e.source);
            end
            P.design.limits.(id{1}) = struct('value', double(e.value), 'source', emptied(source));
        end
    elseif isfield(J.design, 'limits') && ~isempty(J.design.limits)
        notes = note(notes, 'design.limits');
    end
    for name = {'choice', 'settled'}
        if ~isfield(J.design, name{1})
            continue
        end
        x = J.design.(name{1});
        if isstruct(x) && isscalar(x)
            P.design.(name{1}) = rowsOf(x);
        elseif ~isempty(x)
            notes = note(notes, ['design.' name{1}]);
        end
    end
elseif isfield(J, 'design')
    notes = note(notes, 'design');
end

% the tools, by their ids as the text writes them (jsondecode makes them names)
if isfield(J, 'tools') && isstruct(J.tools) && isscalar(J.tools)
    names = fieldnames(J.tools);
    ids = memberKeys(text, 'tools');
    if numel(ids) ~= numel(names)           % a key written twice: the names it got
        ids = names;
    end
    for k = 1:numel(names)
        id = ids{k};
        t = J.tools.(names{k});
        if ~(isstruct(t) && isscalar(t))
            notes = note(notes, ['tools.' id]);
            continue
        end
        notes = unknown(notes, t, {'inputs'}, ['tools.' id '.']);
        S = struct();
        if isfield(t, 'inputs') && isstruct(t.inputs) && isscalar(t.inputs)
            for name = reshape(fieldnames(t.inputs), 1, [])
                S.(name{1}) = valueOf(t.inputs.(name{1}), [id '.' name{1}], lang);
            end
        end
        P.tools(id) = struct('inputs', S);
    end
elseif isfield(J, 'tools')
    notes = note(notes, 'tools');
end

% the window
if isfield(J, 'ui') && isstruct(J.ui) && isscalar(J.ui)
    notes = unknown(notes, J.ui, {'lastTool'}, 'ui.');
    if isfield(J.ui, 'lastTool') && isText(J.ui.lastTool)
        P.ui.lastTool = emptied(char(J.ui.lastTool));
    end
elseif isfield(J, 'ui')
    notes = note(notes, 'ui');
end
end

function tf = isText(v)
tf = ischar(v) && (isrow(v) || isempty(v));
end

function s = emptied(s)
% '' for an empty text, of whatever size.
if isempty(s)
    s = '';
end
end

function v = valueOf(v, name, lang)
% A value as the project holds it: a row of numbers, a text, a table for an array of
% row objects, [] for null. Error gbd:project:read for rows that hold objects or arrays
% (no number, text or table), naming the input name.
if ischar(v)
    v = emptied(v);
elseif isnumeric(v) || islogical(v)
    if isempty(v)
        v = [];
    elseif isvector(v)
        v = reshape(double(v), 1, []);
    end
elseif isstruct(v)
    try
        v = rowsTable(reshape(v, [], 1));
    catch
        error('gbd:project:read', '%s', sprintf(gbd.ui.str('project_err_read', lang), ...
            sprintf(gbd.ui.str('project_err_value', lang), name)));
    end
elseif iscell(v) && isempty(v)
    v = [];
elseif iscell(v) && all(cellfun(@(c) isstruct(c) && isscalar(c), v(:)))
    try
        v = rowsTable(reshape([v{:}], [], 1));     % rows of the same members only
    catch
    end
end
end

function v = rowsOf(v)
% A part of the choice as gbd.project.encode was given it: every list a row (jsondecode
% makes columns), an empty text ''. A matrix stays as it is.
if isstruct(v)
    v = reshape(v, 1, []);
    for f = reshape(fieldnames(v), 1, [])
        for k = 1:numel(v)
            v(k).(f{1}) = rowsOf(v(k).(f{1}));
        end
    end
elseif iscell(v)
    v = reshape(cellfun(@rowsOf, v, 'UniformOutput', false), 1, []);
elseif ischar(v)
    v = emptied(v);
elseif isvector(v)
    v = reshape(v, 1, []);
end
end

function t = rowsTable(rows)
% The rows of a table input as a table: a column whose cells are numbers or null is
% numbers (null NaN), any other a column of texts.
t = table();
for name = reshape(fieldnames(rows), 1, [])
    cells = {rows.(name{1})}.';
    numbers = cellfun(@(c) (isnumeric(c) || islogical(c)) && numel(c) <= 1, cells);
    if all(numbers)
        x = NaN(numel(cells), 1);
        filled = ~cellfun(@isempty, cells);
        x(filled) = cellfun(@double, cells(filled));
        t.(name{1}) = x;
    else
        t.(name{1}) = cellfun(@(c) char(string(c)), cells, 'UniformOutput', false);
    end
end
end

function notes = unknown(notes, s, known, prefix)
% A note for each field of s not in known, named with prefix.
for f = reshape(setdiff(fieldnames(s), known, 'stable'), 1, [])
    notes = note(notes, [prefix f{1}]);
end
end

function notes = note(notes, name)
% The note that the field name was left out.
notes(end + 1) = struct('code', 'unknown_field', ...
    'msg_tr', sprintf(gbd.ui.str('project_note_unknown', 'tr'), name), ...
    'msg_en', sprintf(gbd.ui.str('project_note_unknown', 'en'), name));
end

function keys = memberKeys(text, name)
% The keys of the members of the object that is the member name of the top-level
% object of the JSON text, in order (the text is valid JSON: jsondecode read it).
keys = {};
stack = '';                                 % the open containers, '{' or '['
i = 1;
n = numel(text);
expectKey = false;
target = 0;                                 % depth of the object whose keys are kept
nextIsTarget = false;
while i <= n
    c = text(i);
    switch c
        case '{'
            stack(end + 1) = '{'; %#ok<AGROW>
            if nextIsTarget
                target = numel(stack);
                nextIsTarget = false;
            end
            expectKey = true;
        case '['
            stack(end + 1) = '['; %#ok<AGROW>
            nextIsTarget = false;
            expectKey = false;
        case {'}', ']'}
            if numel(stack) == target
                return
            end
            stack(end) = [];
            expectKey = false;
        case ','
            expectKey = ~isempty(stack) && stack(end) == '{';
        case '"'
            j = i + 1;
            while text(j) ~= '"'
                if text(j) == '\'
                    j = j + 1;
                end
                j = j + 1;
            end
            if expectKey
                key = jsondecode(text(i:j));
                if numel(stack) == 1 && strcmp(key, name)
                    nextIsTarget = true;
                elseif numel(stack) == target && target > 0
                    keys{end + 1} = key; %#ok<AGROW>
                end
                expectKey = false;
            else
                nextIsTarget = false;
            end
            i = j;
        otherwise
            if ~any(c == sprintf(' \t\r\n:'))
                nextIsTarget = false;       % a number, true, false or null
            end
    end
    i = i + 1;
end
end
