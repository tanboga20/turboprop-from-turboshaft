function t = opTime(op, part, r, B, h, opts)
%OPTIME The time of one operation for one piece of a part.
%   t = gbd.prod.opTime(op, part, r, B, h, opts)
%     op     id of an operation (data/production/operations.csv)
%     part   a gbd.cad.newPart, r its route, B its blank, h its heat treatment ([] for none)
%     opts   every field optional
%              run     pieces made in one lot [1]
%              times   a table with op and any of setup_min, main_min, aux_min: the times of
%                      the shop, in place of those of data/production/times.csv and, for
%                      main_min, of the calculated one
%              furnace the size of its furnace (gbd.prod.loads)
%   Fields of t:
%     main, aux, setup       [min] for one piece: work of the machine; loading, measuring and
%                            idle travel; the set-up shared by the lot. An operation done by
%                            the load (per = load) takes all three for each load, and the lot
%                            shares them: gbd.prod.loads gives the loads of the lot. main is
%                            NaN when it cannot be calculated
%     lo, hi                 [min] the range of the sum of the three. It rests on the factors
%                            of gbd.prod.timeRange, which come from published
%                            times over the calculated ones where there are any. A time of the
%                            shop has no range
%     source_tr, source_en   where the numbers come from
%
%   main by the time model of the operation:
%     service      0: done outside, no time of the shop
%     fixed        times.csv
%     rough        turned: whole cuts of the depth ap over the outline until the chips are off,
%                  each cut 2 cut_overrun longer than its surface. Milled: a casting on the
%                  faces of gbd.prod.machined in whole layers, the rest by its chips over
%                  vc ap f, each cut longer by the diameter of the cutter. The chips are those
%                  of gbd.prod.chips
%     area         turned area over vc f, each cut 2 cut_overrun longer; milled faces in rows
%                  as wide as the cut, each longer by the diameter of the cutter, with hole_time
%                  for a hole and the drilling of the oil passages; seats bored in bore_passes.
%                  Ground area times the stock over Q'w and the width in contact, that of the
%                  wheel or of a narrower seat, times grind_sparkout; with the bore of a gear
%                  its reference face
%     bore         pi d (L + d/3.33 + 2 mm)/(vc f), the way of a drill through a bore
%     hob, shape, gear_grind   gbd.prod.hobTime, shapeTime and gearGrindTime
%     heat         the holding time of h; without one, nitriding by its depth before grinding:
%                  nitride_hours (depth/nitride_depth)²
%   Removal rate, speed and time relations: Sandvik Coromant, "General turning formulas and
%   definitions" and "Milling formulas and definitions" (read 2026-12-22). The way of a cutter
%   before and behind the part, drilling and the factor of grinding: IGNOU, "Time and Cost
%   Analysis", Unit 10 (read 2026-12-22). Cutting data and constants with their sources:
%   data/production/cutting.csv, time_constants.csv. An aluminium part without a row of its own
%   takes that of steel.

if nargin < 6
    opts = struct();
end
run = 1;
if isfield(opts, 'run') && ~isempty(opts.run)
    run = opts.run;
end
O = gbd.prod.data('operations');
model = char(O.time_model(O.op == op));
t = struct('main', 0, 'aux', 0, 'setup', 0, 'lo', 0, 'hi', 0, 'source_tr', '', 'source_en', '');
if strcmp(model, 'service')
    return
end
T = gbd.prod.data('times');
row = T(T.op == op, :);
[main, from] = mainTime(model, op, part, r, B, h);
from = [from; {char(row.source_tr), char(row.source_en)}];
if strcmp(model, 'fixed')
    main = row.main_min;
end
[aux, setup] = deal(row.aux_min, row.setup_min);
[a, b, c] = deal(false);
if isfield(opts, 'times') && ~isempty(opts.times)
    own = opts.times(string(opts.times.op) == op, :);
    if ~isempty(own)
        [main, a] = shops(own, 'main_min', main);
        [aux, b] = shops(own, 'aux_min', aux);
        [setup, c] = shops(own, 'setup_min', setup);
        if a && b && c
            from = cell(0, 2);
        end
        if a || b || c
            from = [gbd.calc.shared.say('cost_time_user'); from];
        end
    end
end
furnace = [];
if isfield(opts, 'furnace')
    furnace = opts.furnace;
