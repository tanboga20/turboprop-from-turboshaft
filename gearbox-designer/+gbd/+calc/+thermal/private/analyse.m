function A = analyse(M, in, only)
%ANALYSE The temperatures of the page at every operating point and what they act on.
%   A = analyse(M, in) for M of gbd.calc.thermal.readTables without a fault in its network and
%   the inputs in. A has the fields
%     steady      struct array of gbd.therm.operate, the operating points held until all is
%                 warm: state, name {tr, en}, node, mid, lo, hi, flow, losses
%     start       the cold start, with the middle coefficients; startBad the same with those
%                 worst for the tightest bearing. The items are judged in a third one too, with
%                 those worst for the loosest inner ring
%     item        what gbd.calc.thermal.expansions lists, with the verdicts mid (middle
%                 coefficients) and bad (with the bad corners) of gbd.therm.verdict, when and
%                 whenMid {tr, en} (at which moment), state ('pass', 'finding', 'unsure',
%                 'not_evaluated'), node (the one to measure), needed (of a bearing: the
%                 clearance taken away [µm]), left (share of the clearance that is left, NaN
%                 when not known), spare (its distance from the limit, for the order) and range,
%                 the smallest and largest value with the coefficients at their two ends. The
%                 gears of a planetary stage came out too hot in the comparison with a
%                 measurement. Where a colder one makes a result worse, bad takes it colder by
%                 gbd.therm.colder
%     scuff       per gear pair: k, name, f (gbd.therm.flash), the contact temperatures mid
%                 (middle coefficients), lo, hi (bad corner) and most (below); mean and limit, the
%                 limits [°C] for mid and hi; risk at mid and hi, state (gbd.therm.scuff), node,
%                 when; at the point where it is worst; mesh, T_oil, T_teeth and T_S for
%                 gbd.calc.film.changes
%     heat        a struct with a field per check of a material's temperature: name, mid, lo, hi,
%                 most, limit, node, when of the place nearest to its limit, [] for none
%     hot, most   the number of the operating point with the hottest metal, and per node the
%                 temperature that 95 of 100 calculations with random coefficients stay below at
%                 this point (gbd.therm.draws). The field most of a contact or a check is the
%                 same for it, NaN where it is worst at another moment
%     oil         gbd.therm.oilLimits with the limits the user gave in their place
%     gain        how much half as much oil again cools each node [K], at the first point
%     follow      how much each node follows a change of the oil temperature at the inlet [K/K]
%     w           flow times specific heat of all the oil at the first point [W/K]
%     toOil       the share of the heat the oil takes to the cooler, at the first point
%     turning     a function of start or startBad: the speed at its times, a share of the full one
%     balance, converged   the largest error of the heat balance [%]; false when an
%                 iteration did not end
%   A = analyse(M, in, 'teeth') stops at the teeth: A has the field scuff alone, without its most.
%   A = analyse(M, in, 'play') is what playOf needs: steady, the bearings in item, top, and cold: the
%   temperatures of the cold start, {with the middle coefficients, with the worst ones}.
%   A = analyse(M, in, 'hot') has the field top alone, per node its highest temperature [°C] with the
%   middle and with the worst coefficients.

if nargin < 3
    only = '';
end
teethOnly = strcmp(only, 'teeth');
playOnly = strcmp(only, 'play');
hotOnly = strcmp(only, 'hot');

n = numel(M.N.id);
read = [];                                  % the teeth need the temperatures alone
if ~teethOnly && ~hotOnly
    E = gbd.calc.thermal.expansions(M, struct('class', char(in.brg_class), 'liner', in.liner_mm, ...
        'liner_pm', in.liner_pm, 'held', strcmp(char(in.ring_held), 'yes'), 'room', in.room_mm, ...
        'metals', gbd.calc.thermal.metals(in)));
    if playOnly
        E = E(ismember({E.kind}, {'play', 'inner_fit'}));
    end
    W = [zeros(n, 0), cat(2, E.worst)];
    owner = zeros(1, 0);
    for k = 1:numel(E)
        owner = [owner, repmat(k, 1, size(E(k).worst, 2))]; %#ok<AGROW>
    end
    sense = [E.sense];
    read = @(T) T * W;
