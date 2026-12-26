function [g, top] = offsetOf(t1, t2, a, b, r, e_min, D_in)
% The offset of the stages a and b of the tooth sets t1 and t2 (gbd.arch.m3.offset) and,
% when asked for, the largest offset that meets its rules but e_min (e_top); D_in
% (optional) the outer diameter of the input shaft's front bearing the output gear's tip
% must clear as well as the input pinion's.
if nargin < 7
    D_in = NaN;
end
args = {[t1.zp, t1.zg, t2.zp, t2.zg], a.g.a, b.g.a, [a.g.da1, a.g.da2, b.g.da1, b.g.da2], [a.mn, b.mn], ...
    r.c_min, e_min, D_in};
if nargout < 2
    [~, g] = gbd.arch.m3.offset(args{:});
else
    [~, g, top] = gbd.arch.m3.offset(args{:});
end
end
