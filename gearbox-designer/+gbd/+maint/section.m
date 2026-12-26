function [name, list] = section(ax, lang, P)
%SECTION The gearbox cut open along its axes, with a number at every part.
%   name = gbd.maint.section(ax, lang, P) draws the part plan P (gbd.cad.partPlan) into ax and
%   returns the title. [~, list] = gbd.maint.section([], lang, P) draws nothing; list is a
%   struct array with no, id, name_tr, name_en and qty, the parts behind the numbers. The parts
%   of the oil system are left out.
%   The plane holds the propeller axis and the input axis. The planets and any other part beside
%   the plane are turned into it: a planet above and below, an idler shaft below. The housing is
%   cut where it is.

parts = P.parts([P.parts.group] ~= 5 & ~strcmp({P.parts.kind}, 'equipment'));
clean = @(s) regexprep(s, '\s*\([^()]*\)$', '');
list = struct('no', num2cell(1:numel(parts)), 'id', {parts.id}, 'name_tr', cellfun(clean, {parts.name_tr}, ...
    'UniformOutput', false), 'name_en', cellfun(clean, {parts.name_en}, 'UniformOutput', false), 'qty', {parts.qty});
name = gbd.ui.str('maintdoc_section_title', lang);
if isempty(ax)
    return
end
color = struct('housing', [0.86 0.88 0.91], 'shaft', [0.62 0.68 0.76], 'gear', [0.42 0.60 0.80], 'ring', [0.42 0.60 0.80], ...
    'carrier', [0.68 0.79 0.66], 'pin', [0.52 0.56 0.62], 'bearing', [0.93 0.68 0.36], 'other', [0.80 0.74 0.62]);