end

% ---- the operating points
make = @(op, K) gbd.calc.thermal.network(M, op, K);
network = {M.N, M.Q, M.part, M.spot, {M.bearings.type}, {M.bearings.nw}, M.pairs, M.engine, M.label};  % all that make reads
base = running(in);
x = struct('T_cold', in.Tcold_C, 'T_ok', in.Tok_C, 't_warm', 60 * in.twarm_min, 't_end', 60 * in.twarm_min + 3000, ...
    'range', true, 'K', struct(), 'fixed', {{}}, 'read', read);
idle = struct('f_T', in.idleT_pct / 100, 'f_n', in.idlen_pct / 100, 'flow', ...
    base.flow * min(1, in.margin * in.idlen_pct / 100));
points = {'takeoff', in.top_pct / 100, 1, base.flow; 'continuous', 1, 1, base.flow};
if ~isempty(in.cruise_pct)
    points(end + 1, :) = {'cruise', in.cruise_pct / 100, 1, base.flow};
end
points(end + 1, :) = {'idle', idle.f_T, idle.f_n, idle.flow};
steady = [];
for k = 1:size(points, 1)
    op = base;
    [state, op.f_T, op.f_n, op.flow] = points{k, :};
    s = gbd.therm.operate('steady', make, op, x);
    [s.state, s.name] = deal(state, gbd.calc.shared.say(['therm_state_' state]));
    steady = [steady, s]; %#ok<AGROW>
end
metal = ismember(M.group, {'gear', 'ring', 'bearing', 'shaft', 'case'});
[~, hot] = max(arrayfun(@(s) max(s.mid(metal)), steady));
op = base;
[op.f_T, op.f_n, op.flow] = deal(points{hot, 2:4});
drawn = [];
if isempty(only)
    drawn = gbd.calc.shared.remember('therm_draws', {network, op}, @() gbd.therm.draws(make(op, struct())));
end

% ---- scuffing, judged as on the pages of the oil film and of the special cases (gbd.therm.scuff)
oil = gbd.therm.oilLimits(char(in.thermal_oil));
if ~isempty(in.Toil_C)
    oil.T_use = in.Toil_C;
end
if ~isempty(in.Tscuff_C)
    oil.T_scuff = in.Tscuff_C;
end
scuff = struct('k', {}, 'name', {}, 'f', {}, 'mid', {}, 'lo', {}, 'hi', {}, 'most', {}, 'limit', {}, 'mean', {}, 'risk', {}, ...
    'state', {}, 'node', {}, 'when', {}, 'mesh', {}, 'T_oil', {}, 'T_teeth', {}, 'T_S', {});
