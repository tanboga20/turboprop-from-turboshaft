function N = addLink(N, i, j, G_WK, kind, coefId)
%ADDLINK Heat conducted between two nodes of a thermal network.
%   N = gbd.therm.addLink(N, i, j, G_WK, kind, coefId): the heat G_WK (T_i - T_j) [W] flows
%   from the node i to the node j, G_WK [W/K] the conductance (one over the resistance of
%   gbd.therm.wall). kind is a word for the path ('conduction' when left out), coefId the
%   coefficient of gbd.therm.coef that sets it, '' for none.
%   Errors: gbd:therm:unknown for a node the network does not have, gbd:therm:link for a
%   conductance that is not a finite number of zero or more, or a node joined to itself.

if nargin < 5 || isempty(kind)
    kind = 'conduction';
end
if nargin < 6
    coefId = '';
end
[a, b] = deal(nodeNumber(N, i), nodeNumber(N, j));
if ~(isscalar(G_WK) && isreal(G_WK) && isfinite(G_WK) && G_WK >= 0) || a == b
    error('gbd:therm:link', 'The link from %s to %s needs two nodes and a finite conductance.', char(i), char(j));
end
N.link.from(end + 1, 1) = a;
N.link.to(end + 1, 1) = b;
N.link.G(end + 1, 1) = G_WK;
N.link.kind{end + 1, 1} = char(kind);
N.link.coef{end + 1, 1} = char(coefId);
end
