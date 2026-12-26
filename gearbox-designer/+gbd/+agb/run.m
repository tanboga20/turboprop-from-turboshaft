function B = run(res, acc, opt)
%RUN The accessory gearbox of a finished reducer: train, shafts, housing, mass and its trace.
%   B = gbd.agb.run(res, acc)
%   B = gbd.agb.run(res, acc, opt)
%
%   res is a gbd.run result with a design, which is read and never changed: res.agb = B puts
%   the accessory gearbox beside it. acc are the accessories of gbd.agb.list. The accessory
%   gearbox is a box of its own, bolted to the face of the reducer that the site names
%   (gbd.agb.site, mount). Fields of opt, each optional:
%     takeoff      'auto' (default) or the id of the shaft of the reducer to drive it from
%     tunnel_mm    radius the engine needs about its shaft on the rear face [mm]
%     R_max_mm     largest radius of the accessories about the propeller axis [mm]
%     L_free_mm    room behind the accessories [mm]: longer ones are a finding
%     rotation     how the engine output shaft turns seen from behind, 'cw', 'ccw' or ''
%     beam, quick, careful   width of the search and number of plans placed; a longer search
%                  takes a beam of 40 (gbd.agb.search)
%     Progress     a function f(k, K, what), called before each plan is placed. An error it
%                  raises leaves this function, so a caller can stop a long search
%
%   The run: the accessories and their quills (gbd.agb.duties), the shafts they can be driven
%   from (gbd.agb.site), the search (gbd.agb.search), then for each train found its sizes
%   (gbd.agb.sizeTrain), its mass (gbd.agb.mass) and what it does to the reducer
%   (gbd.agb.coupling). Where a shaft of the reducer would carry the drive gear and is not strong
%   enough for it, the gear gets a sleeve with bearings of its own. Of the trains the reducer
%   can drive the lightest is taken; of those within select_band of it the one with the fewest
%   gears, then one that does not load a shaft of the reducer. Where this box, or one of its
%   accessories, reaches further from the propeller axis than the reducer itself, a flatter
%   one takes its place: one that is at most flat_band heavier and reaches at least flat_step
%   less far, the one that reaches least, of those within 10 mm the lightest.
%
%   B has the fields
%     ok         true when a train was found, everything holds and the reducer can drive it
%     found      true when there is a train at all: the fields below are then filled
%     msg_tr, msg_en   why it is not ok, and the next step; '' when ok
%     acc        the accessories given;  duties  those in the train (gbd.agb.duties)
%     takeoff    the take-off chosen (gbd.agb.site), its drive as built
%     W, meshes, planes, L, depth, standoff, shafts, quill, push   of gbd.agb.sizeTrain
%     pads       struct array, gbd.agb.padLoads of each accessory in the train
%     seals      gbd.agb.seals, the kind of seal at every shaft that leaves the box
%     housing    outline area [mm²] and length [mm], depth, wall [mm], circles [x y D]
%     size       height, width, length of the box, above and below, reach, free and beyond [mm]
%                (private/extent)
%     flat       a struct: taken, true when a flatter box took the place of the lightest one;
%                dm_kg, how much heavier it is; light_kg and light_reach, the lightest one
%     mount      the bolts that hold the box to the reducer (gbd.cad.agb.mount): a condition of
%                the search like the strength of the gears. A box that no bolts hold is refused
%     mass       gbd.agb.mass, the estimate every train was chosen by
%     drawn      gbd.agb.drawn, the mass of the parts of the box as drawn: the one to show
%     losses     gbd.agb.losses;  coupling  gbd.agb.coupling
%     isolation  'neck' when a jammed train breaks its own neck, 'vital' when no such neck is
%                allowed, 'shaft' when the drive has no quill for one
%     J          1xK inertias of the accessories [kg·m²], NaN where not known
%     search     carried, counted, placed (all take-offs), bound_kg, proven, seconds
%     published_tr, published_en   which shaft drives the accessories in the engine itself, ''
%                where that is not known (gbd.agb.site)
%     candidates struct array, one per take-off: id, name_tr, name_en, status ('chosen',
%                'close', 'heavier', 'reducer', 'none', 'skipped'), mass_kg, gears, drive,
%                reason_tr, reason_en
%     findings   gbd.calc.warn list, field the id of an accessory or ''
%     checks     gbd.agb.checks
%     trace      the calculation steps (gbd.trace.Recorder entries, agb.*)
%   A user's input does not stop the function.