for k = 1:numel(M.pairs) * ~(playOnly || hotOnly)
    p = M.pairs(k);
    best = [];
    for j = 1:numel(steady)
        s = steady(j);
        g = struct('z1', p.z1, 'z2', p.z2, 'mn', p.mn_mm, 'alpha_n', p.alphan_deg, 'beta', p.beta_deg, 'b', p.b_mm, ...
            'x1', p.x1, 'x2', p.x2, 'internal', strcmp(p.kind, 'ring'), 'da1', p.da1_mm, 'da2', p.da2_mm, 'K', p.K, ...
            'relief', strcmp(char(in.tip_relief), 'yes'), ...
            'driver', 1 + (strcmp(p.kind, 'sun') && startsWith(M.part{p.g1}, 'planet')), ...
            'T1', points{j, 2} * p.T1_Nm, 'n1', points{j, 3} * p.n1_rpm, 'Ra', in.Ra_um);
        g.da1(isnan(g.da1)) = [];
        g.da2(isnan(g.da2)) = [];
        T_oil = mean(s.mid(ismember(s.node, {'feed', 'sump'})));
        f = gbd.therm.flash(g, g.T1, g.n1, g.Ra, gbd.calc.shared.oil(char(in.thermal_oil), T_oil).eta);
        t = [p.t1, p.t2];
        [hi, h] = max(s.hi(t));
        q = gbd.therm.scuff(f.T, [max(s.mid(t)), hi], oil.T_scuff);
        c = struct('k', k, 'name', {p.name}, 'f', f, 'mid', q.contact(1), 'lo', max(s.lo(t)) + f.T, 'hi', q.contact(2), ...
            'most', NaN, 'limit', q.low, 'mean', q.mean, 'risk', q.risk, 'state', q.state, 'node', t(h), ...
            'when', {whenOf(struct('state', s.state, 't', NaN), in)}, 'mesh', g, 'T_oil', T_oil, ...
            'T_teeth', [max(s.mid(t)), hi], 'T_S', oil.T_scuff);
        if j == hot && ~isempty(drawn)
            c.most = most(max(drawn(:, t), [], 2)) + f.T;
        end
        if isempty(best) || c.hi > best.hi
            best = c;
        end
    end
    scuff(end + 1) = best; %#ok<AGROW>
end

if teethOnly
    A = struct('scuff', {scuff});
    return
end

% ---- the cold start
op = base;
[op.f_T, op.f_n] = deal(in.top_pct / 100, 1);
plain = rmfield(x, 'read');
cold = @(K) gbd.calc.shared.remember('therm_start', {network, op, plain, K, idle}, ...
    @() gbd.therm.operate('start', make, op, setfield(plain, 'K', K), idle));
start = cold(x.K);

% ---- of each node the highest temperature, with the middle and the worst coefficients
bias = gbd.therm.bias();
more = bias.planet_bearing * startsWith(M.part, 'planet_rollers');
top = [max([steady.mid, start.T.'], [], 2), max([steady.hi, start.T.'], [], 2)] + more(:);
top(~ismember(M.group, {'gear', 'shaft', 'ring', 'bearing', 'case', 'oil'}), :) = NaN;
if hotOnly
    A = struct('top', top);
    return
end

