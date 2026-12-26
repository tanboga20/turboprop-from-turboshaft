function C = cures(g, R)
%CURES What would keep a gear body out of a resonance it does not stand, each calculated for this gear.
%   C = gbd.calc.gearbody.cures(g, R): g one gear of R = gbd.calc.gearbody.compute. C is a 1xK struct
%   array, empty for a gear that passes, with the fields
%     id         'web' (a thicker web), 'cone' (a web that is thicker at the hub), 'rim' and 'planet' (a
%                thicker rim of a ring gear, of a planet), 'ring' (a damping ring under the rim) or
%                'teeth' (another number of teeth)
%     from       what the design has now, NaN for a damping ring
%     size       thickness of the web, thickness at the hub, thickness between the tooth root and the
%                free edge [mm], section of the ring [mm²] or the number of teeth
%     mass_kg    the mass it adds to the gearbox, all gears of the kind together
%     safety     the lowest safety against fatigue with it (gbd.calc.gearbody.judge)
%     input, value   the input of the design that takes it and its value there (ring_rim_m, planet_rim_m,
%                web_ratio), rounded up; '' and NaN where the design has none
%     text_tr, text_en   the same in a sentence
%   The smallest size is given with which no harmful resonance is left inside the range and need beside it.
%   A number of teeth leaves the body as it is and says so: ratio and mate need a new calculation.

C = struct('id', {}, 'from', {}, 'size', {}, 'mass_kg', {}, 'safety', {}, 'input', {}, 'value', {}, 'text_tr', {}, 'text_en', {});
if strcmp(g.state, 'pass')
    return
end
b = g.body;
if ~isempty(b.web)
    t = b.web(3:4);
    top = 0.95 * b.width;
    for x = ladder(min(t), top)
        C = [C, tried(g, R, webbed(b, max(t, x)), 'web', min(t), x)]; %#ok<AGROW>
        if ~isempty(C)
            break
        end
    end
    n = numel(C);
    for x = ladder(t(1), min(top, 4 * t(1)))
        C = [C, tried(g, R, webbed(b, [x, t(2)]), 'cone', t(1), x)]; %#ok<AGROW>
        if numel(C) > n
            break
        end
    end
    for area = [5 10 15 20 30 40 60 80 120 160 200]
        n = ringed(g, R, area);
        if n >= R.safe
            C(end + 1) = made('ring', NaN, area, 2 * pi * b.web(2) * area * b.rho * 1e-9 * g.qty, n); %#ok<AGROW>
            break
        end
    end
else
    wall = b.seg(end, 2) - b.seg(1, 1);
    for x = ladder(0, 0.5 * wall)
        h = b;
        if b.teeth == 1
            h.seg(end, 2) = h.seg(end, 2) + x;        % a ring grows outwards
            [id, rim] = deal('rim', b.seg(end, 2) - b.seg(1, 2));
            more = (h.seg(end, 2)^2 - b.seg(end, 2)^2);
        elseif strcmp(b.mode, 'free')
            h.seg(1, 1) = h.seg(1, 1) - x;            % a planet inwards, where its bearing sits
            [id, rim] = deal('planet', b.seg(end, 1) - b.seg(1, 1));
            more = (b.seg(1, 1)^2 - h.seg(1, 1)^2);
        else
            break                                     % a solid gear on a shaft has nothing to thicken
        end
        h.mass = b.mass + pi * more * b.width * b.rho * 1e-9;
        c = tried(g, R, h, id, rim, rim + x);
        if ~isempty(c)
            C = [C, c]; %#ok<AGROW>
            break
        end
    end
end
z = g.E(1).z;
for dz = [1 -1 2 -2 3 -3]
    h = g;
    [h.E.z] = deal(z + dz);
    h = gbd.calc.gearbody.judge(h, R.range, R.need, R.safe);
    if strcmp(h.state, 'pass')
        C(end + 1) = made('teeth', z, z + dz, 0, h.safety); %#ok<AGROW>
        break
    end
