function [sets, n] = toothSets(z, u)
% The (pinion, gear) sets of a stage: pinions z_p of z, gears z_g from ceil(u(1) z_p) to
% floor(u(2) z_p), in order of z_p then z_g, those with hunting teeth (gcd(z_p, z_g) = 1,
% a rule of M3) kept, each with its ratio i = z_g/z_p; n.space counts every set of the
% ranges, n.hunt those kept.
sets = struct('zp', {}, 'zg', {}, 'i', {});
n = struct('space', 0, 'hunt', 0);
for zp = z
    for zg = ceil(u(1) * zp) : floor(u(2) * zp)
        n.space = n.space + 1;
        if gcd(zp, zg) == 1
            sets(end + 1) = struct('zp', zp, 'zg', zg, 'i', zg / zp); %#ok<AGROW>
        end
    end
end
n.hunt = numel(sets);
sets = reshape(sets, 1, []);
end
