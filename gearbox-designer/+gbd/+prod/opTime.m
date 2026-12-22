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
%     source_tr, source_en   where the numbers come from
%
%   main by the time model of the operation:
%     service      0: done outside, no time of the shop
%     fixed        times.csv
%     rough        the chips over vc ap f. A gun-drilled bore is not in them; of a carrier the
%                  lathe takes what lies outside its steps (gbd.prod.outline), the mill the rest
%     area         turned, milled or bored area over vc f; a ground one times the stock over
%                  Q'w and the width in contact, that of the wheel or of a narrower seat
%     bore         pi d L/(vc f)
%     hob, shape, gear_grind   gbd.prod.hobTime, shapeTime and gearGrindTime
%     heat         the holding time of h; without one, nitriding by its depth before grinding:
%                  nitride_hours (depth/nitride_depth)²
%   Removal rate, speed and time relations: Sandvik Coromant, "General turning formulas and
%   definitions" and "Milling formulas and definitions" (read 2026-12-22). Cutting data and
%   constants with their sources: data/production/cutting.csv, time_constants.csv. An
%   aluminium part without a row of its own takes that of steel.

if nargin < 6
    opts = struct();
end
run = 1;
if isfield(opts, 'run') && ~isempty(opts.run)
    run = opts.run;
end
O = gbd.prod.data('operations');
model = char(O.time_model(O.op == op));
t = struct('main', 0, 'aux', 0, 'setup', 0, 'source_tr', '', 'source_en', '');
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
if strcmp(part.material, 'a357') && ~(strcmp(op, 'line_bore') && any(strcmp({r.ops.op}, 'liner_fit')))
    family = 'aluminium';                  % the seats of a housing are bored in its steel liners
end
E = gbd.prod.envelope(part);
switch model
    case 'rough'
        [c, from] = cutting(op, family);
        t = chips(op, part, r, B, E) / rate(c);
    case 'area'
        [c, from] = cutting(op, family);
        if endsWith(op, '_grind')
            [s, from] = grindStock(h, from);
            t = groundArea(op, part, E, c.ap_mm) * s / c.Qw_mm2_s / 60;
        else
            A = cutArea(op, part, r, E);
            if strcmp(op, 'line_bore')
                [n, from] = constant('bore_passes', from);
                A = n * A;
            end
            t = A / (1000 * c.vc_m_min * c.f_mm);
            V = chips(op, part, r, B, E);
            if V > 0
                [c, more] = cutting('rough_mill', family);
                from = [from; more];
                t = t + V / rate(c);
            end
        end
    case 'bore'
        [c, from] = cutting(op, family);
        t = pi * E.d * E.L / (1000 * c.vc_m_min * c.f_mm);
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
    t = gbd.prod.gearGrindTime(q.z, s / sind(q.alpha_n), q.b / cosd(beta), c.Qw_mm2_s(1));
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
t = gbd.prod.hobTime(q.z, q.b + approach + free + over, n, H.starts(i), c.f_mm.');   % a clearance at each end
end

function V = chips(op, part, r, B, E)
% The volume [mm³] an operation cuts off the blank, shared by the operations of its kind.
ops = {r.ops.op};
V = B.V_chip;
if any(strcmp(ops, 'gun_drill')) && E.d > 0
    V = V - pi / 4 * E.d^2 * E.L;
end
if ~(V > 0)
    V = 0;
    return
end
turned = nnz(strcmp(ops, 'rough_turn'));
milled = nnz(strcmp(ops, 'rough_mill'));
if milled == 0
    if any(strcmp(part.kind, {'carrier', 'housing'}))
        milled = nnz(strcmp(ops, 'finish_mill'));     % it roughs the pockets too
    end
    if strcmp(op, 'finish_mill') && milled == 0
        V = 0;
        return
    end
elseif strcmp(op, 'finish_mill')
    V = 0;
    return
end
onLathe = 1;                               % the share of the lathe
if turned == 0
    onLathe = 0;
elseif milled > 0
    S = gbd.prod.outline(part);
    onLathe = min(max(B.V_blank - sum(pi / 4 * S(:, 3).^2 .* diff(S(:, 1:2), 1, 2)), 0) / V, 1);
end
switch op
    case 'rough_turn'
        V = V * onLathe / max(turned, 1);
    case {'rough_mill', 'finish_mill'}
        V = V * (1 - onLathe) / max(milled, 1);
    otherwise
        V = 0;
end
end

function A = cutArea(op, part, r, E)
% The area [mm²] a finishing cut goes over.
switch op
    case 'line_bore'
        s = part.surfaces(ismember({part.surfaces.type}, {'bearing_seat_housing', 'pin_bore', 'seat'}));
        A = sum(pi * [s.d] .* ([s.z1] - [s.z0]));
    case 'finish_mill'                     % the end faces, those inside a carrier, the outside
        A = (2 + 2 * strcmp(part.kind, 'carrier')) * pi / 4 * (E.D^2 - E.d^2) + pi * E.D * E.L;
    otherwise
        if isempty(part.profile)
            A = pi * E.D * E.L + pi / 2 * E.D^2;
        else                               % the surface the profile sweeps, arcs as chords
            A = 0;
            for s = reshape(part.profile, 1, [])
                p = s.p;
                A = A + pi * (p(1, 1) + p(end, 1)) * norm(p(end, :) - p(1, :));
            end
            if any(strcmp({r.ops.op}, 'gun_drill'))
                A = A - pi * E.d * E.L;    % the drill leaves the bore finished
            end
        end
end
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
