function E = expansions(M, x)
%EXPANSIONS What the temperatures of the page act on: clearances, fits, backlash, sliding shafts.
%   E = gbd.calc.thermal.expansions(M, x) for M of gbd.calc.thermal.readTables and x with
%     class       clearance class of the bearings ('CN', 'C3', 'C4'; else not known)
%     liner       wall of the steel liners in the bearing seats [mm], 0 for none; a bearing whose row in M
%                 has a liner of its own (wall_mm, Llo_um, Lhi_um) keeps that
%     liner_pm    their interference in the housing, in thousandths of their diameter
%     held        true when the outer rings are kept from turning
%     room        how far a shaft may slide in its free bearing, to each side [mm]
%   is a struct array, one element per thing to check:
%     kind        'backlash', 'play', 'inner_fit', 'outer_fit', 'seat' (a liner) or 'float', as
%                 gbd.therm.verdict takes it
%     k           its number in M.pairs, M.bearings or M.shafts
%     name        {tr, en}
%     limit       the limit of gbd.therm.verdict, [] for its own
%     at          a function r = at(T, f_n) of temperatures (a row per case, a column per node)
%                 and of the speed as a share of the full one (a number or a column): what
%                 gbd.therm.backlash, play, seat or float gives. The speed widens the inner
%                 rings of the bearings that have one in the table
%     S0          of a bearing: the [smallest, largest] clearance used, NaN when not known
%     worst       a matrix with a row per node: the numbers T worst grow (sense 'hi') or shrink
%                 ('lo') as this thing gets worse. They are linear, so that the bad corner of
%                 the coefficients is found quickly; the thing itself is judged by at.
%     sense       cellstr, 'hi' or 'lo' for each column of worst
%   Materials: x.metals (gbd.calc.thermal.metals), those without a choice where x has none. The rings of
%   the bearings are of bearing steel and the liners of case-hardened steel (gbd.therm.material and
%   elastic). A liner has the temperature of the housing round it; its boss is larger by the
%   liner. The interference of a liner begins at liner_pm and reaches as far as the tolerances
%   of a bore H7 and a liner ground to the grade 6 let it (ISO 286).
%   An outer ring that is not held may be as loose as in the loosest seat the makers give for a
%   load that stands still, H7 at 20 °C (JTEKT, Table 9-5).

if ~isfield(x, 'metals')
    x.metals = gbd.calc.thermal.metals([]);
end
[gear, shafts, alloy] = deal(x.metals.gear, x.metals.shaft, x.metals.housing);
steel = both('carb_steel');                 % the liners
ring = both('bearing_steel');
n = numel(M.N.id);
unit = @(k) full(sparse(k, 1, 1, n, 1));
E = struct('kind', {}, 'k', {}, 'name', {}, 'limit', {}, 'at', {}, 'S0', {}, 'worst', {}, 'sense', {});

for k = 1:numel(M.pairs)
    p = M.pairs(k);
    g = struct('z1', p.z1, 'z2', p.z2, 'mn', p.mn_mm, 'alpha_n', p.alphan_deg, 'beta', p.beta_deg, 'x1', p.x1, ...
        'x2', p.x2, 'internal', strcmp(p.kind, 'ring'), 'alpha_frame', x.metals.carrier.alpha, 'alpha1', gear.alpha, ...
        'alpha2', gear.alpha);
    if strcmp(p.kind, 'external')
        g.alpha_frame = alloy.alpha;
    elseif g.internal
        g.alpha2 = x.metals.ring.alpha;
    end
    tol = struct('Es1', p.Es1_um, 'Ts1', p.Ts1_um, 'Es2', p.Es2_um, 'Ts2', p.Ts2_um, 'Aa', p.Aa_um, 'Fr1', p.Fr1_um, ...
        'Fr2', p.Fr2_um);
    if any(isnan(cell2mat(struct2cell(tol))))
        tol = [];
    end
    one = eye(3) + 20;
    b = gbd.therm.backlash(g, struct('frame', one(:, 1), 'gear1', one(:, 2), 'gear2', one(:, 3)), []);
    w = b.dj(1) * (unit(p.f1) + unit(p.f2)) / 2 + b.dj(2) * unit(p.g1) + b.dj(3) * unit(p.g2);
    E(end + 1) = struct('kind', 'backlash', 'k', k, 'name', {p.name}, 'limit', [], 'at', @(T, ~) gbd.therm.backlash(g, ...
        struct('frame', (T(:, p.f1) + T(:, p.f2)) / 2, 'gear1', T(:, p.g1), 'gear2', T(:, p.g2)), tol), 'S0', [], ...
        'worst', w, 'sense', {{'lo'}}); %#ok<AGROW>
end

