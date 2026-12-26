function W = wear(what, varargin)
%WEAR The sizes a mechanic measures in the open gearbox: new, and the limit in service.
%   W = gbd.maint.wear(res)
%   W = gbd.maint.wear(res, ctx)
%   share = gbd.maint.wear('tooth', S_F, S_F_min)
%   loss = gbd.maint.wear('flank', s_mm, share, flanks, case_mm, need_mm, spread_mm)
%   w = gbd.maint.wear('own', w, limits)
%
%   res a gbd.run result; ctx a struct, each field optional:
%     plan     its part plan (gbd.cad.partPlan; made here without it)
%     temps    its temperatures (gbd.therm.states), [] when they are not known
%     lube     the oil its parts ask for (gbd.cad.oil.supply; made here without it)
%     limits   the user's own limits, a struct with the ids of rows as fields
%   W is a struct array (0x0 without a design), one row per measurement:
%     id, kind       kind: 'tooth', 'backlash', 'seat_shaft', 'seat_housing', 'pin_bore',
%                    'plain', 'runout', 'jet', 'spline'
%     label_tr, label_en, count   what it is done on, and how many alike there are
%     what_tr, what_en   what is measured and with what
%     unit, new_lo, new_hi        the size of a new part; NaN when not known
%     limit          the size at which it is replaced; NaN when not known
%     sense          'min', the size falls to the limit, or 'max', it grows to it
%     basis          'computed'   from the strength, the hard layer, the fit or the oil film
%                    'drawing'    the size of the new part is the limit
%                    'input'      the user wrote it
%                    'none'       not calculated: the maker or operator gives it
%     reason_tr, reason_en   why the limit lies there
%     act_tr, act_en         what to do beyond it
%     source_tr, source_en, source_url   source_url '' for a calculation of the app
%   A limit never lies on the wrong side of the new sizes. The last form gives a row w the
%   user's own limit of the struct limits, or takes an earlier one away.
%
%   Tooth: worn by its load a tooth gets thinner. Its bending stress grows with 1/s^2, so S_F
%   falls with s^2 and reaches S_F,min at s sqrt(S_F,min/S_F): share = 1 - sqrt(S_F,min/S_F) of
%   the thickness (the lower of the fatigue and the static safety counts). The wear must also
%   leave the hard layer the contact asks for (gbd.prod.heat): case less need on a flank. One
%   flank carries the load; a planet carries it on both. loss is the thickness a tooth may
%   lose [mm], counted from the thinnest new tooth; spread is the tolerance of the thickness,
%   because the layer of the thickest new tooth ends the soonest.
%   Assumption of the app: the root thins as much as the flank, which is worse than what
%   happens, as the wear stops above the root.
%   Backlash: the largest of new gears and what both teeth may lose, times cos(alpha_n).
%   Seat on a shaft: the ring must stay tight at the worst temperature. Seat in the housing:
%   the ring stands still under its load and may be loose when hot; more than the largest new
%   size lets it tilt and turn. Where a steel liner stands in the housing, its bore is the seat:
%   ring and liner are both of steel, so the temperature hardly changes their fit and is left
%   out. The liner stays in the housing, and no one measures the hole behind it. Pin bore: the press fit of the pin must hold.

if ischar(what) || isstring(what)
    switch char(what)
        case 'tooth'
            W = max(0, 1 - sqrt(varargin{2} ./ varargin{1}));
        case 'flank'
            W = flankLoss(varargin{:});
        case 'own'
            W = withOwn(varargin{:});
        otherwise
            error('gbd:maint:wear', 'wear: unknown word ''%s''.', char(what));
    end
    return
end
res = what;
W = newRow();
A = gbd.arch.parts(res);
if isempty(A.arch)
    return
end
ctx = struct('plan', [], 'temps', [], 'lube', [], 'limits', struct());
if ~isempty(varargin) && ~isempty(varargin{1})
    for f = reshape(fieldnames(varargin{1}), 1, [])
        ctx.(f{1}) = varargin{1}.(f{1});
    end
end
if isempty(ctx.plan)
    ctx.plan = gbd.cad.partPlan(res);
end
if isempty(ctx.lube)
    ctx.lube = gbd.cad.oil.supply(res);
