function al = angleFor(family, tc, cld, cl, M, Re)
%ANGLEFOR The angle of attack [deg] at which a section gives the lift coefficient cl.
%   al = gbd.blade.angleFor(family, tc, cld, cl, M, Re): columns of one size; the first angle
%   from below, on the rising part of the lift curve. At the top of the curve where it does
%   not reach cl.
g = -10:0.5:16;
L = gbd.blade.section(family, tc, cld, repmat(g, numel(tc), 1), M, Re);
al = zeros(numel(tc), 1);
cl = cl + zeros(numel(tc), 1);
for k = 1:numel(tc)
    i = find(L(k, 1:end - 1) < cl(k) & L(k, 2:end) >= cl(k), 1);
    if isempty(i)
        [~, i] = max(L(k, :));
        al(k) = g(i);
    else
        al(k) = g(i) + 0.5 * (cl(k) - L(k, i)) / (L(k, i + 1) - L(k, i));
    end
end
end
