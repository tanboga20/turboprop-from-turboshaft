classdef StageView < handle
%STAGEVIEW The 3-D picture of the steps in which a gearbox is put together.
%   V = gbd.cad.StageView(ax, P, S): P a numbered part plan, S its gbd.cad.assemblySequence;
%   the parts are drawn into the axes ax (gbd.cad.partMesh), the propeller axis to the right.
%     show(V, k)       step k with its parts in their places
%     show(V, k, t)    on their way there, t from 0 (outside) to 1 (in place)
%     M = placeOf(V, name)   the axes and the position of an instance as shown, 1x12 as
%                      gbd.cad.assemblyPlan has it
%     n = shownNames(V)      the instances that are to be seen
%   What a step adds has its colour, what was there before is pale. The parts come along the
%   propeller axis from the open side: from the front for the group on the rear housing, from
%   the rear for one that is built apart; a group that is joined comes from the front as a
%   whole. A group that is built apart is shown alone.

    properties (SetAccess = private)
        Axes
        Step = 0
    end

    properties (Access = private)
        S
        Names                   % the instances
        M                       % their places, one row each
        Frames                  % an hgtransform each
        Patches                 % the patches of each, a cell
        Colors                  % rows of rgb
        IsHousing
        Way                     % how far a part comes from [mm]
    end

    properties (Constant, Access = private)
        TURN = [0 0 1 0; 1 0 0 0; 0 1 0 0; 0 0 0 1]     % z of the assembly to the right, y up
    end

    methods
        function V = StageView(ax, P, S)
            V.Axes = ax;
            V.S = S;
            A = gbd.cad.assemblyPlan(P);
            q = gbd.cad.placesOf(A, true);
            V.Names = {q.name};
            V.M = vertcat(q.M);
            V.Colors = vertcat(q.color) / 255;
            ids = {P.parts.id};
            kinds = {P.parts.kind};
            V.IsHousing = arrayfun(@(x) strcmp(kinds{strcmp(ids, x.partId)}, 'housing'), q);
            cla(ax);
            hold(ax, 'on');
            meshes = containers.Map('KeyType', 'char', 'ValueType', 'any');
            box = [Inf Inf Inf -Inf -Inf -Inf];
            for k = 1:numel(q)
                if ~isKey(meshes, q(k).partId)
                    meshes(q(k).partId) = gbd.cad.partMesh(P.parts(strcmp(ids, q(k).partId)));
                end
                V.Frames{k} = hgtransform('Parent', ax);
                h = gobjects(1, 0);
                for f = meshes(q(k).partId)
                    h(end + 1) = patch('Parent', V.Frames{k}, 'Vertices', f.vertices, 'Faces', f.faces, ...
                        'EdgeColor', 'none', 'FaceLighting', 'gouraud', 'BackFaceLighting', 'reverselit', ...
                        'AmbientStrength', 0.5, 'SpecularStrength', 0.15); %#ok<AGROW>
                end
                V.Patches{k} = h;
                b = gbd.cad.partBox(P.parts(strcmp(ids, q(k).partId)));
                r = max(abs(b([1 2 4 5])));
                t = q(k).M(10:12);
                box = [min(box(1:3), t + [-r -r b(3)]), max(box(4:6), t + [r r b(6)])];
            end
            V.Way = 0.4 * (box(6) - box(3));
            % seen from the side of the propeller, a little from above: z to the right, y up
            axis(ax, 'equal');
            axis(ax, 'off');
            xlim(ax, [box(3), box(6)] + 0.12 * (box(6) - box(3)) * [-1 1]);
            ax.Clipping = 'off';           % a part on its way may stand outside the limits
            ylim(ax, [box(1), box(4)]);
            zlim(ax, [box(2), box(5)]);
            view(ax, 28, 16);
            camzoom(ax, 1.15);
            camlight(ax, 'headlight');
            show(V, 1);
        end

        function show(V, k, t)
            if nargin < 3
                t = 1;
            end
            s = V.S(k);
            V.Step = k;
            side = 1;
            if strcmp(s.kind, 'add') && s.group > 1
                side = -1;
            end
            if strcmp(s.kind, 'start')
                t = 1;
            end
            seen = [s.prev, s.moves];
            for j = 1:numel(V.Names)
                on = any(strcmp(seen, V.Names{j}));
                V.Frames{j}.Visible = matlab.lang.OnOffSwitchState(on);
                if ~on
                    continue
                end
                new = any(strcmp(s.moves, V.Names{j}));
                T = eye(4);
                T(1:3, 1:3) = reshape(V.M(j, 1:9), 3, 3);
                T(1:3, 4) = V.M(j, 10:12).' + [0; 0; side * V.Way * (1 - t) * new];
                V.Frames{j}.Matrix = V.TURN * T;
                color = V.Colors(j, :);
                alpha = 1;
                if ~new
                    color = 0.35 * color + 0.65 * [0.86 0.88 0.90];
                end
                if V.IsHousing(j)
                    alpha = 0.18 + 0.12 * new;
                end
                set(V.Patches{j}, 'FaceColor', color, 'FaceAlpha', alpha);
            end
        end

        function M = placeOf(V, name)
            j = strcmp(V.Names, name);
            T = V.TURN \ V.Frames{j}.Matrix;
            M = [reshape(T(1:3, 1:3), 1, 9), T(1:3, 4).'];
        end

        function n = shownNames(V)
            n = V.Names(cellfun(@(f) logical(f.Visible), V.Frames));
        end
    end
end
