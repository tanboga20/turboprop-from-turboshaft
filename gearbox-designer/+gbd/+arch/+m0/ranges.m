function r = ranges()
%RANGES Tooth-count search ranges of M0, the single offset helical stage.
%   r = gbd.arch.m0.ranges()
%
%   r.z1 = 17:40, the pinion teeth, and r.u = [2 4], the stage ratio u = z2/z1 the gear
%   teeth z2 = ceil(2 z1) to floor(4 z1) give: the search range of M0 in gbd.arch.catalog,
%   a single offset helical stage for an engine whose output shaft turns at 2 to 4 times
%   the propeller speed (an engine with a reduction of its own), an assumption of the
%   app. At least 17 pinion teeth: a helical gear of helix angle 15 deg (rgb_inputs.beta1)
%   is free of undercut from 2 cos(beta)/sin^2(alpha_t) = 15.5 teeth on at alpha_n = 20 deg
%   (Dudley's Handbook of Practical Gear Design and Manufacture, 4th edition, section
%   9.1.2), and 17 is the lower end of the spur ranges of M4; the upper end, 40, is that of
%   the first-stage pinion of M1 (legacy rgb_inputs.z1_range).
%   gbd.arch.m0.run searches these ranges; the window of M0 in gbd.arch.catalog, 2 to 4, is
%   the range of u within the published limits 1 to 10 of a parallel helical stage, which
%   M0Test computes again from them.

base = rgb_inputs();
r = struct('z1', 17:max(base.z1_range), 'u', [2 4]);
end