end
[u, v] = deal(gbd.prod.timeRange(op), gbd.prod.timeRange('fixed'));
spread = [u.lo u.hi; v.lo v.hi; v.lo v.hi];
spread([a, b, c], :) = 1;                  % the shop knows its own times
share = 1;                                 % of the times of a piece or a load, for one piece
lots = 1;
if row.per == "load"
    [lots, ~, more] = gbd.prod.loads(part, blankAt(r, B, op), op, run, furnace);
    share = lots / run;
    from = [from; more];
end
t.main = main * share;
t.aux = aux * share;
t.setup = setup * lots / run;
t.lo = [t.main, t.aux, t.setup] * spread(:, 1);
t.hi = [t.main, t.aux, t.setup] * spread(:, 2);
from = regexprep(from, '\.$', '');         % they are joined to one text
[~, k] = unique(from(:, 1), 'stable');
t.source_tr = strjoin(from(k, 1), '; ');
t.source_en = strjoin(from(k, 2), '; ');
end

function [x, given] = shops(own, name, x)
% The value of the shop where its table has one.
given = ismember(name, own.Properties.VariableNames) && isfinite(own.(name)(1)) && own.(name)(1) >= 0;
if given
    x = own.(name)(1);
end
end

function [t, from] = mainTime(model, op, part, r, B, h)
% The time of the machine [min] and the sources of its data, a row {tr, en} each.
from = cell(0, 2);
t = 0;
family = 'steel';
switch metalOf(part)
    case {'aluminium', 'magnesium'}        % magnesium is cut at least as fast as aluminium
        if ~(strcmp(op, 'line_bore') && any(strcmp({r.ops.op}, 'liner_fit')))
            family = 'aluminium';          % the seats of a housing are bored in its steel liners
        end
    case 'titanium'
        family = 'titanium';
end
E = gbd.prod.envelope(part);
switch model
    case 'rough'
        [c, from] = cutting(op, family);
        V = gbd.prod.chips(op, part, r, B);
        if ~(V > 0)
            return
        elseif strcmp(op, 'rough_turn')
            S = turned(part, r, E);
            n = ceil(V / (sum(pi * prod(S, 2)) * c.ap_mm) - 1e-9);         % whole cuts
            [t, from] = turnTime(c, S, from);
            t = n * t;
        elseif strcmp(B.shape, 'casting')
            t = ceil((B.L - E.L) / 2 / c.ap_mm - 1e-9) * faceTime(c, faces(part, E));
        else
            t = millTime(c, V, part, E);
        end
    case 'area'
        [c, from] = cutting(op, family);
        if endsWith(op, '_grind')
            [s, from] = grindStock(h, from);
            [k, from] = constant('grind_sparkout', from);
            t = k * groundArea(op, part, E, c.ap_mm) * s / c.Qw_mm2_s / 60;
        elseif strcmp(op, 'line_bore')
            s = part.surfaces(ismember({part.surfaces.type}, {'bearing_seat_housing', 'pin_bore', 'seat'}));
            S = [[s.d]; [s.z1] - [s.z0]].';
            if isempty(s)                  % a housing without a bearing: the holes its shafts pass
                S = passes(part);
            end
            [t, from] = turnTime(c, S, from);
            [n, from] = constant('bore_passes', from);
            t = n * t;
        elseif strcmp(op, 'finish_mill')
            t = faceTime(c, faces(part, E));
            V = gbd.prod.chips(op, part, r, B);
            if V > 0                       % it roughs the pockets too
                [rough, more] = cutting('rough_mill', family);
                from = [from; more];
                t = t + millTime(rough, V, part, E);
            end
            [x, from] = holeTime(part, family, from);
            t = t + x;
        else
            [t, from] = turnTime(c, turned(part, r, E), from);
            if ~any(strcmp({r.ops.op}, 'finish_mill'))    % the holes of a flange, on the lathe
                [x, from] = holeTime(part, family, from);
                t = t + x / max(nnz(strcmp({r.ops.op}, op)), 1);
            end
        end
    case 'bore'
        [c, from] = cutting(op, family);
        t = drillTime(c, E.d, E.L);
    case {'hob', 'shape', 'gear_grind'}
        if ~isempty(part.gear)
            [t, from] = toothTime(model, op, part.gear, h);
        end
    case 'heat'
        t = NaN;
        if ~isempty(h)
            t = 60 * h.time_h;
            from = {h.source_tr, h.source_en};
            if strcmp(op, 'carburize') && strcmp(h.process, 'carburize')
                from = gbd.calc.shared.say('cost_source_holding');    % the rest of h is not about time
            end
            if isnan(t) && strcmp(op, 'nitride') && strcmp(h.process, 'nitride')
                [x0, from] = constant('nitride_depth', cell(0, 2));
                [t0, from] = constant('nitride_hours', from);
                x = mean([h.before_lo, h.before_hi], 'omitnan');
                if isnan(x)
                    x = mean([h.depth_lo, h.depth_hi], 'omitnan');
                end
                t = 60 * t0 * (x / x0)^2;
            end
        end
