function r = ranges()
%RANGES Tooth-count search ranges of M2, the two planetary stages.
%   r = gbd.arch.m2.ranges()
%
%   Each stage of M2 is a planetary stage (sun input, fixed ring, carrier output) with
%   the tooth-count ranges and the tip clearance of M4 (gbd.arch.m4.ranges): r.zs = 17:60
%   (sun), r.zp = 17:70 (planet), the ring zr = zs + 2 zp, and r.c_min the smallest
%   clearance between neighbouring planet tips in modules (rgb_inputs.tip_clear_min).
%   r.win = [2.566 10] is the window of a stage ratio i = 1 + zr/zs = 2 + 2 zp/zs: its
%   range over these teeth, 2 + 2 x 17/60 to 2 + 2 x 70/17, within the published limits
%   of a planetary stage (the stage types of gbd.arch.catalog), rounded outward to 0.001.
%   gbd.arch.m2.run takes the tooth sets of both stages from these ranges and this window
%   (gbd.arch.stage.planetarySets). The window of M2 in gbd.arch.catalog, 6.587 to 100,
%   is the product of the two stage ranges, which M2Test computes again from them.

r = gbd.arch.m4.ranges();
[~, types] = gbd.arch.catalog();
p = types(strcmp({types.kind}, 'planetary')).published;
lo = max(2 + 2 * min(r.zp) / max(r.zs), p(1));
hi = min(2 + 2 * max(r.zp) / min(r.zs), p(2));
r.win = [floor(1000 * lo), ceil(1000 * hi)] / 1000;
end
