function D = noseOf(b, w)
%NOSEOF The outer diameter of the nose of the housing round the propeller shaft [mm].
%   D = gbd.cad.plan.noseOf(b, w): the largest bearing of b (gbd.cad.plan.bearingRow), or
%   its liner, with running_clearance all round, so that it can be pushed through, and twice
%   w, the thickness of the nose.

D = [b.D];
if ~isempty(b(1).seat)
    q = [b.seat];
    D = [q.D_out];
end
D = max(D) + 2 * gbd.cad.rule('running_clearance') + 2 * w;
end
