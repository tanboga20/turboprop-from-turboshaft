function D = dimsOf(part, T, V, lang)
%DIMSOF The dimensions a part needs, each size once.
%   D = gbd.cad.drw.dimsOf(part, T, V, lang): part of gbd.cad.partPlan, T its proposals
%   (gbd.cad.drw.proposals), V its views (gbd.cad.drw.viewsOf), lang 'tr' or 'en'. A row
%   struct array; fields:
%     id        'D01', 'D02', ... in the order of the list
%     view      name of the view
%     kind      'linear', 'diameter', 'radius', or 'hole': the diameter of small holes on a line
%               that leads to one of them
%     dir       'h' or 'v', the direction in which the size is measured in the view
%     a, b      the two measured points [h v], mm of the part (a radius, a hole: its centre and a
%               point on the circle; one row for each hole the line may lead to)
%     nominal   the size [mm], not rounded
%     before    'Ø', 'R', '5× Ø' or ''; after ' k5' or ''
%     basic     true for a theoretically exact size: a position frame limits what it places, and
%               its text stands in a box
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
    'after', {}, 'basic', {}, 'text', {}, 'ruleId', {}, 'source', {}, 'surfaceId', {}, 'place', {}, 'at', {}, ...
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
        round_();
        for f = part.features(startsWith({part.features.name}, 'Flat'))     % the straight edge of a retaining ring
            e = f.args.outline(strcmp({f.args.outline.type}, 'line')).p .* [V(strcmp({V.name}, 'end')).hv(1) 1];
            if abs(diff(e(:, 1))) < 1e-6                    % one across the view is told by its note
                ends3 = sortrows([0 0; e(1, 1), min(e(:, 2))]);         % from left to right, for an edge on either side
                add('end', 'linear', 'h', ends3(1, :), ends3(2, :), '', '', {lower(f.name)}, {}, {'below', 'above'}, []);
            end
        end
    end

    function round_()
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
            holes('PinGrooves', {'pin_groove_d', 'pin_groove_n'}, '');
            return
        end
        bore = S(strcmp({S.type}, 'gear_bore') | strcmp({S.type}, 'raceway') & strcmp(part.kind, 'gear'));
        if ~isempty(bore)
            hub = steps(steps(:, 3) < G.da / 2 - 1e-6, :);
            diameter(z(1), z(2), bore.d, {'bore'}, bore.id, {'right', 'left'}, classOf(bore.id));
            inner = webOf(rz, G, bore.d);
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
        if strcmp(gbd.cad.drw.ruleKind(part), 'flex_pin')
            flexPin(z);
        else
            shaftLike(steps, innerSteps(rz), z, ri);
            % the holes of the bolts come first, then those of the dowels
            count = @(name) sum([part.params(strcmp({part.params.name}, name)).value]);
            n = count('flange_holes_n');
            c = holes('PropellerHoles', {'flange_holes_d', 'flange_holes_n'}, 'bolt_holes', 1:n);
            if count('flange_dowels_n') > 0
                holes('PropellerHoles', {'flange_dowels_d', 'flange_dowels_n'}, 'dowel_holes', n + (1:count('flange_dowels_n')));
            end
            if ~isempty(c)
                r = hypot(c(1, 1), c(1, 2));
                add('end', 'diameter', 'h', [-r 0], [r 0], 'Ø', basic({'bolt_holes', 'dowel_holes'}), {'flange_circle_d'}, {}, {'below', 'above'}, []);
            end
        end
    end

    function flexPin(z)
        % A flexible planet pin: outside the sleeve and the seat, inside the core and the gap round it.
        val = @(name) part.params(strcmp({part.params.name}, name)).value;
        [h, c, s] = deal(val('head_t'), val('head_t') + val('L_core'), val('L_sleeve'));
        diameter(z(1), s, val('d'), {'d'}, 'race', {'left', 'on'}, classOf('race'));
        diameter(c, z(2), val('d_seat'), {'d_seat'}, 'seat_b', {'right', 'on'}, classOf('seat_b'));
        diameter(z(1), z(2), val('bore'), {'bore'}, '', {'right', 'left'}, '');
        diameter(h, c, val('d_core'), {'d_core'}, '', {'on'}, '');
        diameter(h, s, val('d_sleeve'), {'d_sleeve'}, '', {'on'}, '');
        [R, r] = deal(val('d') / 2, val('d_seat') / 2);
        along(z(1), z(2), -[R, r], {'L'}, {'below', 'above'});
        along(c, z(2), -[r, r], {'L_seat'}, {'below', 'above'});
        along(z(1), s, -[R, R], {'L_sleeve'}, {'below', 'above'});
        along(z(1), h, -[R, R], {'head_t'}, {'below', 'above'});
    end

    function shaftLike(steps, bores, z, ri)
        % ---- the diameters
        if ri > 1e-9
            sides = {'left', 'right'};      % from an end at which the bore comes out, or across
            sides = sides(abs(bores([1 end], 3) - ri).' < 1e-6);    % it where it is a shoulder
            at = z;
            if isempty(sides)
                at = bores(find(abs(bores(:, 3) - ri) < 1e-6, 1), 1:2);
                sides = throughWider(bores, z, at, ri);
            end
            diameter(at(1), at(2), 2 * ri, {pick({'d_i', 'bore'}, 2 * ri)}, '', sides, '');
        end
        cyl = S(isfinite([S.d]));
        cyl = cyl(~ismember({cyl.type}, {'gear_teeth', 'bolt_hole', 'dowel_hole'}));
        within1 = arrayfun(@(s) isInner(part, s), cyl);
        plain = ri;                         % the bores whose size is given without a class
        for b = bores(bores(:, 3) > ri + 1e-6, :).'        % a wider mouth, with the surfaces in it
            mine = cyl(within1 & [cyl.z0] > b(1) - 1e-6 & [cyl.z1] < b(2) + 1e-6);
            sides = {'left', 'right'};
            sides = sides([b(1) < z(1) + 1e-6, b(2) > z(2) - 1e-6]);
            if isempty(sides)
                sides = throughWider(bores, z, b(1:2), b(3));
            end
            fit = '';
            if ~isempty(mine)
                fit = classOf(mine(1).id);
            elseif any(abs(plain - b(3)) < 1e-6)
                continue                    % shoulders of one size on both sides of a flange
            else
                plain(end + 1) = b(3); %#ok<AGROW>
            end
            diameter(b(1), b(2), 2 * b(3), sizeName(2 * b(3)), {mine.id}, sides, fit);
        end
        inside1 = cyl(within1);
        cyl = cyl(~within1);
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
                in1 = steps(:, 1) > cyl(k).z0 + 1e-6 & steps(:, 2) < cyl(last).z1 - 1e-6 & steps(:, 3) < cyl(k).d / 2 - 1e-6;
                if last == k && any(in1)    % on the longer side of the groove in it
                    ends3 = [cyl(k).z0, min(steps(in1, 1)); max(steps(in1, 2)), cyl(k).z1];
                    [~, j] = max(diff(ends3, 1, 2));
                    D(end).at = ends3(j, 1) + diff(ends3(j, :)) * [0.5 0.35 0.65 0.2 0.8 0.1 0.9];
                end
                if last > k                 % beside the middle, where the two seats meet
                    f = [0.5 0.3 0.7 0.15 0.85];
                    at = [cyl(k:last).z0].' + [cyl(k:last).z1; cyl(k:last).z0].' * [1; -1] * f;
                    D(end).at = reshape(at, 1, []);
                end
            end
            k = last + 1;
        end
        for k = 1:size(steps, 1)            % one plain diameter for each radius
            R = steps(k, 3);
            over = cyl([cyl.d] / 2 < R + 0.01);     % a groove lies below the seat it is cut in
            free = freeOf(steps(k, 1:2), over);
            isTeeth = ~isempty(part.gear) && abs(2 * R - part.gear.da) < 1e-6;
            if isempty(free) || any(strcmp(done, sprintf('%.4f', R)))
                continue
            end
            done{end + 1} = sprintf('%.4f', R); %#ok<AGROW>
            same = free;
            for j = k + 1:size(steps, 1)
                if abs(steps(j, 3) - R) < 1e-6
                    same = [same; freeOf(steps(j, 1:2), over)]; %#ok<AGROW>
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
        for q = [cyl, inside1]
            items(end + 1, :) = {q.z0, q.z1, {q.id}}; %#ok<AGROW>
        end
        for b = bores(1:end * (size(bores, 1) > 1), :).'
            items(end + 1, :) = {b(1), b(2), {pick({'length', 'L'}, z(2) - z(1))}}; %#ok<AGROW>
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
        items(n + 1, :) = {z(1), z(2), {pick({'length', 'L'}, z(2) - z(1))}};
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
        n = {P(find(strcmp({P.unit}, 'mm'), 1)).name};
        if ~isempty(want)
            n = {P(want(1)).name};
        end
    end

    function n = pick(list, value)
        % the first of these names the part has, else that of the parameter with this value
        k = find(ismember(list, {part.params.name}), 1);
        n = sizeName(value);
        n = n{1};
        if ~isempty(k)
            n = list{k};
        end
    end

% ---------------------------------------------------------------- the planet carrier
    function carrier()
        val = @(name) part.params(strcmp({part.params.name}, name)).value;
        has = @(name) any(strcmp({part.params.name}, name));
        [t, gap, a, dp] = deal(val('plate_t'), val('plate_gap'), val('pin_circle_d') / 2, val('d_pin'));
        [front, high] = deal(t, t);
        flex = has('pin_seat_L');           % flexible pins: seats in bosses of the front plate only
        if flex
            [front, high] = deal(val('plate_b_t'), val('pin_seat_L'));
        end
        z = [0, t, t + gap, t + gap + front, t + gap + high];
        lead = alikeSurfaces(S, T);
        first = find(strcmp({S.type}, 'pin_bore') & lead == 1:numel(S), 1);
        pins = {S(lead == first).id};
        one = pins{1};
        count = sprintf('%d× Ø', numel(pins));
        if flex
            add('section_A', 'diameter', 'v', [z(5), a - dp / 2], [z(5), a + dp / 2], count, classOf(one), ...
                {'d_pin', 'n_pins'}, pins, {'right', 'left'}, []);
            add('section_A', 'diameter', 'v', [0, a - val('pin_pass_d') / 2], [0, a + val('pin_pass_d') / 2], count, '', ...
                {'pin_pass_d', 'n_pins'}, {}, {'left', 'right'}, []);
        else
            add('section_A', 'diameter', 'v', [0, a - dp / 2], [0, a + dp / 2], count, classOf(one), ...
                {'d_pin', 'n_pins'}, pins, {'left', 'right'}, []);
        end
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
        if flex
            along(z(3), z(4), r, {'plate_b_t'}, {'below'});
            along(z(3), z(5), -[1 1] * (a - dp / 2), {'pin_seat_L'}, {'below'});
            add('end', 'diameter', 'v', [0, a - val('boss_d') / 2], [0, a + val('boss_d') / 2], count, '', ...
                {'boss_d', 'n_pins'}, {}, {'right', 'left'}, []);
        else
            along(z(3), z(4), r, {'plate_t'}, {'below'});
        end
        if has('rim_d_out')
            diameter(z(4), z(5), val('rim_d_out'), {'rim_d_out'}, '', {'right', 'left'}, '');
            diameter(z(4), z(5), val('rim_d_in'), {'rim_d_in'}, '', {'right', 'left'}, '');
        end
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
        isPlate = isempty(shell);           % the plate between two halves: all flange, with bosses
        ends = [min(V(1).mask(:, 1)), max(V(1).mask(:, 3))];
        rear = joint > mean(ends);
        open = {'left', 'right'};           % the side of the joint, then the other one
        if rear
            open = fliplr(open);
        end
        lead = alikeSurfaces(S, T);
        isSeat = isfinite([S.d]) & ~ismember({S.type}, {'bolt_hole', 'dowel_hole'});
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
            if ~isPlate                     % the bosses of a plate stand out, its length is no overall one
                items(end + 1, :) = {ends(1), ends(2), {'length'}}; %#ok<AGROW>
                height(end + 1) = NaN; %#ok<AGROW>
            end
            for k = 1:numel(here)
                q = S(here(k));
                [~, i] = min(abs([q.z0, q.z1] - joint));
                items(end + 1, :) = {joint, items{n + k, i}, {q.id, 'joint'}}; %#ok<AGROW>
                height(end + 1) = height(n + k); %#ok<AGROW>
            end
            for h = held(view)              % what keeps a liner: the shoulder before it, the pad of its ring
                for zr = {h.step, h.pad; 'step_t', 'pad_t'}
                    items(end + 1, :) = {zr{1}(1), zr{1}(2), h.name(zr{2})}; %#ok<AGROW>
                    height(end + 1) = h.y + zr{1}(3) / 2 * (1 - 2 * (h.y <= max(y) / 2 + 1e-6 || max(y) <= 1e-6)); %#ok<AGROW>
                end
            end
            if view.main
                for q = F(startsWith({F.name}, 'Wall_'))
                    zw = [q.args.z0, q.args.z1];
                    [~, i] = min(abs(zw - joint));
                    items(end + 1, :) = {joint, zw(i), {'joint', 'wall'}}; %#ok<AGROW>
                    height(end + 1) = NaN; %#ok<AGROW>
                end
                for z = unique([arrayfun(@(q) q.args.z0, shell), arrayfun(@(q) q.args.z1, shell)])
                    if abs(z - joint) > 1e-6       % the ends of the shell, from which a boss may stand out
                        items(end + 1, :) = {joint, z, {'joint', 'length'}}; %#ok<AGROW>
                        height(end + 1) = NaN; %#ok<AGROW>
                    end
                end
            end
            tree(items, @start, find(strcmp(cellfun(@(t) t{1}, items(:, 3), 'UniformOutput', false), 'length') & ~view.main));
            passes(view);
            reliefs(view);
            for h = held(view)
                add(at1, 'diameter', 'v', [h.pad(1), h.y - h.pad(3) / 2; h.pad(2), h.y - h.pad(3) / 2], ...
                    [h.pad(1), h.y + h.pad(3) / 2; h.pad(2), h.y + h.pad(3) / 2], 'Ø', '', h.name('pad_d'), {}, fliplr(open), []);
            end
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
            for o = F(startsWith({F.name}, {'Bore_', 'RingLip'}))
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
            if isPlate                      % open on both sides
            elseif rear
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

        function reliefs(view)
            % the room cut out of the bosses of a plate for a gear beside them: where its edge
            % lies in this section, and how far it reaches from the joint
            for relief = F(startsWith({F.name}, 'Relief_'))
                hole = relief.args.circles;
                top = hole(2) + sqrt(max(0, hole(3)^2 / 4 - (view.offset - hole(1))^2));
                edge = view.outline(strcmp({view.outline.type}, 'line'));
                e = cat(3, edge.p);
                e = e(:, :, abs(e(1, 2, :) - top) < 1e-3 & abs(e(2, 2, :) - top) < 1e-3);
                if top == hole(2) || isempty(e)
                    continue                % it does not show here
                end
                zr = [min(e(:, 1, :), [], 'all'), max(e(:, 1, :), [], 'all')];
                add(at1, 'linear', 'v', [zr.', hole([2 2]).'], [zr.', [top; top]], '', '', {relief.name}, {}, {'right', 'left'}, []);
                along(joint, zr(1), [NaN, top], {'joint', relief.name}, {'above', 'below'});
            end
        end

        % ---- the flange and the distance of the axes
        w = val('flange_w');
        low = lowAt(joint);
        if ~isPlate
            add('section_A', 'linear', 'v', [joint, low], [joint, low + w], '', '', {'flange_w'}, {}, open, []);
        end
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
        if isPlate && isscalar(flange.outline)
            r = norm(flange.outline.p(1, :) - flange.outline.c);
            diameter(flange.z0, flange.z1, 2 * r, {named(2 * (r - w)), 'flange_w'}, '', open, '');
        end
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
        holes('FlangeHoles', {'d_bolt_hole', 'n_bolts'}, 'bolt_holes');
        dowels('DowelHoles', {'d_dowel', 'n_dowels'}, 'dowel_holes');
        dowels('PinHoles', {'mount_pins_d', 'mount_pins_n'}, 'mount_pins');     % between the
        dowels('AgbPinHoles', {'mount_pins_d', 'mount_pins_n'}, 'mount_pins');  % two gearboxes
        ringHold();
        linerScrews();
        besidePasses();

        function besidePasses()
            % the holes for shafts beside the planes of all sections: diameter and place in the end
            % view, once for two that lie on both sides of the main plane
            cutAt = abs([V(startsWith({V.name}, 'section')).offset]);
            known = zeros(0, 3);
            for o = F(startsWith({F.name}, 'Bore_'))
                hole = o.args.circles;
                key = [abs(hole(1)), hole(2:3)];
                if min(abs(cutAt - key(1))) < 1e-5 || ~isempty(known) && any(all(abs(known - key) < 1e-5, 2))
                    continue
                end
                known(end + 1, :) = key; %#ok<AGROW>
                both = F(startsWith({F.name}, 'Bore_'));
                n = nnz(arrayfun(@(b) all(abs([abs(b.args.circles(1)), b.args.circles(2:3)] - key) < 1e-5), both));
                text = 'Ø';
                if n > 1
                    text = sprintf('%d× Ø', n);
                end
                at = [side * hole(1), hole(2)];
                add('end', 'hole', 'h', at, at + hole(3) / 2 * [sign(at(1)) 0], text, '', {o.name}, {}, {'on'}, []);
                add('end', 'linear', 'h', [-key(1), hole(2)], [key(1), hole(2)], '', '', {o.name}, {}, {'above', 'below'}, []);
                if abs(hole(2)) > 1e-6
                    ends3 = sortrows([0 0; side * key(1), hole(2)], 2);    % upwards, for a hole below the axis too
                    add('end', 'linear', 'v', ends3(1, :), ends3(2, :), '', '', {o.name}, {}, {'right', 'left'}, []);
                end
            end
        end

        function H = held(view)
            % the liners held by a ring in the plane of a section: y of the axis, [z0 z1 D] of the
            % shoulder and of the pad, and the names of their parameters
            H = struct('y', {}, 'step', {}, 'pad', {}, 'name', {});
            for i1 = 1:nnz(startsWith({F.name}, 'ScrewHoles'))
                tail = '';
                if i1 > 1
                    tail = sprintf('_%d', i1);
                end
                mid1 = gbd.cad.holeCircle(F(strcmp({F.name}, ['ScrewHoles' tail])).args.circles);
                if abs(mid1(1) - view.offset) > 1e-5
                    continue
                end
                H(end + 1) = struct('y', mid1(2), 'step', zoneOf('Bore_', mid1, val(['step_d' tail])), ...
                    'pad', zoneOf('Boss_', mid1, val(['pad_d' tail])), 'name', @(n) {[n tail]}); %#ok<AGROW>
            end
        end

        function zone = zoneOf(name, xy, d)
            % [z0 z1 D] of the bore or boss of the diameter d about the axis xy
            zone = [NaN NaN d];
            for o1 = F(startsWith({F.name}, name))
                ring1 = o1.args.circles;
                if abs(ring1(3) - d) < 1e-6 && norm(ring1(1:2) - xy) < 1e-5
                    zone = [o1.args.z0, o1.args.z1, d];
                end
            end
        end

        function linerScrews()
            % the holes for the screws of these rings and the circle they stand on, seen from
            % outside; their depth is a note
            for o1 = F(startsWith({F.name}, 'ScrewHoles'))
                tail = extractAfter(o1.name, 'ScrewHoles');
                on1 = holes(o1.name, {['insert_hole_d' tail], ['screws_n' tail]}, '', [], 'back');
                [mid1, r1] = deal(gbd.cad.holeCircle(on1), val(['screws_circle' tail]) / 2);
                add('back', 'diameter', 'h', mid1 - [r1 0], mid1 + [r1 0], 'Ø', '', {['screws_circle' tail]}, {}, {'above', 'below'}, []);
            end
        end

        function ringHold()
            % what holds the ring gear: the grooves of its pins, the sleeve round them, the lip and
            % the groove of the snap ring, whose lengths stand in the enlarged detail
            lip = F(strcmp({F.name}, 'RingLip'));
            if isempty(lip)
                return
            end
            lip = lip(1).args;
            holes('PinGrooves', {'ring_pins_d', 'ring_pins_n'}, '');
            groove = F(strcmp({F.name}, 'RingGroove')).args;
            entry = F(strcmp({F.name}, 'RingEntry')).args;
            for o = F(startsWith({F.name}, 'Boss_'))
                if abs(o.args.circles(3) - val('ring_sleeve_d')) < 1e-6
                    diameter(o.args.z0, o.args.z1, o.args.circles(3), {'ring_sleeve_d'}, '', open, '');
                end
            end
            diameter(lip.z0, lip.z1, lip.circles(3), {'ring_lip_d'}, '', open, '');
            diameter(groove.z0, groove.z1, groove.circles(3), {'ring_groove_d'}, '', open, '');
            low = -lip.circles(3) / 2;
            along(lip.z0, lip.z1, [low low], {'ring_lip_t'}, {'below'});
            at1 = V(strcmp({V.type}, 'detail')).name;
            low = -groove.circles(3) / 2;
            along(groove.z0, groove.z1, [low low], {'ring_groove_w'}, {'below'});
            low = -entry.circles(3) / 2;
            along(entry.z0, entry.z1, [low low], {'RingEntry'}, {'above', 'below'});
            at1 = 'section_A';
        end

        function dowels(name, from, id)
            % the dowel holes: their diameter, and the place of each from the output axis; the
            % axis is measured at the edge of the view, where its centre line comes out
            c = holes(name, from, id);
            edge = V(strcmp({V.name}, 'end')).mask;
            edge = [min(edge(:, 1:2)), max(edge(:, 3:4))];
            for q = c.'
                [sides, ups] = deal({'right', 'left'}, {'above', 'below'});
                start = [edge(3), edge(4)];
                if q(1) < 0
                    sides = fliplr(sides);
                    start(1) = edge(1);
                end
                if q(2) < mean(edge([2 4]))
                    ups = fliplr(ups);
                    start(2) = edge(2);
                end
                if abs(q(2)) > 1e-6
                    ends2 = sortrows([start(1), 0; q(1:2).'], 2);
                    add('end', 'linear', 'v', ends2(1, :), ends2(2, :), '', basic(id), {name}, {}, sides(1), []);
                end
                if abs(q(1)) > 1e-6
                    ends2 = sortrows([0, start(2); q(1:2).'], 1);
                    add('end', 'linear', 'h', ends2(1, :), ends2(2, :), '', basic(id), {name}, {}, ups, []);
                end
            end
        end
    end

% ---------------------------------------------------------------- holes along the axis
    function c = holes(name, from, id, rows, inView)
        % the diameter of the holes of a pocket, or of those rows of it, on a line that leads to
        % one of them from outside; id the surface they are, '' for none; the centres in the end
        % view, or another one, the lowest first
        if nargin < 5
            inView = 'end';
        end
        o = part.features(strcmp({part.features.name}, name));
        c = zeros(0, 3);
        if isempty(o)
            return
        end
        c = o(1).args.circles;
        if nargin > 3 && ~isempty(rows)
            c = c(rows, :);
        end
        c = sortrows(c .* [V(strcmp({V.name}, inView)).hv(1) 1 1], 2);
        out = c(:, 1:2) - [0, mean([min(c(:, 2)), max(c(:, 2))])];
        tip = c(:, 1:2) + c(:, 3) / 2 .* out ./ hypot(out(:, 1), out(:, 2));
        add(inView, 'hole', 'h', c(:, 1:2), tip, sprintf('%d× Ø', size(c, 1)), classOf(id), from, {id}, {'on'}, []);
    end

% ---------------------------------------------------------------- one dimension
    function diameter(z0, z1, d, from, id, places, fit)
        at = [];
        if any(ismember(places, {'on', 'bore'}))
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
        exact = strcmp(after, '[]');        % the mark of the function basic
        if exact
            after = '';
        end
        rule = '';
        if ~isempty(ids) && ~isempty(ids{1})
            f = T.fits(ismember({T.fits.surfaceId}, ids));
            if ~isempty(f) && strcmp(after, f(1).class)
                rule = f(1).ruleId;
            end
        end
        if ~isempty(after)
            after = [' ' strtrim(after)];
        end
        label = struct('tr', 'parça planı: ', 'en', 'part plan: ');
        D(end + 1) = dimRow(view, kind, dir, a, b, before, after, exact, rule, ...
            [label.(lang) strjoin(cellstr(from), ', ')], ids(~cellfun(@isempty, ids)), places, at, lang);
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
        % '[]', the mark of a theoretically exact dimension, where a position frame needs it
        s = '';
        f = T.frames(ismember({T.frames.surfaceId}, ids));
        if any(strcmp({f.characteristic}, 'position'))
            s = '[]';
        end
    end
end

function sides = throughWider(bores, z, zz, r)
% The ends from which a bore of the radius r at zz, inside a part from z(1) to z(2), can be
% measured: the extension lines run through wider bores only; the nearer end first. 'bore', across
% it, where neither end is free.
sides = {'left', 'right'};
free = [all(bores(bores(:, 2) < zz(1) + 1e-6, 3) > r + 0.25), all(bores(bores(:, 1) > zz(2) - 1e-6, 3) > r + 0.25)];
if zz(1) - z(1) > z(2) - zz(2)
    sides = fliplr(sides);
    free = fliplr(free);
end
sides = sides(free);
if isempty(sides)
    sides = {'bore'};
end
end

function w = webOf(rz, G, d)
% The web of a disc: its two faces z, the radius rh of the hub and ri inside the rim; [] for a
% full disc. The broken edges of the bore d are no part of it.
w = [];
in = rz(rz(:, 2) > 1e-6 & rz(:, 2) < G.b - 1e-6 & rz(:, 1) < G.df / 2 - 1e-6 & rz(:, 1) > d / 2 + 1e-6, :);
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
