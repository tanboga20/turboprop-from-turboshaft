function [E, state] = load(S, part)
%LOAD The edited list of a part from the inputs of the part editor.
%   [E, state] = gbd.cad.edit.load(S, part): S the inputs as gbd.cad.edit.store writes them
%   or a project file gives them back, part the design's part. state is
%     'none'      nothing is kept for the part: E is its own list
%     'edited'    E is the list kept
%     'outdated'  E is the list kept, but the design's part has changed since it was made
%     'unread'    what is kept is no list of such a part: E is the part's own list

E = gbd.cad.edit.fromPart(part);
state = 'none';
names = strcat({'items_', 'last_', 'base_'}, part.id);
if ~isstruct(S) || ~isfield(S, names{1}) || isempty(S.(names{1}))
    return
end
state = 'unread';
T = S.(names{1});
blank = newItem('step', 1);
fields = fieldnames(blank);
if ~istable(T) || ~all(ismember(fields, T.Properties.VariableNames))
    return
end
items = newItem();
kinds = {gbd.cad.edit.types(E.body).type};
for k = 1:height(T)
    I = blank;
    for f = fields.'
        v = T.(f{1})(k);
        if iscell(v)
            v = v{1};
        end
        if ischar(blank.(f{1}))
            I.(f{1}) = char(string(v));
        elseif isnumeric(v)
            I.(f{1}) = double(v);
        else
            return
        end
        if isempty(I.(f{1})) && ischar(I.(f{1}))
            I.(f{1}) = '';
        end
    end
    if ~any(strcmp(I.type, kinds)) || isempty(regexp(I.id, ['^' I.type '\d+$'], 'once'))
        return
    end
    items(end + 1) = I; %#ok<AGROW>
end
own = E.items(ismember({E.items.type}, {'teeth', 'gear'}));
locked = items(ismember({items.type}, {'teeth', 'gear'}));
if numel(unique({items.id})) < numel(items) || numel(locked) ~= numel(own)
    return
end
for q = own                                % the teeth are always those of the design
    k = strcmp({items.type}, q.type);
    [items(k).d, items(k).L] = deal(q.d, q.L);
end
state = 'edited';
if ~isfield(S, names{3}) || ~strcmp(S.(names{3}), fingerprint(part))
    state = 'outdated';
end
E.items = items;
numbers = cellfun(@(s) str2double(regexp(s, '\d+$', 'match', 'once')), {items.id});
E.last = max([numbers, E.last]);
if isfield(S, names{2}) && isnumeric(S.(names{2})) && isscalar(S.(names{2}))
    E.last = max(E.last, S.(names{2}));
end
end
