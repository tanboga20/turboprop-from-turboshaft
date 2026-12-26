function body = section(p)
%SECTION The section of a drawn gear, as gbd.calc.gearbody.modes takes it.
%   body = gbd.calc.gearbody.section(p): p is a part of kind 'gear' or 'ring' of a part plan, or a
%   shaft with teeth cut on it. Rim, web and hub are read from the drawn profile, so a part the user
%   has edited counts as it is drawn. The section is taken as symmetric about the middle of the teeth.
%   Edges and fillets narrower than 2 % of the outer radius are left out.
%   Further fields of body:
%     web      [r0 r1 t0 t1], the web and its thickness at the hub and at the rim [mm]; [] without one
%     mass     the mass of the section [kg]
%     m        the module in the plane of the wheel [mm]
%     mode     'hub' (the bore sits on a shaft), 'shaft' (the teeth are cut on the shaft) or 'free'
%              (a planet on its bearing, a ring held by pins)

G = p.gear(1);
[rt, rf, half] = deal(G.da / 2, G.df / 2, G.b / 2);
mt = G.d / G.z;
inside = gbd.arch.layout.toothedArea(G.d, mt, 1 - 2 * G.internal);
if G.internal
    out = p.params(strcmp({p.params.name}, 'D_out')).value / 2;
    seg = [rt rf half half; rf out half half];
    [teeth, fill] = deal(1, (pi * rf^2 - inside) / (pi * (rf^2 - rt^2)));
else
    fill = (inside - pi * rf^2) / (pi * (rt^2 - rf^2));
    seg = rings(p, rf, half);
    seg(end + 1, :) = [rf rt half half];
    teeth = size(seg, 1);
end
m = gbd.mat.physics(p);
body = struct('seg', seg, 'teeth', teeth, 'fill', fill, 'E', m.E, 'nu', m.nu, 'rho', m.rho, 'held', false, ...
    'web', [], 'mass', NaN, 'm', mt, 'mode', 'free', 'slender', abs(rt - rf) / (fill * 2 * pi * rf / G.z));
if ~G.internal && any(strcmp({p.params.name}, 'bore'))
    on = strcmp({p.surfaces.id}, 'bore');
    if ~any(on) || ~strcmp(p.surfaces(find(on, 1)).type, 'raceway')
        [body.held, body.mode] = deal(true, 'hub');
    end
elseif ~G.internal
    body.mode = 'shaft';
end
h = max(seg(:, 3:4), [], 2);
k = find(h(1:end - 1) < 0.8 * half & (1:numel(h) - 1).' > 1);
if ~isempty(k) && ~G.internal
    body.web = [seg(k(1), 1), seg(k(end), 2), 2 * seg(k(1), 3), 2 * seg(k(end), 4)];
end
V = pi / 3 * (seg(:, 2) - seg(:, 1)) .* (seg(:, 3) .* (2 * seg(:, 1) + seg(:, 2)) + seg(:, 4) .* (seg(:, 1) + 2 * seg(:, 2)));
V(teeth) = V(teeth) * fill;
body.mass = 2 * sum(V) * m.rho * 1e-9;
end

function seg = rings(p, rf, half)
% The rings of the section from the bore to the root circle.
C = pointsOf(p.profile);
shaft = ~any(strcmp({p.params.name}, 'bore'));
if shaft                                              % the teeth only, not the shaft beside them
    k = strcmp({p.params.name}, 'z0');
    r = cutAt(C, p.params(k).value + half, 2);
    seg = [max(min(r), 0.05 * rf), rf, half, half];
    return
end
at = uniquetol([C(:, 1); rf], 1e-6, 'DataScale', 1).';
at = at(at <= rf + 1e-6);
at(diff(at) < 0.02 * rf & at(1:end - 1) > at(1)) = [];     % fillets and broken edges
if numel(at) > 2 && at(2) - at(1) < 0.02 * rf
    at(2) = [];
end
seg = zeros(0, 4);
for i = 1:numel(at) - 1
    e = (at(i + 1) - at(i)) * [0.02 0.98];
    z = [cutAt(C, at(i) + e(1), 1), NaN];
    y = [cutAt(C, at(i) + e(2), 1), NaN];
    h = [max(z) - min(z), max(y) - min(y)] / 2;
    if abs(h(1) - h(2)) < 0.02 * half
        h(:) = mean(h);
    end
    if ~isempty(seg) && h(1) == h(2) && abs(seg(end, 4) - h(1)) < 0.02 * half && seg(end, 3) == seg(end, 4)
        seg(end, 2) = at(i + 1);
    else
        seg(end + 1, :) = [at(i), at(i + 1), h]; %#ok<AGROW>
    end
end
end

function C = pointsOf(profile)
% The closed profile as points [r z], an arc in eight steps.
C = zeros(0, 2);
for e = reshape(profile, 1, [])
    C(end + 1, :) = e.p(1, :); %#ok<AGROW>
    if strcmp(e.type, 'arc')
        c = reshape(e.c, 1, []);
        v = e.p - c;
        a = atan2(v(:, 2), v(:, 1));
        turn = mod(a(2) - a(1), 2 * pi) - 2 * pi * ~e.ccw;
        s = a(1) + turn * (1:7).' / 8;
        C = [C; c + hypot(v(1, 1), v(1, 2)) * [cos(s), sin(s)]]; %#ok<AGROW>
    end
end
C(end + 1, :) = C(1, :);
end

function x = cutAt(C, value, column)
% Where the closed path C crosses a line of constant r (column 1) or z (column 2): the other coordinate.
a = C(1:end - 1, :);
b = C(2:end, :);
k = (a(:, column) - value) .* (b(:, column) - value) < 0;
s = (value - a(k, column)) ./ (b(k, column) - a(k, column));
x = (a(k, 3 - column) + s .* (b(k, 3 - column) - a(k, 3 - column))).';
end
