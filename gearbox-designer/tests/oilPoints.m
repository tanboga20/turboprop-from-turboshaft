function X = oilPoints(p, step)
%OILPOINTS Points on the skin of a part of the oil system, rows [x y z] in its own frame.
%   X = oilPoints(p, step) for a part of gbd.cad.oil.parts, step [mm] apart or closer: turned
%   parts from their profile, tubes round their middle line with its rounded corners, the
%   manifold from its bar.
%
%   Shared helper of the tests (not a test itself).

t = (0:15:345).';
X = zeros(0, 3);
f = p.features(1);
switch f.type
    case 'Shaft'
        for e = f.args.profile
            n = max(1, ceil(norm(diff(e.p)) / step));
            q = e.p(1, :) + (0:n).' / n * diff(e.p);
            for k = 1:size(q, 1)
                X = [X; q(k, 1) * [cosd(t), sind(t)], repmat(q(k, 2), numel(t), 1)]; %#ok<AGROW>
            end
        end
    case 'Rib'
        line = oilLine(f.args.path, f.args.r, step);
        for k = 1:size(line, 1)
            u = line(min(k + 1, end), :) - line(max(k - 1, 1), :);
            N = null(u / norm(u)).';
            X = [X; line(k, :) + f.args.d / 2 * [cosd(t), sind(t)] * N]; %#ok<AGROW>
        end
    case 'Pad'
        xy = vertcat(f.args.outline.p);
        for k = 1:2:size(xy, 1)
            n = max(1, ceil(norm(xy(k + 1, :) - xy(k, :)) / step));
            q = xy(k, :) + (0:n).' / n * (xy(k + 1, :) - xy(k, :));
            for z = linspace(f.args.z0, f.args.z1, ceil((f.args.z1 - f.args.z0) / step) + 1)
                X = [X; q, repmat(z, n + 1, 1)]; %#ok<AGROW>
            end
        end
end
end
