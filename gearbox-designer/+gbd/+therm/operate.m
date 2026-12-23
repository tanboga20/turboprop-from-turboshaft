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
ids = ids(ismember(ids, used) & ~ismember(ids, x.fixed));
n = numel(N.id);
read = @(r) r.T.';
if ~isempty(x.read)
    read = @(r) [r.T.', x.read(r.T.')];
end
with = @(K) gbd.therm.retune(N, merged(K, x.K));
c = gbd.therm.corner(with, ids, read);
[s.lo, s.hi] = deal(c.lo(1:n).', c.hi(1:n).');
if ~isempty(x.read)
    more = n + 1:numel(c.mid);
    at = @(K) gbd.therm.solve(with(K)).T.';
    rows = @(K) reshape(cell2mat(arrayfun(@(k) at(k).', K, 'UniformOutput', false)), n, []).';
    s.extra = struct('mid', c.mid(more).', 'lo', c.lo(more).', 'hi', c.hi(more).', 'T_lo', rows(c.K_lo(more)), ...
        'T_hi', rows(c.K_hi(more)), 'K_lo', c.K_lo(more), 'K_hi', c.K_hi(more));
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
grid = (-80:400).';
curve = griddedInterpolant(grid, log(gbd.calc.shared.oil(op.flows.oil, grid).nu), 'linear', 'nearest');
nu = @(T) exp(curve(T));
thick = @(T) min(1, 0.5 * nu(x.T_ok) / nu(T));
[N, info] = make(op, x.K);
feed = strcmp(N.id, 'feed');
sump = strcmp(N.id, 'sump');
well = find(endsWith(N.id, '.oil') & ~startsWith(N.id, 'planet_film'));
above = hot.solution.T(well) - hot.T_loss;  % the oil in a bearing over that of the losses, warm
[was, flows, Q] = deal([]);
go = x.t_warm;
t = unique([0:1:30, 32:2:120, 125:5:go, go + [0:1:60, 62:2:300, 305:5:1200, 1210:10:max(1210, x.t_end)]]).';
t = t(t <= max(go, x.t_end));
r = gbd.therm.march(N, t, x.T_cold, @next);
s = resultOf(info, op, struct('id', {r.id}, 'T', r.T(end, :).', 'flow', [], 'balance', NaN));
last = r.N;                                 % the heat in the links at the end
s.flow = flowsAt(last, s.mid);
s.op.T_feed = warm;
[s.lo, s.hi] = deal(min(r.T, [], 1).', max(r.T, [], 1).');
[s.t, s.T, s.t_takeoff] = deal(r.t, r.T, go);
s.balance_pct = NaN;
s.extra = [];

    function N = next(N, t_now, T)
        % The network of the next step: built again when the oil has warmed by 2 K or the power
        % changes, with the flow the oil allows at its temperature.
        T_feed = T(feed);
        q = idle;
        if t_now > go
            q = struct('f_T', op.f_T, 'f_n', op.f_n, 'flow', op.flow);
        end
        T_loss = x.T_ok + 2 * round(max(0, (T_feed + T(sump)) / 2 - x.T_ok) / 2);
        state = [T_loss, q.f_T, q.f_n];
        if ~isequal(state, was)
            was = state;
            p = op;
            [p.f_T, p.f_n, p.T_loss, p.flow] = deal(q.f_T, q.f_n, T_loss, 1);
            N = make(p, x.K);
            flows = N.stream.mcp;
            Q = N.Q(well);
        end
        N.stream.mcp = min(q.flow, thick(T_feed)) * flows;
        if t_now <= go
            N.T(feed) = x.T_cold + (x.T_ok - x.T_cold) * t_now / go;
        elseif T_feed >= warm - 1e-9
            N.T(feed) = warm;               % the cooler holds it
        else
            N.T(feed) = NaN;                % the tank warms with the oil that comes back
        end
        T(feed) = max([T_feed; N.T(feed)]);
        N.Q(well) = Q .* drag(N, T, T_loss);
    end

    function f = drag(N, T, T_loss)
        % The drag of the oil in each bearing over that at T_loss: the temperature at which the
        % heat it makes is what its oil and its rings take away, found by halving.
        n = numel(N.id);
        L = N.link;
        G = sparse([L.from; L.to], [L.to; L.from], [L.G; L.G], n, n);
        S = N.stream;
        in = sparse(S.to, S.from, S.mcp, n, n);
        take = full(sum(G(well, :), 2) + sum(in(well, :), 2));
        have = full((G(well, :) + in(well, :)) * T);
        of = @(T) (nu(max(x.T_ok, T - above)) / nu(T_loss)).^(2 / 3);
        lo = have ./ take;
        hi = lo + Q .* of(-Inf) ./ take;
        for i = 1:40
            mid = (lo + hi) / 2;
            more = take .* mid - have < Q .* of(mid);
            lo(more) = mid(more);
            hi(~more) = mid(~more);
        end
        f = of((lo + hi) / 2);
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

function K = merged(K, own)
for f = reshape(fieldnames(own), 1, [])
    K.(f{1}) = own.(f{1});
end
end
