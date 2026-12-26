classdef History < handle
%HISTORY The states of an edited part, to undo and redo.
%   H = gbd.cad.edit.History(E) starts with the state E.
%     push(H, E)     a new state; the undone ones are forgotten. A state equal to the
%                    current one is not kept twice
%     E = undo(H)    the state before, the current one when there is none
%     E = redo(H)    the state undone last, the current one when there is none
%     E = current(H) the current state
%     H.canUndo, H.canRedo
%   At most STEPS states before the current one are kept, each a copy of the list.

    properties (Constant)
        STEPS = 100
    end

    properties (Access = private)
        States
        At = 1
    end

    properties (Dependent)
        canUndo
        canRedo
    end

    methods
        function H = History(E)
            H.States = {E};
        end

        function push(H, E)
            if isequaln(E, H.States{H.At})
                return
            end
            H.States = [H.States(max(1, H.At - H.STEPS + 1):H.At), {E}];
            H.At = numel(H.States);
        end

        function E = current(H)
            E = H.States{H.At};
        end

        function E = undo(H)
            H.At = max(H.At - 1, 1);
            E = H.States{H.At};
        end

        function E = redo(H)
            H.At = min(H.At + 1, numel(H.States));
            E = H.States{H.At};
        end

        function tf = get.canUndo(H)
            tf = H.At > 1;
        end

        function tf = get.canRedo(H)
            tf = H.At < numel(H.States);
        end
    end
end
