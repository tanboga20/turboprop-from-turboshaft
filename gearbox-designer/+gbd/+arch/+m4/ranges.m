function r = ranges()
%RANGES Tooth-count search ranges of M4, the single planetary stage.
%   r = gbd.arch.m4.ranges()
%
%   r.zs = 17:60, the sun teeth, and r.zp = 17:70, the planet teeth; the ring has
%   zr = zs + 2 zp teeth (no profile shift). At least 17 teeth on the sun and the
%   planet: a spur gear without profile shift is free of undercut from 2/sin^2(alpha_n) =
%   17.1 teeth on at alpha_n = 20 deg, so 17 teeth are marginally undercut (Dudley's
%   Handbook of Practical Gear Design and Manufacture, 4th edition, section 9.1.2,
%   p. 484). The upper ends, 60 and 70, are an assumption of the app (70 is also the
%   upper end of the planets of M1, legacy rgb_inputs.zp_range).
%   r.c_min is the smallest clearance between neighbouring planet tips, in modules:
%   rgb_inputs.tip_clear_min (1.0), as in M1.
%   gbd.arch.m4.run searches these ranges (gbd.arch.stage.planetarySets); the window of
%   M4 in gbd.arch.catalog, 2.566 to 10, is the stage ratio 2 + 2 zp/zs they give,
%   2 + 2 x 17/60 to 2 + 2 x 70/17, within the published limits 2 to 10 of a planetary
%   stage, which M4Test computes again from them.

base = rgb_inputs();
r = struct('zs', 17:60, 'zp', 17:70, 'c_min', base.tip_clear_min);
end
