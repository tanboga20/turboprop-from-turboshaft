function m = leastDrawn(D, W)
%LEASTDRAWN The smallest drawn mass [kg] the selected design is compared with; NaN when none is weighed.
%   m = leastDrawn(D, W) reads the weighed designs of D (drawnOf) and what the weighing says (W of
%   gbd.arch.select.weigh). When the selected design meets the conditions of its shafts and
%   bearings (W.holds), the weighed ones that miss them (W.failed) do not count: they are passed over
%   even when they are lighter. When none meets them, all weighed designs count.

m = arrayfun(@drawnOf, D);
if W.holds
    m(W.failed) = NaN;
end
m = min(m);
end
