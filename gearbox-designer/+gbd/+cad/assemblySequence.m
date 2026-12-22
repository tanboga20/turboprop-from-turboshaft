function S = assemblySequence(P)
%ASSEMBLYSEQUENCE The order in which the parts of a gearbox are put together.
%   S = gbd.cad.assemblySequence(P): P a numbered part plan of a whole design. S is a struct
%   array, one element per step, [] when the plan gives no assembly:
%     k          1, 2, ...
%     kind       'start' (the housing part a group is built on), 'add' (parts put on others)
%                or 'join' (the group built on its own goes onto the first one)
%     group      1 for the group on the rear housing, 2, 3 ... for one that is built apart
%     parts      ids of the parts the step adds; for a 'join' that of its housing part
%     instances  names of the instances it adds, none for a 'join' (gbd.cad.assemblyPlan)
%     moves      names of the instances that move: those it adds, or the whole group
%     carrier    name of the instance they go on, the housing part of the first group for a
%                'join'; '' for a 'start'
%     prev       names of the instances that are in place in the group before the step; for a
%                'join' those of the first group
%
%   The order comes from what sits on what (P.layout.seats): a part comes after the one it sits
%   on. Among those that can come next the group on the rear housing is filled from its rear
%   end, one that is closed towards the front from its front end, as each is open at the
%   other side. The instances of a part that stand at different heights come in steps of their own,
%   as the two bearings of a shaft with the gear between them. Pins and what sits on them come in one step, as they stand on a circle on
%   their carrier. A housing part at the front that carries parts itself is built apart with
%   them and joined at the end: a part that sits in it could not be put in otherwise. Whether
%   a tool reaches every place is not looked at.
%   No part is known by its name here but the rear housing, which every plan has.

S = struct('k', {}, 'kind', {}, 'group', {}, 'parts', {}, 'instances', {}, 'moves', {}, 'carrier', {}, 'prev', {});
A = gbd.cad.assemblyPlan(P);
if isempty(A)
    return
end
parts = listOf(P.parts);
ids = cellfun(@(p) p.id, parts, 'UniformOutput', false);
on = zeros(1, numel(ids));                 % the place of the part each one sits on, 0 for the first
for s = listOf(P.layout.seats)
    k = strcmp(ids, char(s{1}.part));
    if any(k) && ~isempty(char(s{1}.on))
        on(k) = find(strcmp(ids, char(s{1}.on)), 1);
    end
end
on(strcmp(ids, 'housing_rear')) = 0;
isHousing = cellfun(@(p) strcmp(p.kind, 'housing'), parts);

% what is put on at once: the instances of a part at one height, with their names, from where
% to where they reach along the axis
N = struct('part', {}, 'names', {}, 'z', {});
for k = 1:numel(ids)
    box = gbd.cad.partBox(parts{k});
    t = cellfun(@(q) q.t(3), listOf(parts{k}.instances));
    names = {A.normal.instances(strcmp({A.normal.instances.partId}, ids{k})).name};
    [~, ~, level] = uniquetol(t(:), 1e-6, 'DataScale', 1);
    for j = 1:max(level)
        in = level.' == j;
        N(end + 1) = struct('part', k, 'names', {names(in)}, 'z', t(find(in, 1)) + box([3 6])); %#ok<AGROW>
    end
end
z = vertcat(N.z);
part = [N.part];

% the groups: a housing part with parts on it that reaches the front end stands apart
root = find(on == 0 & isHousing, 1);
reach = accumarray(part.', z(:, 2), [numel(ids), 1], @max).';
front = max(reach(isHousing));
apart = find(isHousing & on > 0 & ismember(1:numel(ids), on) & reach > front - 1e-6);
heads = [root, apart];
group = ones(1, numel(ids));
for k = 1:numel(ids)
    j = k;
    while j > 0 && ~any(heads == j)
        j = on(j);
    end
    if j > 0
        group(k) = find(heads == j);
    end
end

placed = cell(1, numel(heads));
for g = 1:numel(heads)
    add('start', g, find(part == heads(g)), '');
    left = setdiff(find(group(part) == g), find(part == heads(g)));
    while ~isempty(left)
        waiting = part(left);              % a part others sit on has to be there whole
        ready = left(~ismember(on(waiting), waiting));
        if isempty(ready)
            error('gbd:cad:assembly', 'The parts %s sit on one another.', strjoin(unique(ids(waiting)), ', '));
        end
        if g == 1
            [~, j] = min(z(ready, 1));
        else
            [~, j] = max(z(ready, 2));
        end
        set = withPins(ready(j));
        seat = N(find(part == on(part(ready(j))), 1)).names;
        add('add', g, set, seat{1});
        left = setdiff(left, set);
    end
end
for g = 2:numel(heads)
    here = N(find(part == root, 1)).names;
    S(end + 1) = struct('k', numel(S) + 1, 'kind', 'join', 'group', g, 'parts', {ids(heads(g))}, ...
        'instances', {cell(1, 0)}, 'moves', {placed{g}}, 'carrier', here{1}, 'prev', {placed{1}}); %#ok<AGROW>
    placed{1} = [placed{1}, placed{g}];
end

    function set = withPins(n)
        % What goes on in one step with the node n: all that sits on it when its instances
        % stand on a circle on a carrier.
        set = n;
        if strcmp(parts{on(part(n))}.kind, 'carrier') && numel(N(n).names) > 1
            next = part(n);
            while ~isempty(next)
                next = find(ismember(on, next));
                set = [set, find(ismember(part, next))]; %#ok<AGROW>
            end
        end
    end

    function add(kind, g, set, carrier)
        all = [N(set).names];
        S(end + 1) = struct('k', numel(S) + 1, 'kind', kind, 'group', g, 'parts', {unique(ids(part(set)), 'stable')}, ...
            'instances', {all}, 'moves', {all}, 'carrier', carrier, 'prev', {[cell(1, 0), placed{g}]});
        placed{g} = [placed{g}, all];
    end
end
