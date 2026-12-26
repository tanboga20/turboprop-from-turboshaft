function draw(ax, E, part, W, selected, lang)
%DRAW The section of an edited part with its sizes.
%   gbd.cad.edit.draw(ax, E, part, W, selected, lang) draws in ax the longitudinal section of
%   the list E, z to the right and the axis in the middle, in mm at one scale: the section
%   filled, the keyways and holes turned into the plane of the drawing, the diameters and
%   lengths of the steps, the bore and the whole; a disc with its hub, web, holes and face
%   width. W are the warnings of gbd.cad.edit.check: an item with an error is marked
%   red, one with a warning amber, the item selected ('' for none) blue with its sizes
%   written beside it. While the list has an error only the outlines of its steps, or the
%   design's disc, are drawn.
%
%   The thin line in the teeth is their root circle.
%   Tags: 'section', 'root', 'cut' (a keyway or a hole), 'mark.<id>', 'selected.<id>' (the text
%   beside the selected item), 'size.<id>' (a diameter), 'length.<id>', 'length.whole' and
%   'size.bore'.

INK = gbd.tools.Page.INK;
MUTED = gbd.tools.Page.MUTED;
STEEL = [0.86 0.89 0.93];
cla(ax, 'reset');
hold(ax, 'on');
axis(ax, 'equal');
ax.Visible = 'off';
ax.Clipping = 'off';
fmt = @(x) gbd.ui.fmt(x, lang);
broken = any(strcmp({W.severity}, 'error'));
disc = strcmp(E.body, 'disc');

% ---- the section
if broken && disc
    shape = gbd.cad.edit.build(gbd.cad.edit.fromPart(part), part).profile;
elseif ~broken
    shape = gbd.cad.edit.build(E, part).profile;
end
if disc
    P = pointsOf(shape);
    R = max(P(:, 1));
    [lo, hi] = deal(min(P(:, 2)), max(P(:, 2)));
else
    S = shaftSteps(E);
    good = isfinite(S.R) & isfinite(S.z1) & S.z1 > S.z0 & S.R > 0;
    if ~any(good)
        return
    end
    R = max(S.R(good));
    [lo, hi] = deal(min(S.z0(good)), max(S.z1(good)));
    if broken
        P = zeros(0, 2);
        for j = find(good)
            box([S.z0(j), S.z1(j)], S.R(j) * [-1 1], STEEL, 0.6, 'section');
        end
    else
        P = pointsOf(shape);
    end
end
size_ = max(hi - lo, 2 * R);
for way = [1 -1]
    if ~isempty(P)
        patch(ax, P(:, 2), way * P(:, 1), STEEL, 'EdgeColor', INK, 'LineWidth', 1, 'Tag', 'section');
    end
end
plot(ax, [lo - 0.04 * size_, hi + 0.04 * size_], [0 0], '-.', 'Color', MUTED, 'LineWidth', 0.6);
z = [];
if disc
    z = [0, E.items(strcmp({E.items.type}, 'gear')).L];
elseif any(strcmp({E.items(S.k).type}, 'teeth'))
    j = strcmp({E.items(S.k).type}, 'teeth');
    z = [S.z0(j), S.z1(j)];
end
if ~isempty(z)                             % the root circle of the teeth
    plot(ax, z, E.df / 2 * [1 1], '-', z, -E.df / 2 * [1 1], '-', 'Color', MUTED, 'LineWidth', 0.6, 'Tag', 'root');
end

% ---- the marks of the items
for I = E.items
    [z, r] = placeOf(I);
    if any(~isfinite([z, r]))
        continue
    end
    if ~broken && any(strcmp(I.type, {'keyway', 'cross_hole', 'holes'}))
        box(z, r, [1 1 1], 1, 'cut');
        if isequal(I.n, 2) || strcmp(I.type, 'holes')
            box(z, -r, [1 1 1], 1, 'cut');
        end
    end
    color = [];
    s = {W(strcmp({W.field}, I.id)).severity};
    if any(strcmp(s, 'error'))
        color = gbd.tools.Page.RED;
    elseif any(strcmp(s, 'warning'))
        color = gbd.tools.Page.AMBER;
    end
    if strcmp(I.id, selected)
        color = gbd.tools.Page.BLUE;
    end
    if isempty(color)
        continue
    end
    if diff(z) < 0.012 * size_
        z = mean(z) + 0.006 * size_ * [-1 1];
    end
    if diff(r) < 0.012 * size_
        r = mean(r) + 0.006 * size_ * [-1 1];
    end
    h = box(z, r, color, 0.35, ['mark.' I.id]);
    if ~any(strcmp(I.type, {'keyway', 'cross_hole'})) || isequal(I.n, 2)
        h(2) = box(z, -r, color, 0.35, ['mark.' I.id]);
    end
    set(h, 'EdgeColor', color, 'LineWidth', 1.5);
    if strcmp(I.id, selected) && ~any(strcmp(I.type, {'step', 'teeth', 'gear'}))
        d = gbd.cad.edit.describe(E, I);
        k = 1 + strcmp(lang, 'en');
        text(ax, mean(z), -R - 0.045 * size_, [d.name{k} ': ' d.size{k}], 'Color', color, 'FontWeight', 'bold', ...
            'FontSize', 11, 'HorizontalAlignment', 'center', 'Tag', ['selected.' I.id]);
    end
