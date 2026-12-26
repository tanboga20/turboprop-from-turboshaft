function s = operate(what, make, op, x, idle)
%OPERATE The temperatures of a gearbox in steady running, at rest in the cold or in a cold start.
%   s = gbd.therm.operate('steady', make, op, x)
%   s = gbd.therm.operate('soak', make, op, x)
%   s = gbd.therm.operate('start', make, op, x, idle)
%     make   a function [N, info] = make(op, K) that gives the network at an operating point
%            with the coefficients K, as gbd.therm.designNetwork does: info with solution,
%            losses, T_loss, converged and node (id, label_tr, label_en)
%     op     the operating point: f_T, f_n, flow, T_feed, T_air, T_engine and flows.oil
%     idle   f_T, f_n and flow of the idle before the take-off
%     x      T_cold, T_ok, t_warm, t_end, range and K as gbd.therm.states takes them; and
%              fixed   coefficients that have no range here, a cellstr
%              read    optional: a function y = read(T) that turns temperatures (a row per
%                      case, a column per node) into further numbers. A steady point then has
%                      the field extra: mid, lo, hi, a column each, and T_lo and T_hi, the
%                      temperatures at the bad corner of each number, a row per number
%   s has the fields op to T, t_takeoff of gbd.therm.states. How each point is calculated
%   stands there.

if ~isfield(x, 'fixed')
    x.fixed = {};
end
if ~isfield(x, 'read')
    x.read = [];
end
switch what
    case 'steady'
        s = steady(make, op, x);
    case 'soak'
        s = atRest(make, op, x);
    case 'start'
        s = coldStart(make, op, x, idle);
    otherwise
        error('gbd:therm:operate', 'Unknown kind of operating point: %s.', char(what));
end
end

function s = steady(make, op, x)
% An operating point held until nothing changes, with the range of every temperature.
[N, info] = make(op, x.K);
s = resultOf(info, op, info.solution);
s.extra = [];
if ~x.range
    return
