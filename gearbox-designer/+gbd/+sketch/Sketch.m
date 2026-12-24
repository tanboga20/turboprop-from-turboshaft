classdef Sketch < handle
    %SKETCH A drawing being edited: the drawing, what is selected in it, undo and redo.
    %   S = gbd.sketch.Sketch()    an empty drawing (gbd.sketch.empty)
    %   S = gbd.sketch.Sketch(M)   the drawing M
    %
    %   Every change goes through gbd.sketch.apply and is one step of undo; the drawings
    %   before it are kept, the last 100 of them (STEPS). A method that changes the drawing
    %   gives msg (gbd.sketch.refusal), empty when it was done; otherwise the drawing is as it
    %   was and no step is added. After a change the selection keeps the entities that are
    %   still there.
    %
    %   No figure is needed: the page of the workspace draws what the class holds.

    properties (Constant)
        STEPS = 100
    end

    properties (SetAccess = private)
        Model                   % the drawing, a value (gbd.sketch.empty)
        Selection = zeros(1, 0) % ids, in the order they were selected
        Revision = 0            % grows whenever the drawing changes, by undo and redo too
    end

    properties (Access = private)
        Past = {}               % the drawings before, the last one first to come back
        Future = {}             % the drawings undone
    end

    methods
        function S = Sketch(M)
            if nargin == 0
                M = gbd.sketch.empty();
            end
            S.Model = M;
        end

        % ---- changes
        function [msg, made] = apply(S, op, a)
            % An operation of gbd.sketch.apply; on the selection when a names no entity.
            if nargin < 3
                a = struct();
            end
            if ~isfield(a, 'ids') && ~isfield(a, 'id') && ~startsWith(op, 'layer_') && ~strcmp(op, 'add')
                a.ids = S.Selection;
            end
            [M, msg, made] = gbd.sketch.apply(S.Model, op, a);
            if isempty(msg)
                S.keep(M);
            end
        end

        function [id, msg] = add(S, type, geom, props, layer)
            % A new entity (gbd.sketch.entity); props and layer may be left out.
            e = struct('type', type, 'geom', geom, 'props', struct(), 'layer', '');
            if nargin > 3 && ~isempty(props)
                e.props = props;
            end
            if nargin > 4
                e.layer = layer;
            end
            [msg, id] = S.apply('add', struct('entities', e));
        end

        function msg = remove(S, ids)
            msg = S.apply('erase', struct('ids', ids));
        end

        function msg = modify(S, ids, changes)
            % changes: a struct with the fields geom, props and layer that are to change.
            changes.ids = ids;
            msg = S.apply('modify', changes);
        end

        function replace(S, M)
            % The drawing M, worked out from S.Model by one or more calls of
            % gbd.sketch.apply, as a single step of undo.
            S.keep(M);
        end

        function msg = undo(S)
            msg = gbd.sketch.refusal();
            if isempty(S.Past)
                msg = gbd.sketch.refusal('undo_none');
                return
            end
            S.Future{end + 1} = S.Model;
            S.Model = S.Past{end};
            S.Past(end) = [];
            S.Revision = S.Revision + 1;
            S.still();
        end

        function msg = redo(S)
            msg = gbd.sketch.refusal();
            if isempty(S.Future)
                msg = gbd.sketch.refusal('redo_none');
                return
            end
            S.Past{end + 1} = S.Model;
            S.Model = S.Future{end};
            S.Future(end) = [];
            S.Revision = S.Revision + 1;
            S.still();
        end

        function [canUndo, canRedo] = steps(S)
            % How many steps can be undone and redone.
            canUndo = numel(S.Past);
            canRedo = numel(S.Future);
        end

        % ---- asking the drawing
        function s = snap(S, p, modes, tol, opts)
            % The snap point nearest to p (gbd.sketch.geom.snap).
            if nargin < 5
                opts = struct();
            end
            s = gbd.sketch.geom.snap(S.Model, p, modes, tol, opts);
        end

        function e = get(S, ids)
            % The entities with these ids, in the order of the drawing.
            e = S.Model.entities(ismember([S.Model.entities.id], ids));
        end

        % ---- the selection
        function select(S, ids, how)
            % how 'set' (when left out), 'add', 'remove' or 'toggle'; ids that are not in the
            % drawing are left out.
            if nargin < 3
                how = 'set';
            end
            ids = reshape(double(ids), 1, []);
            switch how
                case 'set'
                    S.Selection = ids;
                case 'add'
                    S.Selection = [S.Selection, ids];
                case 'remove'
                    S.Selection = setdiff(S.Selection, ids, 'stable');
                case 'toggle'
                    both = ismember(ids, S.Selection);
                    S.Selection = [setdiff(S.Selection, ids(both), 'stable'), ids(~both)];
                otherwise
                    error('gbd:sketch:op', 'Unknown way to select: %s.', char(how));
            end
            S.still();
        end

        function id = selectAt(S, p, tol, how)
            % The entity at the point p (gbd.sketch.geom.pick); [] when there is none.
            if nargin < 4
                how = 'set';
            end
            id = gbd.sketch.geom.pick(S.Model, p, tol);
            S.select(id, how);
        end

        function ids = selectBox(S, box, crossing, how)
            % The entities in a rectangle (gbd.sketch.geom.pickBox).
            if nargin < 4
                how = 'set';
            end
            ids = gbd.sketch.geom.pickBox(S.Model, box, crossing);
            S.select(ids, how);
        end

        % ---- the project file
        function s = toStruct(S)
            % The drawing for the project file: drawing, a text (gbd.sketch.encode). The
            % selection and the steps of undo are not saved.
            s = struct('drawing', gbd.sketch.encode(S.Model));
        end
    end

    methods (Static)
        function [S, msg] = fromStruct(s)
            % The sketch from toStruct; msg says what could not be read.
            text = '';
            if isstruct(s) && isscalar(s) && isfield(s, 'drawing')
                text = s.drawing;
            end
            [M, msg] = gbd.sketch.decode(text);
            S = gbd.sketch.Sketch(M);
        end
    end

    methods (Access = private)
        function keep(S, M)
            % The next drawing, a step of undo before it.
            if isequaln(M, S.Model)
                return
            end
            S.Past{end + 1} = S.Model;
            S.Past = S.Past(max(1, end - S.STEPS + 1):end);
            S.Future = {};
            S.Model = M;
            S.Revision = S.Revision + 1;
            S.still();
        end

        function still(S)
            % The selection without ids that are gone or named twice.
            ids = unique(S.Selection, 'stable');
            S.Selection = reshape(ids(ismember(ids, [S.Model.entities.id])), 1, []);
        end
    end
end
