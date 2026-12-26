function I = inspection(part, h, r, T, opts)
%INSPECTION The inspection plan of a part: what is measured, how, against which limit, why.
%   I = gbd.prod.inspection(part, h, r, T)
%   I = gbd.prod.inspection(part, h, r, T, opts)
%     part   a gbd.cad.newPart
%     h      its heat treatment (gbd.prod.heat), [] for none
%     r      its route (gbd.prod.route)
%     T      the drawing proposals of the part (gbd.cad.drw.proposals), [] without a drawing
%     opts   every field optional
%              accuracy   flank tolerance class of ISO 1328-1; without it that of the drawing,
%                         else 4, the class the load factors of the design are made for
%              grade      the material (gbd.prod.grade), for the tensile strength
%              mfg        how the blank is made; without it the route tells, else
%                         gbd.prod.blankType
%              hob_clear  as in gbd.prod.facts
%              res        the gbd.run result of the design, for the speed of the part
%              bearings   those that sit on the part (gbd.prod.bearingsOn)
%   I is a list with the fields of gbd.prod.shape('inspection'), in the order of the route and
%   numbered 10, 20, ... A line is
%     planned         measured; its reason says why. lo and hi are NaN where it has no number,
%                     as a test that must show no indication
%     finding         a tolerance class coarser than the design assumes, or another one than
%                     the drawing has
%     not_evaluated   the limit is not known; its reason says what is missing and what to do
%
%   The lines come from the rules of data/production/inspection.csv whose condition holds.
%   tol_model of a rule gives the limits:
%     flank:<field>        gbd.std.iso1328.flank, +- for f_p, f_Ha and f_Hb
%     class                the tolerance class; limit is the class of the design
%     heat:case_HRC, heat:core_HRC   the hardness (gbd.prod.hardnessLimits): at least what the
%                          checks of h ask for and at most what this kind of surface or core may
%                          have, else the band of the grade in h; that band is what the steel
%                          reaches
%     heat:depth           the depth before grinding, since the coupon is not ground, measured
%                          to limit_HV of h; without a limit_HV not evaluated
%     grade:Rm             the tensile strength of opts.grade
%     fit:shaft fit:hole   a line per fit of T (gbd.std.iso286.limits)
%     frame, Ra, spline    a line per frame, roughness and spline class of T
%     balance              the residual unbalance (gbd.prod.balance), for a part whose route has
%                          the operation of the rule; without the speed not evaluated
%     bearing:<side>       the class P5 of ISO 492 (gbd.calc.fits.ring), bearing:runout that of
%                          the inner ring (gbd.std.iso492.innerRunout)
%     open                 not known: always not evaluated
%   Without T one line that is not evaluated stands for fits, frames and roughness. Surfaces
%   the drawing rules pass over, and seats that got no fit, are named in lines of their own. A line whose operation is
%   not in the route comes after the last one and says so.

if nargin < 5
    opts = struct();
end
R = gbd.prod.data('inspection');
F = gbd.prod.facts(part, h, blankOf(part, r, given(opts, 'mfg')), opts);
R = R(arrayfun(@(w) gbd.prod.matches(w, F), R.when), :);
[A, drawn] = accuracyOf(T, opts);
I = gbd.prod.shape('inspection');
for k = 1:height(R)
    q = table2struct(R(k, :));
    q = structfun(@plain, q, 'UniformOutput', false);
    m = [strsplit(q.tol_model, ':'), {''}];
    switch m{1}
        case 'flank'
            I(end + 1) = flankLine(q, m{2}, part.gear, A); %#ok<AGROW>
        case 'class'
            I(end + 1) = classLine(q, A, drawn); %#ok<AGROW>
        case 'heat'
            I(end + 1) = heatLine(q, m{2}, h); %#ok<AGROW>
        case 'grade'
            g = given(opts, 'grade');
            s = line(q);
            if isempty(g) || isnan(g.Rm_MPa)
                s = unknown(s, say('inspection_reason_heat'));
            else
                s.lo = g.Rm_MPa;
                s = sourced(s, {g.source_tr, g.source_en}, q);
            end
            I(end + 1) = s; %#ok<AGROW>
        case 'balance'
            if any(strcmp({r.ops.op}, q.after_op))
                I(end + 1) = balanceLine(q, gbd.prod.balance(part, given(opts, 'res'), given(opts, 'bearings'))); %#ok<AGROW>
            end
        case 'bearing'
            I(end + 1) = bearingLine(q, m{2}, part.bearing); %#ok<AGROW>
        case 'open'
            I(end + 1) = unknown(line(q), {q.why_tr, q.why_en}); %#ok<AGROW>
        case {'fit', 'frame', 'Ra', 'spline'}
            I = [I, drawingLines(q, m, part, T)]; %#ok<AGROW>
        otherwise
            s = line(q);
            s.hi = q.limit;
            I(end + 1) = s; %#ok<AGROW>
    end
