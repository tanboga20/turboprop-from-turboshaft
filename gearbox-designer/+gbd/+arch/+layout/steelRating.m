function x = steelRating(x, in)
%STEELRATING The load rating a shaft bearing needs when it is made of a better steel.
%   b = gbd.arch.layout.steelRating(b, in) for the need b of a bearing (bearing_req)
%   divides C_req by a_S^(1/p): the life is a_S (C/P)^p, so a smaller rating gives the basic life
%   asked for. What the oil does to it, the choice of the bearing checks (gbd.calc.bearing.steelLife).
%   in.a_steel has the factors a_S (gbd.arch.steelFactors); without it b stays as it is.
%   L = gbd.arch.layout.steelRating(L, in) does it for every bearing of a layout of
%   rgb_layout.
%   The static rating, the speed and everything else of the bearing do not change.

if ~isfield(in, 'a_steel') || isempty(x)
    return
end
if isfield(x, 'C_req')
    a = in.a_steel.ball;
    if x.p > 3                              % line contact: 10/3
        a = in.a_steel.roller;
    end
    x.C_req = x.C_req / a^(1 / x.p);
    return
end
for shaft = intersect({'inp', 'mid', 'prop'}, fieldnames(x)).'
    s = x.(shaft{1});
    for f = fieldnames(s).'
        if isstruct(s.(f{1})) && isfield(s.(f{1}), 'C_req')
            s.(f{1}) = gbd.arch.layout.steelRating(s.(f{1}), in);
        end
    end
    x.(shaft{1}) = s;
end
end
