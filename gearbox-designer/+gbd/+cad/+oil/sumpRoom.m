function mm = sumpRoom(res, from)
%SUMPROOM How much wider the housing must be than its gears ask for, so that the oil runs off.
%   mm = gbd.cad.oil.sumpRoom(res, from) for a gbd.run result with a design: the least growth of the
%   housing's diameter [mm, whole], at least from (0 when left out), with which each part of the sump
%   lets its oil out before it touches what turns (gbd.cad.oil.ports). NaN when no growth up to
%   gbd.cad.oil.size('sump_growth') does that: the findings window_none and window_small then stay.
%
%   The gears turn at their places, and the bottom of the housing goes down by half of the growth. Oil
%   that stands a few millimetres too high therefore needs twice these millimetres. Where a part of the
%   sump has no outlet at all, the growth is found in steps of 5 mm. Both ways may go too far, as an
%   outlet can also move in a wider housing: the last millimetres are taken back one by one.
%
%   The plan has the walls of res.detail, else those of the drawing rules (gbd.cad.plan.thickness).
%   Walls that the finite elements choose later move the outlets: gbd.cad.oil.sumpWider asks again.

if nargin < 2
    from = 0;
end
COARSE = 5;                                 % the steps while no outlet has room
most = max(from, gbd.cad.oil.size('sump_growth'));
wide = res.R.best.env.D_z - gbd.arch.layout.sumpGrowth(res.R.in);       % what the gears ask for
opts = struct('sweep', false, 'bearings', rmfield(gbd.maint.bearings(res), 'own'));
lube = gbd.cad.oil.supply(res);
shortAt = @(mm) shortOf(res, wide + mm, opts, lube);
[mm, last] = deal(from);
short = shortAt(mm);
while short > 0 && mm < most
    step = COARSE;
    if ~isinf(short)
        step = max(1, ceil(2 * short - 1e-6));
    end
    [last, mm] = deal(mm, min(mm + step, most));
    short = shortAt(mm);
end
if short > 0
    mm = NaN;
end
while mm - 1 > last && shortAt(mm - 1) == 0
    mm = mm - 1;
end
end

function mm = shortOf(res, D, opts, lube)
% How much too high the oil stands in the sump of the design with a housing of the diameter D [mm].
res.R.best.env.D_z = D;
Y = gbd.cad.oil.system(gbd.cad.partPlan(res, opts), lube, struct('sump', true));
mm = Y.short;
end
