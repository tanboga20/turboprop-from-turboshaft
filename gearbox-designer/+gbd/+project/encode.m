function json = encode(P)
%ENCODE A project as the text of a project file (.rgbproj.json).
%   json = gbd.project.encode(P) writes the project P, a struct with the fields of the
%   project file, as indented JSON (PrettyPrint):
%     schema     'rgbproj'
%     version    2, the version of the file format
%     units      'SI-mm'
%     language   'tr' or 'en', the language the project was saved in
%     design     struct with inputs: one field per input id, each a struct of value
%                (a number, a row of numbers, the text of a choice, or [] / NaN for an
%                input not given) and source (the text of where the value comes from).
%                A quantity of the engine and its installation has two more, origin and
%                choice (gbd.project.inputsOf); version 1 did not have them.
%                Beside them, each written only when it is there:
%                  limits   the limits of the full check the user changed, one field per
%                           criterion (gbd.audit.criteria): a struct of value, a number, and
%                           source, the text of where it comes from
%                  choice   the design chosen in place of the lightest (gbd.arch.choice): a
%                           struct of numbers, true or false, texts, lists of these and
%                           structs of the same kind
%                  settled  what the settling of the design found (gbd.size.written), so that it
%                           is built again as it was (gbd.size.rebuild): of the same kind
%     tools      containers.Map from a tool id ('calc.gearpair') to a struct with
%                inputs: one field per input id, a number, a row of numbers, the text
%                of a choice, [] for a blank field, or a table (a table input)
%     ui         struct with lastTool, the id of the tool open when it was saved
%   Only these fields are written, whatever else P holds: results are never stored,
%   they are computed again when the project is opened, with the sizes and materials of settled. A number
%   not given ([] or a lone NaN) and a table without rows are null; a vector is a JSON array; a table
%   input is an array of row objects, one member per column (a missing cell null). The tools come from a map,
%   so the dots of their ids stay ("calc.gearpair"); they are written in the order of
%   their ids.
%   Error gbd:project:value for a value of another kind (a function handle, a matrix, a
%   struct ...), naming the input; nothing is written then (gbd.project.write).

doc = struct();
doc.schema = 'rgbproj';
doc.version = 2;
doc.units = 'SI-mm';
doc.language = textOf(field(P, 'language', 'tr'), 'language');
inputs = struct();
D = field(P, 'design', struct());
I = field(D, 'inputs', struct());
for id = reshape(fieldnames(I), 1, [])
    e = I.(id{1});
    inputs.(id{1}) = struct('value', {valueOf(field(e, 'value', []), id{1}, false)}, ...
        'source', textOf(field(e, 'source', ''), id{1}));
    for name = {'origin', 'choice'}
        if isfield(e, name{1})
            inputs.(id{1}).(name{1}) = textOf(e.(name{1}), id{1});
        end
    end
end
doc.design = struct('inputs', inputs);
own = field(D, 'limits', []);
if isstruct(own) && isscalar(own) && ~isempty(fieldnames(own))
    for id = reshape(fieldnames(own), 1, [])
        e = own.(id{1});
        x = field(e, 'value', []);
        if ~(isnumeric(x) && isreal(x) && isscalar(x) && isfinite(x))
            error('gbd:project:value', 'The project cannot hold the limit of %s: it is no number.', id{1});
        end
        own.(id{1}) = struct('value', double(x), 'source', textOf(field(e, 'source', ''), id{1}));
    end
    doc.design.limits = own;
end
for name = {'choice', 'settled'}
    x = field(D, name{1}, []);
    if isstruct(x) && isscalar(x) && ~isempty(fieldnames(x))
        doc.design.(name{1}) = plain(x, name{1});
    end
end
tools = containers.Map('KeyType', 'char', 'ValueType', 'any');
T = field(P, 'tools', []);
if isa(T, 'containers.Map')
    for id = reshape(keys(T), 1, [])
        t = T(id{1});
        S = field(t, 'inputs', struct());
        written = struct();
        for name = reshape(fieldnames(S), 1, [])
            written.(name{1}) = valueOf(S.(name{1}), [id{1} '.' name{1}], true);
        end
        tools(id{1}) = struct('inputs', written);
    end
end
doc.tools = tools;
U = field(P, 'ui', struct());
doc.ui = struct('lastTool', textOf(field(U, 'lastTool', ''), 'lastTool'));
json = jsonencode(doc, 'PrettyPrint', true);
end

function v = field(s, name, default)
% s.(name), or default when s is no struct with that field.
v = default;
if isstruct(s) && isscalar(s) && isfield(s, name)
    v = s.(name);
end
end

function s = textOf(v, name)
% A text value: a char row (string scalar taken), '' for empty.
if isstring(v) && isscalar(v)
    v = char(v);
end
if ~(ischar(v) && (isrow(v) || isempty(v)))
    error('gbd:project:value', 'The project cannot hold the value of %s: it is no text.', name);
end
s = v;
if isempty(s)
    s = '';
end
end

function v = valueOf(v, name, tableAllowed)
% A value as the file writes it: NaN for a number not given (null), a row of numbers,
% a text, or the rows of a table.
if isstring(v) && isscalar(v)
    v = char(v);
end
if isempty(v) && (isnumeric(v) || ischar(v) || islogical(v)) && ~istable(v)
    v = NaN;                                % null
elseif ischar(v) && isrow(v)
    % the text of a choice
elseif (isnumeric(v) || islogical(v)) && isreal(v) && isvector(v)
    v = reshape(double(v), 1, []);
elseif tableAllowed && istable(v) && height(v) == 0
    v = NaN;                                % null, as jsondecode reads [] and null alike
elseif tableAllowed && istable(v)
    v = tableRows(v, name);
else
    error('gbd:project:value', 'The project cannot hold the value of %s (%s).', name, class(v));
end
end

function v = plain(v, name)
% A part of the choice as the file writes it: numbers, true or false, texts, lists of
% these, structs and struct arrays of the same; error gbd:project:value for any other.
if isstruct(v)
    for f = reshape(fieldnames(v), 1, [])
        for k = 1:numel(v)
            v(k).(f{1}) = plain(v(k).(f{1}), [name '.' f{1}]);
        end
    end
elseif iscell(v)
    v = cellfun(@(x) plain(x, name), v, 'UniformOutput', false);
elseif isstring(v) && isscalar(v)
    v = char(v);
elseif ~((isnumeric(v) && isreal(v)) || islogical(v) || (ischar(v) && (isrow(v) || isempty(v))))
    error('gbd:project:value', 'The project cannot hold the value of %s (%s).', name, class(v));
end
end

function rows = tableRows(t, name)
% The rows of the table t as a struct array, one field per column: numbers (a missing
% one NaN, written null) or texts.
rows = table2struct(t);
for c = reshape(t.Properties.VariableNames, 1, [])
    x = t.(c{1});
    ok = (isnumeric(x) || islogical(x)) && isreal(x) && size(x, 2) == 1 ...
        || iscellstr(x) || isstring(x);
    if ~ok
        error('gbd:project:value', 'The project cannot hold column %s of %s.', c{1}, name);
    end
end
rows = reshape(num2cell(rows), 1, []);     % a JSON array, of one row too
end
