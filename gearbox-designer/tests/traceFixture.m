function E = traceFixture(mode, file, E)
%TRACEFIXTURE Trace entries written to, and read from, a JSON file that pins them.
%   traceFixture('write', file, E) writes the trace entries E (gbd.trace.Recorder
%   entries) to file as JSON text in UTF-8 with LF line ends: an array of entries, each
%   with its texts, its inputs (name, value, unit, source) and outputs (name, value,
%   unit) as arrays of rows, one row a line, and its checks (quantity, value, op, limit,
%   pass). Every number is written with 17 significant digits (%.17g), which gives a
%   double back exactly, so two traces give the same bytes only when every number of
%   them is the same double. A row vector is an array, a matrix an array of its rows, a
%   logical true or false, a text a string; NaN, Inf and -Inf, which JSON does not have,
%   are the strings "NaN", "Inf" and "-Inf".
%   E = traceFixture('read', file) reads such a file (jsondecode): a struct array of the
%   entries, their inputs, outputs and checks struct arrays of rows.
%
%   Shared helper of the tests (not a test itself).

switch mode
    case 'write'
        parts = arrayfun(@entryText, reshape(E, 1, []), 'UniformOutput', false);
        txt = ['[' newline strjoin(parts, [',' newline]) newline ']' newline];
        fid = fopen(file, 'w', 'n', 'UTF-8');
        assert(fid > 0, 'traceFixture: cannot write %s', file);
        closer = onCleanup(@() fclose(fid));
        fwrite(fid, unicode2native(txt, 'UTF-8'), 'uint8');
    case 'read'
        E = jsondecode(native2unicode(readBytes(file), 'UTF-8'));
    otherwise
        error('traceFixture: unknown mode ''%s''', mode);
end
end

function b = readBytes(file)
fid = fopen(file, 'r');
assert(fid > 0, 'traceFixture: cannot read %s', file);
closer = onCleanup(@() fclose(fid));
b = fread(fid, [1 Inf], 'uint8=>uint8');
end

function s = entryText(e)
% One entry: its texts a line each, its tables and checks a row a line.
texts = {'id', 'title_tr', 'title_en', 'formula_tex', 'reference_tr', 'reference_en', ...
    'note_tr', 'note_en'};
lines = cellfun(@(f) sprintf('"%s": %s', f, valueText(e.(f))), texts, 'UniformOutput', false);
lines{end + 1} = ['"inputs": ' rowsText(table2struct(e.inputs))];
lines{end + 1} = ['"outputs": ' rowsText(table2struct(e.outputs))];
lines{end + 1} = ['"checks": ' rowsText(e.checks)];
s = ['{' newline strjoin(lines, [',' newline]) newline '}'];
end

function s = rowsText(rows)
% A struct array as a JSON array of objects, one object a line.
parts = cell(1, numel(rows));
for k = 1:numel(rows)
    f = fieldnames(rows(k));
    pairs = cellfun(@(id) sprintf('"%s": %s', id, valueText(rows(k).(id))), f, 'UniformOutput', false);
    parts{k} = ['  {' strjoin(pairs, ', ') '}'];
end
if isempty(parts)
    s = '[]';
else
    s = ['[' newline strjoin(parts, [',' newline]) newline ']'];
end
end

function s = valueText(x)
% One value as JSON text.
if ischar(x) || isstring(x)
    s = jsonencode(char(x));
elseif islogical(x) && isscalar(x)
    s = jsonencode(x);
elseif isnumeric(x) || islogical(x)
    if isscalar(x)
        s = numberText(double(x));
    elseif isrow(x) || isempty(x)
        s = ['[' strjoin(arrayfun(@numberText, double(x), 'UniformOutput', false), ', ') ']'];
    else
        r = arrayfun(@(k) valueText(reshape(x(k, :), 1, [])), 1:size(x, 1), 'UniformOutput', false);
        s = ['[' strjoin(r, ', ') ']'];
    end
else
    error('traceFixture: a value of class %s has no JSON form here', class(x));
end
end

function s = numberText(x)
if isnan(x)
    s = '"NaN"';
elseif isinf(x)
    s = sprintf('"%sInf"', repmat('-', 1, x < 0));
else
    s = sprintf('%.17g', x);
end
end
