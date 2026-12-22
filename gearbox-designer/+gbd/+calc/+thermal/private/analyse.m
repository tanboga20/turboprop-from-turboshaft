function A = analyse(M, in)
%ANALYSE The temperatures of the page at every operating point and what they act on.
%   A = analyse(M, in) for M of gbd.calc.thermal.readTables without a fault in its network and
%   the inputs in. A has the fields
%     steady      struct array of gbd.therm.operate, the operating points held until all is
%                 warm: state, name {tr, en}, node, mid, lo, hi, flow, losses
%     start       the cold start, with the middle coefficients; startBad the same with those
%                 worst for the tightest bearing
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
%     scuff       per gear pair: k, name, f (gbd.therm.flash), flash with a full oil film [K],
%                 the contact temperatures mid (that film, middle coefficients) and hi (a thin
%                 film, bad corner), limit [°C], risk of the two, node, when; at the point where
%                 it is worst
%     heat        a struct with a field per check of a temperature: name, mid, lo, hi, limit,
%                 node, when of the place nearest to its limit, [] for none
%     oil         gbd.therm.oilLimits with the limits the user gave in their place
%     gain        how much half as much oil again cools each node [K], at the first point
%     follow      how much each node follows a change of the oil temperature at the inlet [K/K]
%     w           flow times specific heat of all the oil at the first point [W/K]
%     toOil       the share of the heat the oil takes to the cooler, at the first point
%     turning     a function of start or startBad: the speed at its times, a share of the full one
%     balance, converged   the largest error of the heat balance [%]; false when an
%                 iteration did not end

n = numel(M.N.id);
E = gbd.calc.thermal.expansions(M, struct('class', char(in.brg_class), 'liner', in.liner_mm, 'liner_pm', in.liner_pm, ...
    'held', strcmp(char(in.ring_held), 'yes'), 'room', in.room_mm));
W = [zeros(n, 0), cat(2, E.worst)];
owner = zeros(1, 0);
for k = 1:numel(E)
    owner = [owner, repmat(k, 1, size(E(k).worst, 2))]; %#ok<AGROW>
end
sense = [E.sense];

% ---- the operating points
make = @(op, K) gbd.calc.thermal.network(M, op, K);
base = struct('flows', struct('oil', char(in.thermal_oil)), 'T_ref', in.Tref_C, 'T_feed', in.Tin_C, 'T_air', in.Tair_C, ...
    'T_engine', in.Teng_C, 'flow', in.flow_pct / 100);
x = struct('T_cold', in.Tcold_C, 'T_ok', in.Tok_C, 't_warm', 60 * in.twarm_min, 't_end', 60 * in.twarm_min + 3000, ...
    'range', true, 'K', struct(), 'fixed', {{}}, 'read', @(T) T * W);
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
op = base;
[op.f_T, op.f_n] = deal(in.top_pct / 100, 1);
start = gbd.therm.operate('start', make, op, x, idle);

