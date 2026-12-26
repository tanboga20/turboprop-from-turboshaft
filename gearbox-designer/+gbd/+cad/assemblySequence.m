function S = assemblySequence(P)
%ASSEMBLYSEQUENCE The order in which the parts of a gearbox are put together.
%   S = gbd.cad.assemblySequence(P): P a numbered part plan of a whole design. S is a struct
%   array, one element per step, [] when the plan gives no assembly:
%     k          1, 2, ...
%     kind       'start' (the housing part or shaft a group is built on), 'add' (parts put on others)
%                or 'join' (the group built on its own goes onto the first one)
%     group      1 for the group on the rear housing, 2, 3 ... for one that is built apart: on
%                another housing part, a middle plate with its liners too, or on a shaft
%     parts      ids of the parts the step adds; for a 'join' that of its housing part or shaft
%     instances  names of the instances it adds, none for a 'join' (gbd.cad.assemblyPlan)
%     moves      names of the instances that move: those it adds, or the whole group
%     carrier    name of the instance they go on, for a 'join' what the group built apart sits on;
%                '' for a 'start'
%     prev       names of the instances that are in place in the group before the step; for a
%                'join' those of the group it goes into
%     side       1 when what moves comes from the front (from greater z), -1 from the rear: from
%                the open side of the group when it can pass there (gbd.cad.waysIn), else from the
%                other one, as a ring that holds a liner from outside or a shaft with a flange
%
%   The order comes from what sits on what (P.layout.seats): a part comes after the one it sits
%   on. Among those that can come next the group on the rear housing is filled from its rear
%   end, one that is closed towards the front from its front end, as each is open at the other
%   side. The liners of the bearing seats come first, as they are pressed into the warm housing,
%   those of a middle plate before the plate goes on. Two rules follow from what keeps a liner
%   in place (P.layout.liners). A liner whose four-point bearing stands at the inner end goes in
%   with its bearings in it and its ring before it, in one step. The ring before another one
%   comes when the bearings are in the liner. The instances of a part that stand at different
%   heights come in steps of their own, as the two bearings of a shaft with the gear between
%   them. Pins and what sits on them come in one step, as they stand on a circle on their
%   carrier. A housing part at the front that carries parts itself is built apart with them and
%   joined at the end: a part that sits in it could not be put in otherwise.
%   A shaft is built apart too when something on it, as its teeth or a shoulder, is thicker than
%   the bore of a part that sits behind it, seen from the open side of the group
%   (gbd.cad.shaftEnds). Such parts go onto the shaft from its other end, the one next to the
%   teeth first; then the shaft goes in with them, and what sits before the teeth follows from
%   the open side. Bearings that stand in their liner before the shaft comes stay there. What
%   cannot pass a shoulder on the way of its shaft, as the bearing at the outer end of a liner,
%   comes from the other side once the shaft is in, with all that sits farther out. A part that
%   could pass at neither end is not told apart: the shaft would have to be in two pieces.
%   Whether a tool reaches every place is not looked at.
%   No part is known by its name here but the rear housing, which every plan has, and of an
%   accessory gearbox (gbd.cad.agb.addTo) its base and its accessories: the box is built apart on
%   its base, from the bottom of the open side, and joined whole; the accessories come last.
%   Of an oil system (parts of the group 5, gbd.cad.oil.addTo) what sits in or on a turning part
%   or in a liner comes with that part. The tubes and jets inside a housing part go in after its
%   liners, all in one step, but not before the parts whose way in they would close. The metal
%   round the drillings of a housing part changes no order, as it stands beside the openings. The
%   manifold, the outer tubes, the valves and what stands beside the gearbox come when it is
%   closed, before the accessories.

S = struct('k', {}, 'kind', {}, 'group', {}, 'parts', {}, 'instances', {}, 'moves', {}, 'carrier', {}, 'prev', {}, 'side', {});
A = gbd.cad.assemblyPlan(P);
if isempty(A)
    return
end
places = gbd.cad.placesOf(A, true);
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

