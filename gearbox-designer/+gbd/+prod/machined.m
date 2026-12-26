function M = machined(part)
%MACHINED The flat faces, holes and oil passages that are cut on a cast or milled part.
%   M = gbd.prod.machined(part) for a gbd.cad.newPart. Fields of M:
%     faces      a row [path width] per face [mm]: the length of its middle line and its
%                width; path times width is its area
%                  casting with a flange   the face of its joint without the cavity behind it.
%                                          A plate, a flange without a cavity, is machined on
%                                          both sides, its bores left out
%                  other casting           a ring as wide as its wall on the joint
%                  carrier                 the outer and the inner face of both plates and the
%                                          outside
%                  block                   its six sides
%                A face of another shape counts as the ring of the same area
%     holes      the number of its bolt, dowel and propeller holes, and of the seats of bolts cut
%                into its ribs
%     passages   a row [d L] per oil passage [mm], the features 'Drill' of gbd.cad.oil

M = struct('faces', zeros(0, 2), 'holes', 0, 'passages', zeros(0, 2));
f = reshape(part.features, 1, []);
for q = f
    if endsWith(q.name, 'Holes') && isfield(q.args, 'circles')
        M.holes = M.holes + size(q.args.circles, 1);
    elseif startsWith(q.name, 'BoltSeat_')
        M.holes = M.holes + 1;
    elseif strcmp(q.type, 'Drill')
        M.passages(end + 1, :) = [q.args.d, norm(q.args.to - q.args.from)];
    end
end
switch part.kind
    case 'block'
        x = cellfun(@(id) part.params(strcmp({part.params.name}, id)).value, {'length', 'width', 'height'});
        M.faces = x([1 2; 1 2; 1 3; 1 3; 2 3; 2 3]);
    case 'carrier'
        E = gbd.prod.envelope(part);
        M.faces = [repmat(ring(pi / 4 * E.D^2, pi / 4 * E.d^2), 4, 1); pi * E.D, E.L];
    case 'housing'
        joint = part.surfaces(strcmp({part.surfaces.type}, 'joint_face'));
        if isempty(joint)
            return
        end
        flange = f(strcmp({f.name}, 'Flange'));
        if isempty(flange)
            wall = [part.params(strcmp({part.params.name}, 'wall')).value];
            if ~isempty(wall)
                E = gbd.prod.envelope(part);
                M.faces = ring(pi / 4 * E.D^2, pi / 4 * (E.D - 2 * wall)^2);
            end
            return
        end
        whole = gbd.cad.profileArea(flange.args.outline);
        cavities = f(startsWith({f.name}, 'Cavity'));
        if ~isempty(cavities)
            open = 0;
            for c = cavities
                if any(abs([c.args.z0, c.args.z1] - joint(1).z0) < 1e-6)
                    open = open + gbd.cad.profileArea(c.args.outline);
                end
            end
            M.faces = ring(whole, open);
        else
            for z = [flange.args.z0, flange.args.z1]
                open = 0;
                for c = f(startsWith({f.name}, 'Bore_'))
                    if c.args.z0 <= z + 1e-6 && c.args.z1 >= z - 1e-6
                        open = open + sum(pi / 4 * c.args.circles(:, 3).^2);
                    end
                end
                M.faces(end + 1, :) = ring(whole, open);
            end
        end
end
end

function r = ring(whole, open)
% The middle line and the width of the ring between two circles of these areas.
R = sqrt([whole, open] / pi);
r = [pi * sum(R), R(1) - R(2)];
end
