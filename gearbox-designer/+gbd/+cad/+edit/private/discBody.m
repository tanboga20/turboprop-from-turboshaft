function B = discBody(E, part)
%DISCBODY The profile and the operations of the blank of a disc gear.
%   B = discBody(E, part) with the fields of shaftBody; part gives the root circle. The
%   profile is that of gbd.cad.part.gear: the teeth from z = 0 to the face width, the hub
%   symmetrical about the mid-plane, the web at mid-width, the rim measured from the root
%   circle inwards. Without a web the disc is solid; a rim alone changes nothing.
%   args of the operations, with item (its id) and dV_mm3:
%     'Pocket' Holes_<n>    circles, one row [x y d], from z0 to z1
%     'CircPattern' HolesPattern_<n>   of, step [deg]
%     'Pocket' Keyway_<n>   outline, a closed path [x y] from inside the bore, z0, z1

OVER = 1;
items = E.items;
one = @(type) items(strcmp({items.type}, type));
b = one('gear').L;
r = one('bore').d / 2;
len = b;
if ~isempty(one('hub'))
    len = one('hub').L;
end
z = (b + [-1 1] * len) / 2;                % the ends of the bore

% the volume of the disc as its items come one after the other
dV = zeros(1, numel(items));
order = {'gear', 'bore', 'hub', 'rim', 'web'};
V = 0;
for k = 1:numel(order)
    at = strcmp({items.type}, order{k});
    if any(at)
        new = revolved(outline(items(ismember({items.type}, order(1:k))), part));
        dV(at) = new - V;
        V = new;
    end
end
ends = [0 0];                              % the chamfers of the bore at its two ends
for k = find(strcmp({items.type}, 'chamfer'))
    c = items(k).c;
    ends(1 + strcmp(items(k).side, 'end')) = c;
    dV(k) = -revolved([r, z(1); r + c, z(1); r, z(1) + c]);
end
cuts = struct('name', {}, 'type', {}, 'body', {}, 'count', {}, 'args', {});
for I = one('holes')
    t = one('web').t;
    number = regexp(I.id, '\d+$', 'match', 'once');
    hole = -pi / 4 * I.d^2 * t;
    dV(strcmp({items.id}, I.id)) = I.n * hole;
    first = [I.d2 / 2 * [cosd(I.a), sind(I.a)], I.d];
    cuts(end + 1) = feature(['Holes_' number], 'Pocket', 1, struct('circles', first, ...
        'z0', (b - t) / 2 - OVER, 'z1', (b + t) / 2 + OVER, 'item', I.id, 'dV_mm3', hole)); %#ok<AGROW>
    cuts(end + 1) = feature(['HolesPattern_' number], 'CircPattern', I.n, struct('of', ['Holes_' number], ...
        'step', 360 / I.n, 'item', I.id, 'dV_mm3', (I.n - 1) * hole)); %#ok<AGROW>
end
for I = one('keyway')
    h = I.b / 2;
    q = r + I.t;
    chord = @(rho) h * sqrt(rho.^2 - h^2) + rho.^2 .* asin(h ./ rho);   % of the bore over the width
    area = @(rho) max(I.b * q - chord(rho), 0);
    V = area(r) * (len - sum(ends));
    for c = ends(ends > 0)
        V = V + integral(@(s) area(r + s), 0, c, 'RelTol', 1e-12);
    end
    dV(strcmp({items.id}, I.id)) = -V;
    xy = [r / 2, -h; q, -h; q, h; r / 2, h] * [cosd(I.a), sind(I.a); -sind(I.a), cosd(I.a)];
    cuts(end + 1) = feature(['Keyway_' regexp(I.id, '\d+$', 'match', 'once')], 'Pocket', 1, struct( ...
        'outline', polygon(xy), 'z0', z(1) - OVER, 'z1', z(2) + OVER, 'item', I.id, 'dV_mm3', -V)); %#ok<AGROW>
end
seg = outline(items, part);
B = struct('blank', seg, 'profile', seg, 'dV', dV, 'cuts', cuts);
end

function f = feature(name, type, count, args)
f = struct('name', name, 'type', type, 'body', 'PartBody', 'count', count, 'args', args);
end

function seg = outline(items, part)
% The profile, both halves from the bore out to the tip circle.
one = @(type) items(strcmp({items.type}, type));
b = one('gear').L;
ra = one('gear').d / 2;
r = 0;
if ~isempty(one('bore'))
    r = one('bore').d / 2;
end
[rh, len] = deal(r, b);
if ~isempty(one('hub'))
    [rh, len] = deal(one('hub').d / 2, one('hub').L);
end
half = cell(1, 2);
for e = 1:2
    c = 0;
    for I = one('chamfer')
        if strcmp(I.side, 'end') == (e == 2)
            c = I.c;
        end
    end
    p = [r, (b - len) / 2 + c; r + c, (b - len) / 2; rh, (b - len) / 2];
    if ~isempty(one('web')) && ~isempty(one('rim'))
        ri = part.gear.df / 2 - one('rim').t;
        w = one('web').t;
        p = [p; rh, (b - w) / 2; ri, (b - w) / 2; ri, 0]; %#ok<AGROW>
    else
        p = [p; rh, 0]; %#ok<AGROW>
    end
    half{e} = [p; ra, 0];
end
seg = polygon([half{1}; flipud([half{2}(:, 1), b - half{2}(:, 2)])]);
end