end
end

function [t, from] = toothTime(model, op, q, h)
% Hobbing, shaping or grinding the teeth of the gear q.
[c, from] = cutting(op, 'steel');
g = gbd.cad.gearData(q.z, q.mn, q.beta, q.alpha_n, q.x, q.internal, q.da);
depth = abs(g.ra - g.rf);
beta = abs(q.beta);
if strcmp(model, 'gear_grind')
    [s, from] = grindStock(h, from);
    C = struct('speed', 'grind_speed', 'idle', 'grind_idle', 'last', 'grind_last', 'wheel', 'grind_wheel');
    for name = fieldnames(C).'
        [C.(name{1}), from] = constant(C.(name{1}), from);
    end
    [once, from] = constant('dress_time', from);          % at a module of 5 mm
    [growth, from] = constant('dress_growth', from);
    [n, from] = constant('dress_count', from);
    C.dressing = n * once * (q.mn / 5)^growth;
    t = gbd.prod.gearGrindTime(q.z, s / sind(q.alpha_n), q.b / cosd(beta), c.Qw_mm2_s(1), C);
    return
end
[last, from] = constant('hob_finish_ratio', from);
last = last * q.mn;
cuts = [depth - last, last];               % the depths of the rough and the finishing cut
if strcmp(model, 'shape')
    [over, from] = constant('shape_overrun', from);
    [fr, from] = constant('shape_infeed', from);
    t = gbd.prod.shapeTime(2 * g.r, q.b / cosd(beta) + over, cuts, c.vc_m_min.', c.f_mm.', fr);
    return
end
H = gbd.prod.data('hobs');
i = find(H.mn_lo <= q.mn & q.mn < H.mn_hi, 1);
if isempty(i)                              % the nearest hob of the table
    i = 1 + (height(H) - 1) * (q.mn >= H.mn_hi(end));
end
from(end + 1, :) = {char(H.source_tr(i)), char(H.source_en(i))};
[free, from] = constant('hob_clearance', from);
[over, from] = constant('hob_overrun', from);
D = H.D_mm(i);
G = 2 * g.ra;
% The finishing cut approaches by its own small depth: further out the hob lies in the spaces
% the rough cut has left and touches nothing. Endoy, eq. (3) and his example, p. 39.
approach = sqrt(cuts .* ((D + G - cuts) / cosd(beta)^2 - G));
over = max(over, q.mn * sind(beta) / tand(q.alpha_n) + free);       % Endoy, eq. (5)
n = 1000 * c.vc_m_min.' / (pi * D);
f = c.f_mm.';
[mark, from] = constant('hob_feed_mark', from);           % the marks of the last cut stay this shallow
f(end) = min(f(end), cosd(beta) * sqrt(4 * D * mark / sind(q.alpha_n)));
t = gbd.prod.hobTime(q.z, q.b + approach + free + over, n, H.starts(i), f);   % a clearance at each end
end

function S = turned(part, r, E)
% The surfaces the lathe goes over, a row [d l] each: mean diameter and length of the cut [mm].
if isempty(part.profile)
    S = [E.D, E.L; E.D / 2, E.D / 2; E.D / 2, E.D / 2];    % the outside and two full faces
    return
end
S = zeros(0, 2);
for s = reshape(part.profile, 1, [])       % arcs as chords
    p = s.p;
    S(end + 1, :) = [p(1, 1) + p(end, 1), norm(p(end, :) - p(1, :))]; %#ok<AGROW>
end
if any(strcmp({r.ops.op}, 'gun_drill'))    % the drill leaves the bore finished
    S = S(abs(S(:, 1) - E.d) > 1e-6, :);
end
S = S(all(S > 0, 2), :);
end

function [t, from] = turnTime(c, S, from)
% One cut over the surfaces [d l]; the tool runs past both ends of each.
[over, from] = constant('cut_overrun', from);
t = sum(pi * S(:, 1) .* (S(:, 2) + 2 * over)) / (1000 * c.vc_m_min * c.f_mm);
end