end
P = ctx.plan;
[teeth, loss] = toothRows(res, A, P);
W = [W, teeth, backlashRows(res, A, loss), seatRows(res, P, ctx.temps), plainRows(res, A), jetRows(A, ctx.lube), splineRows(P)];
for k = 1:numel(W)
    W(k) = withOwn(W(k), ctx.limits);
end
end

% ---------------------------------------------------------------- teeth

function loss = flankLoss(s, share, flanks, case_mm, need, spread)
% What a tooth may lose in thickness [mm], by the root and by the hard layer.
loss = s * share;
if ~isnan(case_mm - need)
    loss = min(loss, flanks * (case_mm - need) - spread);
end
loss = max(0, loss);
end

function [W, loss] = toothRows(res, A, P)
% The thickness of the teeth of every gear on its reference circle. loss: per mesh and side
% what the tooth may lose [mm].
W = newRow();
G = gearsOf(A);
loss = zeros(numel(A.meshes), 2);
sets = gbd.calc.stack.designSets(res);
[keys, first] = unique({G.key}, 'stable');
for k = 1:numel(keys)
    mine = G(strcmp({G.key}, keys{k}));
    g = G(first(k));
    m = A.meshes(g.mesh);
    q = sets(g.mesh).values;
    dev = [q.(sprintf('Esns%d_um', g.side)), q.(sprintf('Tsn%d_um', g.side))] / 1000;
    if isempty(dev)                         % the tolerances of this engine are not known
        dev = [NaN NaN];
    end
    s = pi * m.mn / 2;
    share = 1;
    for x = mine                            % a planet: the harder of its two meshes
        r = A.meshes(x.mesh);
        S = [r.ref.r.(sprintf('S_F%d', x.side)), r.ref.rs.(sprintf('S_F%d', x.side))];
        share = min(share, gbd.maint.wear('tooth', min(S), r.SF_min));
    end
    part = partOf(P, m, g);
    [layer, need] = hardLayer(part, res);
    flanks = numel(mine);
    lost = NaN;
    if ~any(isnan(dev))
        lost = flankLoss(s, share, flanks, layer, need, dev(2));
    end
    for x = mine
        loss(x.mesh, x.side) = lost;
    end
    w = newRow(['tooth_' g.key], 'tooth', g, g.count);
    [w.unit, w.sense] = deal('mm', 'min');
    [w.new_lo, w.new_hi] = deal(s + dev(1) - dev(2), s + dev(1));
    w.limit = w.new_lo - lost;
    w = put(w, 'what', say('maintlimits_what_tooth'));
    w = put(w, 'act', say('maintlimits_act_tooth'));
    w = put(w, 'source', say('maintlimits_source_tooth'));
    byCase = ~isnan(layer - need) && flanks * (layer - need) - dev(2) < s * share;
    if isnan(lost)
        w = notKnown(w);
    elseif lost <= 0
        w.basis = 'drawing';
        w = put(w, 'reason', say('maintlimits_reason_tooth_none', layer, near(need, 2)));
    elseif byCase
        w.basis = 'computed';
        w = put(w, 'reason', say(sprintf('maintlimits_reason_tooth_case%d', flanks), layer, near(need, 2)));
    else
        w.basis = 'computed';
        w = put(w, 'reason', say('maintlimits_reason_tooth_root', near(100 * share, 2), m.SF_min));
    end
    W(end + 1) = w; %#ok<AGROW>
end
end

function w = notKnown(w)
% A row of teeth whose tolerances nobody published for this engine: neither the size of the new
% part nor its limit is known, and the user can write the limit of the maker.
w.basis = 'none';
w = put(w, 'reason', say('maintlimits_reason_unknown'));
w = put(w, 'source', say('maintlimits_source_unknown'));
end

function p = partOf(P, m, g)
% The part of the plan that carries the teeth of a gear: by its tooth count, module and kind.
z = [m.z1, m.z2];
p = [];
for q = P.parts(~cellfun(@isempty, {P.parts.gear}))
    ring = m.internal && g.side == 2;
    if q.gear.z == z(g.side) && abs(q.gear.mn - m.mn) < 1e-9 && logical(q.gear.internal) == ring
        p = q;
        return
    end
end
end

function [layer, need] = hardLayer(part, res)
% The least depth of the hard layer and the depth the contact asks for [mm]; NaN for none.
[layer, need] = deal(NaN);
if isempty(part)
    return