end
if ~strcmp(part.make_buy, 'buy')
    I = [I, undrawn(part, T, r)];
end
I = inOrder(I, r);
end

% ---------------------------------------------------------------- lines of the rules

function s = line(q)
% The line of a rule, still without its limits.
s = struct('no', NaN, 'group', q.group, 'name_tr', gbd.ui.upperFirst(q.name_tr, 'tr'), 'name_en', gbd.ui.upperFirst(q.name_en, 'en'), ...
    'symbol', '', 'lo', NaN, 'hi', NaN, 'unit', q.unit, 'method_tr', q.method_tr, 'method_en', q.method_en, ...
    'sample_tr', q.sample_tr, 'sample_en', q.sample_en, 'after_op', q.after_op, 'spec', q.spec, ...
    'ruleId', q.id, 'state', 'planned', 'reason_tr', q.why_tr, 'reason_en', q.why_en, ...
    'source_tr', q.source_tr, 'source_en', q.source_en);
end

function s = flankLine(q, field, gear, A)
SYMBOL = struct('f_p', 'f_{p}', 'F_p', 'F_{p}', 'f_fa', 'f_{f\alpha}', 'f_Ha', 'f_{H\alpha}', 'F_a', 'F_{\alpha}', ...
    'f_fb', 'f_{f\beta}', 'f_Hb', 'f_{H\beta}', 'F_b', 'F_{\beta}', 'F_r', 'F_{r}');
s = line(q);
s.symbol = SYMBOL.(field);
s = sourced(s, say('inspection_source_flank'), q);
try
    t = gbd.std.iso1328.flank(gear.d, gear.mn, gear.b, A);
catch err
    if ~strcmp(err.identifier, 'gbd:iso1328:range')
        rethrow(err)
    end
    t = [];
end
if isempty(t) || gear.z < 5 || gear.z > 1000 || abs(gear.beta) > 45
    s = unknown(s, say('inspection_reason_range'));
    return
end
s.hi = t.(field);
if any(strcmp(field, {'f_p', 'f_Ha', 'f_Hb'}))
    s.lo = -s.hi;
end
end

function s = classLine(q, A, drawn)
% The tolerance class; a finding where it is coarser than the design or not the drawing's.
s = line(q);
if ~(isnumeric(A) && isscalar(A) && any(A == 1:11))
    s = unknown(s, say('inspection_reason_range'));
    return
end
s.hi = A;
why = {{}, {}};
if A > q.limit
    t = say('inspection_reason_coarse', A, q.limit, q.limit);
    why = {t(1), t(2)};
end
if ~isnan(drawn) && drawn ~= A
    t = say('inspection_reason_mismatch', drawn, A);
    why = {[why{1}, t(1)], [why{2}, t(2)]};
end
if ~isempty(why{1})
    s.state = 'finding';
    [s.reason_tr, s.reason_en] = deal(strjoin(why{1}, ' '), strjoin(why{2}, ' '));
end
end

function s = heatLine(q, field, h)
s = sourced(line(q), {h.source_tr, h.source_en}, q);
if strcmp(field, 'depth')
    if any(isnan(h.limit_HV))
        s = unknown(line(rmLimit(q)), say('inspection_reason_limit_hv'));
        return
    end
    limit = @(lang) strjoin(arrayfun(@(x) gbd.ui.fmt(x, lang), unique(h.limit_HV), 'UniformOutput', false), '–');
    s.method_tr = sprintf(s.method_tr, limit('tr'));
    s.method_en = sprintf(s.method_en, limit('en'));
    x = [h.before_lo, h.before_hi];
    if h.stock > 0
        s = also(s, say('inspection_reason_stock', h.stock, h.depth_lo, h.depth_hi));
    elseif all(isnan(x))
        x = [h.depth_lo, h.depth_hi];
    end