% what is put on at once: the instances of a part at one height and on one part, with their
% names and numbers, the place of the part they sit on, from where to where they reach along the
% axis, and their places [x y]
N = struct('part', {}, 'names', {}, 'at', {}, 'on', {}, 'z', {}, 'xy', {});
for k = 1:numel(ids)
    bare = parts{k};
    if isHousing(k)                        % without the metal round the drillings of the oil
        bare.features = listOf(bare.features);
        bare.features = bare.features(~cellfun(@(f) strcmp(f.type, 'Rod'), bare.features));
    end
    box = gbd.cad.partBox(bare);
    list = listOf(parts{k}.instances);
    t = cellfun(@(q) q.t(3), list);
    host = cellfun(@(q) hostOf(q.name, k), list);
    names = {places(strcmp({places.partId}, ids{k})).name};
    [~, ~, level] = uniquetol(t(:), 1e-6, 'DataScale', 1);
    [~, ~, level] = unique([level(:), host(:)], 'rows');
    for j = 1:max(level)
        in = find(level.' == j);
        [x, y, h] = ndgrid(box([1 4]), box([2 5]), box([3 6]));
        x = [x(:), y(:), h(:)] * reshape(list{in(1)}.R, 3, 3).';
        xy = cell2mat(cellfun(@(q) reshape(q.t(1:2), 1, 2), reshape(list(in), [], 1), 'UniformOutput', false));
        N(end + 1) = struct('part', k, 'names', {names(in)}, 'at', in, 'on', host(in(1)), ...
            'z', t(in(1)) + [min(x(:, 3)), max(x(:, 3))], 'xy', xy); %#ok<AGROW>
    end
end
z = vertcat(N.z);
part = [N.part];
under = [N.on];

% the groups: a housing part with parts on it that reaches the front end stands apart
root = find(on == 0 & isHousing, 1);
reach = accumarray(part.', z(:, 2), [numel(ids), 1], @max).';
isBox = cellfun(@(p) isequal(p.group, 6), parts);
front = max(reach(isHousing & ~isBox));
box = find(strcmp(ids, 'agb_base'));
apart = find(isHousing & on > 0 & ismember(1:numel(ids), on) & reach > front - 1e-6 & ~isBox);
heads = [root, apart, box];
late = startsWith(ids(part), 'agb_unit_');
upward = false(1, numel(heads));           % filled from the end of smaller z
upward(1) = true;
if ~isempty(box)
    lid = on == box & isHousing;
    upward(end) = mean(z(part == find(lid, 1), :), 'all') > mean(z(part == box, :), 'all');
end
group = ones(1, numel(N));
for n = 1:numel(N)
    j = part(n);
    if ~any(heads == j)
        j = under(n);
    end
    while j > 0 && ~any(heads == j)
        j = on(j);
    end
    if j > 0
        group(n) = find(heads == j);
    end
end

[within, behind] = deal(cell(1, numel(N)));    % the nodes that come with a node, and before it
if isfield(P.layout, 'liners')
    for q = listOf(P.layout.liners)
        ring = find(strcmp(ids(part), char(q{1}.ring)));
        liner = find(strcmp(ids(part), char(q{1}.part)), 1);
        if isempty(ring) || isempty(liner)
            continue
        end
        in = find(ismember(ids(part), cellstr(q{1}.inside)) & mean(z, 2).' > z(liner, 1) & mean(z, 2).' < z(liner, 2));
        if q{1}.closed
            within{liner} = [in, ring];
        else
            [behind{ring}] = deal(in);
        end
    end
end

% the oil system: what comes with its part, what goes into a housing part, what comes at the end
isOil = cellfun(@(p) isequal(p.group, 5), parts);
wet = false(1, numel(N));
outside = zeros(1, numel(N));              % 1 the manifold, 2 its tubes, 3 what is screwed on, 4 beside
for n = find(isOil(part))
    kind = parts{part(n)}.kind;
    if strcmp(ids{part(n)}, 'oil_manifold')
        outside(n) = 1;
    elseif under(n) == 0
        outside(n) = 4;
    elseif strcmp(kind, 'equipment')
        outside(n) = 3;
    elseif strcmp(ids{under(n)}, 'oil_manifold')
        outside(n) = 2;
    elseif isHousing(under(n))
        wet(n) = true;
    end
end
for n = find(isOil(part) & ~outside & under > 0)          % a jet at the end of an outer tube, with it
    if isOil(under(n))
        outside(n) = max(outside(part == under(n)));
    end
end
late = late | outside > 0;
for n = find(isOil(part) & ~wet & ~late)   % with what it sits on, the nearest of its instances
    near = find(part == under(n));
    [~, j] = min(abs(mean(z(near, :), 2) - mean(z(n, :))));
    within{near(j)} = [within{near(j)}, n];
end
for n = find(wet & ~strcmp(cellfun(@(p) p.kind, parts(part), 'UniformOutput', false), 'sleeve'))
    X = cell2mat(arrayfun(@skin, reshape([n, within{n}], [], 1), 'UniformOutput', false));
    behind{n} = find(arrayfun(@(m) group(m) == group(n) && ~late(m) && ~isOil(part(m)) ...
        && ~isHousing(part(m)) && closes(m, X), 1:numel(N)));
end

% what has to be on a shaft before the shaft goes in, as it cannot come from the open side
bench = cell(1, numel(N));
rest = ~late & ~isOil(part) & ~ismember(1:numel(N), [within{:}]);
for n = find(rest & under > 0 & ~isHousing(part))
    kids = find(rest & under == part(n));
    up = upward(group(n));
    stuck = [];
    if ~isempty(kids)
        E = gbd.cad.shaftEnds(P, ids{part(n)});
        if up
            E = E(~[E.front] & [E.rear]);
        else
            E = E(~[E.rear] & [E.front]);
        end
        stuck = kids(arrayfun(@(m) any(arrayfun(@(e) strcmp(e.part, ids{part(m)}) ...
            && isequal(e.instance, N(m).at), E)), kids));
    end
    if isempty(stuck)
        continue
    end
    if up
        kids = kids(z(kids, 1) <= max(z(stuck, 1)) + 1e-6);
    else
        kids = kids(z(kids, 2) >= min(z(stuck, 2)) - 1e-6);
    end
    more = kids;
    while ~isempty(more)                   % with all that sits on them
        more = setdiff(find(ismember(under, part(more)) & ~late), [kids, n]);
        kids = [kids, more]; %#ok<AGROW>
    end
    bench{n} = kids;
end
pressIn = cellfun(@(p) strcmp(p.kind, 'liner'), parts(part));
for n = find(isHousing(part) & under > 0 & ~ismember(part, heads))
    bench{n} = find(pressIn & under == part(n));               % into the plate while it is warm
end

way = gbd.cad.waysIn(P, places);
placed = cell(1, numel(heads));
held = cell(1, numel(heads));              % what comes only when its group is in its place
for g = 1:numel(heads)
    all_ = setdiff(find(group == g & ~late), find(part == heads(g)));
    if any(heads(g) == apart)
        held{g} = heldBack(all_, 1, true);
    end
    add('start', g, find(part == heads(g)), '', upward(g));
    putOn(g, setdiff(all_, held{g}), upward(g));
end
for g = 2:numel(heads)
    here = N(find(part == root, 1)).names;
    join(g, 1, ids(heads(g)), here{1}, true);
    putOn(1, held{g}, false);
end
for j = 1:max(outside)
    n = find(outside == j);
    if j == 1
        add('add', 1, n, nameUnder(n), true);
    elseif ~isempty(n)
        seat = N(find(outside == 1, 1)).names;
        add('add', 1, n, seat{1}, true);
    end
end
for n = find(late & ~outside)              % the accessories, each on its pad
    add('add', 1, n, nameUnder(n), true);
end

    function putOn(to, left, up)
        % Puts these nodes into the group to, step by step: the one at the rear first when up,
        % else the one at the front.
        while ~isempty(left)
            waiting = part(left);          % a part others sit on has to be there whole
            ready = left(~ismember(under(left), waiting));
            ready = ready(cellfun(@(c) ~any(ismember(c, left)), behind(ready)) & ~ismember(ready, [within{ready}]));
            if isempty(ready)
                error('gbd:cad:assembly', 'The parts %s sit on one another.', strjoin(unique(ids(waiting)), ', '));
            end
            pressed = ready(pressIn(ready));
            if ~isempty(pressed)
                ready = pressed;           % into the warm housing, before a shaft is in the way
            elseif any(wet(ready))
                ready = ready(wet(ready));
                set = whole(ready(under(ready) == under(ready(1))));
                add('add', to, set, nameUnder(ready(1)), up);
                left = setdiff(left, set);
                continue
            end
            if up
                [~, first] = min(z(ready, 1));
            else
                [~, first] = max(z(ready, 2));
            end
            first = ready(first);
            set = intersect(bench{first}, left);
            fromBelow = ~up;               % onto a shaft from where its teeth do not stand
            if isHousing(part(first))
                fromBelow = up;
                set = set(~arrayfun(@(m) stopped(N(m).names{1}, placed{to}, 2 * up - 1), set));
            end
            own = whole(first);
            back = heldBack(setdiff(set, own), to, up);
            if isempty(setdiff(set, [own, back]))
                set = whole(withPins(first));
                add('add', to, set, nameUnder(first), up);
            else                           % the shaft with what sits behind its teeth
                apart_ = numel(placed) + 1;
                placed{apart_} = cell(1, 0);
                add('start', apart_, own, '', up);
                putOn(apart_, setdiff(set, [own, back]), fromBelow);
                join(apart_, to, ids(part(first)), nameUnder(first), up);
                set = [own, set]; %#ok<AGROW>
            end
            putOn(to, back, ~up);          % from the other side, when the shaft is in
            left = setdiff(left, [set, back]);
        end
    end

    function back = heldBack(set, to, up)
        % Which of these nodes cannot go with their shaft into the group to, as something in place
        % there is in their way, but can come from the other side: those, what stands farther out
        % on the same shaft, and all that sits on them.
        side = 2 * up - 1;
        back = zeros(1, 0);
        for n = reshape(set, 1, [])
            if under(n) > 0 && ~isHousing(under(n)) && stopped(N(n).names{1}, placed{to}, side) ...
                    && ~stopped(N(n).names{1}, placed{to}, -side)
                mid = side * mean(z(set, :), 2).';
                back = [back, n, set(under(set) == under(n) & mid < side * mean(z(n, :)))]; %#ok<AGROW>
            end
        end
        more = back;
        while ~isempty(more)
            more = setdiff(set(ismember(under(set), part(more))), back);
            back = [back, more]; %#ok<AGROW>
        end
        back = unique(back);
    end

    function tf = stopped(name, others, side)
        % Whether something is in the way; tight fits and chamfers are not.
        tf = way(name, others, side) > 0.35;
    end

    function join(from, to, id, carrier, up)
        % The group from, built apart, goes as a whole into the group to.
        S(end + 1) = struct('k', numel(S) + 1, 'kind', 'join', 'group', from, 'parts', {id}, ...
            'instances', {cell(1, 0)}, 'moves', {placed{from}}, 'carrier', carrier, 'prev', {placed{to}}, 'side', 2 * up - 1);
        placed{to} = [placed{to}, placed{from}];
    end

    function k = hostOf(name, k)
        % The place of the part an instance sits on: of the oil system each may have its own.
        k = on(k);
        if isfield(P, 'oil') && isfield(P.oil, 'hosts')
            for h = listOf(P.oil.hosts)
                if strcmp(h{1}.instance, name) && any(strcmp(ids, h{1}.on))
                    k = find(strcmp(ids, h{1}.on));
                end
            end
        end
    end

    function name = nameUnder(n)
        % An instance of the part the node n sits on.
        name = N(find(part == under(n), 1)).names{1};
    end

    function set = whole(set)
        % These nodes with all that comes in one step with them.
        while true
            more = unique([set, within{set}], 'stable');
            if numel(more) == numel(set)
                return
            end
            set = more;
        end
    end

    function X = skin(n)
        % Points along the middle of an oil part of the node n, in the frame of the assembly.
        p = parts{part(n)};
        X = zeros(0, 3);
        list = listOf(p.instances);
        for q = list(N(n).at)
            line = [0 0 0];
            for f = listOf(p.features)
                if isfield(f{1}.args, 'path')
                    line = f{1}.args.path;
                    break
                end
            end
            for i = 1:size(line, 1) - 1
                s = linspace(0, 1, 20).';
                X = [X; (line(i, :) + s .* (line(i + 1, :) - line(i, :))) * reshape(q{1}.R, 3, 3).' + reshape(q{1}.t, 1, 3)]; %#ok<AGROW>
            end
            if size(line, 1) < 2
                X = [X; reshape(q{1}.t, 1, 3)]; %#ok<AGROW>
            end
        end
    end

    function tf = closes(m, X)
        % Whether the node m passes one of the points X on its way in from the open side.
        b = gbd.cad.partBox(parts{part(m)});
        r = max(abs(b([1 2 4 5])));
        if upward(group(m))
            on_ = X(:, 3) > z(m, 1);
        else
            on_ = X(:, 3) < z(m, 2);
        end
        tf = false;
        for c = N(m).xy.'
            tf = tf || any(on_ & vecnorm(X(:, 1:2) - c.', 2, 2) < r);
        end
    end

    function set = withPins(n)
        % What goes on in one step with the node n: all that sits on it when its instances
        % stand on a circle on a carrier.
        set = n;
        if strcmp(parts{under(n)}.kind, 'carrier') && numel(N(n).names) > 1
            next = part(n);
            while ~isempty(next)
                more = find(ismember(under, next));
                set = [set, more]; %#ok<AGROW>
                next = unique(part(more));
            end
        end
    end

    function add(kind, g, set, carrier, up)
        all = [N(set).names];
        there = [cell(1, 0), placed{g}];
        side = 2 * up - 1;
        first = cellfun(@(c) c{1}, {N(set).names}, 'UniformOutput', false);
        if any(cellfun(@(n) stopped(n, there, side), first)) && ~any(cellfun(@(n) stopped(n, there, -side), first))
            side = -side;
        end
        S(end + 1) = struct('k', numel(S) + 1, 'kind', kind, 'group', g, 'parts', {unique(ids(part(set)), 'stable')}, ...
            'instances', {all}, 'moves', {all}, 'carrier', carrier, 'prev', {there}, 'side', side);
        placed{g} = [placed{g}, all];
    end
end
