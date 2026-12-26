function s = sectionOf(H)
%SECTIONOF The housing cut along the plane of its axes, as rectangles.
%   s = gbd.calc.housingfea.sectionOf(H): H of gbd.calc.housingfea.designHousing. The cast parts are solids along the
%   propeller axis, so that their cut in the plane x = 0 consists of rectangles. s has the fields
%     box    Nx4 [z1 z2 y1 y2] [mm]
%     zone   Nx1, the number of the zone each lies in (gbd.calc.housingfea.zoneNames)
%   Holes for the bolts and dowels of the joint are left out.

parts = gbd.calc.housingfea.castParts(H);
list = cell(1, numel(parts));
[z, y] = deal(zeros(1, 0));
for i = 1:numel(parts)
    F = parts(i).features(~ismember({parts(i).features.name}, {'FlangeHoles', 'DowelHoles'}));
    list{i} = struct('pad', {}, 'z', {}, 'y', {});
    for f = stepped(reshape(F, 1, []))
        a = f.args;
        own = zeros(0, 2);
        if ~isempty(a.outline)
            own = crossing(a.outline);
        end
        for q = a.circles.'
            if abs(q(1)) < q(3) / 2
                own(end + 1, :) = q(2) + [-1 1] * sqrt((q(3) / 2)^2 - q(1)^2); %#ok<AGROW>
            end
        end
        list{i}(end + 1) = struct('pad', strcmp(f.type, 'Pad'), 'z', [a.z0 a.z1], 'y', own);
        z = [z, a.z0, a.z1]; %#ok<AGROW>
        y = [y, reshape(own, 1, [])]; %#ok<AGROW>
    end
end
z = uniquetol(z, 1e-3, 'DataScale', 1);
y = uniquetol(y, 1e-3, 'DataScale', 1);
[ym, zm] = ndgrid((y(1:end - 1) + y(2:end)) / 2, (z(1:end - 1) + z(2:end)) / 2);
full = false(size(ym));
for i = 1:numel(parts)
    own = false(size(ym));
    for f = list{i}
        in = false(size(ym));
        for q = f.y.'
            in = in | ym > q(1) & ym < q(2);
        end
        in = in & zm > min(f.z) & zm < max(f.z);
        own = f.pad & (own | in) | ~f.pad & own & ~in;
    end
    full = full | own;
end
[i, j] = find(full);
s.box = [z(j).', z(j + 1).', y(i).', y(i + 1).'];
s.zone = zeros(0, 1);
if ~isempty(i)
    [~, zone] = gbd.calc.housingfea.wallAt(H, [zeros(1, numel(i)); mean(s.box(:, 3:4), 2).'; mean(s.box(:, 1:2), 2).']);
    s.zone = reshape(zone, [], 1);
end
end

function F = stepped(F)
% The features with the gussets as steps, which is what a picture needs.
STEPS = 12;
for k = numel(F):-1:1
    if ~isfield(F(k).args, 'angle')
        continue
    end
    a = F(k).args;
    z = a.z0 + (0:STEPS) * (a.z1 - a.z0) / STEPS;
    pads = repmat(F(k), 1, STEPS);
    for j = 1:STEPS
        pads(j).args = struct('outline', gbd.cad.part.gussetAt(a, (z(j) + z(j + 1)) / 2), 'circles', [], ...
            'z0', z(j), 'z1', z(j + 1));
    end
    F = [F(1:k - 1), pads, F(k + 1:end)];
end
end

function y = crossing(path)
% Where a closed convex path (gbd.cad.hullOutline) crosses the line x = 0.
y = zeros(0, 1);
for s = path
    if strcmp(s.type, 'line')
        x = s.p(:, 1);
        if prod(x) <= 0 && x(1) ~= x(2)
            y(end + 1, 1) = s.p(1, 2) - x(1) * diff(s.p(:, 2)) / diff(x); %#ok<AGROW>
        end
        continue
    end
    v = s.p - s.c;
    r = norm(v(1, :));
    if abs(s.c(1)) > r
        continue
    end
    a = atan2(v(:, 2), v(:, 1));
    a(2) = a(2) + 2 * pi * (a(2) <= a(1));
    for h = s.c(2) + [-1 1] * sqrt(r^2 - s.c(1)^2)
        at = atan2(h - s.c(2), -s.c(1));
        if any(at + [0 2 4] * pi >= a(1) - 1e-9 & at + [0 2 4] * pi <= a(2) + 1e-9)
            y(end + 1, 1) = h; %#ok<AGROW>
        end
    end
end
if numel(y) < 2
    y = zeros(0, 2);
else
    y = [min(y), max(y)];
end
end