else
    L = gbd.prod.hardnessLimits(h, field);
    x = [L.lo, L.hi];
    s.unit = L.unit;
    if strcmp(L.from, 'check')
        if L.band(1) < L.band(2)
            t = num2cell(L.band);
            key = 'inspection_reason_band';
            if strcmp(L.unit, 'HV')        % the band of the steel in the unit of the limits too
                t = [num2cell(gbd.prod.hrcToHv(L.band)), t];
                key = 'inspection_reason_band_hv';
            end
            s = also(s, say(key, t{:}));
        end
        s = also(s, say('inspection_reason_least'));
        if strcmp(L.unit, 'HV')            % the rule of the core says it itself
            s = also(s, say('inspection_reason_most'));
        end
    end
end
[s.lo, s.hi] = deal(x(1), x(end));
if all(isnan(x))
    s = unknown(line(rmLimit(q)), say('inspection_reason_heat'));
end
end

function q = rmLimit(q)
% The method of a depth whose limit hardness is not known, without its number.
q.method_tr = strrep(q.method_tr, '%s HV', '… HV');
q.method_en = strrep(q.method_en, '%s HV', '… HV');
end

function s = balanceLine(q, B)
% The residual unbalance of a part, with what the bearing on it adds.
s = line(q);
s.symbol = 'U_{per}';
if isnan(B.n)
    s = unknown(s, say('inspection_reason_balance_speed'));
    return
elseif isnan(B.U_gmm)
    s = unknown(s, say('inspection_reason_balance_mass'));
    return
end
short = @(x) round(x, 3, 'significant');
s.hi = short(B.U_gmm);
speed = 'inspection_reason_balance_cont';
if B.rated
    speed = 'inspection_reason_balance_rated';
end
s = also(s, say(speed, round(B.n)));
s = also(s, say('inspection_reason_balance', B.G, short(B.e_um), short(B.mass_kg), s.hi));
if ~isnan(B.K_ia)
    s = also(s, say('inspection_reason_balance_ring', B.d, B.K_ia, B.K_ia / 2));
    if B.K_ia / 2 > B.e_um
        s = also(s, say('inspection_reason_balance_own'));
    end
end
end

function s = bearingLine(q, side, b)
% The bore, the outer diameter or the run-out of the inner ring of a bought bearing.
s = line(q);
switch side
    case 'runout'
        s.symbol = 'K_{ia}';
        t = struct('lower', NaN, 'upper', gbd.std.iso492.innerRunout(b.d));
        [D, unit] = deal(0, 1);
    otherwise
        s = sourced(s, say('inspection_source_bearing'), q);
        [D, s.symbol] = deal(b.d, 'd');
        if strcmp(side, 'outside')
            [D, s.symbol] = deal(b.D, 'D');
        end
        t = gbd.calc.fits.ring(D, side, 'P5');
        unit = 1000;
end
if ~strcmp(b.source, 'catalog')
    s = unknown(s, say('inspection_reason_bearing'));
elseif isnan(t.upper)
    s = unknown(s, say('inspection_reason_size'));
else
    [s.lo, s.hi] = deal(D + t.lower / unit, D + t.upper / unit);
    s = also(s, say('inspection_reason_class_p5'));
end
end

% ---------------------------------------------------------------- lines of the drawing

function I = drawingLines(q, m, part, T)
% The lines a rule gives for the fits, frames, roughnesses or spline classes of the drawing.
I = gbd.prod.shape('inspection');
if isempty(T)
    return
