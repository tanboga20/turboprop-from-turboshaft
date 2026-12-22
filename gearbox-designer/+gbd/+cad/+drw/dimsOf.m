function D = dimsOf(part, T, V, lang)
%DIMSOF The dimensions a part needs, each size once.
%   D = gbd.cad.drw.dimsOf(part, T, V, lang): part of gbd.cad.partPlan, T its proposals
%   (gbd.cad.drw.proposals), V its views (gbd.cad.drw.viewsOf), lang 'tr' or 'en'. A row
%   struct array; fields:
%     id        'D01', 'D02', ... in the order of the list
%     view      name of the view
%     kind      'linear', 'diameter' or 'radius'
%     dir       'h' or 'v', the direction in which the size is measured in the view
%     a, b      the two measured points [h v], mm of the part (a radius: centre and arc)
%     nominal   the size [mm], not rounded
%     before    'Ø', 'R', '5× Ø' or ''; after ' k5', ' (TEMEL)' / ' (BASIC)' or ''
%     text      the whole text: before, the size to 0.01 mm (0.001 mm for a basic one), after
%     ruleId    the rule of the class, '' without one
%     source    'parça planı: <names>' / 'part plan: <names>', the names of parameters,
%               surfaces or features of the part the size comes from
%     surfaceId the surfaces the size belongs to (cellstr): datums and frames of an axis go to it
%     place     where it may stand, best first: 'left', 'right', 'above', 'below'; 'on' across
%               the part and 'bore' across a bore, at one of the places at; 'in' inside the view
%               at one of the heights at
%   and those gbd.cad.drw.layoutSheet fills: offset, line, tips, ext, textAt, turned, inside.
%
%   A turned part has one diameter for each cylinder and each class, and its lengths make a
%   tree over the steps of its outside: every step is reached from the face z = 0 by one way,
%   no size follows from two others. The length of a function (tooth width, seat, collar)
%   comes first, then its place from z = 0. Chamfers, fillets and the wall of a housing are
%   notes (gbd.cad.drw.notesOf).

D = struct('id', {}, 'view', {}, 'kind', {}, 'dir', {}, 'a', {}, 'b', {}, 'nominal', {}, 'before', {}, ...
    'after', {}, 'text', {}, 'ruleId', {}, 'source', {}, 'surfaceId', {}, 'place', {}, 'at', {}, ...
    'offset', {}, 'line', {}, 'tips', {}, 'ext', {}, 'textAt', {}, 'turned', {}, 'inside', {});
S = reshape(part.surfaces, 1, []);
at1 = 'section_A';                         % the view the next lengths and diameters go to
switch part.kind
    case 'carrier'
        carrier();
    case 'housing'
        housing();
    otherwise
        turned();
end
id = compose('D%02d', 1:numel(D));
[D.id] = id{:};

