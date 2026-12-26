function r = solve(N)
%SOLVE The steady temperatures of a thermal network and the heat that flows in it.
%   r = gbd.therm.solve(N) for a network of gbd.therm.network has the fields
%     id        the names of the nodes, as in N
%     T         their temperatures [°C]
%     flow      struct array: from, to (names), W [W], kind and coef. One element per link,
%               the heat that goes from its first node to its second; one per stream with a
%               part, kind 'oil', the heat the oil takes from the part on its way to the node
%               it ends in; one per stream that ends in a node held at a temperature, kind
%               'return', the heat its oil gives up there (the cooler) with the temperature it
%               had at its start. What such a stream takes from a part on its way arrives there
%               too: it stands in its element 'oil', not again in 'return'
%     Q         the heat made in the network [W]
%     balance   (Q less the heat that leaves) over Q [-]; over the largest flow when no heat
%               is made
%   Oil may end in a node and leave the network there, with the temperature of that node.
%   The system is linear and is solved directly.
%   Errors: gbd:therm:floating for nodes no path joins to a node of known temperature,
%   gbd:therm:flow for a node that gives off more oil than it gets; both name the nodes.

free = isnan(N.T);
checkPaths(N, free);
excess = checkOil(N, free);
[K, E] = systemOf(N);
T = N.T;
T(free) = -(K(free, free) \ (N.Q(free) + K(free, ~free) * N.T(~free)));

L = N.link;
S = N.stream;
W = L.G .* (T(L.from) - T(L.to));
on = find(S.part > 0);
Ws = E(on) .* (T(S.part(on)) - T(S.from(on)));
back = find(~free(S.to));
Wb = S.mcp(back) .* (T(S.from(back)) - T(S.to(back)));
r = struct('id', {N.id}, 'T', T, 'flow', struct('from', [N.id(L.from); N.id(S.part(on)); N.id(S.from(back))], ...
    'to', [N.id(L.to); N.id(S.to(on)); N.id(S.to(back))], 'W', num2cell([W; Ws; Wb]), ...
    'kind', [L.kind; repmat({'oil'}, numel(on), 1); repmat({'return'}, numel(back), 1)], ...
    'coef', [L.coef; repmat({''}, numel(on) + numel(back), 1)]), 'Q', sum(N.Q(free)), 'balance', NaN);

% what leaves: into the nodes held at a temperature, and with the oil that ends its way
held = @(k) ~free(k);
out = sum(W(held(L.to))) - sum(W(held(L.from)));
q = zeros(size(S.mcp));
q(on) = Ws;
in = held(S.to);
out = out + sum(S.mcp(in) .* T(S.from(in)) + q(in)) - sum(S.mcp(held(S.from)) .* T(S.from(held(S.from)))) ...
    + sum(excess .* T(free));
partHeld = false(size(q));
partHeld(on) = held(S.part(on));
out = out - sum(q(partHeld));
scale = abs(r.Q);
if scale == 0
    scale = max([1; abs(W); abs(q); abs(S.mcp .* T(S.from))]);
end
r.balance = (r.Q - out) / scale;
end

function checkPaths(N, free)
% Every free node hangs on a node of known temperature, through links and streams.
known = ~free;
L = N.link;
S = N.stream;
g = L.G > 0;
flow = S.mcp > 0;
touch = flow & S.part > 0 & S.hA > 0 & S.share > 0;
while true
    before = nnz(known);
    known(L.to(g & known(L.from))) = true;
    known(L.from(g & known(L.to))) = true;
    known(S.to(flow & known(S.from))) = true;
    known(S.part(touch & known(S.from))) = true;
    if nnz(known) == before
        break
    end
end
if ~all(known)
    error('gbd:therm:floating', 'No path joins these nodes to a known temperature: %s.', strjoin(N.id(~known), ', '));
end
end

function excess = checkOil(N, free)
% The oil that ends its way in each free node [W/K]; none may give off more than it gets.
n = numel(N.id);
S = N.stream;
got = accumarray([S.to; n], [S.mcp; 0]);
gave = accumarray([S.from; n], [S.mcp; 0]);
excess = got - gave;
excess(abs(excess) <= 1e-9 * (got + gave)) = 0;
bad = free & excess < 0;
if any(bad)
    error('gbd:therm:flow', 'These nodes give off more oil than they get: %s.', strjoin(N.id(bad), ', '));
end
excess = excess(free);
end