end
h = gbd.prod.heat(part, gbd.prod.grade(gbd.prod.defaultGrade(part)), struct('res', res));
if isempty(h) || isempty(h.checks)
    return
end
c = h.checks(strcmp({h.checks.id}, 'depth_load'));
if isscalar(c)
    [layer, need] = deal(h.depth_lo, c.limit);
end
end

function W = backlashRows(res, A, loss)
% The backlash of every mesh, normal to the teeth.
W = newRow();
sets = gbd.calc.stack.designSets(res);
for k = 1:numel(A.meshes)
    m = A.meshes(k);
    q = sets(k).values;
    pair = struct('z1', m.z1, 'z2', m.z2, 'mn', m.mn, 'alpha_n', m.alpha_n, 'beta', m.beta, 'x1', 0, ...
        'x2', 0, 'internal', m.internal, 'alpha_frame', 0, 'alpha1', 0, 'alpha2', 0);
    w = newRow(['backlash_' m.key], 'backlash', m, 1);
    [w.unit, w.sense] = deal('mm', 'max');
    w = put(w, 'what', say('maintlimits_what_backlash'));
    w = put(w, 'act', say('maintlimits_act_backlash'));
    if isempty(q.Esns1_um)
        W(end + 1) = notKnown(w); %#ok<AGROW>
        continue
    end
    tol = struct('Es1', q.Esns1_um, 'Ts1', q.Tsn1_um, 'Es2', q.Esns2_um, 'Ts2', q.Tsn2_um, 'Aa', q.Aa_um, ...
        'Fr1', q.Fr1_um, 'Fr2', q.Fr2_um);
    b = gbd.therm.backlash(pair, struct('frame', 20, 'gear1', 20, 'gear2', 20), tol);
    more = cosd(m.alpha_n) * sum(loss(k, :));
    [w.new_lo, w.new_hi, w.limit] = deal(b.j20(1), b.j20(2), b.j20(2) + more);
    w = put(w, 'source', say('maintlimits_source_tooth'));
    w.basis = 'computed';
    w = put(w, 'reason', say('maintlimits_reason_backlash', near(more, 2)));
    if more <= 0
        w.basis = 'drawing';
        w = put(w, 'reason', say('maintlimits_reason_backlash_none'));
    end
    W(end + 1) = w; %#ok<AGROW>
end
end

% ---------------------------------------------------------------- seats, bores and runout

function W = seatRows(res, P, temps)
% The seats of the bearings on the shafts and in the housing, the bores of the planet pins and
% the runout of the shafts, with the tolerances of the drawings.
W = newRow();
R = gbd.cad.drw.rules();
housing = struct('d', {}, 'class', {}, 'count', {}, 'lined', {});
for p = P.parts(strcmp({P.parts.make_buy}, 'make'))
    lined = strcmp(p.kind, 'liner');
    if ~lined && ~any(strcmp(p.kind, {'shaft', 'gear', 'carrier', 'housing'}))
        continue
    end
    seated = gbd.cad.drw.seatBearings(p, P, res);           % the hole behind a liner is no seat of a bearing
    [T, ~] = gbd.cad.drw.proposals(seated, R);
    type = cell2struct({seated.surfaces.type}, cellstr(matlab.lang.makeValidName({seated.surfaces.id})), 2);
    fits = T.fits(arrayfun(@(f) isfield(type, f.surfaceId), T.fits));
    kinds = arrayfun(@(f) type.(f.surfaceId), fits, 'UniformOutput', false);
    [~, j] = unique(arrayfun(@(f) sprintf('%.4f %s', f.d, f.class), fits, 'UniformOutput', false), 'stable');
    for f = reshape(fits(j(ismember(kinds(j), {'bearing_seat_shaft', 'pin_bore'}))), 1, [])
        same = nnz(strcmp({fits.class}, f.class) & abs([fits.d] - f.d) < 1e-6);
        if strcmp(type.(f.surfaceId), 'pin_bore')
            W(end + 1) = pinRow(p, P, f, same * p.qty, res, R); %#ok<AGROW>
        else
            W(end + 1) = shaftSeat(p, P, f, same * p.qty, temps); %#ok<AGROW>
        end
    end
    for f = reshape(fits(strcmp(kinds, 'bearing_seat_housing')), 1, [])
        k = find(abs([housing.d] - f.d) < 1e-6 & strcmp({housing.class}, f.class) & [housing.lined] == lined, 1);
        if isempty(k)
            housing(end + 1) = struct('d', f.d, 'class', f.class, 'count', 1, 'lined', lined); %#ok<AGROW>
        else
            housing(k).count = housing(k).count + 1;
        end
    end
    W = [W, runoutRows(p, T)]; %#ok<AGROW>
