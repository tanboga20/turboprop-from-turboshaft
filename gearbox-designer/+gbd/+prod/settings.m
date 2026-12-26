function S = settings(S)
%SETTINGS The settings of a production plan, complete and in their types.
%   S = gbd.prod.settings()    nothing chosen: the materials and routes of the rules, the
%                              tolerance class of the drawing, the general price model
%   S = gbd.prod.settings(S)   the fields of S, the ones it lacks as above; texts of a table may
%                              be strings or cellstr, a table of another form counts as empty
%   Fields (gbd.prod.shape('settings')):
%     grades      table part, grade: the material the user gave a part (gbd.prod.grade)
%     edits       table part, op, seq, action: changes of routes (gbd.prod.route)
%     manual      table id, name, kind, qty, hand and the sizes of gbd.prod.manualPart()
%     accuracy    tolerance class of the teeth (ISO 1328-1), NaN for that of the drawing
%     helix       table part, um: the helix correction of a planet [µm] (gbd.prod.route)
%     rate_mode, rates, currency, batch, times, furnace   the options of gbd.prod.cost
%     proposals   containers.Map from part id to gbd.cad.drw.proposals, or []

if nargin < 1 || isempty(S)
    S = struct();
end
sizes = unique(gbd.prod.manualPart().field, 'stable').';
D = struct('grades', blank({'part', 'grade'}, {}), 'edits', blank({'part', 'op', 'action'}, {'seq'}), ...
    'manual', blank({'id', 'name', 'kind', 'hand'}, ['qty', sizes]), 'accuracy', NaN, 'helix', blank({'part'}, {'um'}), ...
    'rate_mode', 'general', 'rates', blank({'item', 'source'}, {'price'}), 'currency', 'TRY', 'batch', 1, ...
    'times', blank({'op'}, {'setup_min', 'main_min', 'aux_min'}), ...
    'furnace', blank({}, {'width_mm', 'length_mm', 'height_mm', 'mass_kg'}), 'proposals', []);
D.edits = D.edits(:, {'part', 'op', 'seq', 'action'});
D.rates = D.rates(:, {'item', 'price', 'source'});
R = D;
for f = reshape(fieldnames(D), 1, [])
    name = f{1};
    if istable(D.(name)) && isfield(S, name)
        R.(name) = typed(S.(name), D.(name));
    elseif isfield(S, name) && ~isempty(S.(name))
        R.(name) = S.(name);
    end
end
S = orderfields(R, gbd.prod.shape('settings'));
end

function T = blank(texts, numbers)
% A table without rows with these columns.
names = [texts, numbers];
types = [repmat({'string'}, size(texts)), repmat({'double'}, size(numbers))];
T = table('Size', [0, numel(names)], 'VariableTypes', types, 'VariableNames', names);
end

function T = typed(T, D)
% The table T with the columns and types of D: a column it lacks is empty or NaN, and so is a
% column without any value, whose type a project file does not keep. One with a column of
% the other type is D.
names = D.Properties.VariableNames;
if ~istable(T)
    T = D;
    return
end
x = cell(1, numel(names));
for k = 1:numel(names)
    v = NaN(height(T), 1);
    if ismember(names{k}, T.Properties.VariableNames)
        v = T.(names{k});
    end
    if isnumeric(D.(names{k}))
        if ~isnumeric(v)
            T = D;
            return
        end
        x{k} = double(v(:));
    elseif isnumeric(v)
        if ~all(isnan(v))
            T = D;
            return
        end
        x{k} = strings(height(T), 1);
    else
        x{k} = string(v(:));
        x{k}(ismissing(x{k})) = "";
    end
end
T = table(x{:}, 'VariableNames', names);
end