if nargin < 3
    opt = struct();
end
B = blank(acc);
Y = gbd.agb.site(res, opt);
if ~Y.ok
    B = failed(B, 'no_reducer');
    return
end
in = res.R.in;
in.brg = gbd.arch.brgRun(res.params);        % how the bearings run (gbd.agb.brgRun)
A = gbd.agb.duties(acc, in);
B.duties = A;
B.findings = Y.findings;
[B.published_tr, B.published_en] = deal(Y.published_tr, Y.published_en);
B.J = reshape([acc([A.k]).J], 1, []);
if isempty(A)
    B = failed(B, 'no_accessory');
    return
end
P_acc = sum([A.T] .* [A.n] .* ~[A.starter]) * pi / 30;
P = in.P;
if isfield(res.params, 'P_MC_kW') && isfinite(res.params.P_MC_kW)
    P = 1000 * res.params.P_MC_kW;
end
if P_acc >= P
    B = failed(B, 'power', P_acc / 1000, P / 1000);
    return
end

S = gbd.agb.search(Y, A, in, opt);
B.search = searched(S);

% every train found: its sizes, its mass, what it does to the reducer
T = struct('takeoff', {}, 't', {}, 'X', {}, 'm', {}, 'C', {}, 'gears', {}, 'size', {}, 'bolts', {});
why = repmat({[]}, 1, numel(Y.takeoffs));   % why a take-off gives nothing
place = struct();
for f = {'R_max_mm', 'rotation'}
    if isfield(opt, f{1}) && ~isempty(opt.(f{1}))
        place.(f{1}) = opt.(f{1});
    end
end
P = [];                                     % the reducer as drawn: where bolts find room on it
asked = cell(1, numel(Y.takeoffs));         % what the loads of the trains ask for, a row each
todo = S.trains;
for turn = 1:3
    for q = todo
        t = Y.takeoffs(q.takeoff);
        for drive = drives(t)
            t.drive = drive{1};
            [X, no, known] = gbd.agb.sizeTrain(q, Y, t, A, in, place);
            asked{q.takeoff} = [asked{q.takeoff}, known];
            if isempty(X)
                why{q.takeoff} = no;
                continue
            end
            if isempty(P)
                P = gbd.cad.partPlan(res);
            end
            [C, m, bolts] = onReducer(res, P, X, t, A);
            for again = 1:3                     % too little metal for the thread of the bolts: the
                if isnan(bolts.lack) || bolts.lack <= 0                 % box stands further off
                    break
                end
                off = place;
                off.standoff = X.standoff + ceil(bolts.lack);
                Z = gbd.agb.sizeTrain(q, Y, t, A, in, off);
                if isempty(Z)
                    break
                end
                [C2, m2, bolts2] = onReducer(res, P, Z, t, A);
                if strcmp(bolts.state, 'ok') && ~(strcmp(bolts2.state, 'ok') && C2.ok >= C.ok)
                    break                       % what it had was better
                end
                [X, C, m, bolts] = deal(Z, C2, m2, bolts2);
            end
            if ~strcmp(bolts.state, 'ok')       % a box the reducer cannot hold is none
                why{q.takeoff} = struct('code', 'mount', 'name', '', 'finding', boltsFail(bolts));
                continue
            end
            T(end + 1) = struct('takeoff', q.takeoff, 't', t, 'X', X, 'm', m, 'C', C, 'gears', numel(X.W.gears), ...
                'size', extent(X, A, Y), 'bolts', bolts); %#ok<AGROW>
            if C.ok
                break
            end
        end
    end
    if ~isempty(T)
        break
    end
    todo = S.spares;                        % no shaft or bearing holds in the lightest ones
    if turn == 2                            % nor in the next: every layout gets room for them
        if all(cellfun(@isempty, asked))
            break
        end
        wide = opt;
        wide.sizes = cellfun(@leastOf, asked, 'UniformOutput', false);
        N = gbd.agb.search(Y, A, in, wide);
        N.seconds = N.seconds + S.seconds;
        if ~N.ok
            break
        end
        S = N;
        B.search = searched(S);
        todo = [S.trains, S.spares];
    end