hold(ax, 'on');
order = [{'housing', 'carrier', 'shaft', 'gear', 'ring', 'pin'}, ...      % liners, rings and the rest last
    setdiff({parts.kind}, [{'housing'}, fieldnames(color).']), {'bearing'}];
at = NaN(numel(parts), 2);
for kind = order
    face = color.other;
    if isfield(color, kind{1})
        face = color.(kind{1});
    end
    for k = find(strcmp({parts.kind}, kind{1}))
        p = parts(k);
        if strcmp(p.kind, 'housing')
            shapes = {housingShape(p)};
        else
            shapes = turnedShapes(p);
        end
        for j = 1:numel(shapes)
            if ~isempty(shapes{j}) && shapes{j}.NumRegions > 0
                plot(ax, shapes{j}, 'FaceColor', face, 'FaceAlpha', 1, 'EdgeColor', [0.22 0.26 0.32], ...
                    'LineWidth', 0.6);
            end
        end
        at(k, :) = anchorOf(shapes);
    end
end
axis(ax, 'equal');
set(ax, 'XTick', [], 'YTick', [], 'XColor', 'none', 'YColor', 'none', 'Color', 'w');
numbers(ax, at);
end

% ---------------------------------------------------------------- the shapes

function shapes = turnedShapes(p)
% The cut faces of a turned part: above and below its axis, for every place in the plane.
outlines = {};
if ~isempty(p.profile)
    outlines = {p.profile};
end
for f = reshape(p.features, 1, [])
    if isempty(p.profile) && strcmp(f.type, 'Shaft')
        outlines{end + 1} = f.args.profile; %#ok<AGROW>
    end
end
t = vertcat(p.instances.t);
planet = numel(p.instances) > 1 && any(abs(t(:, 1)) > 1) && all(abs(hypot(t(:, 1), t(:, 2)) - hypot(t(1, 1), t(1, 2))) < 1e-3) ...
    && abs(mean(t(:, 1))) < 1e-3 && abs(mean(t(:, 2))) < 1e-3;
if planet
    r = hypot(t(1, 1), t(1, 2));
    t = [0, r, t(1, 3); 0, -r, t(1, 3)];
else
    beside = abs(t(:, 1)) > 1;
    t(beside, :) = [0 * t(beside, 1), -hypot(t(beside, 1), t(beside, 2)), t(beside, 3)];
    t = unique(round(t, 6), 'rows', 'stable');
end
shapes = {};
warnings = warning('off', 'MATLAB:polyshape:repairedBySimplify');
back = onCleanup(@() warning(warnings));
for o = outlines
    rz = sampled(o{1});
    for i = 1:size(t, 1)
        for side = [1 -1]
            shapes{end + 1} = polyshape(t(i, 3) + rz(:, 2), t(i, 2) + side * rz(:, 1)); %#ok<AGROW>
        end
    end
end
end

function s = housingShape(p)
% The cut face of a housing part in the plane x = 0: what its features add and take away.
warnings = warning('off', 'MATLAB:polyshape:repairedBySimplify');
back = onCleanup(@() warning(warnings));
s = polyshape();
z = p.instances(1).t(3);
for f = reshape(p.features, 1, [])
    if ~any(strcmp(f.type, {'Pad', 'Pocket'})) || ~isfield(f.args, 'z0')
        continue
    end
    a = f.args;
    spans = zeros(0, 2);
    if isfield(a, 'outline') && ~isempty(a.outline)
        spans = crossing(sampled(a.outline));
    end
    if isfield(a, 'circles') && ~isempty(a.circles)
        for c = a.circles.'
            h = c(3)^2 / 4 - c(1)^2;
            if h > 0
                spans(end + 1, :) = c(2) + [-1 1] * sqrt(h); %#ok<AGROW>
            end
        end
    end
    for y = spans.'
        q = polyshape(z + [a.z0 a.z1 a.z1 a.z0], [y(1) y(1) y(2) y(2)]);
        if strcmp(f.type, 'Pad')
            s = union(s, q);
        else
            s = subtract(s, q);
        end
    end
end
end

function spans = crossing(xy)
% Where a closed outline crosses x = 0: rows [y1 y2] of what lies inside.
x = xy(:, 1);
y = xy(:, 2);
n = numel(x);
hit = [];
for k = 1:n
    j = mod(k, n) + 1;
    if (x(k) < 0) ~= (x(j) < 0)
        hit(end + 1) = y(k) + (y(j) - y(k)) * x(k) / (x(k) - x(j)); %#ok<AGROW>
    end
end
hit = sort(hit);
spans = reshape(hit(1:2 * floor(numel(hit) / 2)), 2, []).';
end

function xy = sampled(path)
% The points of a path of lines and arcs, its arcs in steps of 6 degrees or less.
xy = zeros(0, 2);
for s = reshape(path, 1, [])
    q = s.p;
    if strcmp(s.type, 'arc')
        r = hypot(q(1, 1) - s.c(1), q(1, 2) - s.c(2));
        a = atan2(q([1 end], 2) - s.c(2), q([1 end], 1) - s.c(1));
        if s.ccw && a(2) <= a(1)
            a(2) = a(2) + 2 * pi;
        elseif ~s.ccw && a(2) >= a(1)
            a(2) = a(2) - 2 * pi;
        end
        w = linspace(a(1), a(2), max(2, ceil(abs(diff(a)) / (pi / 30)) + 1)).';
        q = s.c(:).' + r * [cos(w), sin(w)];
    end
    xy = [xy; q(1:end - 1, :)]; %#ok<AGROW>
end
end

% ---------------------------------------------------------------- the numbers

function c = anchorOf(shapes)
% A point inside the first face of a part.
c = [NaN NaN];
for s = shapes
    if isempty(s{1}) || s{1}.NumRegions == 0
        continue
    end
    r = regions(s{1});
    [~, k] = max(area(r));
    T = triangulation(r(k));
    P = T.Points;
    corner = @(n) P(T.ConnectivityList(:, n), :);
    a = corner(2) - corner(1);
    b = corner(3) - corner(1);
    A = abs(a(:, 1) .* b(:, 2) - a(:, 2) .* b(:, 1));       % the largest triangle of the face
    [~, j] = max(A);
    c = mean(P(T.ConnectivityList(j, :), :), 1);
    return
end
end

function numbers(ax, at)
% The numbers in a row above and one below the drawing, each with a line to its part. Both rows
% keep the order along the axis, so the lines of a row do not cross.
lim = [xlim(ax), ylim(ax)];
high = lim(4) - lim(3);
wide = lim(2) - lim(1);
known = find(~isnan(at(:, 1))).';
[~, j] = sort(at(known, 2), 'descend');
up = false(1, size(at, 1));
up(known(j(1:ceil(end / 2)))) = true;
for top = [true false]
    k = known(up(known) == top);
    [~, j] = sort(at(k, 1));
    k = k(j);
    x = linspace(lim(1) + 0.02 * wide, lim(2) - 0.02 * wide, numel(k));
    y = lim(4) + 0.10 * high;
    if ~top
        y = lim(3) - 0.10 * high;
    end
    for i = 1:numel(k)
        plot(ax, [at(k(i), 1), x(i)], [at(k(i), 2), y], '-', 'Color', [0.35 0.38 0.44], 'LineWidth', 0.7);
        plot(ax, at(k(i), 1), at(k(i), 2), '.', 'Color', [0.10 0.12 0.16], 'MarkerSize', 9);
        text(ax, x(i), y, sprintf('%d', k(i)), 'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', ...
            'FontSize', 11, 'FontWeight', 'bold', 'BackgroundColor', 'w', 'EdgeColor', [0.35 0.38 0.44], 'Margin', 2);
    end
end
xlim(ax, lim(1:2) + [-0.02 0.02] * wide);
ylim(ax, [lim(3) - 0.18 * high, lim(4) + 0.18 * high]);
end