end
for k = 1:numel(C)
    [C(k).input, C(k).value] = inputOf(C(k), b);
end
end

function [id, value] = inputOf(c, b)
% The input of the design that takes the cure, '' when none does or its range ends before it.
ids = {'rim', 'ring_rim_m'; 'planet', 'planet_rim_m'; 'web', 'web_ratio'};
[id, value] = deal('', NaN);
k = find(strcmp(ids(:, 1), c.id));
if isempty(k)
    return
elseif k < 3
    value = ceil(20 * c.size / b.m - 1e-6) / 20;
else
    value = ceil(100 * c.size / b.width - 1e-6) / 100;
end
defs = gbd.params.definitions();
d = defs(strcmp({defs.id}, ids{k, 2}));
if ~isempty(d) && value <= d.hi
    id = ids{k, 2};
else
    value = NaN;
end
end

function x = ladder(from, to)
% Sizes a workshop would choose between from and to, about ten of them.
d = max(0.5, round((to - from) / 10 * 2) / 2);
x = (floor(from / d) + 1) * d:d:to;
end

function b = webbed(b, t)
% The body with a web that is t(1) thick at the hub and t(2) at the rim.
half = b.width / 2;
k = find(max(b.seg(:, 3:4), [], 2) < 0.8 * half & (1:size(b.seg, 1)).' < b.teeth & (1:size(b.seg, 1)).' > 1).';
r = [b.seg(k(1), 1), b.seg(k(end), 2)];
at = @(x) interp1(r, t / 2, x);
was = volume(b);
b.seg(k, 3:4) = [at(b.seg(k, 1)), at(b.seg(k, 2))];
b.web(3:4) = t;
b.mass = b.mass + (volume(b) - was) * b.rho * 1e-9;
b.Se = endurance(b, min(t));
end

function V = volume(b)
s = b.seg;
V = 2 * sum(pi / 3 * (s(:, 2) - s(:, 1)) .* (s(:, 3) .* (2 * s(:, 1) + s(:, 2)) + s(:, 4) .* (s(:, 1) + 2 * s(:, 2))));
end

function c = tried(g, R, body, id, from, size)
% The cure when the gear passes with this body, else empty.
c = made(id, from, size, NaN, NaN);
h = g;
h.body = body;
h = gbd.calc.gearbody.judge(h, R.range, R.need, R.safe);
if ~strcmp(h.state, 'pass')
    c = c([]);
    return
end
c = made(id, from, size, g.qty * (body.mass - g.body.mass), h.safety);
end

function n = ringed(g, R, area)
% The lowest safety with a damping ring: in every resonance near the range it takes its part.
n = 99;
[~, K] = gbd.calc.gearbody.modes(g.body, 0, 1);
for x = g.X([g.X.away] < R.need)
    m = g.M(x.mode);
    m.f = x.f_mode;
    e = g.E(x.mesh);
    spin = e.spin * min(max(x.at, R.range(1)), R.range(2));
    gain = gbd.calc.gearbody.damped(m, g.body, e, x.order, spin, area);
    n = min(n, gbd.calc.gearbody.response(m, K, g.body, e, x.order, spin, 1, gain));
end
end

function c = made(id, from, size, mass, safety)
c = struct('id', id, 'from', from, 'size', size, 'mass_kg', mass, 'safety', min(safety, 99), ...
    'input', '', 'value', NaN, 'text_tr', '', 'text_en', '');
if isnan(safety)
    return
end
args = {from, size, mass, c.safety};
args([isnan(from), false, strcmp(id, 'teeth'), false]) = [];
for i = 1:numel(args)
    args{i} = {gbd.ui.fmtShort(args{i}, 'tr'), gbd.ui.fmtShort(args{i}, 'en')};
end
if c.safety >= 99                                          % the cap: no resonance left that counts
    args{end} = gbd.calc.shared.say('audit_gear_cure_above');
end
t = gbd.calc.shared.say(['audit_gear_cure_' id], args{:});
[c.text_tr, c.text_en] = deal(t{:});
end
