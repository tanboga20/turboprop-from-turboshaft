function [lo, hi] = ratioRange(in)
%RATIORANGE Overall gear ratio range of the M1 tooth-count search.
%   [lo, hi] = gbd.arch.m1.ratioRange(in)
%
%   in comes from rgb_inputs or gbd.arch.m1.toLegacyInputs. The overall ratio of M1 is
%   i = u1 i2, with the first-stage ratio u1 = z2/z1 in u1_range and the planetary ratio
%   i2 = 1 + zr/zs = 2 + 2 zp/zs (ring zr = zs + 2 zp). Over the search ranges of in
%       lo = min(u1_range) (2 + 2 min(zp_range)/max(zs_range))
%       hi = max(u1_range) (2 + 2 max(zp_range)/min(zs_range)),
%   rounded outward to 0.001. For rgb_inputs: 2.6 x 2.667 = 6.933 and
%   3.8 x 9.778 = 37.156, the window of M1 in gbd.arch.catalog by which the parameter
%   model bounds the propeller speed and the screening (gbd.arch.screen) screens M1 for
%   a target ratio outside it; the rounding makes the two equal. The messages of
%   gbd.arch.m1.run give [lo, hi] as the allowed ratio range of M1.
%
%   Source: turboprop-from-turboshaft calc/rgb_sizing/rgb_inputs.m:36-41 (tooth-count
%   search ranges); Lynwander, Gear Drive Systems, chapter 9 (planetary tooth-count
%   conditions).

i2_min = 2 + 2 * min(in.zp_range) / max(in.zs_range);
i2_max = 2 + 2 * max(in.zp_range) / min(in.zs_range);
lo = floor(1000 * min(in.u1_range) * i2_min) / 1000;
hi = ceil(1000 * max(in.u1_range) * i2_max) / 1000;
end