for k = 1:numel(M.bearings)
    b = M.bearings(k);
    own = any(strcmp(b.type, {'planet', 'film'}));          % no rings of its own
    brg = struct('type', 'roller', 'd', b.d_mm, 'D', b.D_mm, 'Di', known(b.Di_mm), 'De', known(b.De_mm), ...
        'Dw', known(b.Dw_mm), 'S0', []);
    kind = 'roller';
    if strcmp(b.type, 'ball')
        [brg.type, kind] = deal('ball', 'four_point');
    end
    S0 = [b.Slo_um, b.Shi_um];
    if any(isnan(S0))
        S0 = gbd.therm.clearance(kind, b.d_mm, x.class);
    end
    if ~any(isnan(S0))
        brg.S0 = S0;
    end
    fit = struct();
    wall = pick(b.wall_mm, x.liner);
    lined = wall > 0 && ~own;
    if ~own
        boss = b.boss_mm + 2 * wall;
        fit = struct('inner', [b.Ilo_um, b.Ihi_um], 'bore', b.bore_mm, 'shaft', shafts, 'outer', [b.Olo_um, b.Ohi_um], ...
            'D_out', boss, 'housing', alloy);
        if lined
            D = b.D_mm + max(0, -b.Ohi_um) / 1000 + 2 * wall;      % round the gap of a free ring
            lo = pick(b.Llo_um, x.liner_pm * D);
            fit.liner = struct('D', D, 'fit', [lo, pick(b.Lhi_um, lo + loose(D))], 'mat', steel);
        end
    end
    speed = b.n_rpm;
    if isnan(speed) || own
        speed = 0;
    end
    temps = @(T, f_n) struct('inner', T(:, b.ni), 'outer', T(:, b.no), 'roller', T(:, b.nw), 'shaft', T(:, b.ns), ...
        'housing', T(:, b.nh), 'liner', T(:, b.nh), 'n', f_n * speed);
    at = @(T, f_n) gbd.therm.play(brg, temps(T, f_n), fit);
    r = at(20 * ones(1, n), 0);
    worst = r.Di * (unit(b.ni) - unit(b.no)) + 2 * r.Dw * (unit(b.nw) - unit(b.no));
    if ~own
        shaft = shafts.alpha * unit(b.ns) - ring.alpha * unit(b.ni);
        seat = alloy.alpha * unit(b.nh) - ring.alpha * unit(b.no);
        worst = worst + 0.8 * b.d_mm * shaft / ring.alpha;
        worst(:, 2) = worst - 0.7 * b.D_mm * seat / ring.alpha;
    end
    E(end + 1) = struct('kind', 'play', 'k', k, 'name', {b.name}, 'limit', [], 'at', at, 'S0', r.S0, 'worst', worst, ...
        'sense', {repmat({'hi'}, 1, size(worst, 2))}); %#ok<AGROW>
    if own
        continue
    end
    E(end + 1) = struct('kind', 'inner_fit', 'k', k, 'name', {b.name}, 'limit', [], 'at', at, 'S0', [], 'worst', shaft, ...
        'sense', {{'lo'}}); %#ok<AGROW>
    if strcmp(b.type, 'roller')             % the four-point bearing stands in a gap on purpose
        R = gbd.calc.fits.ring(b.D_mm, 'outside', 'P5');     % the accuracy class of the design
        loosest = [];
        if ~isnan(R.upper)
            loosest = gbd.calc.fits.fit(b.D_mm, 'H7', [R.upper, R.lower], []).P20max;
        end
        E(end + 1) = struct('kind', 'outer_fit', 'k', k, 'name', {b.name}, 'limit', loosest, 'at', at, 'S0', [], ...
            'worst', seat, 'sense', {{'hi'}}); %#ok<AGROW>
    end
    if lined
        E(end + 1) = struct('kind', 'seat', 'k', k, 'name', {b.name}, 'limit', alloy.limit, 'at', @(T, f_n) at(T, f_n).boss, 'S0', [], ...
            'worst', unit(b.nh), 'sense', {{'hi'}}); %#ok<AGROW>
    end
end

for k = 1:numel(M.shafts)
    s = M.shafts(k);
    shaft = struct('L', s.L_mm, 'alpha_shaft', shafts.alpha, 'alpha_housing', alloy.alpha, 'room', x.room);
    w = shafts.alpha * (unit(s.s1) + unit(s.s2)) - alloy.alpha * (unit(s.h1) + unit(s.h2));
    E(end + 1) = struct('kind', 'float', 'k', k, 'name', {s.name}, 'limit', [], 'at', @(T, ~) gbd.therm.float(shaft, ...
        struct('shaft', (T(:, s.s1) + T(:, s.s2)) / 2, 'housing', (T(:, s.h1) + T(:, s.h2)) / 2)), 'S0', [], ...
        'worst', [w, w], 'sense', {{'hi', 'lo'}}); %#ok<AGROW>
end
end

function m = both(id)
% The constants of a material for a fit.
m = gbd.therm.elastic(id);
q = gbd.therm.material(id);
[m.alpha, m.rho] = deal(q.alpha, q.rho);
end

function w = loose(D)
% The width of the fit of a bore H7 and a part of the grade 6 [µm].
F = gbd.calc.fits.fit(min(D, 500), 'H7', 'h6', []);
w = F.P20max - F.P20min;
end

function x = pick(own, x)
% The bearing's own value, else that of the page.
if ~isnan(own)
    x = own;
end
end

function x = known(x)
if isnan(x)
    x = [];
end
end
