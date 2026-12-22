function p = play(brg, T, fit)
%PLAY The internal clearance a bearing keeps on its shaft, in its seat and at temperature.
%   p = gbd.therm.play(brg, T, fit)
%     brg   type ('roller' or 'ball'), d, D [mm]; S0, the [smallest, largest] radial internal
%           clearance before mounting [µm] of its clearance class, [] when it is not known.
%           Optional: Di, De, the raceways, and Dw, the rollers or balls [mm]; alpha [1/K], E
%           [MPa], nu of its steel
%     T     inner, outer: the rings [°C], numbers or columns; optional roller (that of the
%           inner ring when left out, as NSK assumes), shaft (inner ring), housing and liner
%           (outer ring)
%     fit   inner    [least, most] interference of the inner ring on the shaft at 20 °C [µm];
%                    [] when the rollers run on the shaft itself
%           bore     bore of the shaft [mm], 0; shaft, its material (alpha, E, nu), that of
%                    the bearing when left out
%           share    the part of the interference that reaches the raceway, in place of the
%                    one computed (NSK: 0.70 to 0.90)
%           outer    [least, most] interference of the outer ring in its seat [µm], negative
%                    for a clearance; [] when the rollers run in the part itself (a planet)
%           D_out    outside diameter of the boss of the housing [mm]; housing, its material
%           liner    a steel liner between them: D, its outside diameter [mm], fit, its
%                    [least, most] interference in the housing at 20 °C [µm], and mat. Its bore
%                    is finished after it is pressed in, so that at 20 °C it has its size
%   p has a row per temperature, all in µm:
%     c_min, c_max   the smallest and largest clearance; NaN without S0
%     terms          what takes clearance away, smallest clearance in column 1: inner_fit
%                    and outer_fit (two columns), ring and roller (one)
%     needed         the clearance before mounting that leaves none: the S0 of the smallest
%                    clearance must be larger
%     S0             as given, [NaN NaN] when not known
%     inner          the seat on the shaft (gbd.therm.seat), [] without one
%     outer          fit, change, I, gap (gbd.therm.seat) of the outer ring in its seat, and
%                    lined, whether that is a liner; [] without a seat
%     boss           the liner in the housing (gbd.therm.seat, the liner alone), [] without
%     Di, De, Dw     the diameters used [mm]
%   Relation (JTEKT, 10-2): S = S0 - S_f - alpha D_i (T_i - T_o) - 2 alpha D_w (T_w - T_o).
%   S_f is the sum of what the two fits do to the raceways, by the thick cylinder at the
%   temperature: a ring follows its seat only as long as it is tight in it. The liner is a
%   third cylinder, whose joints open and close in the same way.
%   Raceways not given are those NSK uses, De = (3D + d)/4 for rollers and (4D + d)/5 for
%   balls; the inner one mirrored, Di = (3d + D)/4 and (4d + D)/5, and Dw = (De - Di)/2
%   (assumption of the app). Bearing steel: 12.5e-6 1/K, 208,000 MPa, 0.3 (NSK).
%   Left out: the load, which presses the rings and adds a little clearance.
%   Sources: JTEKT, Bearing knowledge, 10-2; NSK, Technical Report CAT. No. E728h, 3.4 and 4.2
%   to 4.5, and CAT. No. E9010c (share, raceways).
%   Error gbd:therm:play for an unknown type; those of gbd.therm.seat.

x = struct('Di', [], 'De', [], 'Dw', [], 'S0', [], 'alpha', 12.5e-6, 'E', 208000, 'nu', 0.3);
x = filled(x, brg);
switch char(brg.type)
    case 'roller'
        w = 1 / 4;
    case 'ball'
        w = 1 / 5;
    otherwise
        error('gbd:therm:play', 'A bearing is a ''roller'' or a ''ball'' bearing, not ''%s''.', char(brg.type));
end
if isempty(x.De)
    x.De = (1 - w) * brg.D + w * brg.d;
end
if isempty(x.Di)
    x.Di = (1 - w) * brg.d + w * brg.D;
end
if isempty(x.Dw)
    x.Dw = (x.De - x.Di) / 2;
end
if isempty(x.S0)
    x.S0 = [NaN NaN];
end
F = filled(struct('inner', [], 'bore', 0, 'shaft', x, 'share', [], 'outer', [], 'D_out', [], 'housing', [], ...
    'liner', []), fit);
t = filled(struct('inner', [], 'outer', [], 'roller', T.inner, 'shaft', T.inner, 'housing', T.outer, ...
    'liner', T.outer), T);