end
if isempty(T)
    B.candidates = candidates(Y, S, T, 0, why);
    B = failed(B, 'no_train', reasonsOf(B.candidates));
    return
end

% the choice
r = gbd.agb.rules();
total = arrayfun(@(q) q.m.total, T);
good = arrayfun(@(q) q.C.ok, T);
held = arrayfun(@(q) ~strcmp(q.bolts.pins.state, 'none'), T);
if any(good & held) || ~any(good) && any(held)      % one with room for its pins goes first
    [good, among] = deal(good & held, held);
else
    among = true(size(T));
end
if ~any(good)
    among = find(among);
    [~, k] = min(round(total(among), 3));
    k = among(k);
else
    near = find(good & total <= min(total(good)) * (1 + r.select_band / 100));
    key = [[T(near).gears].', ~arrayfun(@(q) strcmp(q.t.drive, 'own'), T(near)).', round(total(near), 3).'];
    [~, o] = sortrows(key);
    k = near(o(1));
end
[light, k] = deal(k, flatter(T, k, good, r));
c = T(k);
if ~c.C.ok
    c.C = gbd.agb.coupling(res, c.t, c.X);  % with the design that could drive it
end
B.found = true;
B.takeoff = c.t;
for f = {'W', 'meshes', 'planes', 'L', 'depth', 'standoff', 'shafts', 'quill', 'push'}
    B.(f{1}) = c.X.(f{1});
end
B.plan = c.X.plan;
B.passes = c.X.passes;
[B.mass, B.coupling] = deal(c.m, c.C);
C = circlesOf(c.X, A, r);
[~, area, len] = gbd.cad.hullOutline(C);
B.housing = struct('area', area, 'length', len, 'depth', c.X.depth, 'wall', r.wall, 'circles', C);
B.size = c.size;
B.mount = c.bolts;
B.flat = struct('taken', k ~= light, 'dm_kg', c.m.total - T(light).m.total, 'light_kg', T(light).m.total, ...
    'light_reach', T(light).size.reach);
B.losses = gbd.agb.losses(c.X, c.t, A, res);
for j = 1:numel(A)
    B.pads = [B.pads, gbd.agb.padLoads(A(j), shaftOf(B.W, j).d)];
end
B.seals = gbd.agb.seals(B);
B.isolation = isolated(A, c.t);
B.drawn = gbd.agb.drawn(res, B);
B.candidates = candidates(Y, S, T, k, why);
B.findings = [ofSite(Y.findings, c.t), own(A), reshape(c.X.findings, 1, []), notes(B, A, opt)];
B.checks = gbd.agb.checks(B, in);
B.ok = c.C.ok && ~any(strcmp({B.checks.state}, 'fail'));
if ~c.C.ok
    B = reducerFails(B);
elseif ~B.ok
    bad = B.checks(find(strcmp({B.checks.state}, 'fail'), 1));
    B = say(B, 'agb_msg_check', {bad.name_tr, bad.name_en}, {bad.text_tr, bad.text_en});
end
B.trace = entries(B, res, in);
end

% ---------------------------------------------------------------- the parts of the run

function B = blank(acc)
% A run without a result.
none = @(varargin) cell2struct(cell(numel(varargin), 0), varargin, 1).';
B = struct('ok', false, 'found', false, 'msg_tr', '', 'msg_en', '', 'acc', acc, 'duties', [], 'takeoff', [], ...
    'plan', [], 'W', [], 'meshes', [], 'planes', [], 'L', NaN, 'depth', NaN, 'standoff', 0, 'shafts', [], 'quill', [], 'push', [], ...
    'passes', 0, 'pads', [], 'seals', [], 'housing', [], 'size', [], 'mount', [], 'flat', [], 'mass', [], 'drawn', [], 'losses', [], 'coupling', [], 'again', [], 'isolation', '', 'J', [], ...
    'published_tr', '', 'published_en', '', ...
    'search', struct('carried', 0, 'counted', 0, 'placed', 0, 'bound_kg', NaN, 'proven', false, 'seconds', 0), ...
    'candidates', none('id', 'name_tr', 'name_en', 'status', 'mass_kg', 'gears', 'drive', 'reason_tr', 'reason_en'), ...
    'findings', gbd.calc.warn(), 'checks', none('id', 'name_tr', 'name_en', 'value', 'limit', 'unit', 'state', 'text_tr', 'text_en'), ...
    'trace', gbd.trace.Recorder().entries());
end

function B = failed(B, code, varargin)
B = say(B, ['agb_msg_' code], varargin{:});
end

function B = say(B, key, varargin)
t = words(key, varargin{:});
[B.msg_tr, B.msg_en] = deal(t{:});
end

function [C, m, M] = onReducer(res, P, X, t, A)
% A train X on the reducer P: what it does to it, its mass and its bolts.
C = gbd.agb.coupling(res, t, X, struct('next', false));
m = gbd.agb.mass(X, t, A, res.R.in, gbd.arch.massOf(res.R.best));     % the mass the app shows
M = boltsOf(res, P, X, t, m, C, A);
end

function M = boltsOf(res, P, X, t, m, C, A)
% The bolts that hold a box to the reducer P (gbd.cad.agb.mount).
b = struct('found', true, 'takeoff', t, 'mass', m, 'coupling', C);
for f = {'W', 'planes', 'L', 'depth', 'standoff', 'shafts', 'quill', 'push'}
    b.(f{1}) = X.(f{1});
end
b.duties = A;
b.housing.circles = circlesOf(X, A, gbd.agb.rules());
res.agb = b;
M = gbd.cad.agb.mount(P, gbd.cad.agb.layout(P, res), res);
end

function w = boltsFail(M)
% Why no bolts hold a box.
name = [M.thread ' - ' strrep(M.class(2:end), '_', '.')];
best = {M.m_kg, numel(M.kind), {name, name}};
args = struct('none', {{}}, 'weak', {[best, {M.S, M.S_min}]}, 'boss', {[best, {M.S_boss}]});
w = gbd.agb.finding(['mount_' M.state], '', 'warning', args.(M.state), {});
end

function s = searched(S)
% What the search went through, in numbers.
s = struct('carried', sum([S.takeoffs.carried]), 'counted', sum([S.takeoffs.counted]), ...
    'placed', sum([S.takeoffs.placed]), 'bound_kg', S.bound_kg, 'proven', S.proven, 'seconds', S.seconds);
end

function s = leastOf(all_)
% The smallest shafts and bearings that the trains of a take-off asked for: a train that needs
% more gets it when it is sized. [] when none was sized.
s = [];
for q = all_
    if isempty(s)
        s = q;
        continue
    end
    for f = fieldnames(s).'
        [a, b] = deal(s.(f{1}), q.(f{1}));
        a(a == 0) = Inf;
        b(b == 0) = Inf;
        s.(f{1}) = min(a, b);
        s.(f{1})(isinf(s.(f{1}))) = 0;
    end
end
end

function d = drives(t)
% How the drive gear can sit on the take-off: on the reducer's own shaft first, then on a
% sleeve about it.
d = {t.drive};
if strcmp(t.drive, 'shaft') && strcmp(t.side, 'rear')
    d = {'shaft', 'sleeve'};
end
end

function k = flatter(T, light, good, r)
% The train that takes the place of the lightest one because it reaches less far beyond the
% reducer, else that one.
k = light;
if ~any(good)
    return
end
total = arrayfun(@(q) q.m.total, T);
beyond = arrayfun(@(q) q.size.beyond, T);
near = find(good & total <= total(light) * (1 + r.flat_band / 100) & beyond <= beyond(light) - r.flat_step);
if isempty(near)
    return
end
near = near(beyond(near) <= min(beyond(near)) + 10);
[~, o] = min(round(total(near), 3));
k = near(o);
end

function s = shaftOf(W, k)
% The shaft that turns accessory k.
s = W.shafts(find([W.shafts.acc] == k, 1));
end

function what = isolated(A, t)
% Whether the whole train may have a neck of its own.
if any([A.vital])
    what = 'vital';
elseif strcmp(t.drive, 'own')
    what = 'neck';
else
    what = 'shaft';
end
end

function c = candidates(Y, S, T, k, why)
% One row per take-off: what a box driven from it weighs and why it was not taken.
c = struct('id', {}, 'name_tr', {}, 'name_en', {}, 'status', {}, 'mass_kg', {}, 'gears', {}, 'drive', {}, ...
    'reason_tr', {}, 'reason_en', {});
for i = 1:numel(Y.takeoffs)
    t = Y.takeoffs(i);
    name = gbd.calc.shared.say(['agb_t_' t.id]);
    row = struct('id', t.id, 'name_tr', name{1}, 'name_en', name{2}, 'status', 'none', 'mass_kg', NaN, 'gears', NaN, ...
        'drive', '', 'reason_tr', '', 'reason_en', '');
    mine = find([T.takeoff] == i);
    looked = find(strcmp({S.takeoffs.id}, t.id), 1);
    if ~isempty(mine)
        good = mine(arrayfun(@(q) q.C.ok, T(mine)));
        best = mine;
        if ~isempty(good)
            best = good;
        end
        [~, o] = min(arrayfun(@(q) q.m.total, T(best)));
        j = best(o);
        if any(mine == k)
            j = k;
        end
        [row.mass_kg, row.gears, row.drive] = deal(T(j).m.total, T(j).gears, T(j).t.drive);
        if ~T(j).C.ok
            row.status = 'reducer';
            bad = T(j).C.checks(find(~[T(j).C.checks.pass], 1));
            reason = words('agb_cand_reducer', T(j).m.total, gbd.agb.reducerText(bad));
        elseif j == k
            row.status = 'chosen';
            reason = words('agb_cand_chosen', T(j).m.total);
        elseif T(j).m.total < T(k).m.total && T(j).size.beyond > T(k).size.beyond
            row.status = 'close';
            reason = words('agb_cand_reach', T(j).m.total, round(T(j).size.reach), round(T(k).size.reach));
        elseif T(j).m.total <= T(k).m.total * 1.01
            row.status = 'close';
            reason = words('agb_cand_close', T(j).m.total);
        else
            row.status = 'heavier';
            reason = words('agb_cand_heavier', T(j).m.total, T(j).m.total - T(k).m.total);
        end
    elseif isempty(looked)
        row.status = 'skipped';
        reason = words(['agb_cand_skipped_' t.side]);
    elseif ~isempty(why{i})
        reason = sizeReason(why{i});
    else
        reason = words(['agb_why_' S.takeoffs(looked).why]);
    end
    [row.reason_tr, row.reason_en] = deal(reason{:});
    c(end + 1) = row; %#ok<AGROW>
end
end

function t = sizeReason(why)
% Why no train of a take-off could be built, from gbd.agb.sizeTrain.
if ~isempty(why.finding)
    t = {why.finding.msg_tr, why.finding.msg_en};
else
    t = gbd.calc.shared.say(['agb_why_size_' why.code]);
end
end

function t = reasonsOf(c)
% The take-offs that give nothing, each with its reason, one a line.
c = c(strcmp({c.status}, 'none'));
t = {strjoin(arrayfun(@(x) sprintf('- %s: %s', x.name_tr, x.reason_tr), c, 'UniformOutput', false), newline), ...
    strjoin(arrayfun(@(x) sprintf('- %s: %s', x.name_en, x.reason_en), c, 'UniformOutput', false), newline)};
end

function F = ofSite(F, t)
% The findings of the site that matter for the take-off t: what is behind the reducer for a box
% behind it, the floating shaft for a gear on it. The way of the propeller flange is said with
% its number (notes).
away = {'front_room'};
if ~strcmp(t.side, 'rear')
    away{end + 1} = 'tunnel_unknown';
end
if ~t.floating
    away{end + 1} = 'floating';
end
F = F(~ismember({F.code}, away));
end

function F = own(A)
% The findings of the quills, each with the id of its accessory.
F = gbd.calc.warn();
for a = A
    f = a.q.findings;
    if a.starter                            % a starter gives its full torque only for seconds
        f = f(~ismember({f.code}, {'neck_conflict', 'neck_fatigue'}) | a.q.neck.T_lo < a.T_max);
    end
    for x = reshape(f, 1, [])
        x.field = a.id;
        F(end + 1) = x; %#ok<AGROW>
    end
end
end

function F = notes(B, A, opt)
% What the user should know about this box.
F = gbd.calc.warn();
nameOf = @(a) {a.name_tr, a.name_en};
left = B.acc(~[B.acc.active] & strcmp({B.acc.on}, 'rgb'));
if ~isempty(left)
    note('left_out', '', 'warning', {strjoin({left.name_tr}, ', '), strjoin({left.name_en}, ', ')});
end
if B.W.sense ~= 0 && (~isfield(opt, 'rotation') || isempty(opt.rotation))
    way = {'ccw', 'cw'};
    note('direction', '', 'info', gbd.calc.shared.say(['agb_turns_' way{1 + (B.W.sense > 0)}]));
end
unknown = A(~[A.D_known]);
if ~isempty(unknown)
    note('envelope', '', 'info', {strjoin({unknown.name_tr}, ', '), strjoin({unknown.name_en}, ', ')});
end
if strcmp(B.isolation, 'vital')
    v = A([A.vital]);
    note('no_main_neck', '', 'info', {strjoin({v.name_tr}, ', '), strjoin({v.name_en}, ', ')});
elseif strcmp(B.isolation, 'shaft')
    note('no_quill', '', 'info');
end
g = find(ismember({A.kind}, {'prop_governor', 'prop_control'}));
o = find(strcmp({A.kind}, 'overspeed_governor'));
if ~isempty(g) && ~isempty(o)
    s = common(B.W, g(1), o(1));
    note('governors', A(o(1)).id, 'info', nameOf(A(g(1))), nameOf(A(o(1))), s);
end
for k = 1:numel(A)
    p = B.pads(k);
    if isfield(opt, 'L_free_mm') && ~isempty(opt.L_free_mm) && A(k).L > opt.L_free_mm
        note('too_long', A(k).id, 'warning', nameOf(A(k)), A(k).L, opt.L_free_mm);
    end
end
for s = B.seals
    if strcmp(s.kind, 'face')
        note('seal', s.id, 'info', {s.name_tr, s.name_en}, s.v, gbd.agb.rules().seal_speed);
    elseif strcmp(s.kind, 'none')
        note('seal_none', s.id, 'warning', {s.name_tr, s.name_en}, s.v, s.limit);
    end
end
if B.size.beyond >= gbd.agb.rules().flat_step
    note('reach', '', 'warning', round(B.size.reach), round(B.size.free));
end
if B.mass.longer > 0 && strcmp(B.takeoff.side, 'rear')
    note('longer', '', 'info', round(B.mass.longer));
end
if B.standoff > 0
    note('standoff', '', 'info', B.standoff);
end
switch B.mount.pins.state
    case 'carry'
        note('pins', '', 'info', B.mount.pins.d, B.mount.pins.l);
    case 'none'
        note('no_pins', '', 'warning');
end
if ~B.drawn.known
    note('not_drawn', '', 'info');
end
if B.coupling.flange_mm > 0
    if B.coupling.overhang.held
        note('flange_box', 'overhang_mm', 'info', B.coupling.flange_mm, B.coupling.overhang.in);
    elseif B.coupling.overhang.given
        note('flange_given', 'overhang_mm', 'info', B.coupling.flange_mm, B.coupling.overhang.far);
    else
        note('flange', '', 'info', B.coupling.flange_mm);
    end
end

    function note(code, field, severity, varargin)
        t = words(['agb_' code], varargin{:});
        do = gbd.calc.shared.say(['agb_' code '_do']);
        F(end + 1) = gbd.calc.warn(['agb_' code], field, severity, t, do);
    end
end

function t = common(W, a, b)
% The last shaft that both accessories a and b hang on, as words.
[p, q] = deal(chain(a), chain(b));
last = p(find(ismember(p, q), 1));
if last == 1
    t = gbd.calc.shared.say('agb_on_drive');
elseif W.shafts(last).acc == 0
    t = gbd.calc.shared.say('agb_on_idler');
elseif W.shafts(last).acc == a
    t = gbd.calc.shared.say('agb_on_governor');
elseif W.shafts(last).acc == b
    t = gbd.calc.shared.say('agb_on_overspeed');
else
    t = gbd.calc.shared.say('agb_on_other');
end

    function s = chain(k)
        % The shafts from accessory k to the take-off.
        s = find([W.shafts.acc] == k, 1);
        while s(end) ~= 1
            g = find([W.gears.shaft] == s(end) & [W.gears.parent] > 0, 1);
            s(end + 1) = W.gears(W.gears(g).parent).shaft; %#ok<AGROW>
        end
    end
end

function B = reducerFails(B)
% The message when the reducer cannot drive the box, with the design that could.
bad = B.coupling.checks(find(~[B.coupling.checks.pass], 1));
why = gbd.agb.reducerText(bad);
if ~isempty(B.coupling.next)
    B = say(B, 'agb_msg_reducer_next', why, B.coupling.next.mass_kg, B.coupling.next.dm_kg);
elseif strcmp(B.coupling.next_why, 'overhang')
    B = say(B, 'agb_msg_reducer_overhang', why, B.coupling.overhang.ask);
else
    B = say(B, ['agb_msg_reducer_' B.coupling.next_why], why);
end
end

function E = entries(B, res, in)
% The calculation steps in their order.
rec = gbd.trace.Recorder();
for f = {@gbd.agb.entries.accessories, @gbd.agb.entries.takeoff, @gbd.agb.entries.speeds, ...
        @gbd.agb.entries.gears, @gbd.agb.entries.necks, @gbd.agb.entries.shafts, @gbd.agb.entries.pads, ...
        @gbd.agb.entries.mass, @gbd.agb.entries.mount, @gbd.agb.entries.slip, @gbd.agb.entries.pins, @gbd.agb.entries.reducer, ...
        @gbd.agb.entries.select}
    e = f{1}(B, res, in);
    if ~isempty(e)                          % pins only where they carry
        rec.add(e);
    end
end
E = rec.entries();
end
