function N = addStream(N, id, mcp_WK, fromNode, part, hA_WK, share, toNode)
%ADDSTREAM Oil that flows from one node of a thermal network to another, past a part.
%   N = gbd.therm.addStream(N, id, mcp_WK, fromNode, part, hA_WK, share, toNode)
%     id         a name for the stream
%     mcp_WK     mass flow times specific heat [W/K]
%     fromNode   the node whose temperature the oil has when it sets out
%     part       the node it cools on its way, '' for none
%     hA_WK      heat transfer coefficient times wetted area [W/K]
%     share      share of the oil that reaches the part, 0 to 1
%     toNode     the node it ends in; there all of it mixes
%   The heat the oil takes up from the part is
%     q = share mcp (1 - exp(-hA/(share mcp))) (T_part - T_from),
%   that of a flow along a wall of one temperature: it is never more than the oil that
%   touches the part can carry. The rest of the oil keeps the temperature it set out with.
%   Errors: gbd:therm:unknown for a node the network does not have, gbd:therm:stream for a
%   flow, area or share out of range, or oil that ends where it started.

[f, g] = deal(nodeNumber(N, fromNode), nodeNumber(N, toNode));
p = 0;
if ~isempty(part)
    p = nodeNumber(N, part);
end
ok = @(x, hi) isscalar(x) && isreal(x) && ~isnan(x) && x >= 0 && x <= hi;
if ~(ok(mcp_WK, realmax) && ok(hA_WK, Inf) && ok(share, 1)) || f == g || p == g
    error('gbd:therm:stream', ['The oil stream %s needs a flow and an area of zero or more, a share ' ...
        'from 0 to 1 and two different ends.'], char(id));
end
N.stream.id{end + 1, 1} = char(id);
N.stream.from(end + 1, 1) = f;
N.stream.to(end + 1, 1) = g;
N.stream.part(end + 1, 1) = p;
N.stream.mcp(end + 1, 1) = mcp_WK;
N.stream.hA(end + 1, 1) = hA_WK;
N.stream.share(end + 1, 1) = share;
end
