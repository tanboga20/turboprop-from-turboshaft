function D = noseOf(b)
%NOSEOF The outer diameter of the nose of the housing round the propeller shaft [mm].
%   D = gbd.cad.plan.noseOf(b): the largest bearing of b (gbd.cad.plan.bearingRow) with
%   running_clearance all round, so that it can be pushed through, and twice housing_wall.

D = max([b.D]) + 2 * gbd.cad.rule('running_clearance') + 2 * gbd.cad.rule('housing_wall');
end
