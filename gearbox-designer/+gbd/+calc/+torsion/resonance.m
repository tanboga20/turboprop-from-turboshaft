function R = resonance(m, in, x)
%RESONANCE How far the torsional modes of a drive train stay from its excitations.
%   R = gbd.calc.torsion.resonance(m, in)
%   R = gbd.calc.torsion.resonance(m, in, x)
%   m is the model of gbd.calc.torsion.readChain and in
%   has n1_rpm, blades and the speed range nlo_pct to nhi_pct [%] of gbd.calc.torsion.spec. R
%   has the modes M (gbd.calc.torsion.modes), the excitations x (excitations), the distance
%   each(k) [%] of mode k from the nearest one, which(k), and judged(k), whether mode k is
%   compared with them at all; margin is the smallest distance of the judged ones [%], negative
%   inside a range. A search over many stiffnesses gives the excitations x = R.x of an earlier
%   call back, because they do not depend on the shafts.

R.M = gbd.calc.torsion.modes(m);
if nargin < 3
    x = excitations(in.n1_rpm, abs(m.ratio(end)), in.blades, [in.nlo_pct, in.nhi_pct] / 100);
end
R.x = x;
[R.each, R.which] = min(100 * margins(R.M.f, R.x), [], 2);
R.judged = isJudged(R.M.f, R.x);
R.margin = min(R.each(R.judged));
end