% ---- the rows of temperatures: the middle ones, and those of the bad corners
T_mid = [cat(2, steady.mid).'; start.T];
tag = [struct('state', {steady.state}, 't', NaN), struct('state', 'start', 't', num2cell(start.t.'))];
turning = @(s) (s.t > 0 & s.t < s.t_takeoff) * idle.f_n + (s.t >= s.t_takeoff);     % the speed of a cold start
f_mid = [vertcat(points{:, 3}); turning(start)];

% The cold start with the coefficients worst for the clearances, and with those worst for the seats of
% the inner rings: a hot ring takes clearance and leaves its shaft. What is worst in steady running
% is not worst here: oil that cools a warm bearing warms a cold one.
bad = struct('play', [], 'inner_fit', []);
E1 = find(ismember({E.kind}, fieldnames(bad)));
[at, left] = deal(ones(size(E1)), nan(size(E1)));       % the worst moment of each, and what is left then [µm]
w = zeros(n, numel(E1));                    % how a kelvin more in each node changes that
rest = struct('play', zeros(1, numel(E)), 'inner_fit', zeros(1, numel(E)));    % see below [µm]
for i = 1:numel(E1)
    e = E(E1(i));
    [left(i), at(i)] = min(leftOf(e, start.T, turning(start)));
    on = find(any(e.worst, 2));
    T = start.T(at(i), :) + [zeros(1, n); double(on == 1:n)];
    f = turning(start);
    y = leftOf(e, T, repmat(f(at(i)), numel(on) + 1, 1));
    w(on, i) = y(2:end) - y(1);
end
if any(~isnan(left))
    ids = steady(1).extra.ids;
    [lo, hi] = gbd.calc.shared.remember('therm_influence', {network, op, plain, idle, w, at}, @() gbd.therm.influence( ...
        struct('t', start.t, 'T', start.T, 'steps', {start.extra}), w, at, ids, x.K));
    own = sum(min(0, min(lo, hi)), 1);      % about what the bad corner of each takes from it
    left = left + own;
    for kind = reshape(fieldnames(bad), 1, [])
        i = find(strcmp({E(E1).kind}, kind{1}) & ~isnan(left));
        S0 = ones(size(i));                 % the clearance is judged by the share that is left of it
        if strcmp(kind{1}, 'play')
            S0 = arrayfun(@(e) max([1, e.S0(1)]), E(E1(i)));
        end
        [~, order] = sort(left(i) ./ S0);
        if ~isempty(i)
            [K, side] = cornerOf(x.K, ids, -lo(:, i(order)), -hi(:, i(order)));
            bad.(kind{1}) = cold(K);
            % what the ends that are not the worst ones of a bearing would take from it as well
            rest.(kind{1})(E1(i)) = own(i) - (side(:) == 1).' * lo(:, i) - (side(:) == 2).' * hi(:, i);
        end
    end
end
start.extra = [];                           % the networks of the steps have done their work
marches = [bad.play, bad.inner_fit];        % one of each kind, or none
kinds = fieldnames(bad);
kinds = kinds(~structfun(@isempty, bad));
for i = 1:numel(marches)
    marches(i).extra = rest.(kinds{i});
end
startBad = marches(1:double(~isempty(bad.play)));
colds = {start.T, start.T};                  % the cold start with the middle coefficients, with the worst ones
if ~isempty(marches)
    colds{2} = vertcat(start.T, marches.T);
end

% ---- clearances, fits, backlash, shafts
held = strcmp(char(in.ring_held), 'yes');
item = struct('kind', {}, 'k', {}, 'name', {}, 'mid', {}, 'bad', {}, 'when', {}, 'whenMid', {}, 'state', {}, 'node', {}, ...
    'needed', {}, 'least', {}, 'most', {}, 'left', {}, 'spare', {}, 'range', {}, 'at', {}, 'S0', {});
planetary = ismember(M.group, {'gear', 'ring'}) & startsWith(M.part, {'sun', 'planet', 'ring'});
other = struct('hi', 'lo', 'lo', 'hi');
for k = 1:numel(E)
    e = E(k);
    [T_bad, f_bad] = deal(zeros(0, n), zeros(0, 1));
    [T_good, f_good] = deal(start.T, turning(start));
    tagBad = tag([]);
    more_um = zeros(numel(f_mid) + numel(steady) * nnz(owner == k), 1);
    for i = 1:numel(steady)
        s = steady(i);
        for j = find(owner == k)
            T_bad(end + 1, :) = gbd.therm.colder(s.extra.(['T_' sense{j}])(j, :), planetary, W(:, j), sense{j}, points{i, 2}); %#ok<AGROW>
            f_bad(end + 1, 1) = points{i, 3}; %#ok<AGROW>
            T_good(end + 1, :) = s.extra.(['T_' other.(sense{j})])(j, :); %#ok<AGROW>
            f_good(end + 1, 1) = points{i, 3}; %#ok<AGROW>
            tagBad(end + 1) = struct('state', s.state, 't', NaN); %#ok<AGROW>
        end
    end
    for s = marches
        T_bad = [T_bad; s.T]; %#ok<AGROW>
        f_bad = [f_bad; turning(s)]; %#ok<AGROW>
        more_um = [more_um; repmat(s.extra(k), numel(s.t), 1)]; %#ok<AGROW>
        tagBad = [tagBad, struct('state', 'start', 't', num2cell(s.t.'))]; %#ok<AGROW>
    end
    T = [T_mid; T_bad];
    tags = [tag, tagBad];
    q = struct('kind', e.kind, 'k', e.k, 'name', {e.name}, 'mid', [], 'bad', [], 'when', {{}}, 'whenMid', {{}}, 'state', '', ...
        'node', NaN, 'needed', NaN, 'least', [], 'most', [], 'left', NaN, 'spare', NaN, 'range', [NaN NaN], 'at', e.at, 'S0', e.S0);
    name = e.name;                          % in the sentences
    if strcmp(e.kind, 'seat')
        name = gbd.calc.shared.say('thermal_liner_name', name);
    end
    q.mid = gbd.therm.verdict(e.kind, e.at(T_mid, f_mid), name, e.limit);
    r = e.at(T, [f_mid; f_bad]);
    if strcmp(e.kind, 'play')
        [r.needed, r.c_min] = deal(r.needed - more_um, r.c_min + more_um);
    elseif strcmp(e.kind, 'inner_fit')
        r.inner.I(:, 1) = r.inner.I(:, 1) + more_um;
    end
    q.bad = gbd.therm.verdict(e.kind, r, name, e.limit);
    q.when = whenOf(tags(max(1, q.bad.at)), in);
    q.whenMid = whenOf(tag(max(1, q.mid.at)), in);
    q.state = q.bad.state;
    good = gbd.therm.verdict(e.kind, e.at(T_good, f_good), name, e.limit);
    if strcmp(e.kind, 'float')              % a shaft that moves both ways: both ends are bad ones
        good = q.mid;
    end
    q.range = sort([q.bad.value, good.value]);
    if strcmp(e.kind, 'outer_fit') && held && ~isnan(q.bad.value)
        q.state = 'pass';
    elseif strcmp(q.bad.state, 'finding') && ~strcmp(q.mid.state, 'finding')
        q.state = 'unsure';
    end
    % measure the node that moves this result most away from the middle
    w = e.worst(:, 1).' .* (T(max(1, q.bad.at), :) - T_mid(max(1, q.mid.at), :));
    [~, q.node] = max(abs(w));
    q.spare = q.bad.value - q.bad.limit;
    if any(strcmp(e.kind, {'outer_fit', 'float'}))
        q.spare = -q.spare;
    end
    if strcmp(e.kind, 'play')
        q.needed = max(r.needed);
        i = 1:numel(steady);
        run = e.at(T_mid(i, :), f_mid(i));
        [q.least, q.most] = deal(run.c_min, run.c_max);  % the tightest and the loosest one while it runs
        q.left = q.bad.value / e.S0(1);
    elseif strcmp(e.kind, 'backlash')
        q.left = q.bad.value / q.bad.terms(1).value;
    end
    item = [item, q]; %#ok<AGROW>
end

if playOnly
    A = struct('steady', steady, 'item', {item}, 'top', top, 'cold', {colds});
    return
end

% ---- the temperatures against the limits of the materials
heat = struct();
highest = gbd.calc.thermal.nodeLimits(M, in, oil.T_use);
check = {'gear_temper', {'gear', 'shaft', 'ring'}; 'bearing_temp', {'bearing'}; 'housing_age', {'case'}; 'oil_limit', {'oil'}};
for k = 1:size(check, 1)
    q = [];
    for node = reshape(find(ismember(M.group, check{k, 2})), 1, [])
        lim = highest(node);
        for j = 1:numel(steady)
            s = steady(j);
            T = NaN;
            if j == hot
                T = most(drawn(:, node)) + more(node);
            end
            q = nearer(q, struct('name', {M.label(node, :)}, 'mid', s.mid(node) + more(node), 'lo', ...
                s.lo(node) + more(node), 'hi', s.hi(node) + more(node), 'most', T, 'limit', lim, 'node', node, ...
                'when', struct('state', s.state, 't', NaN)));
        end
        [T, j] = max(start.T(:, node));
        T = T + more(node);
        q = nearer(q, struct('name', {M.label(node, :)}, 'mid', T, 'lo', T, 'hi', T, 'most', NaN, ...
            'limit', lim, 'node', node, 'when', struct('state', 'start', 't', start.t(j))));
    end
    if ~isempty(q)
        q.when = whenOf(q.when, in);
    end
    heat.(check{k, 1}) = q;
end
% ---- what more oil would do
op = base;
[op.f_T, op.f_n, op.flow] = deal(points{1, 2:3}, 1.5 * points{1, 4});
[~, more] = make(op, struct());
gain = steady(1).mid - more.solution.T;
[op.flow, op.T_feed] = deal(points{1, 4}, in.Tin_C - 10);
[~, more] = make(op, struct());
follow = (steady(1).mid - more.solution.T) / 10;

f = steady(1).flow;
back = sum([f(strcmp({f.kind}, 'return')).W]);
A = struct('steady', steady, 'start', start, 'startBad', startBad, 'item', {item}, 'scuff', {scuff}, 'heat', heat, 'limit', highest, 'top', top, 'cold', {colds}, 'hot', hot, 'most', most(drawn).', 'oil', oil, ...
    'gain', gain, 'follow', follow, 'w', points{1, 4} * sum(M.N.stream.c(strcmp(M.N.id(M.N.stream.to), 'feed'))), 'toOil', back / steady(1).losses.P_loss, 'balance', max([steady.balance_pct]), ...
    'converged', all([steady.converged]), 'turning', turning);
end

function y = leftOf(e, T, f)
% What is left of the clearance of a bearing, or of the interference of its inner ring [µm]: the item
% e of gbd.calc.thermal.expansions at the temperatures T, a row per case, and the speeds f.
r = e.at(T, f);
if strcmp(e.kind, 'inner_fit')
    y = r.inner.I(:, 1);
else
    y = max([0, e.S0(1)]) - r.needed;       % 0 where the clearance is not known
end
end

function [K, which] = cornerOf(K, ids, lo, hi)
% The coefficients K with those of ids at the ends worst for the first result, the most critical
% one. lo and hi: how much worse each result (a column) gets with a coefficient (a row) at that end. One
% that does less than a thousandth of the strongest one there takes the end worst for the next
% result: at the bad corner such a coefficient can matter more than with the middle ones. which: 1
% for the low end of a coefficient, 2 for the high one, 0 where it stays.
c = gbd.therm.coef();
[~, rows] = ismember(ids, cellstr(c.id));
ends = [c.lo(rows), c.hi(rows)];
[open, which] = deal(true(size(rows)), zeros(size(rows)));
for j = 1:size(lo, 2)
    [push, side] = max([lo(:, j), hi(:, j)], [], 2);
    for i = find(open & push > 1e-3 * max(push)).'
        K.(ids{i}) = ends(i, side(i));
        [open(i), which(i)] = deal(false, side(i));
    end
end
end

function x = most(X)
% Per column, the value that 95 of 100 rows do not exceed.
X = sort(X, 1);
x = X(ceil(0.95 * size(X, 1)), :);
end

function q = nearer(q, new)
% Of two temperatures the one nearer to its limit, or farther over it; of equal ones the first.
if isempty(q) || isnan(new.hi) || new.hi - new.limit > q.hi - q.limit + 1e-9
    q = new;
end
end

function t = whenOf(tag, in)
% The moment of a row of temperatures in words.
if ~strcmp(tag.state, 'start')
    t = gbd.calc.shared.say(['thermal_when_' tag.state]);
elseif tag.t == 0
    t = gbd.calc.shared.say('thermal_when_soak', in.Tcold_C);
elseif tag.t <= 60 * in.twarm_min
    t = gbd.calc.shared.say('thermal_when_warming', ceil(tag.t / 60));
elseif tag.t < 60 * in.twarm_min + 120
    t = gbd.calc.shared.say('thermal_when_start_s', round(tag.t - 60 * in.twarm_min));
else
    t = gbd.calc.shared.say('thermal_when_start', round(tag.t / 60 - in.twarm_min));
end
end
