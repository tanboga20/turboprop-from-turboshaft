classdef Desk < handle
    %DESK The tools of the drawing workspace: what a click or a typed line means now.
    %   D = gbd.sketch.Desk()    with an empty drawing
    %   D = gbd.sketch.Desk(S)   with the drawing S (gbd.sketch.Sketch)
    %
    %   A tool (gbd.sketch.commands names them) asks for one thing after the other: entities
    %   to work on, points, a text. The desk collects them and changes the drawing when it has
    %   all of them. The page of the workspace gives it the clicks and lines, and shows
    %   what it holds; no figure is needed.
    %     start(D, name)            a command: a tool, or something done at once (undo, close)
    %     click(D, p, c)            a click at p [x y] mm. c, a struct whose fields may be left
    %                               out: at the cursor itself (p), type the kind of snap point
    %                               the canvas showed at p ('' for none; left out, the desk
    %                               looks for one), hit the id of the entity under the cursor,
    %                               tol how near is near [mm], grid the step of the grid [mm],
    %                               add true with Ctrl or Shift
    %     type(D, text, cursor)     a line typed: a command, a point, a number, a text. cursor
    %                               [x y] gives a single number its direction
    %     enter(D), escape(D)       the keys. Esc drops the points given, then the selection,
    %                               then the tool
    %     box(D, corners, crossing, add)    a rectangle drawn around entities
    %     option(D, name, value)    a setting of a tool (Opt), as the user typed it
    %   What the page shows:
    %     wants(D)      what the next click is: 'select' entities to work on, 'pick' an entity,
    %                   'both' a snap point or an entity, 'point', 'place' (a point that snaps
    %                   to nothing) or 'text' (a line to type)
    %     ask(D)        the key of the sentence that says so, and its arguments
    %     preview(D)    what a line to the cursor would give
    %     options(D)    the settings of the tool in use
    %     Note          the last message (tone 'info' or 'error', tr, en), [] for none
    %
    %   Every change is one step of undo. What is drawn with Auto on is tied to what it
    %   touches (gbd.sketch.constrain, 'auto').
    %   The first values of the settings are assumptions of the app: places to start from.

    properties (Constant)
        % the tools that work on a set of entities: they take the selection
        SETS = {'move', 'copy', 'rotate', 'mirror', 'scale', 'array_rect', 'array_polar', 'erase', 'join', ...
            'explode', 'block', 'constrain', 'unconstrain'}
        MOST = 5000             % entities an array may make: assumption of the app, as many stay fluid
        TIES = {'coincident', 'on', 'horizontal', 'vertical', 'parallel', 'perpendicular', 'tangent', ...
            'equal', 'concentric', 'fixed'}
        SNAPS = {'endpoint', 'midpoint', 'centre', 'intersection', 'quadrant', 'perpendicular', ...
            'tangent', 'nearest', 'grid'}
        CURVES = {'line', 'polyline', 'circle', 'arc', 'point'}
        WHOLE = struct('sides', [3 200], 'copies', [0 360], 'columns', [1 200], 'rows', [1 200], 'count', [2 360])
    end

    properties (SetAccess = private)
        S                       % the drawing (gbd.sketch.Sketch)
        Tool = 'select'
        Choosing = false        % the tool still waits for the entities it works on
        Points = zeros(0, 2)    % the points given to the tool
        Refs = zeros(0, 2)      % [id n], the place of an entity each lies on, else zeros
        Bulges = zeros(0, 1)    % of the pieces of a polyline between them, 0 for a straight one
        Via = zeros(0, 2)       % a point the next arc of a polyline goes through
        Picks = struct('id', {}, 'at', {}, 'n', {})    % entities clicked, where, which piece
        Base = []               % the dimension waiting for its place: kind, p, ref, dir
        Opt                     % the settings of the tools
        Note = []
        LastTool = ''           % Enter takes it again
    end

    properties
        Snap = true
        Ortho = false
        Auto = true
        Modes = {'endpoint', 'midpoint', 'centre', 'intersection', 'quadrant', 'perpendicular', 'tangent', 'grid'}
    end

    properties (Access = private)
        Touched = zeros(1, 0)   % the entities the points lie on
        Chain = zeros(0, 2)     % the lines of a chain: id, revision of the drawing after it
    end

    methods
        function D = Desk(S)
            if nargin == 0
                S = gbd.sketch.Sketch();
            end
            D.S = S;
            D.Opt = struct('circle', 'centre', 'arc', 'three', 'sides', 6, 'distance', 10, 'radius', 5, ...
                'cut', true, 'leg', 2, 'slope', 45, 'part', 'stays', 'turn', 90, 'copies', 0, 'factor', 2, 'keep', true, ...
                'height', 3.5, 'tip', 'arrow', 'letter', 'A', 'rough', 1.6, 'characteristic', 'position', ...
                'zone', 'dia', 'tolerance', 0.05, 'modifier', 'none', 'datums', 'A', 'name', '', 'piece', 'line', ...
                'pattern', 'lines', 'slant', 45, 'gap', 3, 'tilt', 0, 'columns', 4, 'rows', 2, 'stepx', 20, 'stepy', 20, ...
                'count', 6, 'sweep', 360, 'follow', true);
        end

        function open(D, S)
            % Another drawing on the desk; the tool and its points are dropped.
            D.S = S;
            D.use('select');
            D.Note = [];
        end

        % ---- commands
        function start(D, name)
            D.Note = [];
            switch name
                case 'cancel'
                    D.escape();
                    return
                case 'undo'
                    D.undo();
                    return
                case 'redo'
                    D.clear();
                    D.refuse(D.S.redo());
                    return
                case 'close'
                    D.close();
                    return
                case 'snap'
                    D.Snap = ~D.Snap;
                    return
                case 'ortho'
                    D.Ortho = ~D.Ortho;
                    return
                case {'fit', 'layer'}               % the page's own
                    return
            end
            if any(strcmp(D.Tool, {'polyline', 'curve'})) && size(D.Points, 1) > 1
                D.enter();                          % what was drawn so far is kept
            end
            D.use(name);
            if strcmp(name, 'polyline')
                D.Opt.piece = 'line';
            end
            if ~strcmp(name, 'select')
                D.LastTool = name;
            end
            if any(strcmp(name, D.SETS))
                D.Choosing = isempty(D.S.Selection);
                if strcmp(name, 'constrain') && D.Choosing
                    D.S.select(D.curves());         % without a selection: the whole drawing
                    D.Choosing = false;
                    D.onSet();
                    D.S.select([]);
                elseif ~D.Choosing
                    D.onSet();
                end
            elseif strcmp(name, 'insert') && ~any(strcmp({D.S.Model.blocks.name}, D.Opt.name))
                if isempty(D.S.Model.blocks)
                    D.use('select');
                    D.say('error', 'sketchpage_no_block');
                else
                    D.Opt.name = D.S.Model.blocks(end).name;
                end
            end
        end

        function click(D, p, c)
            if nargin < 3
                c = struct();
            end
            p = reshape(double(p), 1, 2);
            c = completed(c, p);
            D.Note = [];
            switch D.wants()
                case 'select'
                    D.choose(c);
                case 'pick'
                    D.pick(c);
                case 'both'
                    [p, ref, ids, type] = D.resolved(p, c);
                    onPlace = ~any(strcmp(type, {'', 'grid', 'nearest'}));
                    if strcmp(D.Tool, 'split')
                        c.at = p;
                        D.pick(c);
                    elseif onPlace || c.typed || isempty(D.under(c))
                        D.put(p, ref, ids);
                    else
                        D.pick(c);
                    end
                case 'place'
                    if strcmp(D.Tool, 'dim') && ~c.typed && D.second(c)
                        return
                    end
                    D.dimension(p);
                case 'text'
                    D.say('error', 'sketchpage_text_first');
                otherwise
                    [p, ref, ids] = D.resolved(p, c);
                    D.put(p, ref, ids);
            end
        end

        function type(D, text, cursor)
            if nargin < 3
                cursor = [];
            end
            D.Note = [];
            if strcmp(D.wants(), 'text')
                D.written(strtrim(char(text)));
                return
            end
            expects = '';
            n = size(D.Points, 1);
            if any(strcmp(D.Tool, {'offset', 'fillet', 'chamfer'})) || (strcmp(D.Tool, 'polygon') && n == 0) ...
                    || (any(strcmp(D.Tool, {'rotate', 'scale', 'circle'})) && n == 1)
                expects = 'number';
            end
            last = [0 0];
            if n > 0
                last = D.Points(end, :);
            end
            cmd = gbd.sketch.parseCommand(text, last, expects);
            switch cmd.kind
                case 'empty'
                    D.enter();
                case 'error'
                    D.refuse(cmd.msg);
                case 'command'
                    pieces = struct('line', 'line', 'arc', 'tangent');
                    if strcmp(D.Tool, 'polyline') && n > 0 && isfield(pieces, cmd.name)
                        D.option('piece', pieces.(cmd.name));   % the polyline goes on with it
                    else
                        D.start(cmd.name);
                    end
                case 'number'
                    D.number(cmd.value, cursor);
                case 'point'
                    if strcmp(D.Tool, 'select')
                        D.say('error', 'sketchpage_tool_first');
                    else
                        D.click(cmd.p, struct('typed', true, 'tol', 1e-6));
                    end
            end
        end

        function enter(D)
            D.Note = [];
            n = size(D.Points, 1);
            if D.Choosing
                if isempty(D.S.Selection)
                    D.say('error', 'sketchpage_none_selected');
                else
                    D.Choosing = false;
                    D.onSet();
                end
                return
            elseif strcmp(D.wants(), 'text')
                D.written('');
                return
            end
            switch D.Tool
                case 'select'
                    if ~isempty(D.LastTool)
                        D.start(D.LastTool);
                    end
                case {'polyline', 'curve'}
                    if n > 1
                        D.path(false);
                    elseif n == 1
                        D.clear();
                    else
                        D.use('select');
                    end
                case 'rotate'
                    if n == 1
                        D.turn(D.Opt.turn);
                    end
                case 'scale'
                    if n == 1
                        D.resize(D.Opt.factor);
                    end
                case 'array_rect'
                    if n == 0
                        D.grid([D.Opt.stepx, D.Opt.stepy]);
                    end
                otherwise
                    if n > 0 && strcmp(D.Tool, 'line')
                        D.clear();
                    elseif (n == 0 && isempty(D.Picks)) || strcmp(D.Tool, 'copy')
                        D.use('select');
                    end
            end
        end

        function escape(D)
            % Step by step: the points and clicks of the tool, then the selection, then the
            % tool itself.
            D.Note = [];
            if ~isempty(D.Points) || ~isempty(D.Picks) || ~isempty(D.Base)
                D.clear();
            elseif ~isempty(D.S.Selection)
                D.S.select([]);
                D.Choosing = any(strcmp(D.Tool, D.SETS));
            else
                D.use('select');
            end
        end

        function box(D, corners, crossing, add)
            % The entities of a rectangle selected; with a tool that wants none, nothing.
            if ~strcmp(D.wants(), 'select')
                return
            end
            D.Note = [];
            how = 'set';
            if D.Choosing || add
                how = 'add';
            end
            D.S.selectBox(corners, crossing, how);
        end

        function everything(D)
            % Every entity on a visible, unlocked layer selected.
            M = D.S.Model;
            D.S.select([M.entities(ismember({M.entities.layer}, openLayers(M))).id]);
        end

        function shift(D, by, copy)
            % The selection moved by [dx dy], or a copy of it put there.
            D.Note = [];
            if isempty(D.S.Selection)
                D.say('error', 'sketchpage_none_selected');
            elseif norm(by) > 0
                op = 'move';
                if copy
                    op = 'copy';
                end
                D.refuse(D.S.apply(op, struct('by', by)));
            end
        end

        function drag(D, id, n, p, c)
            % The point n of an entity (gbd.sketch.grips) dragged to p.
            if nargin < 5
                c = struct();
            end
            D.Note = [];
            p = D.resolved(p, completed(c, p));
            e = D.S.get(id);
            if ~isempty(e)
                D.refuse(D.S.modify(id, struct('geom', gbd.sketch.grips(e, n, p))));
            end
        end

        function option(D, name, value)
            % A setting as the user typed or chose it; one that cannot be used is refused
            % and the old one stays. WHOLE holds the range of the whole numbers.
            D.Note = [];
            old = D.Opt.(name);
            if islogical(old)
                D.Opt.(name) = isequal(value, true) || isequal(value, 1);
            elseif isnumeric(old)
                ok = isnumeric(value) && isscalar(value) && isfinite(value);
                if isfield(D.WHOLE, name)
                    ok = ok && value == round(value) && value >= D.WHOLE.(name)(1) && value <= D.WHOLE.(name)(2);
                elseif any(strcmp(name, {'stepx', 'stepy', 'sweep'}))
                    ok = ok && value ~= 0 && (~strcmp(name, 'sweep') || abs(value) <= 360);
                elseif strcmp(name, 'gap')
                    ok = ok && value >= 0.3;
                elseif ~any(strcmp(name, {'turn', 'slant', 'tilt'}))
                    ok = ok && value > 0;
                end
                if ~ok
                    D.say('error', ['sketchpage_bad_' name]);
                    return
                end
                D.Opt.(name) = double(value);
            else
                value = strtrim(char(value));
                if any(strcmp(name, {'letter', 'datums'}))
                    value = upper(value);
                end
                D.Opt.(name) = value;
            end
            if any(strcmp(name, {'circle', 'arc'}))
                D.clear();                          % the points meant something else
            elseif strcmp(name, 'piece')
                D.Via = zeros(0, 2);
            end
        end

        % ---- what the page shows
        function w = wants(D)
            n = size(D.Points, 1);
            w = 'point';
            if D.Choosing || strcmp(D.Tool, 'select')
                w = 'select';
                return
            end
            switch D.Tool
                case {'trim', 'extend', 'fillet', 'chamfer'}
                    w = 'pick';
                case 'split'
                    w = 'both';
                case 'offset'
                    if isempty(D.Picks)
                        w = 'pick';
                    end
                case {'dim', 'dim_linear', 'dim_aligned'}
                    w = 'both';
                    if ~isempty(D.Base)
                        w = 'place';
                    elseif n > 0
                        w = 'point';
                    end
                case {'dim_radius', 'dim_diameter', 'dim_angle'}
                    w = 'pick';
                    if ~isempty(D.Base)
                        w = 'place';
                    end
                case 'text'
                    if n == 1
                        w = 'text';
                    end
                case 'leader'
                    if n == 2
                        w = 'text';
                    end
                otherwise
                    if startsWith(D.Tool, 'constrain_')
                        w = 'pick';
                    end
            end
        end

        function [key, args] = ask(D)
            % The key of the sentence of the tool at this stage and its arguments.
            n = size(D.Points, 1);
            args = {};
            if D.Choosing
                stage = 'choose';
                if ~isempty(D.S.Selection)
                    stage = 'chosen';
                    args = {numel(D.S.Selection)};
                end
            elseif strcmp(D.Tool, 'select')
                stage = 'select';
                if ~isempty(D.S.Selection)
                    stage = 'selected';
                    args = {numel(D.S.Selection)};
                end
            elseif startsWith(D.Tool, 'constrain_')
                stage = sprintf('tie%d', 1 + ~isempty(D.Picks));
                if any(strcmp(D.Tool, {'constrain_horizontal', 'constrain_vertical', 'constrain_fixed'}))
                    stage = 'tie0';
                end
            elseif ~isempty(D.Base)
                stage = 'place';
                if strcmp(D.Tool, 'dim') && isscalar(D.Picks)
                    stage = 'place_or_second';
                end
            elseif any(strcmp(D.Tool, {'circle', 'arc'}))
                stage = sprintf('%s_%s%d', D.Tool, D.Opt.(D.Tool), n + 1);
            elseif any(strcmp(D.Tool, {'dim', 'dim_linear', 'dim_aligned'}))
                stage = sprintf('dim%d', n + 1);
            elseif any(strcmp(D.Tool, {'dim_radius', 'dim_diameter'}))
                stage = 'round1';
            elseif strcmp(D.Tool, 'polyline') && n > 0 && ~strcmp(D.Opt.piece, 'line')
                stage = 'polyline_arc';
                if D.needsVia()
                    stage = 'polyline_via';
                end
            elseif strcmp(D.Tool, 'array_polar')
                stage = 'array_polar1';
                args = {D.Opt.count, D.Opt.sweep};
            elseif any(strcmp(D.Tool, {'polyline', 'curve', 'line'}))
                stage = sprintf('%s%d', D.Tool, min(n, 2 - strcmp(D.Tool, 'line')) + 1);
            elseif strcmp(D.Tool, 'trim')
                stage = ['trim_' D.Opt.part];
            else
                stage = sprintf('%s%d', D.Tool, max(n, numel(D.Picks)) + 1);
                settings = struct('polygon1', 'sides', 'offset1', 'distance', 'offset2', 'distance', ...
                    'fillet1', 'radius', 'fillet2', 'radius', 'chamfer1', 'leg', 'chamfer2', 'leg', ...
                    'rotate2', 'turn', 'scale2', 'factor', 'insert1', 'name');
                if isfield(settings, stage)
                    args = {D.Opt.(settings.(stage))};
                end
            end
            key = ['sketchpage_ask_' stage];
        end

        function v = preview(D)
            % What the canvas draws to the cursor: tool, points, the settings the shape
            % needs, and the dimension that waits for its place. from is the point a line
            % starts at, ortho the same when the line is to be horizontal or vertical. A
            % polyline has its bulges, the point its next arc goes through and the direction
            % it ends in (way [deg]); an array has where its copies go. h is a height in the
            % drawing, not on the paper.
            v = struct('tool', D.Tool, 'pts', D.Points, 'how', '', 'sides', D.Opt.sides, ...
                'h', D.Opt.height / D.S.Model.paper.scale, 'base', D.Base, 'from', zeros(0, 2), 'ortho', zeros(0, 2), ...
                'bulges', D.Bulges, 'via', D.Via, 'way', [], 'grid', [], 'polar', []);
            if D.Choosing
                v.tool = 'select';
            elseif any(strcmp(D.Tool, {'circle', 'arc'}))
                v.how = D.Opt.(D.Tool);
            elseif strcmp(D.Tool, 'polyline')
                v.how = D.Opt.piece;
                v.way = D.wayOut();
            elseif strcmp(D.Tool, 'array_rect')
                v.grid = [D.Opt.columns, D.Opt.rows, D.Opt.stepx, D.Opt.stepy];
            elseif strcmp(D.Tool, 'array_polar')
                v.polar = [D.Opt.count, D.Opt.sweep, D.Opt.follow];
            end
            if strcmp(D.wants(), 'point') && ~isempty(D.Points)
                v.from = D.Points(end, :);
            end
            arcs = strcmp(D.Tool, 'polyline') && ~strcmp(D.Opt.piece, 'line');
            if D.Ortho && ~arcs && ~any(strcmp(D.Tool, {'rectangle', 'gdt', 'dim', 'dim_linear', 'dim_aligned', ...
                    'offset', 'array_rect'}))
                v.ortho = v.from;
            end
        end

        function m = modes(D)
            % The kinds of snap points the next click may take.
            m = {};
            if ~D.Snap || ~any(strcmp(D.wants(), {'point', 'both'})) || any(strcmp(D.Tool, {'offset', 'hatch'}))
                return
            end
            m = D.Modes;
            if strcmp(D.Tool, 'dim') && isempty(D.Points)
                m = intersect(m, {'endpoint', 'centre', 'intersection', 'grid'}, 'stable');
            elseif strcmp(D.Tool, 'split')
                m = setdiff(m, {'grid', 'centre'}, 'stable');
            end
        end

        function f = options(D)
            % The names of the settings of the tool in use.
            f = {};
            switch D.Tool
                case {'circle', 'arc'}
                    f = {D.Tool};
                case 'polygon'
                    f = {'sides'};
                case 'polyline'
                    f = {'piece'};
                case 'hatch'
                    f = {'pattern', 'slant', 'gap'};
                case 'array_rect'
                    f = {'columns', 'rows', 'stepx', 'stepy'};
                case 'array_polar'
                    f = {'count', 'sweep', 'follow'};
                case 'trim'
                    f = {'part'};
                case 'offset'
                    f = {'distance'};
                case 'fillet'
                    f = {'radius', 'cut'};
                case 'chamfer'
                    f = {'leg', 'slope', 'cut'};
                case 'rotate'
                    f = {'turn', 'copies'};
                case 'mirror'
                    f = {'keep'};
                case 'scale'
                    f = {'factor'};
                case {'dim', 'dim_linear', 'dim_aligned', 'dim_radius', 'dim_diameter', 'dim_angle'}
                    f = {'height'};
                case 'text'
                    f = {'height', 'tilt'};
                case 'leader'
                    f = {'tip', 'height'};
                case 'gdt'
                    f = {'characteristic', 'zone', 'tolerance', 'modifier', 'datums', 'height'};
                case 'datum'
                    f = {'letter', 'height'};
                case 'surface'
                    f = {'rough', 'height'};
                case {'block', 'insert'}
                    f = {'name'};
            end
        end

        function say(D, tone, key, varargin)
            % A message from the dictionary, in both languages.
            t = gbd.calc.shared.say(key, varargin{:});
            D.Note = struct('tone', tone, 'tr', t{1}, 'en', t{2});
        end

        function tellBoth(D, tone, t)
            % A message that is there already in both languages, {tr, en}.
            D.Note = struct('tone', tone, 'tr', t{1}, 'en', t{2});
        end

        function answer(D, msg)
            % The answer of the drawing to an operation the page asked for itself.
            D.Note = [];
            D.refuse(msg);
        end

        function refuse(D, msg)
            % Why the drawing refused an operation (gbd.sketch.refusal); nothing when it
            % did not.
            if ~isempty(msg)
                D.Note = struct('tone', 'error', 'tr', msg.tr, 'en', msg.en);
            end
        end
    end

    methods (Static)
        function [kind, dir] = facing(p, at)
            % The dimension of two points p that stands at the point at: a horizontal one
            % (dir 0) above or below them, a vertical one (90) to their right or left, an
            % aligned one between them.
            low = min(p, [], 1);
            high = max(p, [], 1);
            out = max([low - at; at - high; 0 0], [], 1);
            kind = 'linear';
            dir = 0;
            flat = high - low <= 1e-9;
            if flat(1) || (~flat(2) && out(1) > out(2))
                dir = 90;
            elseif ~any(flat) && ~any(out)
                kind = 'aligned';
            end
        end
    end

    methods (Access = private)
        function use(D, name)
            D.Tool = name;
            D.Choosing = false;
            D.clear();
        end

        function clear(D)
            D.Points = zeros(0, 2);
            D.Refs = zeros(0, 2);
            D.Bulges = zeros(0, 1);
            D.Via = zeros(0, 2);
            D.Picks = D.Picks([]);
            D.Base = [];
            D.Touched = zeros(1, 0);
            D.Chain = zeros(0, 2);
        end

        function undo(D)
            % The last point of what is being drawn, a line of a chain with it; without
            % points the last change of the drawing.
            n = size(D.Points, 1);
            if ~isempty(D.Via)
                D.Via = zeros(0, 2);
            elseif ~isempty(D.Chain) && D.Chain(end, 2) == D.S.Revision
                D.back();
                D.S.undo();
                D.Chain(end, :) = [];
                if ~isempty(D.Chain)                % undo is a change of its own
                    D.Chain(end, 2) = D.S.Revision;
                end
            elseif isempty(D.Chain) && (n > 0 || ~isempty(D.Picks))
                if n > 1
                    D.back();
                else
                    D.clear();
                end
            else
                D.clear();
                D.refuse(D.S.undo());
            end
        end

        function back(D)
            D.Points(end, :) = [];
            D.Refs(end, :) = [];
            D.Bulges = D.Bulges(1:min(end, max(0, size(D.Points, 1) - 1)));
            D.Base = [];
        end

        function close(D)
            n = size(D.Points, 1);
            if ~any(strcmp(D.Tool, {'line', 'polyline'})) || n < 3 - any(D.Bulges)
                D.say('error', 'sketchpage_close_none');
            elseif strcmp(D.Tool, 'line')
                D.Touched = [D.Chain(:, 1).', D.Touched];
                D.draw('line', struct('p', D.Points([end 1], :)));
                D.clear();
            else
                D.path(true);
            end
        end

        function way = wayOut(D)
            % The direction in which a polyline ends [deg], [] before its first piece.
            way = [];
            if ~isempty(D.Bulges)
                d = D.Points(end, :) - D.Points(end - 1, :);
                way = mod(atan2d(d(2), d(1)) + 2 * atand(D.Bulges(end)), 360);
            end
        end

        function yes = needsVia(D)
            % The next arc of a polyline waits for a point it goes through: chosen so, or it
            % has no piece before it to be tangent to.
            yes = isempty(D.Via) && (strcmp(D.Opt.piece, 'three') || isempty(D.Bulges));
        end

        function [b, ok] = nextBulge(D, p)
            % The bulge of the next piece of a polyline, which ends at p.
            b = 0;
            if ~strcmp(D.Opt.piece, 'line')
                if isempty(D.Via)
                    b = gbd.sketch.bulgeTo(D.Points(end, :), p, D.wayOut());
                else
                    b = gbd.sketch.bulgeTo(D.Points(end, :), p, [], D.Via);
                end
            end
            ok = isfinite(b);
            if ~ok
                D.refuse(gbd.sketch.refusal('arc_back'));
            end
        end

        function choose(D, c)
            % An entity selected; while a tool collects its entities, one more or less.
            how = 'set';
            if D.Choosing || c.add
                how = 'toggle';
            end
            id = D.under(c);
            if ~(isempty(id) && strcmp(how, 'toggle'))
                D.S.select(id, how);
            end
        end

        function [id, n] = under(D, c)
            % The entity of a click and the number of its piece nearest to it, [] for none.
            id = c.hit;
            n = 0;
            if isempty(id)
                id = gbd.sketch.geom.pick(D.S.Model, c.at, c.tol);
            end
            e = D.S.get(id);
            if isempty(e)
                id = [];
                return
            end
            P = gbd.sketch.geom.pieces(e.type, e.geom);
            if ~isempty(P)
                [~, n] = min(gbd.sketch.geom.nearest(P, c.at));
            end
        end

        function [p, ref, ids, type] = resolved(D, p, c)
            % A click as an exact point: the snap point the canvas showed, or the nearest
            % one; the place of the entity it lies on; with Ortho on a line of 0 or 90°.
            v = D.preview();
            opts = struct('grid', c.grid);
            if ~isempty(v.from)
                opts.from = v.from;
            end
            ref = [0 0];
            ids = zeros(1, 0);
            type = c.type;
            s = [];
            if c.typed                              % typed where a place of an entity is
                type = '';
                s = D.S.snap(p, {'endpoint', 'centre', 'midpoint', 'intersection'}, 1e-6);
            elseif ~ischar(type)
                type = '';
                s = D.S.snap(p, D.modes(), c.tol, opts);
            elseif ~any(strcmp(type, {'', 'grid', 'nearest'}))
                s = D.S.snap(p, {type}, 1e-6, opts);
            end
            if ~isempty(s)
                [p, ref, ids, type] = deal(s.p, s.ref, s.id, s.type);
            end
            if ~isempty(v.ortho) && ~c.typed && any(strcmp(type, {'', 'grid', 'nearest'}))
                p = gbd.sketch.geom.ortho(v.ortho, p);
            end
        end

        function put(D, p, ref, ids)
            % A point for the tool, and what the tool does with it.
            n = size(D.Points, 1);
            if n > 0 && norm(p - D.Points(end, :)) <= 1e-9
                return                              % the second press of a double click
            end
            if strcmp(D.Tool, 'polyline') && n > 0
                if ~strcmp(D.Opt.piece, 'line') && D.needsVia()
                    D.Via = p;
                    return
                end
                [b, ok] = D.nextBulge(p);
                if ~ok
                    return
                end
                D.Via = zeros(0, 2);
                bent = b ~= 0 || any(D.Bulges);
                D.Bulges(end + 1, 1) = b;
                if n > 2 - bent && norm(p - D.Points(1, :)) <= 1e-9
                    D.path(true);                   % back at its start
                    return
                end
            end
            D.Points(end + 1, :) = p;
            D.Refs(end + 1, :) = ref;
            D.Touched = unique([D.Touched, reshape(ids, 1, [])], 'stable');
            n = n + 1;
            q = D.Points;
            two = n == 2;
            switch D.Tool
                case 'line'
                    if n > 1
                        id = D.draw('line', struct('p', q(end - 1:end, :)));
                        if isempty(id)
                            D.back();
                        else
                            D.Chain(end + 1, :) = [id, D.S.Revision];
                            D.Touched = id;
                        end
                    end
                case {'rectangle', 'polygon', 'circle', 'arc'}
                    D.shape(q);
                case 'point'
                    D.draw('point', struct('p', p));
                    D.clear();
                case 'hatch'
                    [g, msg] = gbd.sketch.geom.region(D.S.Model, p);
                    D.refuse(msg);
                    if isempty(msg)
                        g.angle = mod(D.Opt.slant, 180);
                        g.gap = D.Opt.gap;
                        D.draw('hatch', g, struct('pattern', D.Opt.pattern));
                    end
                    D.clear();
                case 'array_rect'
                    if two
                        step = q(2, :) - q(1, :);
                        old = [D.Opt.stepx, D.Opt.stepy];
                        step(abs(step) <= 1e-9) = old(abs(step) <= 1e-9);
                        D.grid(step);
                    end
                case 'array_polar'
                    D.wheel(p);
                case 'move'
                    if two
                        D.shift(q(2, :) - q(1, :), false);
                        D.use('select');
                    end
                case 'copy'
                    if two
                        D.shift(q(2, :) - q(1, :), true);
                        D.back();
                    end
                case 'rotate'
                    if two
                        d = q(2, :) - q(1, :);
                        D.turn(atan2d(d(2), d(1)));
                    end
                case 'scale'
                    if two
                        D.back();
                        D.say('error', 'sketchpage_factor_typed');
                    end
                case 'mirror'
                    if two
                        D.refuse(D.S.apply('mirror', struct('axis', q, 'copy', D.Opt.keep)));
                        D.use('select');
                    end
                case 'block'
                    D.asBlock(p);
                case 'insert'
                    D.draw('block', struct('p', p), struct('name', D.Opt.name));
                    D.clear();
                case 'offset'
                    a = struct('id', D.Picks(1).id, 'at', p, 'distance', D.Opt.distance);
                    D.refuse(D.S.apply('offset', a));
                    D.clear();
                case {'dim', 'dim_linear', 'dim_aligned'}
                    if two
                        D.Base = struct('kind', D.kindOf(), 'p', q, 'ref', D.Refs, 'dir', 0);
                    end
                case 'gdt'
                    if two
                        D.toleranceFrame(q);
                    end
                case 'datum'
                    if two
                        d = q(2, :) - q(1, :);
                        way = round(atan2d(d(2), d(1)) / 15) * 15;
                        id = D.draw('datum', struct('p', q(1, :), 'dir', way, 'h', D.Opt.height), ...
                            struct('letter', D.Opt.letter));
                        if ~isempty(id)
                            D.nextLetter();
                        end
                        D.clear();
                    end
                case 'surface'
                    D.draw('surface', struct('p', p, 'h', D.Opt.height), struct('Ra', D.Opt.rough));
                    D.clear();
                case 'info'
                    if two
                        d = q(2, :) - q(1, :);
                        D.say('info', 'sketchpage_measured', round(norm(d), 3), round(d(1), 3), ...
                            round(d(2), 3), round(atan2d(d(2), d(1)), 2));
                        D.clear();
                    end
            end
        end

        function pick(D, c)
            % An entity for the tool, and what the tool does with it.
            [id, n] = D.under(c);
            if isempty(id)
                D.say('error', 'sketchpage_nothing_there');
                return
            end
            a = struct('id', id, 'at', c.at);
            new = struct('id', id, 'at', c.at, 'n', n);
            switch D.Tool
                case 'trim'
                    a.erase = xor(strcmp(D.Opt.part, 'goes'), c.add);
                    D.refuse(D.S.apply('trim', a));
                case 'extend'
                    D.refuse(D.S.apply('extend', a));
                case 'split'
                    e = D.S.get(id);
                    if strcmp(e.type, 'circle')     % a circle needs two points
                        D.Picks(end + 1) = new;
                        if isscalar(D.Picks)
                            return
                        end
                        a.id = D.Picks(1).id;
                        a.at = vertcat(D.Picks.at);
                    end
                    D.refuse(D.S.apply('split', a));
                    D.clear();
                case 'offset'
                    D.Picks(end + 1) = new;
                case {'fillet', 'chamfer'}
                    D.Picks(end + 1) = new;
                    if numel(D.Picks) == 2
                        D.corner();
                    end
                case {'dim', 'dim_linear', 'dim_aligned', 'dim_radius', 'dim_diameter'}
                    D.measure(id, n, c);
                case 'dim_angle'
                    [ok, P] = straight(D.S.get(id), n);
                    if ~ok
                        D.say('error', 'sketchpage_need_line');
                        return
                    end
                    D.Picks(end + 1) = new;
                    if numel(D.Picks) == 2
                        [~, A] = straight(D.S.get(D.Picks(1).id), D.Picks(1).n);
                        D.angle(A, P);
                    end
                otherwise                           % a constraint
                    D.Picks(end + 1) = new;
                    kind = D.Tool(numel('constrain_') + 1:end);
                    if numel(D.Picks) == 2 || any(strcmp(kind, {'horizontal', 'vertical', 'fixed'}))
                        D.refuse(D.S.apply('constrain', struct('type', kind, 'ids', [D.Picks.id], ...
                            'at', vertcat(D.Picks.at))));
                        if isempty(D.Note)
                            D.say('info', 'sketchpage_tied');
                        end
                        D.clear();
                    end
            end
        end

        function id = draw(D, type, geom, props)
            % A new entity, tied to what it touches when Auto is on: one step. [] when it
            % was refused.
            if nargin < 4
                props = struct();
            end
            id = [];
            e = struct('type', type, 'geom', geom, 'props', props, 'layer', '');
            [M, msg, made] = gbd.sketch.apply(D.S.Model, 'add', struct('entities', e));
            if ~isempty(msg)
                D.refuse(msg);
                return
            end
            id = made;
            if D.Auto && any(strcmp(type, D.CURVES)) && ~strcmp(D.Tool, 'curve')
                % the drawing stays as it is when there is nothing to tie
                M = gbd.sketch.apply(M, 'constrain', struct('type', 'auto', 'ids', [D.free(M), made]));
            end
            D.S.replace(M);
        end

        function ids = free(D, M)
            % The entities touched that may be tied: still there, on no locked layer.
            k = ismember([M.entities.id], D.Touched) & ismember({M.entities.layer}, openLayers(M)) ...
                & ismember({M.entities.type}, D.CURVES);
            ids = [M.entities(k).id];
        end

        function ids = curves(D)
            % Every line, polyline, circle, arc and point on a visible, unlocked layer.
            M = D.S.Model;
            ids = [M.entities(ismember({M.entities.layer}, openLayers(M)) ...
                & ismember({M.entities.type}, D.CURVES)).id];
        end

        function shape(D, q)
            % A rectangle, polygon, circle or arc once it has its points.
            kind = D.Tool;
            need = 2 + strcmp(kind, 'arc');
            if any(strcmp(kind, {'circle', 'arc'})) && strcmp(D.Opt.(kind), 'three')
                kind = [kind '3'];
                need = 3;
            end
            if size(q, 1) < need
                return
            end
            more = {};
            if strcmp(kind, 'polygon')
                more = {D.Opt.sides};
            end
            [type, geom, msg] = gbd.sketch.shape(kind, q, more{:});
            D.refuse(msg);
            if ~isempty(msg) || isempty(D.draw(type, geom))
                D.back();
            else
                D.clear();
            end
        end

        function path(D, closed)
            % The points as a polyline or as a smooth curve through them.
            geom = struct('p', D.Points, 'closed', closed);
            geom.b = [D.Bulges; zeros(size(D.Points, 1) - numel(D.Bulges), 1)];
            if strcmp(D.Tool, 'curve')
                [~, geom, msg] = gbd.sketch.shape('curve', D.Points);
                D.refuse(msg);
            end
            if ~isempty(geom)
                D.draw('polyline', geom);
            end
            D.clear();
        end

        function onSet(D)
            % The tool has its entities: those that need nothing more are done now.
            n = numel(D.S.Selection);
            switch D.Tool
                case 'erase'
                    D.refuse(D.S.apply('erase'));
                    if isempty(D.Note)
                        D.say('info', 'sketchpage_erased', n);
                    end
                case {'join', 'explode'}
                    [msg, made] = D.S.apply(D.Tool);
                    D.refuse(msg);
                    if ~isempty(made)
                        D.S.select(made);
                    end
                case 'constrain'
                    [msg, made] = D.S.apply('constrain', struct('type', 'auto'));
                    D.refuse(msg);
                    if isempty(msg)
                        D.say('info', 'sketchpage_tied_auto', numel(made));
                    end
                case 'unconstrain'
                    D.refuse(D.S.apply('unconstrain'));
                    if isempty(D.Note)
                        D.say('info', 'sketchpage_untied');
                    end
                otherwise
                    return
            end
            D.use('select');
        end

        function turn(D, angle)
            % The selection turned; with copies it stays and each copy goes one angle further.
            a = struct('ids', D.S.Selection, 'centre', D.Points(1, :), 'angle', angle);
            M = D.S.Model;
            msg = gbd.sketch.refusal();
            for k = 1:D.Opt.copies
                a.copy = true;
                a.angle = k * angle;
                [M, msg] = gbd.sketch.apply(M, 'rotate', a);
                if ~isempty(msg)
                    break
                end
            end
            if D.Opt.copies == 0
                [M, msg] = gbd.sketch.apply(M, 'rotate', a);
            end
            D.refuse(msg);
            if isempty(msg)
                D.S.replace(M);
            end
            D.use('select');
        end

        function grid(D, step)
            % The selection in rows and columns, step [dx dy] mm apart; one step of undo.
            n = [D.Opt.columns, D.Opt.rows];
            [x, y] = meshgrid((0:n(1) - 1) * step(1), (0:n(2) - 1) * step(2));
            by = [x(:), y(:)];
            D.repeated(prod(n), @(M, a) gbd.sketch.apply(M, 'copy', setfield(a, 'by', by(2:end, :)))); %#ok<SFLD>
            if isempty(D.Note)
                [D.Opt.stepx, D.Opt.stepy] = deal(step(1), step(2));
            end
        end

        function wheel(D, centre)
            % The selection around a centre: Opt.count in all, evenly over Opt.sweep. A whole
            % turn has one gap more than a part of one. Copies that do not turn with it keep
            % their look, and the middle of the selection goes along the circle.
            n = D.Opt.count;
            step = D.Opt.sweep / (n - (abs(D.Opt.sweep) < 360));
            ids = [D.S.Model.entities.id];
            box = gbd.sketch.geom.extent(D.S.Model, find(ismember(ids, D.S.Selection)));
            middle = (box(1:2) + box(3:4)) / 2;
            D.repeated(n, @around);

            function [M, msg] = around(M, a)
                a.centre = centre;
                a.copy = true;
                for k = 1:n - 1
                    if D.Opt.follow
                        a.angle = k * step;
                        [M, msg] = gbd.sketch.apply(M, 'rotate', a);
                    else
                        d = middle - centre;
                        c = [cosd(k * step), sind(k * step)];
                        a.by = [c(1) * d(1) - c(2) * d(2), c(2) * d(1) + c(1) * d(2)] - d;
                        [M, msg] = gbd.sketch.apply(M, 'copy', a);
                    end
                    if ~isempty(msg)
                        return
                    end
                end
            end
        end

        function repeated(D, n, make)
            % An array of n: [M, msg] = make(M, a), a the ids of the selection.
            total = n * numel(D.S.Selection);
            if total > D.MOST
                D.say('error', 'sketchpage_array_large', total, D.MOST);
                return
            end
            if n > 1
                [M, msg] = make(D.S.Model, struct('ids', D.S.Selection));
                D.refuse(msg);
                if ~isempty(msg)
                    return
                end
                D.S.replace(M);
            end
            D.use('select');
        end

        function resize(D, factor)
            if ~(factor > 0)
                D.say('error', 'sketchpage_bad_factor');
                return
            end
            D.refuse(D.S.apply('scale', struct('centre', D.Points(1, :), 'factor', factor)));
            D.use('select');
        end

        function asBlock(D, base)
            % The selection as a block under the name of the setting, or the next free one.
            used = {D.S.Model.blocks.name};
            name = D.Opt.name;
            k = 0;
            while isempty(name) || any(strcmpi(used, name))
                k = k + 1;
                name = sprintf('B%d', k);
            end
            [msg, made] = D.S.apply('block', struct('name', name, 'base', base));
            D.refuse(msg);
            D.use('select');
            if isempty(msg)
                D.S.select(made);
                D.Opt.name = name;
                D.say('info', 'sketchpage_block_made', name);
            end
        end

        function corner(D)
            % A fillet or a chamfer between the two entities clicked.
            a = struct('ids', unique([D.Picks.id], 'stable'), 'at', vertcat(D.Picks.at), 'trim', D.Opt.cut);
            if strcmp(D.Tool, 'fillet')
                a.r = D.Opt.radius;
            else
                a.d = D.Opt.leg;
                a.angle = D.Opt.slope;
            end
            D.refuse(D.S.apply(D.Tool, a));
            D.clear();
        end

        function number(D, v, cursor)
            % A single number: the setting the tool asks for, or a length towards the cursor.
            one = size(D.Points, 1) == 1;
            switch D.Tool
                case 'offset'
                    D.option('distance', v);
                case 'fillet'
                    D.option('radius', v);
                case 'chamfer'
                    D.option('leg', v);
                case 'rotate'
                    if one
                        D.turn(v);
                    else
                        D.option('turn', v);
                    end
                case 'scale'
                    if one
                        D.resize(v);
                    else
                        D.option('factor', v);
                    end
                case 'array_polar'
                    D.option('count', v);
                case 'polygon'
                    if one
                        D.towards(v, cursor);
                    else
                        D.option('sides', v);
                    end
                case 'circle'
                    if one && strcmp(D.Opt.circle, 'centre')
                        cursor = D.Points + [1 0];  % the radius, in whatever direction
                    end
                    D.towards(v, cursor);
                otherwise
                    D.towards(v, cursor);
            end
        end

        function towards(D, v, cursor)
            % The point v mm from the last one in the direction of the cursor.
            w = D.preview();
            if isempty(w.from) || strcmp(D.Tool, 'rectangle')
                D.say('error', 'sketchpage_point_first');
                return
            end
            way = [1 0];
            if ~isempty(cursor)
                if ~isempty(w.ortho)
                    cursor = gbd.sketch.geom.ortho(w.ortho, cursor);
                end
                if norm(cursor - w.from) > 1e-9
                    way = (cursor - w.from) / norm(cursor - w.from);
                end
            end
            D.put(w.from + v * way, [0 0], zeros(1, 0));
        end

        function written(D, s)
            % The text typed for a text or a leader.
            q = D.Points;
            h = D.Opt.height;
            if strcmp(D.Tool, 'leader')
                id = D.draw('leader', struct('p', q, 'h', h), struct('text', s, 'tip', D.Opt.tip));
            elseif isempty(s)
                D.say('error', 'sketchpage_text_first');
                return
            else
                id = D.draw('text', struct('p', q, 'h', h, 'dir', mod(D.Opt.tilt, 360)), struct('text', s));
            end
            if ~isempty(id)
                D.clear();
            end
        end

        % ---- dimensions and signs
        function k = kindOf(D)
            % The kind of the dimension the tool draws between two points.
            k = 'auto';
            if ~strcmp(D.Tool, 'dim')
                k = D.Tool(numel('dim_') + 1:end);
            end
        end

        function measure(D, id, n, c)
            % What a dimension of one entity measures: a straight piece from end to end, a
            % round one by its radius or diameter.
            e = D.S.get(id);
            P = gbd.sketch.geom.pieces(e.type, e.geom);
            circular = any(strcmp(D.Tool, {'dim_radius', 'dim_diameter'}));
            if isempty(P)
                D.say('error', 'sketchpage_need_curve');
            elseif P(n, 7) == 0 && ~circular
                D.Picks = struct('id', id, 'at', c.at, 'n', n);
                D.Base = struct('kind', D.kindOf(), 'p', [P(n, 1:2); P(n, 3:4)], ...
                    'ref', [id n; id endOf(e, n)], 'dir', 0);
            elseif P(n, 7) > 0 && (circular || strcmp(D.Tool, 'dim'))
                kind = 'radius';
                if strcmp(D.Tool, 'dim_diameter') || (~circular && strcmp(e.type, 'circle'))
                    kind = 'diameter';
                end
                D.Base = struct('kind', kind, 'p', [P(n, 5:6); P(n, 5:6) + [P(n, 7) 0]], ...
                    'ref', [id, -n * strcmp(e.type, 'polyline'); 0 0], 'dir', 0, 'arc', P(n, 8:9));
            elseif circular
                D.say('error', 'sketchpage_need_round');
            else
                D.say('error', 'sketchpage_need_line');
            end
        end

        function yes = second(D, c)
            % A second line clicked while the dimension of the first waits for its place:
            % the angle between them, or the distance when they are parallel.
            yes = false;
            [id, n] = D.under(c);
            if isempty(id) || ~isscalar(D.Picks) || isequal([id n], [D.Picks.id, D.Picks.n])
                return
            end
            e = D.S.get(id);
            [ok, B] = straight(e, n);
            [first, A] = straight(D.S.get(D.Picks.id), D.Picks.n);
            if ~ok || ~first
                return
            end
            a = (A(3:4) - A(1:2)) / norm(A(3:4) - A(1:2));
            b = (B(3:4) - B(1:2)) / norm(B(3:4) - B(1:2));
            if abs(a(1) * b(2) - a(2) * b(1)) > 1e-9
                yes = true;
                D.Picks(2) = struct('id', id, 'at', c.at, 'n', n);
                D.angle(A, B);
            elseif abs((B(1:2) - A(1:2)) * [-a(2); a(1)]) > 1e-9
                yes = true;
                D.Picks(2) = struct('id', id, 'at', c.at, 'n', n);
                q = [B(1:2); B(3:4)];
                ends = [n, endOf(e, n)];
                [~, j] = min(vecnorm(q - D.Base.p(1, :), 2, 2));
                D.Base = struct('kind', 'fixed', 'p', [D.Base.p(1, :); q(j, :)], ...
                    'ref', [D.Base.ref(1, :); id ends(j)], 'dir', mod(atan2d(a(2), a(1)) + 90, 180));
            end
        end

        function angle(D, A, B)
            % The angle between two straight pieces waits for its place. Its legs go to the
            % sides of the corner that were clicked.
            [x, y] = gbd.sketch.geom.meet(A, B);
            corner = [x(1), y(1)];
            if any(isnan(corner))
                D.say('error', 'sketchpage_parallel');
                D.Picks(end) = [];
                return
            end
            legs = zeros(2);
            pieces = [A; B];
            for k = 1:2
                ends = [pieces(k, 1:2); pieces(k, 3:4)];
                [far, j] = max((ends - corner) * (D.Picks(k).at - corner).');
                if far <= 1e-9
                    [~, j] = max(vecnorm(ends - corner, 2, 2));
                end
                legs(k, :) = ends(j, :);
            end
            D.Base = struct('kind', 'angle', 'p', [corner; legs], ...
                'ref', [0 0; D.Picks(1).id, D.Picks(1).n; D.Picks(2).id, D.Picks(2).n], 'dir', 0);
        end

        function dimension(D, at)
            % The dimension put at its place.
            B = D.Base;
            kind = B.kind;
            dir = B.dir;
            p = B.p;
            switch kind
                case {'auto', 'linear'}
                    [facing, dir] = gbd.sketch.Desk.facing(p, at);
                    if strcmp(kind, 'auto')
                        kind = facing;
                    end
                case 'fixed'
                    kind = 'linear';
                case {'radius', 'diameter'}
                    d = at - p(1, :);
                    if norm(d) > 1e-9
                        a = atan2d(d(2), d(1));
                        if strcmp(kind, 'radius') && ~onArc(B.arc, a) && onArc(B.arc, a + 180)
                            d = -d;                 % the arrow touches the arc itself
                        end
                        p(2, :) = p(1, :) + norm(p(2, :) - p(1, :)) * d / norm(d);
                    end
            end
            id = D.draw('dim', struct('p', p, 'at', at, 'dir', dir, 'h', D.Opt.height, 'ref', B.ref), ...
                struct('kind', kind));
            if ~isempty(id)
                D.clear();
            end
        end

        function toleranceFrame(D, q)
            % A tolerance frame at the second point with a leader from its side to the first.
            o = D.Opt;
            datums = regexp(o.datums, '[^\s,;|]+', 'match');
            props = struct('characteristic', o.characteristic, 'value', o.tolerance, 'zone', o.zone, ...
                'modifier', o.modifier, 'datums', {datums});
            g = struct('p', q(2, :), 'h', o.height);
            [e, msg] = gbd.sketch.entity('gdt', g, props);
            if ~isempty(msg)
                D.refuse(msg);
                D.back();
                return
            end
            b = gbd.cad.drw.bounds(gbd.sketch.prims(D.S.Model, e, 'tr'));
            side = [b(1), (b(2) + b(4)) / 2];
            if q(1, 1) > (b(1) + b(3)) / 2
                side(1) = b(3);
            end
            g.leader = [q(1, :); side];
            D.draw('gdt', g, props);
            D.clear();
        end

        function nextLetter(D)
            % The datum letter after the one just used.
            L = gbd.cad.drw.datumLetters(23);
            k = find(strcmp(L, D.Opt.letter), 1);
            if ~isempty(k) && k < numel(L)
                D.Opt.letter = L{k + 1};
            end
        end
    end
end

function c = completed(c, p)
% The fields of a click left out. type stays [] when the canvas showed nothing about it.
blank = struct('at', p, 'type', [], 'hit', [], 'tol', 1, 'grid', 0, 'add', false, 'typed', false);
for f = reshape(fieldnames(blank), 1, [])
    if ~isfield(c, f{1})
        c.(f{1}) = blank.(f{1});
    end
end
c.at = reshape(double(c.at), 1, 2);
end

function names = openLayers(M)
% The names of the visible, unlocked layers of a drawing.
names = {M.layers([M.layers.visible] & ~[M.layers.locked]).name};
end

function [ok, P] = straight(e, n)
% The piece n of an entity and whether it is a straight one.
P = zeros(0, 9);
if ~isempty(e)
    P = gbd.sketch.geom.pieces(e.type, e.geom);
end
ok = n >= 1 && n <= size(P, 1);
if ok
    P = P(n, :);
    ok = P(7) == 0;
end
end

function tf = onArc(arc, a)
% The direction a [deg] is within an arc [start, sweep] (gbd.sketch.geom.pieces).
if arc(2) > 0
    tf = mod(a - arc(1), 360) <= arc(2);
else
    tf = mod(arc(1) - a, 360) <= -arc(2);
end
end

function m = endOf(e, n)
% The number of the place where the piece n of an entity ends.
m = n + 1;
if strcmp(e.type, 'polyline') && e.geom.closed && m > size(e.geom.p, 1)
    m = 1;
end
end