end
for h = housing
    W(end + 1) = housingSeat(P, h, temps); %#ok<AGROW>
end
[W(~strcmp({W.kind}, 'runout')).source_url] = deal(['https://www.nsk.com/content/dam/nsk/common/catalogs/' ...
    'ctrgPdf/bearings/e728.pdf']);
order = {'seat_shaft', 'seat_housing', 'pin_bore', 'runout'};
[~, k] = sort(cellfun(@(x) find(strcmp(order, x)), {W.kind}));
W = W(k);
end

function w = shaftSeat(p, P, f, count, temps)
% A bearing seat of a shaft: the ring stays tight at every temperature down to the limit.
[upper, lower] = gbd.std.iso286.limits(f.d, f.class);
bore = gbd.calc.fits.ring(f.d, 'bore', 'P5');
w = newRow(sprintf('seat_%s_%d_%s', p.id, round(f.d), f.class), 'seat_shaft', ...
    sized('maintlimits_label_seat', f, p), count);
[w.unit, w.sense, w.basis] = deal('mm', 'min', 'drawing');
[w.new_lo, w.new_hi, w.limit] = deal(f.d + lower / 1000, f.d + upper / 1000, f.d + lower / 1000);
w = put(w, 'what', say('maintlimits_what_shaft'));
w = put(w, 'act', say('maintlimits_act_shaft'));
w = put(w, 'source', say('maintlimits_source_seat'));
[change, state] = heatOf(temps, f.d, p, P, 'shaft');
if isnan(change)
    w = put(w, 'reason', say('maintlimits_reason_no_temps'));
    return
end
% tight for the widest bore of the ring: d + change > d + ES
tight = f.d + (bore.upper - change) / 1000;
if tight < w.new_lo - 5e-7
    [w.limit, w.basis] = deal(tight, 'computed');
    w = put(w, 'reason', say('maintlimits_reason_shaft', state));
else
    w = put(w, 'reason', say('maintlimits_reason_shaft_none', state));
end
end

function w = housingSeat(P, h, temps)
% The seats of one size in the housing, or in the liners that stand in it. Hot, the housing
% opens and lets the ring go.
[upper, lower] = gbd.std.iso286.limits(h.d, h.class);
ring = gbd.calc.fits.ring(h.d, 'outside', 'P5');
p = P.parts(find(strcmp({P.parts.kind}, 'housing'), 1));
in = 'housing';
if h.lined
    in = 'liner';
end
own = '';                                   % a liner and the housing itself can have seats of one size
if h.lined
    own = '_liner';
end
w = newRow(sprintf('seat_housing_%d_%s%s', round(h.d), h.class, own), 'seat_housing', ...
    sized(['maintlimits_label_' in], h), h.count);
[w.unit, w.sense, w.basis] = deal('mm', 'max', 'drawing');
[w.new_lo, w.new_hi, w.limit] = deal(h.d + lower / 1000, h.d + upper / 1000, h.d + upper / 1000);
w = put(w, 'what', say('maintlimits_what_housing'));
w = put(w, 'act', say(['maintlimits_act_' in]));
w = put(w, 'source', say('maintlimits_source_seat'));
if lower > 0                                % a ball bearing that carries axial load only
    w = put(w, 'reason', say('maintlimits_reason_housing_free'));
    return
end
if h.lined
    w = put(w, 'reason', say('maintlimits_reason_liner', near(max(0, upper - ring.lower), 2)));
    return
end
[change, state] = heatOf(temps, h.d, p, P, 'housing');
if isnan(change)
    w = put(w, 'reason', say('maintlimits_reason_no_temps'));
    return
end
% interference of the smallest ring in the widest seat, at the worst temperature
least = ring.lower - upper + change;
if least > 0
    [w.limit, w.basis] = deal(h.d + (upper + least) / 1000, 'computed');
    w = put(w, 'reason', say('maintlimits_reason_housing', state));
