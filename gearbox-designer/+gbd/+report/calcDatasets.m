function D = calcDatasets(entry, S, in, out, origins)
%CALCDATASETS Everything a calculation took in and gave out, as data sets.
%   D = gbd.report.calcDatasets(entry, S, in, out)
%   D = gbd.report.calcDatasets(entry, S, in, out, origins)
%   for the catalog entry of a calculator (gbd.tools.catalog), its page definition S, its
%   inputs in, their result out and, as gbd.report.calcDocument takes them, the origins of
%   the inputs. In this order:
%     - the inputs: label, symbol, number or choice, unit, where the value comes from; a
%       table input as a data set of its own;
%     - the results: label, symbol, value, unit, how it was found, source;
%     - the checks: label, state, value, limit, unit, reason;
%     - the warnings, when there are any: severity, what happened, what to do;
%     - the data the calculator gives itself (out.data, a list of data sets or a function
%       that returns it), when it has any;
%     - the numbers of each drawing (gbd.report.drawnData).
%   gbd.report.writeData writes them to Excel and CSV.

if nargin < 5 || isempty(origins)
    origins = struct();
end
id = regexprep(entry.id, '\W', '_');
tool = {entry.title_tr, entry.title_en};
cause = gbd.ui.resultCause(out);
make = @(key, T, columns, units, varargin) gbd.report.dataset([id '_' key], both(['dataset_title_' key]), ...
    both(['dataset_note_' key]), T, 'Labels', cellfun(@(c) both(['dataset_col_' c]), columns, 'UniformOutput', false), ...
    'Units', units, 'Tool', tool, 'Cause', cause, varargin{:});
none = @(n) repmat({''}, 1, n);

% ---- the inputs
I = reshape(S.inputs, 1, []);
flat = I(~strcmp({I.type}, 'table'));
n = numel(flat);
[value, choice, from] = deal(NaN(n, 1), repmat({{'', ''}}, n, 1), cell(n, 1));
for k = 1:n
    d = flat(k);
    v = in.(d.id);
    if strcmp(d.type, 'choice') && ~isempty(v)
        choice{k} = both(['choice_' d.id '_' char(v)]);
    elseif strcmp(d.type, 'number') && isscalar(v)
        value(k) = v;
    end
    [~, from{k}] = inputOrigin(d, v, origins);
end
T = table(pairs(flat, 'label'), symbols(flat), value, choice, {flat.unit}.', from);
D = make('inputs', T, {'input', 'symbol', 'value', 'choice', 'unit', 'from'}, none(6), 'Origin', 'input');
for d = I(strcmp({I.type}, 'table'))
    if istable(in.(d.id)) && width(in.(d.id)) > 0
        D(end + 1) = gbd.report.dataset([id '_' d.id], {d.label_tr, d.label_en}, {d.source_tr, d.source_en}, ...
            gbd.report.readableTable(in.(d.id)), ...
            'Origin', 'input', 'Tool', tool, 'Cause', cause); %#ok<AGROW>
    end
end

% ---- the results, the checks and the warnings
R = out.rows;
if ~isempty(R)
    T = table(pairs(R, 'label'), symbols(R), scalars({R.value}), {R.unit}.', pairs(R, 'method'), ...
        cellfun(@gbd.report.calcSource, {R.source}, 'UniformOutput', false).');
    D(end + 1) = make('results', T, {'quantity', 'symbol', 'value', 'unit', 'method', 'source'}, none(6));
end
K = out.checks;
if ~isempty(K)
    state = cellfun(@(s) both(['page_state_' s]), {K.state}, 'UniformOutput', false).';
    T = table(pairs(K, 'label'), state, scalars({K.value}), scalars({K.limit}), {K.unit}.', pairs(K, 'reason'));
    D(end + 1) = make('checks', T, {'check', 'state', 'value', 'limit', 'unit', 'reason'}, none(6));
end
W = out.warnings;
if ~isempty(W)
    severity = cellfun(@(s) both(['page_severity_' s]), {W.severity}, 'UniformOutput', false).';
    D(end + 1) = make('warnings', table(severity, pairs(W, 'msg'), pairs(W, 'action')), ...
        {'severity', 'message', 'action'}, none(3));
end

% ---- the calculator's own data and its drawings
if isfield(out, 'data') && ~isempty(out.data)
    own = out.data;
    if isa(own, 'function_handle')
        own = own();
    end
    D = [D, reshape(own, 1, [])];
end
for k = 1:numel(out.figures)
    D = [D, gbd.report.drawnData(out.figures{k}, 'tr', 'Id', sprintf('%s_drawing%d', id, k), 'Tool', tool)]; %#ok<AGROW>
end
end

function c = pairs(s, field)
% The texts of a struct array in both languages, a pair per row.
c = cellfun(@(tr, en) {tr, en}, {s.([field '_tr'])}, {s.([field '_en'])}, 'UniformOutput', false).';
end

function c = symbols(s)
c = cellfun(@gbd.ui.symbolText, {s.symbol}, 'UniformOutput', false).';
end

function x = scalars(c)
% The values as a column; a value that is no single number is not known.
c(~cellfun(@(v) isnumeric(v) && isscalar(v), c)) = {NaN};
x = double([c{:}]).';
end

function t = both(key)
t = {gbd.ui.str(key, 'tr'), gbd.ui.str(key, 'en')};
end
