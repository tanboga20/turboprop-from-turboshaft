function mm = sumpWider(res)
%SUMPWIDER How much wider than calculated the housing must be with its sized walls, so that the oil runs off.
%   mm = gbd.cad.oil.sumpWider(res) for a gbd.run result with the walls of res.detail: what belongs in
%   res.detail.wider [mm, whole]. 0 when the housing of the calculation is wide enough, NaN when no growth
%   helps (gbd.cad.oil.sumpRoom). A thick wall moves the outlet beside it away from the end where the oil
%   gathers.

if isfield(res, 'detail') && isstruct(res.detail) && isscalar(res.detail)
    res.detail.wider = 0;
end
from = gbd.arch.layout.sumpGrowth(res.R.in);
mm = gbd.cad.oil.sumpRoom(res, from) - from;
end