end

% ---- the sizes
gap = 0.05 * size_;
if disc
    G = E.items(strcmp({E.items.type}, 'gear'));
    list = {G.id, G.d};
    for type = {'holes', 'hub', 'bore'}
        I = E.items(strcmp({E.items.type}, type{1}));
        if ~isempty(I) && ~broken
            v = I.d;
            if strcmp(type{1}, 'holes')
                v = I.d2;
                plot(ax, [lo hi], [v v] / 2, '-.', [lo hi], -[v v] / 2, '-.', 'Color', MUTED);
            end
            list(end + 1, :) = {I.id, v}; %#ok<AGROW>
        end
    end
    for k = 1:size(list, 1)                % the diameters at the right, the smallest nearest
        z = hi + gap * 1.6 * (size(list, 1) - k + 1);
        d = list{k, 2} / 2;
        plot(ax, [hi z], [d d], [hi z], -[d d], 'Color', MUTED, 'LineWidth', 0.5);
        measure([z z], [-d d], ['Ø' fmt(2 * d)], list{k, 1});
    end
    row = -R - 2.2 * gap;
    for type = {'web', 'gear', 'hub'}
        I = E.items(strcmp({E.items.type}, type{1}));
        if isempty(I) || broken
            continue
        end
        v = I.L;
        if strcmp(type{1}, 'web')
            v = I.t;
        end
        measure(G.L / 2 + v / 2 * [-1 1], [row row], [gbd.ui.str(['cadedit_type_' type{1}], lang) ' ' fmt(v)], I.id);
        row = row - 1.7 * gap;
    end
else
    row = R + gap;
    last = -Inf(1, 3);
    for j = find(good)
        I = E.items(S.k(j));
        z = [S.z0(j), S.z1(j)];
        label = ['Ø' fmt(2 * S.R(j))];
        half = 0.011 * size_ * numel(label);
        level = find(last < mean(z) - half, 1);        % the lowest row with room for it
        if isempty(level)
            [~, level] = min(last);
        end
        last(level) = mean(z) + half;
        y = row + 1.1 * gap * (level - 1);
        plot(ax, [mean(z) mean(z)], [S.R(j), y], 'Color', MUTED, 'LineWidth', 0.5);
        text(ax, mean(z), y, label, 'FontSize', 11, 'Color', INK, 'HorizontalAlignment', 'center', ...
            'VerticalAlignment', 'bottom', 'Tag', ['size.' I.id]);
    end
    row = -R - 2.2 * gap;
    last = -Inf(1, 2);
    for j = find(good)
        z = [S.z0(j), S.z1(j)];
        label = fmt(diff(z));
        half = 0.011 * size_ * numel(label);
        level = 1 + (last(1) > mean(z) - half);
        last(level) = mean(z) + half;
        measure(z, [row row], '', '');
        text(ax, mean(z), row - 0.7 * gap * (level - 1), label, 'FontSize', 11, 'Color', INK, ...
            'HorizontalAlignment', 'center', 'VerticalAlignment', 'top', 'Tag', ['length.' E.items(S.k(j)).id]);
    end
    measure([lo hi], [row row] - 1.9 * gap, fmt(hi - lo), 'whole');
    if S.ri > 0
        z = hi + 1.4 * gap;
        plot(ax, [hi z], [S.ri S.ri], [hi z], -[S.ri S.ri], 'Color', MUTED, 'LineWidth', 0.5);
        measure([z z], S.ri * [-1 1], ['Ø' fmt(2 * S.ri)], 'bore');
    end
