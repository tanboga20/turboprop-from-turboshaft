function [sets, counts] = planetarySets(r, win, N_list, c_min)
%PLANETARYSETS Tooth-count sets of one planetary stage that pass its rules.
%   [sets, counts] = gbd.arch.stage.planetarySets(r, win, N_list, c_min)
%
%   The stage has a sun input, a fixed ring and the carrier as output: ring teeth
%   zr = zs + 2 zp, ratio i = 1 + zr/zs. r gives the search ranges r.zs and r.zp (rows of
%   tooth counts), win = [lo hi] the window of the stage ratio, N_list the planet counts
%   and c_min the smallest clearance between neighbouring planet tips, in modules. Every
%   (zs, zp) of the ranges is tried for each planet count of N_list, and the rules are
%   applied in this order:
%     window     lo <= i <= hi
%     published  i <= 10, the published upper limit of such a stage (Lynwander, Gear
%                Drive Systems, chapter 9; the limit of gbd.arch.catalog)
%     assembly   (zs + zr)/N is a whole number: the planets can be spaced equally
%     gap        (zs + zp) sin(pi/N) - (zp + 2) >= c_min: the centre spacing of two
%                neighbouring planets less one tip diameter, as legacy tooth_set_check
%   sets is a 1xK struct array of the sets that pass every rule, in the order N, zs, zp,
%   with the fields zs, zp, zr, N, i, gap [modules] and hunt_sp, hunt_pr (gcd = 1 in the
%   sun-planet and in the planet-ring mesh). counts holds the number of (zs, zp, N) sets
%   tried, space, and of those passing each rule in turn: window, published, assembly
%   and gap (= K). A geometric set (zs, zp) counts once for each planet count.

i_published = 10;
counts = struct('space', 0, 'window', 0, 'published', 0, 'assembly', 0, 'gap', 0);
found = {};
for N = reshape(N_list, 1, [])
    for zs = reshape(r.zs, 1, [])
        for zp = reshape(r.zp, 1, [])
            counts.space = counts.space + 1;
            zr = zs + 2 * zp;
            i = 1 + zr / zs;
            if i < win(1) || i > win(2), continue, end
            counts.window = counts.window + 1;
            if i > i_published, continue, end
            counts.published = counts.published + 1;
            if mod(zs + zr, N) ~= 0, continue, end
            counts.assembly = counts.assembly + 1;
            gap = (zs + zp) * sin(pi / N) - (zp + 2);
            if gap < c_min, continue, end
            counts.gap = counts.gap + 1;
            found{end + 1} = struct('zs', zs, 'zp', zp, 'zr', zr, 'N', N, 'i', i, 'gap', gap, ...
                'hunt_sp', gcd(zs, zp) == 1, 'hunt_pr', gcd(zp, zr) == 1); %#ok<AGROW>
        end
    end
end
sets = reshape(struct('zs', {}, 'zp', {}, 'zr', {}, 'N', {}, 'i', {}, 'gap', {}, ...
    'hunt_sp', {}, 'hunt_pr', {}), 1, 0);
if ~isempty(found)
    sets = reshape([found{:}], 1, []);
end
end