% ---------------------------------------------------------------- parts turned about the axis
    function turned()
        rz = cornersOf(part.profile);
        steps = outerSteps(rz);
        z = [min(rz(:, 2)), max(rz(:, 2))];
        ri = min(rz(:, 1));
        G = part.gear;
        if ~isempty(G) && G.internal
            t = S(strcmp({S.type}, 'gear_teeth'));
            diameter(t.z0, t.z1, G.da, {'da', 'z', 'mn'}, 'teeth', {'left', 'right'}, '');
            q = S(strcmp({S.type}, 'outer_seat'));
            diameter(q.z0, q.z1, q.d, {'D_out'}, q.id, {'right', 'left'}, classOf(q.id));
            along(t.z0, t.z1, -[1 1] * q.d / 2, {'b'}, {'below'});
            return
        end
        bore = S(strcmp({S.type}, 'gear_bore') | strcmp({S.type}, 'raceway') & strcmp(part.kind, 'gear'));
        if ~isempty(bore)
            hub = steps(steps(:, 3) < G.da / 2 - 1e-6, :);
            diameter(z(1), z(2), bore.d, {'bore'}, bore.id, {'right', 'left'}, classOf(bore.id));
            inner = webOf(rz, G);
            if ~isempty(inner)
                diameter(z(1), z(2), 2 * inner.rh, {'hub_d'}, '', {'right', 'left'}, '');
                diameter(0, G.b, 2 * inner.ri, {'z', 'mn', 'rim'}, '', {'left', 'right'}, '');
                v = [-1 1] * (inner.rh + inner.ri) / 2;
                room = inner.ri - inner.rh;
                within(0, inner.z(1), [inner.ri, inner.ri], {'b', 'web'}, v + room / 6);
                within(inner.z(1), inner.z(2), [NaN NaN], {'web'}, v - room / 6);
            elseif ~isempty(hub)
                diameter(z(1), z(2), 2 * hub(1, 3), {'hub_d'}, '', {'right', 'left'}, '');
            end
            diameter(0, G.b, G.da, {'z', 'mn', 'x'}, 'teeth', {'left', 'right'}, '');
            along(0, G.b, -[1 1] * G.da / 2, {'b'}, {'below'});
            if z(2) - z(1) > G.b + 1e-6
                along(z(1), z(2), -[1 1] * bore.d * 0.6, {'hub_len'}, {'below'});
                along(z(1), 0, -[bore.d * 0.6, G.da / 2], {'hub_len', 'b'}, {'below'});
            end
            return
        end
        shaftLike(steps, z, ri);
    end

    function shaftLike(steps, z, ri)
        % ---- the diameters
        if ri > 1e-9
            name = pick({'d_i', 'bore'});
            diameter(z(1), z(2), 2 * ri, {name}, '', {'left', 'right'}, '');
        end
        cyl = S(isfinite([S.d]));
        cyl = cyl(~strcmp({cyl.type}, 'gear_teeth'));
        [~, order] = sort([cyl.z0]);
        cyl = cyl(order);
        done = {};
        k = 1;
        while k <= numel(cyl)               % the seats with a class; those that touch in one
            fit = classOf(cyl(k).id);
            last = k;
            while last < numel(cyl) && ~isempty(fit) && abs(cyl(last + 1).z0 - cyl(last).z1) < 1e-6 ...
                    && strcmp(classOf(cyl(last + 1).id), fit) && cyl(last + 1).d == cyl(k).d
                last = last + 1;
            end
            if ~isempty(fit)
                diameter(cyl(k).z0, cyl(last).z1, cyl(k).d, {cyl(k:last).id}, {cyl(k:last).id}, {'on'}, fit);
                if last > k                 % beside the middle, where the two seats meet
                    f = [0.5 0.3 0.7 0.15 0.85];
                    at = [cyl(k:last).z0].' + [cyl(k:last).z1; cyl(k:last).z0].' * [1; -1] * f;
                    D(end).at = reshape(at, 1, []);
                end
                if strcmp(part.kind, 'pin') % both ends are ground alike and are one datum
                    same = strcmp(cellfun(@classOf, {cyl.id}, 'UniformOutput', false), fit);
                    D(end).surfaceId = {cyl(same).id};
                    D(end).before = sprintf('%d× Ø', nnz(same));
                    D(end).text = [D(end).before(1:end - 1), D(end).text];
                    last = numel(cyl);
                end
            end
            k = last + 1;
        end
        for k = 1:size(steps, 1)            % one plain diameter for each radius
            R = steps(k, 3);
            free = freeOf(steps(k, 1:2), cyl);
            isTeeth = ~isempty(part.gear) && abs(2 * R - part.gear.da) < 1e-6;
            if isempty(free) || any(strcmp(done, sprintf('%.4f', R)))
                continue
            end
            done{end + 1} = sprintf('%.4f', R); %#ok<AGROW>
            same = free;
            for j = k + 1:size(steps, 1)
                if abs(steps(j, 3) - R) < 1e-6
                    same = [same; freeOf(steps(j, 1:2), cyl)]; %#ok<AGROW>
                end
            end
            places = {};
            if all(steps(1:k - 1, 3) < R - 1e-6) && (k > 1 || free(1, 1) < z(1) + 1e-6)
                places{end + 1} = 'left'; %#ok<AGROW>
            end
            if all(steps(k + 1:end, 3) < R - 1e-6) && (k < size(steps, 1) || free(end, 2) > z(2) - 1e-6)
                places{end + 1} = 'right'; %#ok<AGROW>
            end
            if numel(places) == 2 && mean(steps(k, 1:2)) > mean(z)
                places = fliplr(places);
            end
            [~, longest] = max(diff(same, 1, 2));
            at = same(longest, :);
            if ~isempty(places)
                at = steps(k, 1:2);
            end
            id = '';
            if isTeeth
                [from, id] = deal({'z', 'mn', 'x'}, 'teeth');
            elseif strcmp(part.kind, 'pin')
                [from, id] = deal({'d'}, 'race');
            else
                from = sizeName(2 * R);
                in = cyl([cyl.z0] >= at(1) - 1e-6 & [cyl.z1] <= at(2) + 1e-6);
                if ~isempty(in)
                    id = in(1).id;
                end
            end
            diameter(at(1), at(2), 2 * R, from, id, [places, {'on'}], '');
        end

        % ---- the lengths: a tree over the places on the axis
        items = {};                         % z0, z1, names
        t = S(strcmp({S.type}, 'gear_teeth'));
        for q = t
            items(end + 1, :) = {q.z0, q.z1, {'b'}}; %#ok<AGROW>
        end
        for q = cyl
            items(end + 1, :) = {q.z0, q.z1, {q.id}}; %#ok<AGROW>
        end
        for k = 1:size(steps, 1)
            if steps(k, 3) > min(steps(:, 3)) + 1e-6
                n = sizeName(2 * steps(k, 3));
                if ~isempty(t) && abs(steps(k, 1) - t.z0) < 1e-6
                    n = {'b'};
                elseif strcmp(n{1}, 'flange_d')
                    n = {'flange_t'};
                end
                items(end + 1, :) = {steps(k, 1), steps(k, 2), n}; %#ok<AGROW>
            end
        end
        if strcmp(part.kind, 'pin')         % the seats go to the ends: the chamfers are a note
            items = {0, S(strcmp({S.id}, 'race')).z0, {'L', 'b'}; ...
                S(strcmp({S.id}, 'race')).z0, S(strcmp({S.id}, 'race')).z1, {'b'}};
        end
        n = size(items, 1);
        items(n + 1, :) = {z(1), z(2), {pick({'length', 'L'})}};
        for k = 1:n
            items(end + 1, :) = {z(1), items{k, 1}, items{k, 3}}; %#ok<AGROW>
        end
        tree(items, @(z0, z1, k) deal(-[radiusBeside(steps, z0), radiusBeside(steps, z1)], {'below', 'above'}));
    end

    function tree(items, where, given)
        % The lengths of the list, rows {z0, z1, names}, but those that follow from the ones
        % before them; where(z0, z1, row) gives the heights they start at and their places.
        % Rows in given are known from another view: they are not drawn again.
        nodes = uniquetol([items{:, 1}, items{:, 2}], 1e-6, 'DataScale', 1);
        group = 1:numel(nodes);
        for k = 1:size(items, 1)
            i = find(abs(nodes - items{k, 1}) < 2e-6, 1);
            j = find(abs(nodes - items{k, 2}) < 2e-6, 1);
            if group(i) ~= group(j)
                group(group == group(j)) = group(i);
                if nargin > 2 && any(given == k)
                    continue
                end
                zz = sort([items{k, 1:2}]);
                [v, places] = where(zz(1), zz(2), k);
                along(zz(1), zz(2), v, items{k, 3}, places);
            end
        end
    end

    function free = freeOf(zz, cyl)
        % the lengths of a cylinder that no seat with a class takes
        free = zz;
        for q = cyl
            if isempty(classOf(q.id))
                continue
            end
            out = zeros(0, 2);
            for f = free.'
                out = [out; f(1), min(f(2), q.z0); max(f(1), q.z1), f(2)]; %#ok<AGROW>
            end
            free = out(out(:, 2) - out(:, 1) > 1.5, :);
        end
    end

    function n = sizeName(d)
        % the parameter with this value, those of diameters first
        P = part.params;
        want = find(abs([P.value] - d) < 1e-6 & strcmp({P.unit}, 'mm'));
        isD = startsWith({P(want).name}, 'd_') | endsWith({P(want).name}, '_d') | strcmp({P(want).name}, 'd');
        want = [want(isD), want(~isD)];
        n = {'d_o'};
        if ~isempty(want)
            n = {P(want(1)).name};
        end
    end

    function n = pick(list)
        n = list{find(ismember(list, {part.params.name}), 1)};
    end