else
    w = put(w, 'reason', say('maintlimits_reason_housing_loose', near(-least, 2), state));
end
end

function [change, state] = heatOf(temps, d, p, P, side)
% What the temperatures add to the interference of the rings on a shaft, or in a housing seat
% of the diameter d, at the worst operating point [µm], and the name of that point.
[change, state] = deal(NaN, {'', ''});
if isempty(temps)
    return
end
own = gbd.mat.physics(p);
steel = gbd.therm.material('bearing_steel');
for x = temps
    node = cellstr(x.node);
    if strcmp(side, 'shaft')
        at = node(startsWith(node, [p.id '@brg_']));
        ring = strcat(extractAfter(at, '@'), '.inner');
        [in, out] = deal(own, steel);
    else
        brg = P.parts(strcmp({P.parts.kind}, 'bearing') & ~cellfun(@isempty, {P.parts.bearing}));
        brg = brg(arrayfun(@(b) isfield(b.bearing, 'D') && abs(b.bearing.D - d) < 1e-3, brg));
        at = node(startsWith(node, 'boss_') & startsWith(strrep(node, 'boss_', 'brg_'), {brg.id}));
        ring = strcat(strrep(at, 'boss_', 'brg_'), '.outer');
        [in, out] = deal(steel, own);
    end
    for k = 1:numel(at)
        Tp = x.mid(strcmp(node, at{k}));
        Tr = x.mid(strcmp(node, ring{k}));
        if isempty(Tr)
            continue
        end
        T = [Tp, Tr];
        if strcmp(side, 'housing')
            T = [Tr, Tp];
        end
        c = 1000 * d * (in.alpha * (T(1) - 20) - out.alpha * (T(2) - 20));
        if ~(c >= change)
            [change, state] = deal(c, {x.name_tr, x.name_en});
        end
    end
end
end

function w = pinRow(p, P, f, count, res, R)
% The bores of the planet pins in the carrier: the pin must stay pressed in.
[upper, lower] = gbd.std.iso286.limits(f.d, f.class);
w = newRow(sprintf('pin_bore_%s', p.id), 'pin_bore', sized('maintlimits_label_pin', f, p), count);
[w.unit, w.sense, w.basis] = deal('mm', 'max', 'drawing');
[w.new_lo, w.new_hi, w.limit] = deal(f.d + lower / 1000, f.d + upper / 1000, f.d + upper / 1000);
w = put(w, 'what', say('maintlimits_what_pin'));
w = put(w, 'act', say('maintlimits_act_pin'));
w = put(w, 'reason', say('maintlimits_reason_drawing'));
w = put(w, 'source', say('maintlimits_source_seat'));
for q = P.parts(strcmp({P.parts.kind}, 'pin'))
    T = gbd.cad.drw.proposals(gbd.cad.drw.seatBearings(q, P, res), R);
    seat = T.fits(abs([T.fits.d] - f.d) < 1e-6);
    if ~isempty(seat)
        [~, least] = gbd.std.iso286.limits(f.d, seat(1).class);
        if least > upper                    % the thinnest pin against the bore
            [w.limit, w.basis] = deal(f.d + least / 1000, 'computed');
            w = put(w, 'reason', say('maintlimits_reason_pin', seat(1).class));
        end
        return
    end
end
end

function W = runoutRows(p, T)
% The runout of a shaft: the largest its drawing allows, face by face of one value.
W = newRow();
isShaft = strcmp(p.kind, 'shaft') || any(strcmp({p.surfaces.type}, 'bearing_seat_shaft'));
if ~isShaft
    return
