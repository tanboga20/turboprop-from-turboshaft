function E = example(chapter, name, root)
%EXAMPLE A worked example of the chapter of a calculator: its inputs and their result.
%   E = gbman.example(chapter, name, root) computes the example name of the chapter
%   (calc_bolt) of a calculator with the inputs root/examples/<chapter>.csv gives it
%   ('example;input;value'; root the folder manual when not given), the default inputs
%   for the rest; name 'default' is the default inputs alone. value is a number with a
%   decimal point (NaN for a blank cell), numbers separated by spaces for a vector, the
%   value of a choice, or the rows of a table input separated by ' / '; the input from_design takes the input
%   set of that number of the T700 example (gbman.design), the rows after it change single
%   inputs. E is a struct with the fields
%     entry     the entry of the catalog
%     spec      its page definition
%     in, out   the inputs and the result of compute
%     changed   the ids of the inputs the example gives, in their order
%   An example is computed once while its file stays as it is. Error gbman:example for a
%   chapter that is no calculator's, an unknown example, input or value, naming the file.

persistent kept
if nargin < 3
    root = manualFolder();
end
file = fullfile(root, 'examples', [chapter '.csv']);
d = dir(file);
stamp = '';
if ~isempty(d)
    stamp = sprintf('%.8f %d', d.datenum, d.bytes);
end
key = strjoin({root, chapter, name, stamp}, '|');
if isempty(kept)
    kept = containers.Map();
end
if isKey(kept, key)
    E = kept(key);
    return
end
T = gbd.tools.catalog();
e = T(strcmp(strrep({T.id}, '.', '_'), chapter));
if isempty(e) || isempty(e.calc)
    error('gbman:example', '%s is not the chapter of a calculator.', chapter);
end
S = e.calc();
in = gbd.calc.defaults(S);
changed = {};
if ~strcmp(name, 'default')
    rows = table('Size', [0 3], 'VariableTypes', {'string', 'string', 'string'}, ...
        'VariableNames', {'example', 'input', 'value'});
    if ~isempty(d)
        rows = gbd.lib.readLibrary(file, {});
    end
    rows = rows(rows.example == name, :);
    if isempty(rows)
        error('gbman:example', 'examples/%s.csv has no example %s.', chapter, name);
    end
    for k = 1:height(rows)
        [in, ids] = entered(in, S, char(rows.input(k)), char(rows.value(k)), chapter);
        changed = [changed, ids(~ismember(ids, changed))]; %#ok<AGROW>
    end
end
E = struct('entry', e, 'spec', S, 'in', in, 'out', e.compute(in), 'changed', {changed});
kept(key) = E;
end

function [in, ids] = entered(in, S, id, text, chapter)
% The inputs with one row of the example entered, and the ids it gave.
where = sprintf('examples/%s.csv, %s', chapter, id);
if strcmp(id, 'from_design')
    if isempty(S.fromDesign)
        error('gbman:example', '%s: the calculator takes nothing from a design.', where);
    end
    sets = S.fromDesign(gbman.design('study'));
    n = str2double(text);
    if ~any(n == 1:numel(sets))
        error('gbman:example', '%s: the study gives the sets 1 to %d, not %s.', where, numel(sets), text);
    end
    ids = {S.inputs.id};
    ids = ids(ismember(ids, fieldnames(sets(n).values)));    % a row: the loop takes one after the other
    for f = ids
        in.(f{1}) = sets(n).values.(f{1});
    end
    return
end
d = S.inputs(strcmp({S.inputs.id}, id));
if isempty(d)
    error('gbman:example', '%s: the calculator has no such input.', where);
end
ids = {id};
switch d.type
    case 'choice'
        if ~any(strcmp(text, d.choices))
            error('gbman:example', '%s: %s is not one of its values (%s).', where, text, strjoin(d.choices, ', '));
        end
        in.(id) = text;
    case 'number'
        in.(id) = numbers(text, where);
    otherwise
        rows = cellfun(@(r) numbers(r, where), strsplit(text, ' / '), 'UniformOutput', false);
        t = d.default;
        if any(cellfun(@numel, rows) ~= width(t))
            error('gbman:example', '%s: each row of the table has %d numbers.', where, width(t));
        end
        t = t(ones(1, numel(rows)), :);
        t{:, :} = vertcat(rows{:});
        in.(id) = t;
end
end

function x = numbers(text, where)
words = strsplit(strtrim(text));
x = str2double(words);
if any(isnan(x) & ~strcmp(words, 'NaN'))
    error('gbman:example', '%s: ''%s'' is not a number with a decimal point.', where, text);
end
end