end
axis(ax, 'tight');
hold(ax, 'off');

    function h = box(z, r, color, alpha, tag)
        h = patch(ax, z([1 2 2 1]), r([1 1 2 2]), color, 'FaceAlpha', alpha, 'EdgeColor', INK, 'Tag', tag);
    end

    function measure(z, r, label, id)
        % A dimension line with its ends marked, along z or across.
        plot(ax, z, r, '-', 'Color', INK, 'LineWidth', 0.6);
        t = 0.008 * size_;
        for e = 1:2
            if z(1) == z(2)
                plot(ax, z(e) + t * [-1 1], [r(e) r(e)], 'Color', INK);
            else
                plot(ax, [z(e) z(e)], r(e) + t * [-1 1], 'Color', INK);
            end
        end
        if isempty(label)
            return
        end
        if z(1) == z(2)
            text(ax, z(1), mean(r), label, 'FontSize', 11, 'Color', INK, 'Rotation', 90, ...
                'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', 'Tag', ['size.' id]);
        else
            text(ax, mean(z), r(1), label, 'FontSize', 11, 'Color', INK, 'HorizontalAlignment', 'center', ...
                'VerticalAlignment', 'top', 'Tag', ['length.' id]);
        end
    end

    function [z, r] = placeOf(I)
        % Where an item shows in the upper half: [z0 z1] and [r0 r1].
        [z, r] = deal([NaN NaN]);
        if disc
            [z, r] = discPlace(I);
            return
        end
        at = find(strcmp({E.items(S.k).id}, I.on) | strcmp({E.items(S.k).id}, I.id), 1);
        switch I.type
            case 'bore'
                [z, r] = deal([lo hi], [0, S.ri]);
                return
            case 'centre_hole'
                z = lo + [0, I.t];
                if strcmp(I.side, 'end')
                    z = hi - [I.t, 0];
                end
                r = [0, I.d2 / 2];
                return
        end
        if isempty(at)
            return
        end
        Rj = S.R(at);
        z = [S.z0(at), S.z1(at)];
        r = [S.ri, Rj];
        switch I.type
            case {'chamfer', 'fillet'}
                v = max([I.c, I.r]);
                z = z(1) + [0, v];
                if strcmp(I.side, 'end')
                    z = S.z1(at) - [v, 0];
                end
                r = Rj + v * [-strcmp(I.type, 'chamfer'), strcmp(I.type, 'fillet')];
            case {'groove', 'relief', 'keyway', 'cross_hole', 'spline'}
                z = S.z0(at) + cutRange(I, S.z1(at) - S.z0(at));
                switch I.type
                    case {'groove', 'relief'}
                        r = [I.d / 2, Rj];
                    case 'keyway'
                        r = [Rj - I.t, Rj];
                    case 'spline'
                        r = [Rj - I.m, Rj];
                end
        end
    end

    function [z, r] = discPlace(I)
        [z, r] = deal([NaN NaN]);
        g = E.items(strcmp({E.items.type}, 'gear'));
        q = E.items(strcmp({E.items.type}, 'bore'));
        if isempty(q)
            return
        end
        rb = q(1).d / 2;
        switch I.type
            case 'gear'
                [z, r] = deal([0 g.L], [E.df g.d] / 2);
            case 'bore'
                [z, r] = deal([lo hi], [0 rb]);
            case 'hub'
                [z, r] = deal(g.L / 2 + I.L / 2 * [-1 1], [rb, I.d / 2]);
            case 'rim'
                [z, r] = deal([0 g.L], E.df / 2 - [I.t, 0]);
            case {'web', 'holes'}
                w = E.items(strcmp({E.items.type}, 'web'));
                h = E.items(strcmp({E.items.type}, 'hub'));
                m = E.items(strcmp({E.items.type}, 'rim'));
                if isempty(w) || isempty(h) || isempty(m)
                    return
                end
                z = g.L / 2 + w(1).t / 2 * [-1 1];
                r = [h(1).d / 2, E.df / 2 - m(1).t];
                if strcmp(I.type, 'holes')
                    r = I.d2 / 2 + I.d / 2 * [-1 1];
                end
            case 'keyway'
                [z, r] = deal([lo hi], [rb, rb + I.t]);
            case 'chamfer'
                z = lo + [0 I.c];
                if strcmp(I.side, 'end')
                    z = hi - [I.c 0];
                end
                r = [rb, rb + I.c];
        end
    end
end

function P = pointsOf(seg)
% The profile as points [r z], an arc in steps of 10°.
P = zeros(0, 2);
for e = reshape(seg, 1, [])
    if strcmp(e.type, 'line')
        P(end + 1, :) = e.p(1, :); %#ok<AGROW>
        continue
    end
    v = e.p - e.c;
    a = atan2(v(:, 2), v(:, 1));
    turn = mod(a(2) - a(1), 2 * pi);
    if ~e.ccw
        turn = turn - 2 * pi;
    end
    s = a(1) + turn * (0:8).' / 9;
    P = [P; e.c + hypot(v(1, 1), v(1, 2)) * [cos(s), sin(s)]]; %#ok<AGROW>
end
end
