function [sets, n] = toothSets(r, in)
% The tooth sets of the ranges r within the ratio window |u/i_target - 1| <= i_tol, in
% order of z1 then z2, each with its hunting flag (gcd(z1, z2) = 1, a preference of the
% selection that removes no set) and the nearest hunting ratios, and the counts: n.space
% every (z1, z2) of the ranges, n.ratio those within the window, n.hunt those of them
% with hunting teeth; n.near = [u_lo u_hi], the largest ratio of a hunting set of the
% ranges below i_target and the smallest above it (NaN where the ranges hold none).
sets = struct('z1', {}, 'z2', {}, 'u', {}, 'hunt', {}, 'near', {});
n = struct('space', 0, 'ratio', 0, 'hunt', 0, 'near', [-Inf, Inf]);
for z1 = r.z1
    for z2 = ceil(r.u(1) * z1) : floor(r.u(2) * z1)
        n.space = n.space + 1;
        u = z2 / z1;
        hunt = gcd(z1, z2) == 1;
        if hunt && u < in.i_target
            n.near(1) = max(n.near(1), u);
        elseif hunt && u > in.i_target
            n.near(2) = min(n.near(2), u);
        end
        if abs(u / in.i_target - 1) > in.i_tol
            continue
        end
        n.ratio = n.ratio + 1;
        n.hunt = n.hunt + hunt;
        sets(end + 1) = struct('z1', z1, 'z2', z2, 'u', u, 'hunt', hunt, 'near', []); %#ok<AGROW>
    end
end
n.near(isinf(n.near)) = NaN;
for k = 1:numel(sets)
    sets(k).near = n.near;
end
sets = reshape(sets, 1, []);
end