end
switch m{1}
    case 'fit'
        for f = reshape(T.fits, 1, [])
            c = gbd.std.iso286.parseClass(f.class);
            if c.isHole ~= strcmp(m{2}, 'hole')
                continue
            end
            s = named(line(q), surfaceName(part, f.surfaceId), {q.name_tr, q.name_en});
            s.symbol = 'd';
            if c.isHole
                s.symbol = 'D';
            end
            s.spec = [q.spec ' ' f.class];
            s = because(sourced(s, say('inspection_source_fit', sourceOf(f)), q), f);
            try
                [up, low] = gbd.std.iso286.limits(f.d, f.class);
                [s.lo, s.hi] = deal(f.d + low / 1000, f.d + up / 1000);
            catch err
                if ~startsWith(err.identifier, 'gbd:iso286:')
                    rethrow(err)
                end
                s = unknown(s, say('inspection_reason_fit', f.class, f.d));
            end
            I(end + 1) = s; %#ok<AGROW>
        end
    case 'frame'
        types = {part.surfaces.type};
        bored = any(strcmp(types, 'gear_bore')) || strcmp(part.kind, 'gear') && any(strcmp(types, 'raceway'));
        for f = reshape(T.frames, 1, [])
            runout = strcmp(f.characteristic, 'circular_runout');
            if runout && ~isempty(part.gear) && any(strcmp(types(strcmp({part.surfaces.id}, surfaceOf(f))), 'gear_teeth'))
                continue                   % F_r of the teeth is the same measurement
            end
            what = say(['choice_gdt_characteristic_' f.characteristic]);
            if strcmp(f.zone, 'dia')
                what = say('inspection_name_dia', what);
            end
            mark = struct('mmc', ' Ⓜ', 'lmc', ' Ⓛ');
            if isfield(mark, f.modifier)
                what = strcat(what, {mark.(f.modifier)});
            end
            if ~isempty(f.datumRefs)
                what = say('inspection_name_datums', what, strjoin(f.datumRefs, ' | '));
            end
            s = named(line(q), surfaceName(part, surfaceOf(f)), what);
            s.hi = f.value_mm;
            t = say(['gdt_measure_' f.characteristic]);
            if bored && ismember(f.characteristic, {'circular_runout', 'total_runout'})
                t = say(['inspection_' extractBefore(f.characteristic, '_') '_bore']);  % no journals to lay on V-blocks
            end
            [s.method_tr, s.method_en] = t{:};
            p = q;                         % each line names the measuring text once
            t = strcat(say('inspection_source_measure'), {'; '}, {q.source_tr, q.source_en});
            [p.source_tr, p.source_en] = t{:};
            I(end + 1) = because(sourced(s, sourceOf(f), p), f); %#ok<AGROW>
        end
    case 'Ra'
        for f = reshape(T.surfaces, 1, [])
            s = named(line(q), surfaceName(part, f.surfaceId), {q.name_tr, q.name_en});
            s.symbol = 'R_{a}';
            s.hi = f.Ra;
            I(end + 1) = sourced(s, sourceOf(f), q); %#ok<AGROW>
        end
    case 'spline'
        if isfield(T, 'classes')
            for f = reshape(T.classes(strcmp({T.classes.kind}, 'spline_class')), 1, [])
                s = named(line(q), surfaceName(part, f.surfaceId), {q.name_tr, q.name_en});
                s.spec = [q.spec ' ' f.class];
                I(end + 1) = because(sourced(s, sourceOf(f), q), f); %#ok<AGROW>
            end
        end
end
end

function I = undrawn(part, T, r)
% What the drawing does not give: everything without one, else the surfaces without a rule and
% the other seats without a fit, as those of a bearing nobody has selected.
I = gbd.prod.shape('inspection');
if isempty(T)
    I(1) = openLine('drawing', 'gdt', say('inspection_name_drawing'), say('inspection_reason_drawing'), r);
    return
end
passed = {T.noRule.surfaceId};
if ~isempty(passed)
    I(end + 1) = openLine('drawing', 'gdt', say('inspection_name_norule'), ...
        say('inspection_reason_norule', surfaceList(part, passed)), r);
end
s = part.surfaces(ismember({part.surfaces.type}, {'bearing_seat_shaft', 'bearing_seat_housing', 'gear_bore', ...
    'pin_seat', 'pin_bore', 'seat', 'outer_seat'}));
seats = setdiff({s.id}, [passed, {T.fits.surfaceId}], 'stable');
if ~isempty(seats)
    I(end + 1) = openLine('drawing_fits', 'size', say('inspection_name_nofit'), ...
        say('inspection_reason_nofit', surfaceList(part, seats)), r);
end
end

function s = openLine(id, group, what, why, r)
% A line, after the last operation, for what the drawing leaves open.
last = '';
if ~isempty(r.ops)
    last = r.ops(end).op;
end
s = unknown(line(struct('id', id, 'group', group, 'name_tr', what{1}, 'name_en', what{2}, 'unit', '–', ...
    'why_tr', '', 'why_en', '', 'method_tr', '', 'method_en', '', 'sample_tr', '', 'sample_en', '', ...
    'after_op', last, 'spec', '', 'source_tr', '', 'source_en', '')), why);
end

function t = surfaceList(part, ids)
% The names of surfaces in one text, {tr, en}.
names = cellfun(@(id) surfaceName(part, id), ids, 'UniformOutput', false);
names = vertcat(names{:});
t = {strjoin(names(:, 1), ', '), strjoin(names(:, 2), ', ')};
end

