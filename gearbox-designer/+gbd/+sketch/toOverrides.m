function ov = toOverrides(M, base)
%TOOVERRIDES What the user changed on a sheet of the design, for the design.
%   ov = gbd.sketch.toOverrides(M, base): M a sheet that was opened to be edited and base what it
%   was then, both from [M, base] = gbd.sketch.fromSheet(sheet, added).
%     changes  key, field and value for gbd.tools.cad.DrawingState: the class of a fit, the value,
%              datums and modifier of a tolerance frame, a roughness; remove 1 for one that was erased
%     added    a drawing of all that is new, on the paper of the sheet, [] for nothing
%     left     how many changes of a tolerance the design cannot take: another place, another size,
%              another characteristic or a text without a class
%   Of two entities with one key the first is that of the sheet, a copy is new.

ov = struct('changes', struct('key', {}, 'field', {}, 'value', {}), 'added', [], 'left', 0);
own = false(1, numel(M.entities));                  % the entities that came from the sheet
keys = repmat({''}, 1, numel(own));
for k = 1:numel(own)
    if isfield(M.entities(k).props, 'key')
        keys{k} = M.entities(k).props.key;
        own(k) = strcmp(keys{k}, '#');
    end
end
for was = reshape(base.entities, 1, [])
    k = find(strcmp(keys, was.props.key) & strcmp({M.entities.type}, was.type), 1);
    if isempty(k)
        note(was, 'remove', 1);
        continue
    end
    own(k) = true;
    compare(was, M.entities(k));
end
if all(own)
    return
end
for k = find([M.layers.locked])
    M = gbd.sketch.layers(M, 'layer_set', struct('name', M.layers(k).name, 'locked', false));
end
if any(own)
    M = gbd.sketch.apply(M, 'erase', struct('ids', [M.entities(own).id]));
end
for name = {M.layers(startsWith({M.layers.name}, 'P-')).name}
    M = gbd.sketch.layers(M, 'layer_remove', struct('name', name{1}));
end
for k = 1:numel(M.entities)                         % a copy is an entity like any other
    if isfield(M.entities(k).props, 'key')
        M.entities(k).props = rmfield(M.entities(k).props, 'key');
    end
end
M.paper = base.paper;
ov.added = M;

    function note(e, field, value)
        for key = strsplit(e.props.key, '|')
            ov.changes(end + 1) = struct('key', key{1}, 'field', field, 'value', value);
        end
    end

    function compare(a, b)
        [p, q] = deal(a.props, b.props);
        same = isequaln(placeOf(a), placeOf(b));
        switch a.type
            case 'gdt'
                if q.value ~= p.value
                    note(a, 'value_mm', q.value);
                end
                if ~strcmp(q.modifier, p.modifier)
                    note(a, 'modifier', q.modifier);
                end
                if ~isequal(q.datums, p.datums)
                    note(a, 'datums', strjoin([q.datums, repmat({'NONE'}, 1, isempty(q.datums))], '|'));
                end
                rest = {'value', 'modifier', 'datums'};
                same = same && isequaln(rmfield(p, rest), rmfield(q, rest));
            case 'surface'
                if q.Ra ~= p.Ra
                    note(a, 'Ra', q.Ra);
                end
            otherwise                               % a dimension, or a text in its place
                [was, before] = classOf(p);
                [now, after] = classOf(q);
                if ~isempty(now) && ~strcmp(now, was)
                    note(a, 'class', now);
                elseif isempty(now) && strcmp(before, after)
                    note(a, 'remove', 1);           % its class was taken off
                end
                same = same && strcmp(before, after);
        end
        ov.left = ov.left + ~same;
    end
end

function g = placeOf(e)
% The numbers of an entity less the ids it measures.
g = e.geom;
if isfield(g, 'ref')
    g = rmfield(g, 'ref');
end
end

function [c, rest] = classOf(p)
% The class at the end of a dimension ('H7' of 'Ø80 H7') and the words before it.
rest = p.text;
if isfield(p, 'after')
    rest = [p.before '#' p.text '#' p.after];
end
c = regexp(rest, '(?<![A-Za-z0-9])[A-Za-z]{1,2}\d{1,2}\s*$', 'match', 'once');
rest = strtrim(rest(1:end - numel(c)));
c = strtrim(c);
end
