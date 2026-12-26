function N = retune(N, K)
%RETUNE A network of gbd.therm.assemble with other heat transfer coefficients.
%   N = gbd.therm.retune(N, K): the same nodes and oil with the coefficients K, a struct
%   with a value per id of gbd.therm.coef. It gives the network that assemble would make with K,
%   in a small part of the time, for the many solutions of gbd.therm.corner. Of the heat only the
%   drag of the oil in the ball bearings changes, with the coefficient ball_drag: N.drag [W] is
%   its middle value in each node and N.ball_drag the coefficient that is now in N.Q. A network
%   without these fields keeps its heat.

L = N.link;
h = inf(numel(L.G), 1);
for id = unique(L.coef(~cellfun(@isempty, L.coef))).'
    h(strcmp(L.coef, id{1})) = K.(id{1});
end
N.link.G = 1 ./ (L.R + 1 ./ (h .* L.A * 1e-6));
S = N.stream;
on = S.part > 0;
N.stream.hA(on) = K.jet_flank * S.A(on) * 1e-6;
N.stream.share(on) = K.jet_catch;
f = ones(size(S.c));
f(strcmp(S.split, 'into')) = K.bearing_catch;
f(strcmp(S.split, 'past')) = 1 - K.bearing_catch;
N.stream.mcp = f .* S.c;
if isfield(N, 'drag')
    N.Q = N.Q + (K.ball_drag - N.ball_drag) * N.drag;
    N.ball_drag = K.ball_drag;
end
end
