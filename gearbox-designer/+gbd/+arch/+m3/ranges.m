function r = ranges()
%RANGES Tooth-count search ranges of M3, the offset compound gearbox with two paths.
%   r = gbd.arch.m3.ranges()
%
%   r.z1 = 17:40 and r.z3 = 17:40, the teeth of the input pinion and of the idler
%   pinions, and r.u = [2 5], the ratio of each stage, u1 = z2/z1 and u2 = z4/z3, that the
%   gear teeth ceil(2 z) to floor(5 z) give: the search range of each stage of M3 in
%   gbd.arch.catalog. The upper end, 5, is the published limit of a spur stage (NASA
%   RP-1152, Table 1, PDF p. 9); the lower end, 2, is an assumption of the app: below it
%   the gear of a stage is hardly larger than its pinion, and a single stage of the
%   other architectures would do the work. At least 17 pinion teeth: a spur pinion is
%   free of undercut from 2/sin^2(alpha_n) = 17.1 teeth on at alpha_n = 20 deg (Dudley's
%   Handbook of Practical Gear Design and Manufacture, 4th edition, section 9.1.2), 17
%   marginally undercut as the lower end of the spur ranges of M4; the upper end, 40, is
%   that of the first-stage pinion of M1 (legacy rgb_inputs.z1_range).
%   r.c_min is the smallest clearance between the tips of the two idler gears and of the
%   two idler pinions, and between the tips of the input pinion and the output gear, in
%   modules: legacy rgb_inputs.tip_clear_min, the clearance between neighbouring planet
%   tips, an assumption of the app for the neighbouring idlers too.
%   gbd.arch.m3.run searches these ranges; the window of M3 in gbd.arch.catalog, 4 to 25,
%   is the product of the stage ranges within the published limits 1 to 5 of a parallel
%   spur stage, which M3Test computes again from them.

base = rgb_inputs();
r = struct('z1', 17:max(base.z1_range), 'z3', 17:max(base.z1_range), 'u', [2 5], 'c_min', base.tip_clear_min);
end
