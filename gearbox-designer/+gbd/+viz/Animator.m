classdef Animator < handle
%ANIMATOR Turns the bodies of a 3-D drawing by the angle of its input shaft.
%   A = gbd.viz.Animator(ax, motion) is the animator of the drawing in the axes ax whose
%   motion (the field motion of the drawings of gbd.arch.catalog) lists its bodies. The
%   axes is left as drawn until the first step.
%
%   step(A, theta)  the input shaft turned by theta (radians) from the drawing as
%                   drawn: each body turned by speed·theta about its own axis, its
%                   centre by orbit·theta about its pivot (the axes are along x). At the
%                   first step each body's objects are moved into an hgtransform of
%                   their own in ax (one per body, in the order of motion); a step only
%                   sets the matrices after that. step(A, 0) gives the drawing as drawn.
%
%   Kinematics only: the speeds come from the tooth counts of the design, with no load,
%   deflection or backlash. The 3-D view (gbd.tools.design.ViewPage) makes a new
%   animator for every drawing and deletes the old one; deleting an animator leaves the
%   axes as it is.

    properties (SetAccess = private)
        Axes                        % the axes of the drawing
        Motion                      % its bodies (the motion of the drawing)
        Transforms = gobjects(1, 0) % one hgtransform per body after the first step
        Theta = 0                   % the angle of the input shaft of the last step [rad]
    end

    methods
        function A = Animator(ax, motion)
            A.Axes = ax;
            A.Motion = motion;
        end

        function step(A, theta)
            if isempty(A.Transforms) && ~isempty(A.Motion)
                wrap(A);
            end
            for k = 1:numel(A.Transforms)
                if isvalid(A.Transforms(k))
                    A.Transforms(k).Matrix = bodyMatrix(A.Motion(k), theta);
                end
            end
            A.Theta = theta;
        end
    end

    methods (Access = private)
        function wrap(A)
            % Each body's objects into an hgtransform of its own in the axes.
            T = gobjects(1, numel(A.Motion));
            for k = 1:numel(A.Motion)
                T(k) = hgtransform(A.Axes);
                h = A.Motion(k).h;
                h = h(isvalid(h));
                set(h, 'Parent', T(k));
            end
            A.Transforms = T;
        end
    end
end

% ================================================================ local functions

function M = bodyMatrix(m, theta)
% The matrix that turns body m by speed·theta about its own axis, an x-parallel line
% through its centre, with that centre turned by orbit·theta about the pivot.
c = [0, m.centre];
q = [0, m.pivot];
M = makehgtform('translate', q) * makehgtform('xrotate', m.orbit * theta) ...
    * makehgtform('translate', c - q) * makehgtform('xrotate', (m.speed - m.orbit) * theta) ...
    * makehgtform('translate', -c);
end