% ---- the rows of temperatures: the middle ones, and those of the bad corners
T_mid = [cat(2, steady.mid).'; start.T];
tag = [struct('state', {steady.state}, 't', NaN), struct('state', 'start', 't', num2cell(start.t.'))];
turning = @(s) (s.t > 0 & s.t < s.t_takeoff) * idle.f_n + (s.t >= s.t_takeoff);     % the speed of a cold start
f_mid = [vertcat(points{:, 3}); turning(start)];

% the coefficients worst for the bearing that loses most of its clearance, for the cold start
plays = find(strcmp({E.kind}, 'play'));
worst = struct('left', Inf, 'K', []);
for k = plays
    j = find(owner == k, 1);
    r = E(k).at(steady(1).extra.T_hi(j, :), points{1, 3});
    left = -r.needed;
    if ~any(isnan(E(k).S0))
        left = 1 - r.needed / E(k).S0(1);
    end
    if left < worst.left
        worst = struct('left', left, 'K', steady(1).extra.K_hi(j));
    end
end
startBad = [];
if ~isempty(worst.K)
    y = x;
    y.K = worst.K;
    startBad = gbd.therm.operate('start', make, op, y, idle);
end

% ---- clearances, fits, backlash, shafts
held = strcmp(char(in.ring_held), 'yes');
item = struct('kind', {}, 'k', {}, 'name', {}, 'mid', {}, 'bad', {}, 'when', {}, 'whenMid', {}, 'state', {}, 'node', {}, ...
    'needed', {}, 'left', {}, 'spare', {}, 'range', {}, 'at', {}, 'S0', {});
bias = gbd.therm.bias();
planetary = ismember(M.group, {'gear', 'ring'}) & startsWith(M.part, {'sun', 'planet', 'ring'});
other = struct('hi', 'lo', 'lo', 'hi');
for k = 1:numel(E)
    e = E(k);
    [T_bad, f_bad] = deal(zeros(0, n), zeros(0, 1));
    [T_good, f_good] = deal(start.T, turning(start));
    tagBad = tag([]);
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
    if ~isempty(startBad)
        T_bad = [T_bad; startBad.T]; %#ok<AGROW>
        f_bad = [f_bad; turning(startBad)]; %#ok<AGROW>
        tagBad = [tagBad, struct('state', 'start', 't', num2cell(startBad.t.'))]; %#ok<AGROW>
    end
    T = [T_mid; T_bad];
    tags = [tag, tagBad];
    q = struct('kind', e.kind, 'k', e.k, 'name', {e.name}, 'mid', [], 'bad', [], 'when', {{}}, 'whenMid', {{}}, 'state', '', ...
        'node', NaN, 'needed', NaN, 'left', NaN, 'spare', NaN, 'range', [NaN NaN], 'at', e.at, 'S0', e.S0);
    name = e.name;                          % in the sentences
    if strcmp(e.kind, 'seat')
        name = gbd.calc.shared.say('thermal_liner_name', name);
    end
    q.mid = gbd.therm.verdict(e.kind, e.at(T_mid, f_mid), name, e.limit);
    r = e.at(T, [f_mid; f_bad]);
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
        q.left = q.bad.value / e.S0(1);
    elseif strcmp(e.kind, 'backlash')
        q.left = q.bad.value / q.bad.terms(1).value;
    end
    item = [item, q]; %#ok<AGROW>
end

% ---- scuffing
oil = gbd.therm.oilLimits(char(in.thermal_oil));
if ~isempty(in.Toil_C)
    oil.T_use = in.Toil_C;
end
if ~isempty(in.Tscuff_C)
    oil.T_scuff = in.Tscuff_C;
end
scuff = struct('k', {}, 'name', {}, 'f', {}, 'flash', {}, 'mid', {}, 'lo', {}, 'hi', {}, 'limit', {}, 'risk', {}, 'node', {}, 'when', {});
SPREAD = 0.15;                              % of the scuffing temperature (AGMA 925-A03)
limit = oil.T_scuff * (1 - 1.2816 * SPREAD);  % 10 % of a normal distribution lie below it
for k = 1:numel(M.pairs)
    p = M.pairs(k);
    best = [];
    for j = 1:numel(steady)
        s = steady(j);
        g = struct('z1', p.z1, 'z2', p.z2, 'mn', p.mn_mm, 'alpha_n', p.alphan_deg, 'beta', p.beta_deg, 'b', p.b_mm, ...
            'x1', p.x1, 'x2', p.x2, 'internal', strcmp(p.kind, 'ring'), 'da1', p.da1_mm, 'da2', p.da2_mm, 'K', p.K, ...
            'relief', strcmp(char(in.tip_relief), 'yes'), ...
            'driver', 1 + (strcmp(p.kind, 'sun') && startsWith(M.part{p.g1}, 'planet')));
        g.da1(isnan(g.da1)) = [];
        g.da2(isnan(g.da2)) = [];
        T_oil = mean(s.mid(ismember(s.node, {'feed', 'sump'})));
        f = gbd.therm.flash(g, points{j, 2} * p.T1_Nm, points{j, 3} * p.n1_rpm, in.Ra_um, ...
            gbd.calc.shared.oil(char(in.thermal_oil), T_oil).eta);
        t = [p.t1, p.t2];
        [hi, h] = max(s.hi(t));
        c = struct('k', k, 'name', {p.name}, 'f', f, 'flash', f.T_film, 'mid', max(s.mid(t)) + f.T_film, 'lo', max(s.lo(t)) + f.T_film, 'hi', hi + f.T, 'limit', limit, ...
            'risk', [NaN NaN], 'node', t(h), 'when', {whenOf(struct('state', s.state, 't', NaN), in)});
        c.risk = erfc((oil.T_scuff - [c.mid, c.hi]) / (SPREAD * oil.T_scuff) / sqrt(2)) / 2;
        if isempty(best) || c.hi > best.hi
            best = c;
        end
    end
    scuff(end + 1) = best; %#ok<AGROW>
end

% ---- the temperatures against the limits of the materials
heat = struct();
most = struct('gear', in.Tgear_C, 'shaft', in.Tgear_C, 'ring', in.Tring_C, 'bearing', in.Tbrg_C, 'case', in.Tcase_C, ...
    'oil', oil.T_use);
check = {'gear_temper', {'gear', 'shaft', 'ring'}; 'bearing_temp', {'bearing'}; 'housing_age', {'case'}; 'oil_limit', {'oil'}};
for k = 1:size(check, 1)
    q = [];
    for node = reshape(find(ismember(M.group, check{k, 2})), 1, [])
        lim = most.(M.group{node});
        more = bias.planet_bearing * startsWith(M.part{node}, 'planet_rollers');
        for s = steady
            q = nearer(q, struct('name', {M.label(node, :)}, 'mid', s.mid(node) + more, 'lo', s.lo(node) + more, ...
                'hi', s.hi(node) + more, 'limit', lim, ...
                'node', node, 'when', {whenOf(struct('state', s.state, 't', NaN), in)}));
        end
        [T, j] = max(start.T(:, node));
        q = nearer(q, struct('name', {M.label(node, :)}, 'mid', T + more, 'lo', T + more, 'hi', T + more, ...
            'limit', lim, 'node', node, ...
            'when', {whenOf(struct('state', 'start', 't', start.t(j)), in)}));
    end
    heat.(check{k, 1}) = q;
end
heat.scuffing = [];
for q = scuff
    heat.scuffing = nearer(heat.scuffing, rmfield(q, {'k', 'f', 'flash', 'risk'}));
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
A = struct('steady', steady, 'start', start, 'startBad', startBad, 'item', {item}, 'scuff', {scuff}, 'heat', heat, 'oil', oil, ...
    'gain', gain, 'follow', follow, 'w', points{1, 4} * sum(M.N.stream.c(strcmp(M.N.id(M.N.stream.to), 'feed'))), 'toOil', back / steady(1).losses.P_loss, 'balance', max([steady.balance_pct]), ...
    'converged', all([steady.converged]), 'limit', limit, 'turning', turning);
end

function q = nearer(q, new)
% Of two temperatures the one nearer to its limit, or farther over it.
if isempty(q) || isnan(new.hi) || new.hi - new.limit > q.hi - q.limit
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