% ---------------------------------------------------------------- the planet carrier
    function carrier()
        val = @(name) part.params(strcmp({part.params.name}, name)).value;
        has = @(name) any(strcmp({part.params.name}, name));
        [t, gap, a, dp] = deal(val('plate_t'), val('plate_gap'), val('pin_circle_d') / 2, val('d_pin'));
        z = [0, t, t + gap, 2 * t + gap];
        lead = alikeSurfaces(S, T);
        first = find(strcmp({S.type}, 'pin_bore') & lead == 1:numel(S), 1);
        pins = {S(lead == first).id};
        one = pins{1};
        add('section_A', 'diameter', 'v', [0, a - dp / 2], [0, a + dp / 2], sprintf('%d× Ø', numel(pins)), classOf(one), ...
            {'d_pin', 'n_pins'}, pins, {'left', 'right'}, []);
        diameter(0, t, val('d_sun_bore'), {'d_sun_bore'}, '', {'left', 'right'}, '');
        diameter(z(1), z(4), val('plate_d'), {'plate_d'}, '', {'left', 'right'}, '');
        if has('hub_d_out')
            zh = z(4) + val('hub_length');
            diameter(z(3), zh, val('d_hub'), {'d_hub'}, 'hub', {'right', 'left'}, classOf('hub'));
            diameter(z(4), zh, val('hub_d_out'), {'hub_d_out'}, '', {'right', 'left'}, '');
            along(z(4), zh, -[1 1] * val('hub_d_out') / 2, {'hub_length'}, {'below'});
        else
            diameter(z(3), z(4), val('d_hub'), {'d_hub'}, 'hub', {'right', 'left'}, classOf('hub'));
        end
        r = -[1 1] * val('plate_d') / 2;
        along(z(1), z(2), r, {'plate_t'}, {'below'});
        along(z(2), z(3), r, {'plate_gap'}, {'below'});
        along(z(3), z(4), r, {'plate_t'}, {'below'});
        add('end', 'diameter', 'h', [-a 0], [a 0], 'Ø', basic(pins), {'pin_circle_d'}, {}, {'below', 'above'}, []);
        if any(strcmp({V.name}, 'section_B')) && has('post_w')
            [w, h] = deal(val('post_w'), val('post_t'));
            top = sqrt((a + h / 2)^2 - (w / 2)^2);
            add('section_B', 'linear', 'h', [-w / 2, top], [w / 2, top], '', '', {'post_w'}, {}, {'above'}, []);
            add('section_B', 'linear', 'v', [w / 2, a - h / 2], [0, a + h / 2], '', '', {'post_t'}, {}, {'right', 'left'}, []);
            add('section_B', 'linear', 'v', [0, 0], [-w / 2, a - h / 2], '', '', {'pin_circle_d', 'post_t'}, {}, {'left', 'right'}, []);
        end
    end