function S = passes(part)
% The holes of a housing, a row [d l] each.
S = zeros(0, 2);
f = reshape(part.features, 1, []);
for q = f(startsWith({f.name}, 'Bore_'))
    d = q.args.circles(:, 3);
    S = [S; d, repmat(q.args.z1 - q.args.z0, numel(d), 1)]; %#ok<AGROW>
end
end

function F = faces(part, E)
% The faces [path width] of gbd.prod.machined; without them the two end faces.
F = gbd.prod.machined(part).faces;
if isempty(F)
    F = repmat([pi * (E.D + E.d) / 2, (E.D - E.d) / 2], 2, 1);
end
end

function t = faceTime(c, F)
% One layer off the faces [path width], in rows as wide as the cut. In each row the cutter
% comes in and leaves over its own diameter.
t = sum(ceil(F(:, 2) / c.width_mm - 1e-9) .* (F(:, 1) + c.tool_mm)) * c.width_mm / (1000 * c.vc_m_min * c.f_mm);
end

function t = millTime(c, V, part, E)
% The volume V in cuts as long as the pocket between two posts, or once around the part.
f = part.features;
posts = max([1, f(strcmp({f.name}, 'Post')).count]);
l = pi * (E.D + E.d) / 2 / posts;
t = V / rate(c) * (1 + c.tool_mm / l);
end

function [t, from] = holeTime(part, family, from)
% The bolt holes and the oil passages of a part.
M = gbd.prod.machined(part);
t = 0;
if M.holes + size(M.passages, 1) == 0
    return
end
[once, from] = constant('hole_time', from);
t = once * (M.holes + size(M.passages, 1));
if ~isempty(M.passages)
    [c, more] = cutting('gun_drill', family);
    from = [from; more];
    t = t + sum(drillTime(c, M.passages(:, 1), M.passages(:, 2)));
end
end

function t = drillTime(c, d, L)
% A drill of 118° through a bore, 2 mm before it and with its whole point behind it (IGNOU).
t = pi * d .* (L + d / 3.3286 + 2) / (1000 * c.vc_m_min * c.f_mm);
end

function [s, from] = grindStock(h, from)
% The stock [mm] per flank or side: that of the heat treatment, else the usual one.
s = NaN;
if ~isempty(h)
    s = h.stock;
end
if ~(s > 0)
    [s, from] = constant('grind_stock', from);
end
end

function A = groundArea(op, part, E, wheel)
% The seats an operation grinds, each its area [mm²] over the width [mm] in contact with the
% wheel: a seat narrower than the wheel uses only its own width of it. Without seats the whole
% bore or outside.
types = {'bearing_seat_shaft', 'pin_seat', 'seat', 'outer_seat'};
d = E.D;
if strcmp(op, 'bore_grind')
    types = {'gear_bore', 'bearing_seat_housing', 'pin_bore'};
    d = E.d;
end
if strcmp(part.kind, 'gear') == strcmp(op, 'bore_grind')
    types{end + 1} = 'raceway';            % of a planet its bore, of a pin its outside
end
s = part.surfaces(ismember({part.surfaces.type}, types));
L = E.L;
if ~isempty(s)
    d = [s.d];
    L = [s.z1] - [s.z0];
end
A = sum(pi * d .* max(L / wheel, L > 0));      % pi d L over the smaller of L and the wheel
if strcmp(part.kind, 'gear') && strcmp(op, 'bore_grind') && ~isempty(part.profile)
    p = cat(3, part.profile.p);            % the reference face, a line across the axis at the bore
    p = p(:, :, abs(diff(p(:, 2, :))) < 1e-9 & min(p(:, 1, :)) <= min(p(:, 1, :), [], 'all') + 5);
    w = squeeze(abs(diff(p(:, 1, :))));
    if ~isempty(w)
        [w, k] = max(w);
        A = A + pi * sum(p(:, 1, k)) * max(w / wheel, 1);
    end
end
end

function Q = rate(c)
% The removal rate [mm³/min].
Q = 1000 * c.vc_m_min * c.ap_mm * c.f_mm;
end

function [c, from] = cutting(op, family)
% The cutting data of an operation, a row per cut, and their sources.
T = gbd.prod.data('cutting');
c = T(T.op == op & T.family == family, :);
if isempty(c)
    c = T(T.op == op & T.family == "steel", :);
end
from = [cellstr(c.source_tr), cellstr(c.source_en)];
end

function [x, from] = constant(id, from)
T = gbd.prod.data('time_constants');
T = T(T.id == id, :);
x = T.value;
from(end + 1, :) = {char(T.source_tr), char(T.source_en)};
end