t = columnsOf(t, fieldnames(t).');
none = zeros(size(t.inner));

p = struct('c_min', none, 'c_max', none, 'terms', [], 'needed', none, 'S0', double(x.S0(:).'), 'inner', [], ...
    'outer', [], 'boss', [], 'Di', x.Di, 'De', x.De, 'Dw', x.Dw);
p.terms = struct('inner_fit', [none none], 'ring', 1000 * x.alpha * x.Di * (t.inner - t.outer), ...
    'roller', 2000 * x.alpha * x.Dw * (t.roller - t.outer), 'outer_fit', [none none]);
if ~isempty(F.inner)
    p.inner = gbd.therm.seat([F.bore brg.d], x.Di, F.inner, struct('inner', t.shaft, 'outer', t.inner), ...
        struct('inner', F.shaft, 'outer', x));
    grown = p.inner.dD_out;
    if ~isempty(F.share)
        grown = F.share * max(p.inner.I, 0);
        grown(isnan(p.inner.I)) = NaN;
    end
    p.terms.inner_fit = grown(:, [2 1]);
end
if ~isempty(F.outer) && isempty(F.liner)
    s = gbd.therm.seat([x.De brg.D], F.D_out, F.outer, struct('inner', t.outer, 'outer', t.housing), ...
        struct('inner', x, 'outer', F.housing));
    p.terms.outer_fit = -s.dD_in(:, [2 1]);
    p.outer = struct('fit', s.fit, 'change', s.change, 'I', s.I, 'gap', s.gap, 'lined', false);
elseif ~isempty(F.outer)
    L = F.liner;
    p.boss = gbd.therm.seat([brg.D L.D], F.D_out, L.fit, struct('inner', t.liner, 'outer', t.housing), ...
        struct('inner', L.mat, 'outer', F.housing));
    [p.terms.outer_fit, p.outer] = ringInLiner(brg.D, x, F, t);
end
loss = p.terms.inner_fit + p.terms.ring + p.terms.roller + p.terms.outer_fit;
p.needed = loss(:, 1);
p.c_min = p.S0(1) - loss(:, 1);
p.c_max = p.S0(2) - loss(:, 2);
end

function [shrink, outer] = ringInLiner(D, x, F, t)
% The outer ring in a liner in the housing: what the raceway loses on its diameter [µm], most in
% column 1, and the fit of the ring in the liner. Radial displacements in mm: p1 is the
% pressure between ring and liner, p2 that between liner and housing. Both joints touch where
% their pressure comes out positive, else that pressure is 0.
[L, H] = deal(F.liner.mat, F.housing);
[a, b1, b2, b3] = deal(x.De / 2, D / 2, F.liner.D / 2, F.D_out / 2);
w1 = b1^2 - a^2;
w2 = b2^2 - b1^2;
w3 = b3^2 - b2^2;
ring = b1 / x.E * ((1 - x.nu) * b1^2 + (1 + x.nu) * a^2) / w1;      % per MPa: the ring inwards
bore = b1 / L.E * ((1 - L.nu) * b1^2 + (1 + L.nu) * b2^2) / w2;     % the liner's bore by p1
back = b1 / L.E * 2 * b2^2 / w2;                                    % and by p2, inwards
push = b2 / L.E * 2 * b1^2 / w2;                                    % the liner's outside by p1
skin = b2 / L.E * ((1 - L.nu) * b2^2 + (1 + L.nu) * b1^2) / w2;     % and by p2, inwards
boss = b2 / H.E * ((1 - H.nu) * b2^2 + (1 + H.nu) * b3^2) / w3;     % the housing outwards
warm = b1 * (x.alpha * (t.outer - 20) - L.alpha * (t.liner - 20));
warm2 = b2 * (L.alpha * (t.liner - 20) - H.alpha * (t.housing - 20));

n = numel(t.outer);
[shrink, I] = deal(zeros(n, 2, 2));
for j = 1:2                                 % the ring's fit
    for k = 1:2                             % the liner's fit
        p0 = max(F.liner.fit(k) / 2000, 0) / (skin + boss);
        g1 = F.outer(j) / 2000 + warm - back * p0;
        g2 = F.liner.fit(k) / 2000 + warm2;
        M = [ring + bore, -back; -push, skin + boss];
        q = (M \ [g1, g2].').';             % both joints closed
        alone1 = max(g1 / M(1, 1), 0);      % one of them closed, the other open
        alone2 = max(g2 / M(2, 2), 0);
        both = all(q > 0, 2);
        p1 = both .* q(:, 1) + (~both & g2 + push * alone1 <= 0) .* alone1;
        p1(isnan(q(:, 1))) = NaN;
        shrink(:, j, k) = 2000 * a / x.E * 2 * p1 * b1^2 / w1;
        I(:, j, k) = 2000 * (g1 + back * alone2);
    end
end
shrink = [max(shrink, [], [2 3], 'includenan'), min(shrink, [], [2 3], 'includenan')];
I = [min(I, [], [2 3], 'includenan'), max(I, [], [2 3], 'includenan')];
outer = struct('fit', double(F.outer(:).'), 'change', I(:, 1) - F.outer(1), 'I', I, 'gap', max(0, -I(:, 1)), ...
    'lined', true);
outer.gap(isnan(I(:, 1))) = NaN;
end

function x = filled(x, given)
% x with the fields of given that are not empty.
for f = reshape(fieldnames(given), 1, [])
    if ~isempty(given.(f{1})) || ~isfield(x, f{1})
        x.(f{1}) = given.(f{1});
    end
end
end