end
for f = T.frames(endsWith({T.frames.characteristic}, 'runout'))
    s = p.surfaces(strcmp({p.surfaces.id}, f.surfaceId));
    if ~any(strcmp(s.type, {'flange_face', 'shoulder', 'gear_teeth'}))
        continue
    end
    w = newRow(sprintf('runout_%s_%s', p.id, s.type), 'runout', ...
        both('maintlimits_label_runout', {p.name_tr, p.name_en}, say(['maintlimits_face_' s.type])), 1);
    if any(strcmp({W.id}, w.id))            % shoulders of one shaft: the widest value
        k = strcmp({W.id}, w.id);
        [W(k).new_hi, W(k).limit] = deal(max(W(k).limit, f.value_mm));
        continue
    end
    [w.unit, w.sense, w.basis, w.new_lo, w.new_hi, w.limit] = deal('mm', 'max', 'drawing', 0, f.value_mm, f.value_mm);
    w = put(w, 'what', say('maintlimits_what_runout'));
    w = put(w, 'act', say('maintlimits_act_runout'));
    w = put(w, 'reason', say('maintlimits_reason_runout'));
    w = put(w, 'source', {f.source_tr, f.source_en});
    W(end + 1) = w; %#ok<AGROW>
end
end

% ---------------------------------------------------------------- oil film, jets, splines

function W = plainRows(res, A)
% The clearance of plain planet bearings: up to where a check of the oil film stops passing.
W = newRow();
if ~any(strcmp({A.planetary.bearing}, 'plain'))
    return
end
S = gbd.calc.plainbearing.spec();
full = cell2struct({S.inputs.default}, {S.inputs.id}, 2);
sets = gbd.calc.plainbearing.designSets(res);
top = S.inputs(strcmp({S.inputs.id}, 'psi_pm')).hi;
for k = find(strcmp({A.planetary.bearing}, 'plain'))
    in = full;
    for f = reshape(fieldnames(sets(k).values), 1, [])
        in.(f{1}) = sets(k).values.(f{1});
    end
    holds = @(psi) all(strcmp({gbd.calc.plainbearing.compute(setfield(in, 'psi_pm', psi)).checks.state}, 'pass')); %#ok<SFLD>
    w = newRow(['plain_' A.planetary(k).key], 'plain', both('maintlimits_label_plain', ...
        {A.planetary(k).label_tr, A.planetary(k).label_en}), A.planetary(k).N);
    c = in.psi_pm * in.D_mm;                % the diametral clearance [µm]
    [w.unit, w.sense, w.new_lo, w.new_hi, w.limit, w.basis] = deal('µm', 'max', c, c, c, 'drawing');
    w = put(w, 'what', say('maintlimits_what_plain'));
    w = put(w, 'act', say('maintlimits_act_plain'));
    w = put(w, 'reason', say('maintlimits_reason_plain_none'));
    w = put(w, 'source', say('maintlimits_source_plain'));
    if holds(in.psi_pm)
        [lo, hi] = deal(in.psi_pm, top);
        if holds(hi)
            lo = hi;
        end
        while hi - lo > 1e-3
            mid = (lo + hi) / 2;
            if holds(mid)
                lo = mid;
            else
                hi = mid;
            end
        end
        if lo > in.psi_pm
            [w.limit, w.basis] = deal(lo * in.D_mm, 'computed');
            w = put(w, 'reason', say('maintlimits_reason_plain'));
        end
    end
    W(end + 1) = w; %#ok<AGROW>
end
end

function W = jetRows(A, lube)
% The flow of the jets of each part: new, and the flow its heat asks for.
W = newRow();
names = [rmfield(A.meshes, setdiff(fieldnames(A.meshes), {'key', 'label_tr', 'label_en'})), ...
    rmfield(A.bearings, setdiff(fieldnames(A.bearings), {'key', 'label_tr', 'label_en'}))];
for t = reshape(lube.items, 1, [])
    if strcmp(t.kind, 'none') || ~(t.count > 0) || ~(sum(t.n_side .* t.nom_Lmin) > 0)
        continue
    end
    label = names(find(strcmp({names.key}, t.part), 1));
    if isempty(label)
        stage = A.planetary(startsWith(t.part, {A.planetary.key}));
        label = both('maintlimits_label_planets', {stage(1).label_tr, stage(1).label_en});
    end
    w = newRow(['jet_' matlab.lang.makeValidName(t.part)], 'jet', label, t.count);
    flow = sum(t.n_side .* t.nom_Lmin);
    [w.unit, w.sense, w.basis, w.new_lo, w.new_hi] = deal('L/min', 'min', 'computed', flow, flow);
    w.limit = min(t.need_Lmin, flow);
    w = put(w, 'what', say('maintlimits_what_jet', lube.in.dpjet_kPa));
    w = put(w, 'act', say('maintlimits_act_jet'));
    w = put(w, 'reason', say('maintlimits_reason_jet'));
    if w.limit >= flow
        w.basis = 'drawing';
        w = put(w, 'reason', say('maintlimits_reason_jet_none'));
    end
    w = put(w, 'source', say('maintlimits_source_jet'));
    W(end + 1) = w; %#ok<AGROW>
