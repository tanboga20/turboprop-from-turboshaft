function depth = waysIn(P, places)
%WAYSIN How deep a part would run into others on its straight way to its place.
%   depth = gbd.cad.waysIn(P, places): P a part plan, places its instances (gbd.cad.placesOf).
%   depth is a function: depth(name, others, side) [mm] says how deep the instance name would cut
%   into the instances others (names) when it comes along its axis from the front (side 1, from
%   greater z) or from the rear (-1). 0 when the way is free. What two parts share at their place
%   already, as a press fit or a pair of splines, does not count.
%   Looked at are turned bodies on one axis and the round openings of the housing parts, as the
%   bores and the shoulders of the bearing seats. All else counts as free: the shape of a housing
%   beside its bores, and parts on axes of their own.

STEP = 0.5;                                % of the heights that are compared [mm]
OFF = 0.137;                               % they start beside the round numbers faces stand at
names = {places.name};
parts = reshape(P.parts, 1, []);
if iscell(parts)
    ids = cellfun(@(p) char(p.id), parts, 'UniformOutput', false);
else
    ids = {parts.id};
    parts = num2cell(parts);
end
kept = cell(1, numel(names));
depth = @way;

    function d = way(name, others, side)
        a = bodyOf(find(strcmp(names, name), 1));
        d = 0;
        if isempty(a.on)
            return
        end
        for j = find(ismember(names, others))
            b = bodyOf(j);
            if ~isempty(b.holes)           % the openings of a housing part on this axis
                h = b.holes(vecnorm(b.holes(:, 1:2) - a.at, 2, 2) < 1e-3, 3:5);
                b.on = opening(h);
            elseif norm(b.at - a.at) > 1e-3
                continue
            end
            if isempty(b.on)
                continue
            end
            in = min(a.on(:, 3), b.on(:, 3).') - max(a.on(:, 2), b.on(:, 2).');
            ahead = side * (b.on(:, 1).' - a.on(:, 1));
            here = max([0; in(ahead == 0)]);
            d = max(d, max([0; in(ahead > 0)]) - here);
        end
    end

    function b = bodyOf(j)
        % The turned body of an instance at its place, a row [height, least radius, greatest
        % radius] for each step; of a housing part its round openings, rows [x y radius z0 z1].
        b = kept{j};
        if ~isempty(b)
            return
        end
        p = parts{strcmp(ids, places(j).partId)};
        M = places(j).M;
        b = struct('at', reshape(M(10:11), 1, 2), 'on', zeros(0, 3), 'holes', zeros(0, 5));
        features = listOf(p.features);
        if strcmp(p.kind, 'housing')
            for f = features
                if ~strcmp(f{1}.type, 'Pocket') || ~isfield(f{1}.args, 'circles') || isempty(f{1}.args.circles)
                    continue
                end
                c = f{1}.args.circles;
                n = size(c, 1);
                b.holes = [b.holes; c(:, 1:2) + b.at, c(:, 3) / 2, repmat(M(12) + [f{1}.args.z0, f{1}.args.z1], n, 1)];
            end
        elseif ~strcmp(p.kind, 'ring')
            for f = features
                if strcmp(f{1}.type, 'Shaft')
                    b.on = [b.on; outline(f{1}.args.profile, M)];
                end
            end
            b.on = widest(b.on, @min);
        end
        kept{j} = b;
    end

    function h = outline(profile, M)
        h = zeros(0, 3);
        for e = listOf(profile)
            z = M(12) + sign(M(9)) * e{1}.p(:, 2);
            if abs(z(2) - z(1)) < 1e-9
                continue
            end
            at = heights(min(z), max(z));
            r = e{1}.p(1, 1) + (at * STEP + OFF - z(1)) / (z(2) - z(1)) * (e{1}.p(2, 1) - e{1}.p(1, 1));
            h = [h; at, r, r]; %#ok<AGROW>
        end
    end

    function h = opening(holes)
        % What stands round the openings on one axis: at each height the metal outside the widest.
        h = zeros(0, 3);
        for q = holes.'
            at = heights(q(2), q(3));
            h = [h; at, repmat([q(1), Inf], numel(at), 1)]; %#ok<AGROW>
        end
        h = widest(h, @max);
    end

    function n = heights(z0, z1)
        % The numbers of the heights between z0 and z1.
        n = (ceil((z0 - OFF) / STEP):floor((z1 - OFF) / STEP)).';
    end
end

function h = widest(h, least)
% One row for each height, of all that stand at it.
if isempty(h)
    return
end
[z, ~, k] = unique(h(:, 1));
h = [z, accumarray(k, h(:, 2), [], least), accumarray(k, h(:, 3), [], @max)];
end
