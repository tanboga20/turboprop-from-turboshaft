function validateDataset(D)
%VALIDATEDATASET Checks that data sets can be written and explain themselves.
%   gbd.report.validateDataset(D) returns quietly for a data set or a list of them
%   (gbd.report.dataset); otherwise it raises gbd:report:dataset with a message that names
%   the data set, the column and what is wrong. It checks:
%     - the id a MATLAB name, used once; title and note filled in both languages; the
%       origin one of the five;
%     - every column a heading in both languages, no two alike, without an underscore, and
%       its unit a text; a column of numbers or of texts, a pair {tr, en} in each cell of a
%       column in both languages.

ORIGINS = {'input', 'computed', 'drawn', 'fea', 'readback'};
seen = {};
for d = reshape(D, 1, [])
    if ~(ischar(d.id) && isvarname(d.id))
        fail('an id is no MATLAB name');
    elseif any(strcmp(d.id, seen))
        fail('%s: the id is used twice', d.id);
    end
    seen{end + 1} = d.id; %#ok<AGROW>
    for f = {'title_tr', 'title_en', 'note_tr', 'note_en'}
        if ~isFilled(d.(f{1}))
            fail('%s: %s is empty', d.id, f{1});
        end
    end
    if ~any(strcmp(d.origin, ORIGINS))
        fail('%s: unknown origin %s', d.id, d.origin);
    end
    if ~istable(d.T) || width(d.T) == 0
        fail('%s: a table with a column is needed', d.id);
    end
    P = d.T.Properties;
    for lang = {'tr', 'en'}
        L = P.CustomProperties.(['label_' lang{1}]);
        if ~iscellstr(L) || numel(L) ~= width(d.T) || ~all(cellfun(@isFilled, L)) %#ok<ISCLSTR>
            fail('%s: every column needs its heading (label_%s)', d.id, lang{1});
        elseif numel(unique(L)) ~= numel(L)
            fail('%s: two columns have the same heading (label_%s)', d.id, lang{1});
        elseif any(contains(L, '_'))
            fail('%s: a heading holds an underscore (label_%s)', d.id, lang{1});
        end
    end
    if ~iscellstr(P.VariableUnits) || numel(P.VariableUnits) ~= width(d.T)
        fail('%s: every column needs its unit, '''' for none', d.id);
    end
    for j = 1:width(d.T)
        x = d.T.(j);
        paired = iscell(x) && all(cellfun(@(c) iscellstr(c) && numel(c) == 2, x)); %#ok<ISCLSTR>
        if size(x, 2) ~= 1 || ~(isnumeric(x) || islogical(x) || isstring(x) || iscellstr(x) || paired)
            fail('%s: column %s holds neither numbers nor texts', d.id, P.VariableNames{j});
        end
    end
end
end

function tf = isFilled(s)
tf = ischar(s) && ~isempty(strtrim(s));
end

function fail(varargin)
error('gbd:report:dataset', 'Data set %s.', sprintf(varargin{:}));
end