end
end

function W = splineRows(P)
% The wear step of the splines, which the app does not calculate.
W = newRow();
for p = P.parts(strcmp({P.parts.make_buy}, 'make'))
    n = nnz(strcmp({p.surfaces.type}, 'spline_seat'));
    if n == 0 || strcmp(p.kind, 'carrier') || ~any(strcmp({p.surfaces.type}, 'bearing_seat_shaft'))
        continue
    end
    w = newRow(['spline_' p.id], 'spline', both('maintlimits_label_spline', {p.name_tr, p.name_en}), n * p.qty);
    [w.unit, w.sense, w.basis, w.new_lo, w.new_hi] = deal('mm', 'max', 'none', 0, 0);
    w = put(w, 'what', say('maintlimits_what_spline'));
    w = put(w, 'act', say('maintlimits_act_spline'));
    w = put(w, 'reason', say('maintlimits_reason_none'));
    w = put(w, 'source', say('maintlimits_source_none'));
    W(end + 1) = w; %#ok<AGROW>
end
end

function w = withOwn(w, limits)
% A row without a calculated limit, with the user's own when there is one that lies on the
% right side of the new sizes.
if ~any(strcmp(w.basis, {'none', 'input'}))
    return
end
[w.limit, w.basis] = deal(NaN, 'none');
if any(strcmp(w.kind, {'tooth', 'backlash'}))
    w = notKnown(w);
else
    w = put(w, 'reason', say('maintlimits_reason_none'));
    w = put(w, 'source', say('maintlimits_source_none'));
end
if ~isfield(limits, w.id)
    return
end
x = limits.(w.id);
ok = isnumeric(x) && isscalar(x) && isfinite(x) && x > 0 ...
    && ~(strcmp(w.sense, 'max') && x < w.new_hi) && ~(strcmp(w.sense, 'min') && x > w.new_lo);
if ok
    [w.limit, w.basis] = deal(double(x), 'input');
    w = put(w, 'reason', say('maintlimits_own'));
    w = put(w, 'source', say('maint_source_own'));
else
    w = put(w, 'reason', say('maintlimits_own_bad'));
end
end

% ---------------------------------------------------------------- helpers

function w = newRow(id, kind, label, count)
% One row; without arguments the empty list.
F = {'id', 'kind', 'label_tr', 'label_en', 'count', 'what_tr', 'what_en', 'unit', 'new_lo', 'new_hi', 'limit', ...
    'sense', 'basis', 'reason_tr', 'reason_en', 'act_tr', 'act_en', 'source_tr', 'source_en', 'source_url'};
if nargin == 0
    w = reshape(cell2struct(cell(numel(F), 0), F, 1), 1, 0);
    return
end
w = cell2struct(repmat({''}, numel(F), 1), F, 1);
[w.id, w.kind, w.label_tr, w.label_en, w.count] = deal(id, kind, label.label_tr, label.label_en, count);
[w.new_lo, w.new_hi, w.limit] = deal(NaN);
end

function s = both(key, varargin)
% A label in both languages.
t = say(key, varargin{:});
s = struct('label_tr', t{1}, 'label_en', t{2});
end

function s = sized(key, f, varargin)
% The label of a seat: its part when it is named, its diameter and its class.
d = {gbd.ui.fmt(f.d, 'tr', 'Significant', 4), gbd.ui.fmt(f.d, 'en', 'Significant', 4)};
part = cellfun(@(p) {p.name_tr, p.name_en}, varargin, 'UniformOutput', false);
s = both(key, part{:}, d, f.class);
end

function t = near(x, n)
% A number in both languages with n significant digits.
t = {gbd.ui.fmt(x, 'tr', 'Significant', n), gbd.ui.fmt(x, 'en', 'Significant', n)};
end

function w = put(w, field, text)
[w.([field '_tr']), w.([field '_en'])] = text{:};
end

function t = say(varargin)
t = gbd.calc.shared.say(varargin{:});
end