% ---------------------------------------------------------------- a half of the housing
    function housing()
        val = @(name) part.params(strcmp({part.params.name}, name)).value;
        joint = S(strcmp({S.type}, 'joint_face')).z0;
        F = part.features;
        shell = F(startsWith({F.name}, 'Shell'));
        flange = F(strcmp({F.name}, 'Flange')).args;
        ends = [min(V(1).mask(:, 1)), max(V(1).mask(:, 3))];
        rear = joint > mean(ends);
        open = {'left', 'right'};           % the side of the joint, then the other one
        if rear
            open = fliplr(open);
        end
        lead = alikeSurfaces(S, T);
        isSeat = isfinite([S.d]);
        number = cumsum(isSeat);
        x = arrayfun(@(q) q.center(1), S);
        side = V(strcmp({V.name}, 'end')).hv(1);
        for view = V(startsWith({V.name}, 'section'))
            at1 = view.name;
            m = view.mask;
            lowAt = @(z) min(m(m(:, 1) <= z + 1e-6 & m(:, 3) >= z - 1e-6, 2));
            here = find(isSeat & abs(x - view.offset) < 1e-5 & lead == 1:numel(S));
            y = arrayfun(@(q) q.center(2), S(here));
            % ---- the seats: diameter, then width and distance from the joint
            items = cell(0, 3);
            height = zeros(1, 0);           % where the length of an item starts, NaN for the outside
            if view.main
                items(1, :) = {flange.z0, flange.z1, {'flange_t'}};
                height = NaN;
            end
            n = size(items, 1);
            for k = 1:numel(here)
                q = S(here(k));
                r = q.d / 2;
                before = 'Ø';
                like = {S(lead == here(k)).id};
                if ~isscalar(like)
                    before = sprintf('%d× Ø', numel(like));
                end
                p = S(here(1:k - 1));
                touch = find(abs([p.d] - q.d) < 1e-6 & abs(y(1:k - 1) - y(k)) < 1e-6 ...
                    & (abs([p.z1] - q.z0) < 1e-6 | abs([p.z0] - q.z1) < 1e-6), 1);
                if ~isempty(touch) && strcmp(classOf(p(touch).id), classOf(q.id))
                    i = find(cellfun(@(t) any(strcmp(t, p(touch).id)), {D.surfaceId}), 1);
                    D(i).surfaceId = [D(i).surfaceId, like];
                    D(i).a(2, 1) = q.z1;    % one length over both: seen from the end of either
                    D(i).b(2, 1) = q.z1;
                    if strcmp(D(i).place{1}, 'bore')
                        D(i).place = sidesOf(q);
                    end
                else
                    add(at1, 'diameter', 'v', [q.z0, y(k) - r; q.z1, y(k) - r], [q.z0, y(k) + r; q.z1, y(k) + r], ...
                        before, classOf(q.id), {sprintf('seat_d_%d', number(here(k)))}, like, sidesOf(q), ...
                        q.z0 + (q.z1 - q.z0) * [0.7 0.6 0.8 0.5 0.9 0.3]);
                end
                items(end + 1, :) = {q.z0, q.z1, {sprintf('seat_b_%d', number(here(k)))}}; %#ok<AGROW>
                height(end + 1) = y(k) + r * (1 - 2 * (y(k) <= max(y) / 2 + 1e-6 || max(y) <= 1e-6)); %#ok<AGROW>
            end
            items(end + 1, :) = {ends(1), ends(2), {'length'}}; %#ok<AGROW>
            height(end + 1) = NaN; %#ok<AGROW>
            for k = 1:numel(here)
                q = S(here(k));
                [~, i] = min(abs([q.z0, q.z1] - joint));
                items(end + 1, :) = {joint, items{n + k, i}, {q.id, 'joint'}}; %#ok<AGROW>
                height(end + 1) = height(n + k); %#ok<AGROW>
            end
            if view.main
                for q = F(startsWith({F.name}, 'Wall_'))
                    zw = [q.args.z0, q.args.z1];
                    [~, i] = min(abs(zw - joint));
                    items(end + 1, :) = {joint, zw(i), {'joint', 'wall'}}; %#ok<AGROW>
                    height(end + 1) = NaN; %#ok<AGROW>
                end
                for k = 2:numel(shell)
                    items(end + 1, :) = {joint, shell(k).args.z0, {'joint', 'length'}}; %#ok<AGROW>
                    height(end + 1) = NaN; %#ok<AGROW>
                end
            end
            tree(items, @start, find(strcmp(cellfun(@(t) t{1}, items(:, 3), 'UniformOutput', false), 'length') & ~view.main));
            passes(view);
        end
        at1 = 'section_A';
        m = V(1).mask;
        lowAt = @(z) min(m(m(:, 1) <= z + 1e-6 & m(:, 3) >= z - 1e-6, 2));

        function [v, places] = start(z0, z1, k)
            v = [1 1] * height(k);
            places = {'below'};
            if isnan(height(k))
                v = [lowAt(z0), lowAt(z1)];
            elseif max(y) > 1e-6 && height(k) > max(y) / 2 + 1e-6
                places = {'above'};
            end
        end

        function places = sidesOf(q)
            % the sides from which a bore can be measured: its extension lines must run through
            % wider bores only, or they would seem to belong to another one; the nearer side
            % first. 'bore', across the bore itself, where neither side is free
            mid = (q.z0 + q.z1) / 2;
            free = [true true];             % towards smaller and larger z
            reach = [q.z0, q.z1];
            for o = F(startsWith({F.name}, 'Bore_'))
                hole = o.args.circles;
                if norm(hole(1:2) - q.center) > 1e-5
                    continue
                end
                reach = [min(reach(1), o.args.z0), max(reach(2), o.args.z1)];
                away = (o.args.z0 + o.args.z1) / 2 - mid;
                free(1 + (away > 0)) = free(1 + (away > 0)) && (abs(away) < 1e-6 || hole(3) > q.d + 0.5);
            end
            box = cellfun(@(a) [a.z0, a.z1], {shell.args}, 'UniformOutput', false);
            box = vertcat(box{:});          % at the end with a wall only through a bore in it
            if rear
                free(1) = free(1) && reach(1) < min(box(:, 1)) + val('wall') + 1e-6;
            else
                free(2) = free(2) && reach(2) > max(box(:, 2)) - val('wall') - 1e-6;
            end
            places = {'left', 'right'};
            if mid - ends(1) > ends(2) - mid
                places = fliplr(places);
                free = fliplr(free);
            end
            places = places(free);
            if isempty(places)
                places = {'bore'};
            end
        end

        function passes(view)
            % the holes of the walls no bearing sits in
            for o = F(startsWith({F.name}, 'Bore_'))
                hole = o.args.circles;
                if any(abs(x(isSeat) - hole(1)) < 1e-5 & [S(isSeat).d] == hole(3) & abs([S(isSeat).z0] - o.args.z0) < 1e-6) ...
                        || abs(hole(1) - view.offset) > 1e-5
                    continue
                end
                text = 'Ø';
                if abs(hole(1)) > 1e-6
                    text = '2× Ø';
                end
                add(at1, 'diameter', 'v', [o.args.z0, hole(2) - hole(3) / 2; o.args.z1, hole(2) - hole(3) / 2], ...
                    [o.args.z0, hole(2) + hole(3) / 2; o.args.z1, hole(2) + hole(3) / 2], text, '', {o.name}, {}, open, []);
            end
        end

        % ---- the flange and the distance of the axes
        w = val('flange_w');
        low = lowAt(joint);
        add('section_A', 'linear', 'v', [joint, low], [joint, low + w], '', '', {'flange_w'}, {}, open, []);
        seats = S(isSeat);
        centres = uniquetol([0 0; vertcat(seats.center)], 1e-6, 'ByRows', true, 'DataScale', 1);
        for c = centres.'
            on = {seats(arrayfun(@(q) norm(q.center - c.') < 1e-5, seats)).id};
            if c(1) > 1e-6                  % beside the plane of the main section: from the end view
                add('end', 'linear', 'h', [-c(1) c(2)], [c(1) c(2)], '', basic(on), on(1), on, {'above', 'below'}, []);
                add('end', 'linear', 'v', [0 0], [side * c(1) c(2)], '', basic(on), on(1), on, {'right', 'left'}, []);
            elseif abs(c(1)) < 1e-6 && c(2) > 1e-6
                add('section_A', 'linear', 'v', [ends(1) 0; ends(2) 0], [ends(1) c(2); ends(2) c(2)], '', ...
                    basic(on), on(1), on, fliplr(open), []);
            end
        end

        % ---- the outline: about one axis its diameters, else the radii of the flange, which
        % the end view shows, and the height of the zones it hides
        named = @(D0) part.params(find(startsWith({part.params.name}, 'outline_d_') & abs([part.params.value] - D0) < 1e-6, 1)).name;
        for k = 1:numel(shell)
            q = shell(k).args;
            if isscalar(q.outline)
                r = norm(q.outline.p(1, :) - q.outline.c);
                diameter(q.z0, q.z1, 2 * r, {named(2 * r)}, '', fliplr(open), '');
            elseif numel(shell) > 1 && min(abs([q.z0, q.z1] - joint)) > 1e-6
                p = vertcat(q.outline.p);
                high = m(m(:, 1) < q.z1 - 1e-6 & m(:, 3) > q.z0 + 1e-6, 4);
                add('section_A', 'linear', 'v', [q.z0, min(p(:, 2)); q.z1, min(p(:, 2))], [q.z0, max(high); q.z1, max(high)], ...
                    '', '', {'outline_d_1', 'outline_d_2'}, {}, fliplr(open), []);
            end
        end
        if ~isscalar(flange.outline)
            arcs = zeros(0, 4);             % centre, radius, angle of the middle of the arc
            for e = reshape(flange.outline(strcmp({flange.outline.type}, 'arc')), 1, [])
                v = e.p - e.c;
                turn = mod(diff(atan2d(v(:, 2), v(:, 1))), 360);
                arcs(end + 1, :) = [e.c, norm(v(1, :)), atan2d(v(1, 2), v(1, 1)) + turn / 2]; %#ok<AGROW>
            end
            for R = uniquetol(arcs(:, 3), 1e-6, 'DataScale', 1).'
                mine = sortrows(arcs(abs(arcs(:, 3) - R) < 1e-5, :), -2);
                before = 'R';
                if size(mine, 1) > 1
                    before = sprintf('%d× R', size(mine, 1));
                end
                c = mine(1, 1:2) .* [side 1];
                add('end', 'radius', 'h', c, c + R * [side * cosd(mine(1, 4)), sind(mine(1, 4))], before, '', ...
                    {named(2 * (R - w)), 'flange_w'}, {}, {'on'}, []);
            end
        end
        c = F(strcmp({F.name}, 'FlangeHoles')).args.circles;
        c(:, 1) = c(:, 1) * side;
        reach = max(abs(c(:, 1)));
        [~, k] = min(c(:, 2) + 1e3 * (abs(c(:, 1)) < 0.2 * reach) + 1e-3 * c(:, 1));    % beside the cut line
        add('end', 'diameter', 'h', c(k, 1:2) - [c(k, 3) / 2, 0], c(k, 1:2) + [c(k, 3) / 2, 0], ...
            sprintf('%d× Ø', size(c, 1)), '', {'d_bolt_hole', 'n_bolts'}, {}, {'below'}, []);
    end

% ---------------------------------------------------------------- one dimension
    function diameter(z0, z1, d, from, id, places, fit)
        at = [];
        if any(strcmp(places, 'on'))
            at = z0 + (z1 - z0) * [0.5 0.35 0.65 0.2 0.8 0.1 0.9];
        end
        add(at1, 'diameter', 'v', [z0, -d / 2; z1, -d / 2], [z0, d / 2; z1, d / 2], 'Ø', fit, from, ...
            cellstr(id), places, at);
    end

    function along(z0, z1, v, from, places)
        add(at1, 'linear', 'h', [z0, v(1)], [z1, v(2)], '', '', from, {}, places, []);
    end

    function within(z0, z1, v, from, heights)
        add('section_A', 'linear', 'h', [z0, v(1)], [z1, v(2)], '', '', from, {}, {'in'}, heights);
    end

    function add(view, kind, dir, a, b, before, after, from, ids, places, at)
        k = 1 + strcmp(dir, 'v');
        nominal = b(1, k) - a(1, k);
        digits = 2 + ~isempty(strfind(after, '(')); %#ok<STREMP>
        if strcmp(kind, 'radius')
            nominal = hypot(b(1) - a(1), b(2) - a(2));
        end
        rule = '';
        if ~isempty(ids) && ~isempty(ids{1})
            f = T.fits(ismember({T.fits.surfaceId}, ids));
            if ~isempty(f) && strcmp(after, f(1).class)
                rule = f(1).ruleId;
            end
        end
        ids = ids(~cellfun(@isempty, ids));
        if ~isempty(after)
            after = [' ' strtrim(after)];
        end
        label = struct('tr', 'parça planı: ', 'en', 'part plan: ');
        D(end + 1) = struct('id', '', 'view', view, 'kind', kind, 'dir', dir, 'a', a, 'b', b, ...
            'nominal', nominal, 'before', before, 'after', after, ...
            'text', [before gbd.cad.drw.fmtValue(round(nominal, digits), lang) after], 'ruleId', rule, ...
            'source', [label.(lang) strjoin(cellstr(from), ', ')], 'surfaceId', {reshape(ids, 1, [])}, ...
            'place', {places}, 'at', at, 'offset', NaN, 'line', [], 'tips', [], 'ext', [], 'textAt', [], 'turned', false, ...
            'inside', true);
    end

    function c = classOf(id)
        % the class of the fit of a surface, '' without one
        c = '';
        f = T.fits(strcmp({T.fits.surfaceId}, id));
        if ~isempty(f)
            c = f(1).class;
        end
    end

    function s = basic(ids)
        % the mark of a theoretically exact dimension, where a position frame needs it
        s = '';
        f = T.frames(ismember({T.frames.surfaceId}, ids));
        if any(strcmp({f.characteristic}, 'position'))
            s = gbd.ui.str('drwsheet_basic', lang);
        end
    end
end

function w = webOf(rz, G)
% The web of a disc: its two faces z, the radius rh of the hub and ri inside the rim; [] for a
% full disc.
w = [];
in = rz(rz(:, 2) > 1e-6 & rz(:, 2) < G.b - 1e-6 & rz(:, 1) < G.df / 2 - 1e-6, :);
if size(in, 1) >= 4
    w = struct('z', [min(in(:, 2)), max(in(:, 2))], 'rh', min(in(:, 1)), 'ri', max(in(:, 1)));
end
end

function rz = cornersOf(seg)
p = cat(3, seg.p);
rz = reshape(p(1, :, :), 2, []).';
end

function R = radiusBeside(steps, z)
% The larger radius of the cylinders that meet at z.
R = max(steps(steps(:, 1) <= z + 1e-6 & steps(:, 2) >= z - 1e-6, 3));
end