end
T = gbd.therm.coef();
used = unique(N.link.coef(~cellfun(@isempty, N.link.coef) & N.link.A > 0));
used = [used; {'jet_flank'; 'jet_catch'; 'bearing_catch'; 'ball_drag'}];
ids = cellstr(T.id);
ids = ids(ismember(ids, used) & ~ismember(ids, [reshape(x.fixed, 1, []), fieldnames(x.K).']));
n = numel(N.id);
read = @(T) T;
if ~isempty(x.read)
    read = @(T) [T, x.read(T)];
end
c = gbd.therm.corner(N, ids, read, x.K);
[s.lo, s.hi] = deal(c.lo(1:n).', c.hi(1:n).');
if ~isempty(x.read)
    more = n + 1:numel(c.mid);
    s.extra = struct('mid', c.mid(more).', 'lo', c.lo(more).', 'hi', c.hi(more).', 'T_lo', c.all_lo(more, 1:n), ...
        'T_hi', c.all_hi(more, 1:n), 'K_lo', c.K_lo(more), 'K_hi', c.K_hi(more), 'ids', {c.ids}, ...
        'effect', max(abs(c.at_lo(:, more)), abs(c.at_hi(:, more))));
end
end

function s = atRest(make, op, x)
% Everything has the temperature of the air.
[op.T_feed, op.T_air, op.T_loss] = deal(x.T_cold, x.T_cold, x.T_ok);
op.T_engine = [];
[N, info] = make(op, x.K);
s = resultOf(info, op, gbd.therm.solve(N));
s.extra = [];
end

function s = coldStart(make, op, x, idle)
% The idle from a cold night while the oil warms to T_ok, then the power of op.
warm = op.T_feed;
op.T_air = x.T_cold;
op.T_engine = [];
[~, hot] = make(op, x.K);
[op.T_loss, op.T_feed] = deal(x.T_ok, x.T_cold);
grid = (-80:400).';                         % the logarithm of the viscosity, straight from degree to degree
curve = log(gbd.calc.shared.oil(op.flows.oil, grid).nu);
curve(:, 2) = [diff(curve); 0];
ok = logNu(x.T_ok);
[N, info] = make(op, x.K);
feed = strcmp(N.id, 'feed');
sump = strcmp(N.id, 'sump');
well = find(endsWith(N.id, '.oil') & ~startsWith(N.id, 'planet_film'));
above = hot.solution.T(well) - hot.T_loss;  % the oil in a bearing over that of the losses, warm
STEP = 5;                                   % [K]
TOL = 1;                                    % [K], what a step may differ from two of half its length
[was, p, heat, flows, Q, G, in] = deal([]);
go = x.t_warm;
r = gbd.therm.march(N, unique([0, go, max(go, x.t_end)]), x.T_cold, @next, TOL);
s = resultOf(info, op, struct('id', {r.id}, 'T', r.T(end, :).', 'flow', [], 'balance', NaN));
last = r.N;                                 % the heat in the links at the end
s.flow = flowsAt(last, s.mid);
s.op.T_feed = warm;
[s.lo, s.hi] = deal(min(r.T, [], 1).', max(r.T, [], 1).');
[s.t, s.T, s.t_takeoff] = deal(r.t, r.T, go);
s.balance_pct = NaN;
s.extra = r.steps;

    function N = next(N, t_now, T)
        % The network of the next step: built again when the power changes, with the flow the oil
        % allows at its temperature and the losses between those of temperatures STEP apart.
        T_feed = T(feed);
        q = idle;
        if t_now > go
            q = struct('f_T', op.f_T, 'f_n', op.f_n, 'flow', op.flow);
        end
        T_loss = max(x.T_ok, (T_feed + T(sump)) / 2);
        if ~isequal([q.f_T, q.f_n], was)
            was = [q.f_T, q.f_n];
            p = op;
            [p.f_T, p.f_n, p.T_loss, p.flow] = deal(q.f_T, q.f_n, x.T_ok, 1);
            N = make(p, x.K);
            heat = [N.Q; N.drag];               % a column for each temperature
            flows = [N.stream.mcp, N.stream.c];
            N.most = Inf(numel(N.id), 1);
            G = zeros(numel(well), numel(N.id));    % of the links that end in the oil of each bearing
            for i = 1:numel(well)
                on = N.link.from == well(i) | N.link.to == well(i);
                other = N.link.from(on) + N.link.to(on) - well(i);
                G(i, :) = accumarray(other, N.link.G(on), [numel(N.id), 1]).';
            end
            in = double(N.stream.to.' == well);
        end
        part = (T_loss - x.T_ok) / STEP;
        for i = size(heat, 2):ceil(part)
            p.T_loss = x.T_ok + i * STEP;
            more = make(p, x.K);
            heat(:, i + 1) = [more.Q; more.drag];
        end
        i = min(floor(part) + 1, size(heat, 2) - (part > 0));
        made = heat(:, i) + (part + 1 - i) * (heat(:, min(i + 1, end)) - heat(:, i));
        [N.Q, N.drag] = deal(made(1:end / 2), made(end / 2 + 1:end));
        share = min(q.flow, min(1, 0.5 * exp(ok - logNu(T_feed))));
        less = gbd.therm.oilDrag(share);    % less oil in a bearing makes less heat there
        [Q, wet] = deal(less * N.Q(well), less * N.drag(well));
        [N.stream.mcp, N.stream.c] = deal(share * flows(:, 1), share * flows(:, 2));
        if t_now <= go
            N.T(feed) = x.T_cold + (x.T_ok - x.T_cold) * t_now / go;
        elseif T_feed >= warm - 1e-9
            N.T(feed) = warm;               % the cooler holds it
        else
            N.T(feed) = NaN;                % the tank warms with the oil that comes back, up to warm
        end
        N.most(feed, 1) = warm;
        T(feed) = max([T_feed; N.T(feed)]);
        f = drag(N, T, T_loss);
        [N.Q(well), N.drag(well)] = deal(Q .* f, wet .* f);
    end

    function f = drag(N, T, T_loss)
        % The drag of the oil in each bearing over that at T_loss: the temperature at which the
        % heat it makes is what its oil and its rings take away, found with the tangent, and by
        % halving where the tangent leaves the range or its steps do not get shorter. Below the
        % kink the drag is that at T_ok; from there on the tangent comes to the root from below.
        mcp = N.stream.mcp;
        take = sum(G, 2) + in * mcp;
        have = G * T + in * (mcp .* T(N.stream.from));
        base = logNu(T_loss);
        lo = have ./ take;
        hi = lo + Q .* exp(2 / 3 * (ok - base)) ./ take;
        at = min(hi, max(lo, x.T_ok + above + 1e-6));
        move = Inf(size(at));
        for i = 1:100
            [f, slope] = of(at, base);
            off = take .* at - have - Q .* f;
            lo(off < 0) = at(off < 0);
            hi(off >= 0) = at(off >= 0);
            to = at - off ./ (take - Q .* slope);
            out = abs(to - at) >= 1e-9 & (to <= lo | to >= hi | abs(to - at) > move / 2);
            to(out) = (lo(out) + hi(out)) / 2;
            move = abs(to - at);
            at = to;
            if all(move < 1e-9)
                break
            end
        end
        f = of(at, base);
    end

    function [f, slope] = of(T, base)
        % The drag at the temperature T of the oil in each bearing, and what a kelvin changes.
        T = T - above;
        [y, dy] = logNu(max(x.T_ok, T));
        f = exp(2 / 3 * (y - base));
        slope = 2 / 3 * dy .* f .* (T > x.T_ok);
    end

    function [y, dy] = logNu(T)
        T = min(max(T, grid(1)), grid(end));
        i = floor(T - grid(1)) + 1;
        dy = curve(i, 2);
        y = curve(i, 1) + (T - grid(i)) .* dy;
    end
end

function F = flowsAt(N, T)
% The heat in the links of a network at given temperatures.
W = N.link.G .* (T(N.link.from) - T(N.link.to));
F = struct('from', N.id(N.link.from), 'to', N.id(N.link.to), 'W', num2cell(W), 'kind', N.link.kind, ...
    'coef', N.link.coef);
end

function s = resultOf(info, op, r)
s = struct('op', struct('f_T', op.f_T, 'f_n', op.f_n, 'flow', op.flow, 'T_feed', op.T_feed, 'T_air', op.T_air), ...
    'node', {r.id}, 'label_tr', {{info.node.label_tr}.'}, 'label_en', {{info.node.label_en}.'}, 'mid', r.T, ...
    'lo', r.T, 'hi', r.T, 'flow', r.flow, 'balance_pct', 100 * abs(r.balance), 'converged', info.converged, ...
    'losses', info.losses, ...
    't', [], 'T', [], 't_takeoff', NaN);
end