function [A, drawn] = accuracyOf(T, opts)
% The tolerance class of the teeth, and that of the drawing, NaN without one.
drawn = NaN;
if ~isempty(T) && isfield(T, 'classes')
    c = T.classes(strcmp({T.classes.kind}, 'gear_class'));
    if ~isempty(c)
        drawn = str2double(c(1).class);
    end
end
A = given(opts, 'accuracy');
if isempty(A)
    A = 4;
    if ~isnan(drawn)
        A = drawn;
    end
end
end

function id = surfaceOf(f)
% The surface of a frame: its field, or the second part of its key.
if isfield(f, 'surfaceId')
    id = f.surfaceId;
else
    id = strsplit(f.key, '/');
    id = id{2};
end
end

function t = sourceOf(f)
% The source of a proposal in both languages, or its one text for both.
if isfield(f, 'source_tr')
    t = {f.source_tr, f.source_en};
else
    t = {f.source, f.source};
end
end

function t = surfaceName(part, id)
% A surface in words, {tr, en}: with the number its id ends in, or its place along the axis
% where the part has more of the type.
t = {id, id};
s = part.surfaces(strcmp({part.surfaces.id}, id));
if isempty(s)
    return
end
s = s(1);
key = ['inspection_surface_' s.type];
if ~isfield(gbd.ui.str('tr'), key)
    key = 'inspection_surface_other';
end
t = say(key);
number = regexp(id, '(?<=_)\d+$', 'match', 'once');
if ~isempty(number)
    t = say('inspection_name_number', t, number);
elseif nnz(strcmp({part.surfaces.type}, s.type)) > 1
    if s.z1 - s.z0 < 1e-6
        t = say('inspection_name_plane', t, s.z0);
    else
        t = say('inspection_name_span', t, s.z0, s.z1);
    end
end
end

% ---------------------------------------------------------------- order and small helpers

function I = inOrder(I, r)
% The lines in the order of the route and their numbers.
ops = {r.ops.op};
at = zeros(size(I));
for k = 1:numel(I)
    i = find(strcmp(ops, I(k).after_op), 1, 'last');
    if isempty(i) && ~isempty(ops)
        i = numel(ops);
        D = gbd.prod.data('operations');
        D = D(D.op == I(k).after_op, :);
        if ~isempty(D)
            I(k) = also(I(k), say('inspection_note_place', {char(D.name_tr), char(D.name_en)}));
        end
    end
    I(k).after_op = '';
    if ~isempty(i)
        at(k) = i;
        I(k).after_op = ops{i};
    end
end
[~, order] = sort(at);
I = I(order);
for k = 1:numel(I)
    I(k).no = 10 * k;
end
end

function mfg = blankOf(part, r, mfg)
% How the blank is made: as given, from the first operation of the route, or by the rules.
if ~isempty(mfg)
    return
elseif strcmp(part.make_buy, 'buy')
    mfg = 'bought';
    return
end
from = {'forge', 'forged'; 'ring_roll', 'forged'; 'bar_cut', 'bar'; 'cast', 'casting'};
k = find(ismember(from(:, 1), {r.ops.op}), 1);
if ~isempty(k)
    mfg = from{k, 2};
else
    mfg = gbd.prod.blankType(part);
end
end

function s = named(s, surface, what)
t = say('inspection_name', surface, what);
s.name_tr = gbd.ui.upperFirst(t{1}, 'tr');
s.name_en = gbd.ui.upperFirst(t{2}, 'en');
end

function s = because(s, f)
% The reason of the drawing rule, where it gives one.
if isfield(f, 'explain_tr') && ~isempty(f.explain_tr)
    [s.reason_tr, s.reason_en] = deal(f.explain_tr, f.explain_en);
end
end

function s = also(s, t)
% A further sentence of the reason.
s.reason_tr = strtrim([s.reason_tr ' ' t{1}]);
s.reason_en = strtrim([s.reason_en ' ' t{2}]);
end

function s = unknown(s, why)
s.state = 'not_evaluated';
[s.lo, s.hi] = deal(NaN);
[s.reason_tr, s.reason_en] = why{:};
end

function s = sourced(s, limit, q)
% The source of the limit, without the full stop it may end in, and that of the method.
t = say('inspection_source', regexprep(limit, '\.$', ''), {q.source_tr, q.source_en});
[s.source_tr, s.source_en] = t{:};
end

function x = given(opts, name)
x = [];
if isfield(opts, name)
    x = opts.(name);
end
end

function x = plain(x)
if isstring(x)
    x = char(x);
end
end

function t = say(varargin)
t = gbd.calc.shared.say(varargin{:});
end
