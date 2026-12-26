classdef SketchPage < gbd.tools.Page
%SKETCHPAGE The page of the tool Drawing workspace (Çizim çalışma alanı), cad.sketch.
%   P = gbd.tools.cad.SketchPage(parent, ctx) is a free drawing sheet in parent, the panel
%   the shell gives it, with ctx the shell. It opens empty and needs no design.
%   P = gbd.tools.cad.SketchPage(parent, ctx, opts), for the tests: printers, print and catia
%   take the place of the functions printers, toPrinter and catia of gbd.sketch.out.
%
%   The drawing and its tools are in MATLAB (Desk, gbd.sketch.Desk). The page shows them in
%   one HTML view (sketch/sketch.html): ribbon, canvas, layers, properties, command line.
%   The canvas zooms, pans, looks for snap points and draws the line to the cursor by itself;
%   only a click, a line typed or a setting comes to MATLAB (receive). After each one the
%   page sends the entities that changed and the state of the tool (State). So the mouse
%   never waits for MATLAB.
%
%   What the user can do is there as methods too; a test needs no mouse:
%     tool(P, name)              a tool or command (gbd.sketch.commands)
%     click(P, p, c)             a click at p [x y] mm (gbd.sketch.Desk, click)
%     command(P, text, cursor)   a line typed in the command line
%     key(P, name)               'enter', 'escape', 'delete'
%     receive(P, op, a)          any other message of the view, a its fields
%     newDrawing(P), openDrawing(P), saveDrawing(P, asNew)    the drawing's own file,
%                                FILE_EXT: the text of gbd.sketch.encode, read back after
%                                it is written
%     showDrawing(P, M, name)    the drawing M, a value of gbd.sketch.empty, on the page
%     openDxf(P)                 a DXF file of any program (gbd.sketch.readDxf)
%     openSheet(P, id)           the drawing of a part of the design (gbd.sketch.fromSheet);
%                                without id the view shows the parts to choose from
%     toSheet(P, id)             the drawing onto the sheet id of the design, where CATIA draws it
%                                too; without id the view shows the sheets to choose from. A sheet
%                                that is open to be edited (Sheet) goes back to where it came from
%     setPaper(P, key, value)    a field of the paper (gbd.sketch.paper), 'fitscale' or 'centre'
%     output(P, name)            one of outputs(P)
%     printOn(P, printer)        the drawing on that printer; output 'print' lets the view show
%                                the printers to choose from
%     picture(P)                 what the view was sent last: Setup, Drawing, State
%   The drawing is kept with the project (toolInputs, field drawing); setInputs shows the
%   one a project brings. The field sheet makes it a sheet that is open to be edited
%   (gbd.tools.cad.sheetToEdit); the page Drawings puts both there before it opens this page.
%
%   outputs(P) lists the ways a drawing leaves the workspace, the group Çıktı of the ribbon:
%   PDF, picture and printer show the paper of the drawing, at its scale and never cut off; a
%   drawing that does not fit is not put out, and the page says which scale or paper would do.
%   DXF and the sketch in CATIA have the drawing itself in its real size, the CATIA drawing
%   both. The user chooses the file; what was written is read back or measured where the format
%   allows it, and the page says what it is.

    properties (Constant)
        FILE_EXT = '.rgbsketch'
        % the ribbon: group, its large buttons, its small ones
        RIBBON = {
            'file', {}, {'new', 'open', 'save', 'saveas', 'opendxf', 'sheet', 'to_sheet'}
            'draw', {'line', 'polyline', 'circle', 'arc'}, {'rectangle', 'polygon', 'curve', 'point', 'hatch'}
            'edit', {'trim', 'offset', 'move'}, {'extend', 'fillet', 'chamfer', 'split', 'join', 'explode', ...
                'copy', 'rotate', 'mirror', 'scale', 'array_rect', 'array_polar', 'erase', 'undo', 'redo'}
            'note', {'dim', 'text'}, {'dim_linear', 'dim_aligned', 'dim_radius', 'dim_diameter', 'dim_angle', ...
                'leader', 'gdt', 'datum', 'surface'}
            'tie', {}, {'constrain_horizontal', 'constrain_vertical', 'constrain_parallel', ...
                'constrain_perpendicular', 'constrain_tangent', 'constrain_equal', 'constrain_concentric', ...
                'constrain_coincident', 'constrain_on', 'constrain_fixed', 'constrain', 'unconstrain'}
            'pick', {'select'}, {'everything', 'info', 'block', 'insert'}}
    end

    properties (SetAccess = private)
        Desk                    % the tools and the drawing (gbd.sketch.Desk)
        View = []               % uihtml: the view, [] before the page is opened
        File = ''               % the drawing's own file, '' before it has one
        Name = ''               % the name of a drawing another page put here
        Sheet = []              % the sheet that is open to be edited (gbd.tools.cad.sheetToEdit)
        Offered = []            % what the view offered last to choose from: title, op, items
        Ready = false           % the view has loaded and takes messages
        State = []              % the state sent last
    end

    properties (Access = private)
        Setup = []              % the ribbon, texts and commands sent last
        Drawing = []            % the entities sent last
        Shown = []              % the drawing the view shows, [] before one
        ShownLang = ''
        Saved = 0               % the revision in the file
        Kept = 0                % the revision with the project
        Given = []              % the inputs with the project
        Unfitted = false        % the view has just loaded: the drawing is to fill it
        Opts
    end

    methods
        function P = SketchPage(parent, ctx, opts)
            P@gbd.tools.Page(parent, ctx, 'cad.sketch');
            P.Opts = struct('printers', @gbd.sketch.out.printers, 'print', @gbd.sketch.out.toPrinter, ...
                'catia', @gbd.sketch.out.catia);
            if nargin > 2
                for f = reshape(fieldnames(opts), 1, [])
                    P.Opts.(f{1}) = opts.(f{1});
                end
            end
            P.Desk = gbd.sketch.Desk();
            setInputs(P, toolInputs(ctx, P.Id));
            if strcmp(parent.Visible, 'on')
                buildView(P);
            end                                     % else when the shell opens the page
        end

        function relabel(P)
            relabel@gbd.tools.Page(P);
            refresh(P);
        end

        function shown(P, isShown)
            if isShown
                if ~isequal(toolInputs(P.Ctx, P.Id), P.Given)   % another page put a drawing there
                    setInputs(P, toolInputs(P.Ctx, P.Id));
                end
                buildView(P);
                send(P, 'Focus', struct());
            end
        end

        function takenOut(P)
            P.Ready = false;                    % the view loads again and asks for the drawing
        end

        function setInputs(P, S)
            % The drawing of a project, or an empty one.
            text = '';
            if isstruct(S) && isscalar(S) && isfield(S, 'drawing')
                text = S.drawing;
            end
            [M, msg] = gbd.sketch.decode(text);
            place(P, M, '');
            if ~isempty(text) && isempty(msg) && isfield(S, 'sheet') && ischar(S.sheet)
                P.Sheet = jsondecode(S.sheet);
                P.Name = P.Sheet.id;
                P.Desk.say('info', 'sketchpage_edit_opened', P.Sheet.id);
            end
            P.Desk.refuse(msg);
            P.Kept = P.Desk.S.Revision;
            P.Given = S;
            refresh(P);
            send(P, 'Fit', struct());
        end

        % ---- what the user does
        function tool(P, name)
            receive(P, 'tool', struct('name', name));
        end

        function click(P, p, c)
            if nargin < 3
                c = struct();
            end
            c.p = p;
            receive(P, 'click', c);
        end

        function command(P, text, cursor)
            if nargin < 3
                cursor = [];
            end
            receive(P, 'type', struct('text', text, 'cursor', cursor));
        end

        function key(P, name)
            receive(P, name, struct());
        end

        function receive(P, op, a)
            % One message of the view: op and its fields a. What cannot be done is said on
            % the page; an unexpected error goes to the shell, the drawing stays.
            if nargin < 3
                a = struct();
            end
            try
                perform(P, char(op), a);
            catch err
                reportError(P.Ctx, err);
            end
            refresh(P);
        end

        % ---- the drawing's own file
        function newDrawing(P)
            % An empty sheet; the user is asked first when the drawing is in no file.
            if mayLeave(P)
                place(P, gbd.sketch.empty(), '');
                refresh(P);
            end
        end

        function showDrawing(P, M, name)
            % The drawing M on the page; name is shown as its name ('' for none).
            place(P, M, '');
            P.Name = char(name);
            refresh(P);
            send(P, 'Fit', struct());
        end

        function openDrawing(P)
            if ~mayLeave(P)
                return
            end
            file = askOpenFile(P.Ctx, P.FILE_EXT);
            if isempty(file)
                return
            end
            [~, name, ext] = fileparts(file);
            [M, msg, ok] = readDrawing(file);
            if ~ok
                P.Desk.say('error', 'sketchpage_open_failed', [name ext]);
            else
                place(P, M, file);
                P.Desk.refuse(msg);
                if isempty(msg)
                    P.Desk.say('info', 'sketchpage_opened', [name ext]);
                end
                send(P, 'Fit', struct());
            end
            refresh(P);
        end

        function saveDrawing(P, asNew)
            % The drawing written to its file; the user is asked for one the first time or
            % with asNew. The file is read back: it holds the same drawing.
            if nargin < 2
                asNew = false;
            end
            file = P.File;
            if isempty(file) || asNew
                name = [gbd.ui.str('sketchpage_file_name', language(P.Ctx)), P.FILE_EXT];
                if ~isempty(file)
                    name = file;
                end
                file = askSaveFile(P.Ctx, P.FILE_EXT, name);
                if isempty(file)
                    return
                end
                if ~endsWith(file, P.FILE_EXT, 'IgnoreCase', true)
                    file = [file, P.FILE_EXT];
                end
            end
            [~, name, ext] = fileparts(file);
            M = P.Desk.S.Model;
            try
                gbd.io.writeAtomic(file, gbd.sketch.encode(M));
                [N, msg, ok] = readDrawing(file);
                ok = ok && isempty(msg) && isequaln(N, M);
            catch err
                if ~strcmp(err.identifier, 'gbd:io:write')
                    rethrow(err);
                end
                ok = false;
            end
            if ok
                P.File = file;
                P.Saved = P.Desk.S.Revision;
                P.Desk.say('info', 'sketchpage_saved', [name ext]);
            else
                P.Desk.say('error', 'sketchpage_save_failed', [name ext]);
            end
            refresh(P);
        end

        function tf = changed(P)
            % The drawing has something that is not in its file.
            S = P.Desk.S;
            tf = S.Revision ~= P.Saved && (~isempty(S.Model.entities) || ~isempty(P.File));
        end

        function L = outputs(~)
            % The outputs of a drawing, rows of a name (texts sketchpage_tool_<name> and
            % sketchpage_tip_<name>) and what it does, @(P) ...
            L = {'pdf', @(P) toFile(P, 'pdf')
                'dxf', @(P) toFile(P, 'dxf')
                'png', @(P) toFile(P, 'png')
                'print', @(P) askPrinter(P)
                'catpart', @(P) toCatia(P, 'part')
                'catdrawing', @(P) toCatia(P, 'drawing')};
        end

        function output(P, name)
            receive(P, 'tool', struct('name', name));
        end

        function printOn(P, printer)
            receive(P, 'print', struct('id', printer));
        end

        function setPaper(P, key, value)
            receive(P, 'paper', struct('key', key, 'value', value));
        end

        function openDxf(P)
            if ~mayLeave(P)
                return
            end
            file = askOpenFile(P.Ctx, '.dxf');
            if isempty(file)
                return
            end
            [~, name, ext] = fileparts(file);
            [M, R] = gbd.sketch.readDxf(file);
            if ~strcmp(R.state, 'read')
                P.Desk.say('error', ['sketchpage_dxf_' R.state], [name ext]);
                refresh(P);
                return
            end
            place(P, M, '');
            P.Name = name;
            more = {{'sketchpage_dxf_opened', [name ext], numel(M.entities)}};
            if ~isempty(R.unit)
                more{end + 1} = {'sketchpage_dxf_unit', {gbd.ui.str(['sketchpage_unit_' R.unit], 'tr'), ...
                    gbd.ui.str(['sketchpage_unit_' R.unit], 'en')}};
            end
            if R.smooth > 0
                more{end + 1} = {'sketchpage_dxf_smooth', R.smooth};
            end
            if ~isempty(R.left)
                kinds = arrayfun(@(k) sprintf('%s (%d)', k.type, k.count), R.left, 'UniformOutput', false);
                more{end + 1} = {'sketchpage_dxf_left', sum([R.left.count]), strjoin(kinds, ', ')};
            end
            tell(P, 'info', more{:});
            refresh(P);
            send(P, 'Fit', struct());
        end

        function openSheet(P, id)
            % The drawing of the part id of the design. Without id the view shows the names of
            % the parts that are made; a click on one comes back here.
            S = gbd.tools.cad.JobState.of(P.Ctx);
            designChanged(S, P.Ctx);
            if isempty(S.All) || isempty(S.All.parts)
                P.Desk.say('error', 'sketchpage_sheet_no_design');
                refresh(P);
                return
            end
            lang = language(P.Ctx);
            parts = S.All.parts(strcmp({S.All.parts.make_buy}, 'make') & [S.All.parts.group] ~= 6);
            if nargin < 2
                offer(P, 'sheets', 'sheet', {parts.id}, {parts.(['name_' lang])});
                refresh(P);
                return
            elseif ~mayLeave(P)
                return
            end
            part = parts(strcmp({parts.id}, id));
            try
                D = gbd.cad.drawingPlan(S.All, struct('res', designResult(P.Ctx), 'lang', lang, 'include', {{part.id}}));
                M = gbd.sketch.fromSheet(D.sheets(1));
            catch err                               % the other pages show this design all the same
                reportError(P.Ctx, err);
                P.Desk.say('error', 'sketchpage_sheet_failed');
                refresh(P);
                return
            end
            place(P, M, '');
            P.Name = part.(['name_' lang]);
            P.Desk.say('info', 'sketchpage_sheet_opened', {part.name_tr, part.name_en}, gbd.sketch.paperScales(M.paper.scale));
            refresh(P);
            send(P, 'Fit', struct());
        end

        function toSheet(P, id)
            designChanged(gbd.tools.cad.JobState.of(P.Ctx), P.Ctx);     % no other page may have asked
            S = gbd.tools.cad.DrawingState.of(P.Ctx);
            L = list(S, P.Ctx);
            lang = language(P.Ctx);
            M = P.Desk.S.Model;
            if ~isempty(P.Sheet)
                goBack(P, S);
            elseif isempty(L)
                P.Desk.say('error', 'sketchpage_sheet_no_design');
            elseif isempty(gbd.sketch.geom.flat(M).entities)
                P.Desk.say('error', 'sketchpage_empty');
            elseif nargin < 2
                offer(P, 'to_sheet', 'to_sheet', {L.id}, {L.(['name_' lang])});
            else
                part = L(strcmp({L.id}, id)).partId;
                if isempty(drawn(S, part).entities) || confirmAction(P.Ctx, ...
                        gbd.ui.str('sketchpage_to_sheet_replace', lang), gbd.ui.str('sketchpage_to_sheet_replace_yes', lang))
                    take(S, P.Ctx, part, struct('changes', [], 'added', M));
                    P.Desk.say('info', 'sketchpage_to_sheet_added', id);
                end
            end
            refresh(P);
        end

        function id = exportWhy(~)
            % A drawing is saved by the page itself.
            id = 'page_export_sketch';
        end

        function s = picture(P)
            s = struct('Setup', P.Setup, 'Drawing', P.Drawing, 'State', P.State);
        end

        function mouse(P, kind, p, more)
            % The mouse of the view itself, for the tests: kind 'move', 'down', 'up' or 'wheel'
            % at p [x y] mm; more a struct with button, ctrl, shift or delta.
            if nargin < 4
                more = struct();
            end
            more.kind = kind;
            more.p = p;
            send(P, 'Mouse', more);
        end

        function awaitView(P, seconds)
            % Waits until the view has loaded, at most so many seconds (pictures, tests).
            t = tic;
            while ~P.Ready && toc(t) < seconds
                pause(0.05);
            end
            drawnow;
        end
    end

    methods (Access = private)
        function buildView(P)
            % The view, made when its panel shows: a page the shell only builds loads none.
            if isempty(P.View)
                g = uigridlayout(P.Root, [1 1], 'Padding', [0 0 0 0], 'BackgroundColor', P.WHITE);
                P.View = uihtml(g, 'HTMLEventReceivedFcn', @(~, e) fromView(P, e));
                P.View.HTMLSource = fullfile(fileparts(mfilename('fullpath')), 'sketch', 'sketch.html');
            end
        end

        function fromView(P, e)
            % A message of the view: JSON with op and the fields of the message.
            a = jsondecode(char(e.HTMLEventData));
            receive(P, a.op, rmfield(a, 'op'));
        end

        function perform(P, op, a)
            D = P.Desk;
            switch op
                case 'ready'
                    P.Ready = true;
                    P.Shown = [];
                    P.ShownLang = '';
                    P.Unfitted = true;
                case 'trouble'
                    error('gbd:sketch:view', 'The view of the drawing workspace: %s', char(a.text));
                case 'tool'
                    start1(P, char(a.name));
                case 'click'
                    D.click(point(a.p), clickOf(a));
                case 'type'
                    cursor = [];
                    if isfield(a, 'cursor')
                        cursor = point(a.cursor);
                    end
                    name = '';
                    if ~strcmp(D.wants(), 'text')
                        name = gbd.sketch.parseCommand(a.text).name;
                    end
                    D.type(char(a.text), cursor);
                    if strcmp(name, 'fit')
                        send(P, 'Fit', struct());
                    elseif strcmp(name, 'layer')
                        send(P, 'Panel', struct());
                    end
                case 'enter'
                    D.enter();
                case 'escape'
                    D.escape();
                case 'delete'
                    if ~isempty(D.S.Selection)
                        D.start('erase');
                    end
                case 'box'
                    D.box(reshape(double(a.box), 2, 2), a.crossing, a.add);
                case 'everything'
                    start1(P, 'everything');
                case 'shift'
                    by = [number(a.dx), number(a.dy)];
                    if ~all(isfinite(by))
                        D.say('error', 'sketchpage_bad_number');
                    else
                        D.shift(by, isfield(a, 'copy') && isequal(a.copy, true));
                    end
                case 'drag'
                    D.drag(a.id, a.n, point(a.p), clickOf(a));
                case 'option'
                    setOption(P, char(a.name), a.value);
                case 'switch'
                    D.(char(a.name)) = isequal(a.on, true);     % Snap, Ortho or Auto
                case 'modes'
                    D.Modes = D.SNAPS(ismember(D.SNAPS, cellstr(a.modes)));
                case 'layer'
                    layer(P, a);
                case 'paper'
                    paper(P, char(a.key), a.value);
                case 'sheet'
                    openSheet(P, char(a.id));
                case 'to_sheet'
                    toSheet(P, char(a.id));
                case 'print'
                    toPrinter(P, char(a.id));
                case 'property'
                    property(P, char(a.key), a.value);
                case 'dimension'
                    editDimension(P, a.id, char(a.how), a.value);
                case 'untie'
                    D.refuse(D.S.apply('unconstrain', struct('ids', a.id)));
            end
        end

        function start1(P, name)
            % A button of the ribbon or a command.
            D = P.Desk;
            out = outputs(P);
            k = find(strcmp(out(:, 1), name), 1);
            if ~isempty(k)
                out{k, 2}(P);
                return
            end
            switch name
                case 'new'
                    newDrawing(P);
                case 'open'
                    openDrawing(P);
                case 'save'
                    saveDrawing(P);
                case 'saveas'
                    saveDrawing(P, true);
                case 'opendxf'
                    openDxf(P);
                case 'sheet'
                    openSheet(P);
                case 'to_sheet'
                    toSheet(P);
                case 'everything'
                    if ~strcmp(D.wants(), 'select')
                        D.start('select');
                    end
                    D.everything();
                case 'fit'
                    send(P, 'Fit', struct());
                otherwise
                    D.start(name);
            end
        end

        function goBack(P, S)
            % What was changed on the sheet that is open to be edited goes to the design, and the
            % page shows what the design makes of it.
            id = P.Sheet.id;
            ov = gbd.sketch.toOverrides(P.Desk.S.Model, gbd.sketch.decode(P.Sheet.base));
            if ~any(strcmp({list(S, P.Ctx).id}, id))
                P.Desk.say('error', 'sketchpage_to_sheet_gone');
            elseif isempty(ov.changes) && isempty(ov.added) && ov.left == 0 && isempty(drawn(S, P.Sheet.partId).entities)
                P.Desk.say('info', 'sketchpage_to_sheet_none');
            else
                take(S, P.Ctx, P.Sheet.partId, ov);
                in = gbd.tools.cad.sheetToEdit(P.Ctx, id);
                setToolInputs(P.Ctx, P.Id, in);
                setInputs(P, in);
                done = {'sketchpage_to_sheet_done', id, numel(ov.changes)};
                if ov.left > 0
                    tell(P, 'warning', done, {'sketchpage_to_sheet_left', ov.left});
                else
                    tell(P, 'info', done);
                end
            end
        end

        function place(P, M, file)
            % Another drawing: it is not changed until the user draws.
            P.Desk.open(gbd.sketch.Sketch(M));
            P.File = file;
            P.Name = '';
            P.Sheet = [];
            P.Saved = P.Desk.S.Revision;
            P.Kept = -1;
            P.Shown = [];
        end

        function tf = mayLeave(P)
            % The drawing may be replaced: it is saved, empty, or the user agrees.
            tf = true;
            if changed(P)
                lang = language(P.Ctx);
                tf = confirmAction(P.Ctx, gbd.ui.str('sketchpage_leave', lang), gbd.ui.str('sketchpage_leave_yes', lang));
            end
        end

        % ---- settings, layers, properties
        function setOption(P, name, value)
            D = P.Desk;
            if isnumeric(D.Opt.(name))
                value = number(value);
            end
            D.option(name, value);
        end

        function layer(P, a)
            % A change in the list of layers: do 'use', 'add', 'set' (field and value),
            % 'remove'.
            D = P.Desk;
            b = struct('name', char(a.name));
            if strcmp(a.do, 'set')
                v = a.value;
                if any(strcmp(a.field, {'color', 'width'}))
                    v = number(v);
                end
                b.(char(a.field)) = v;
            end
            msg = D.S.apply(['layer_' char(a.do)], b);
            D.answer(msg);
            if isempty(msg) && strcmp(a.do, 'add')
                D.S.apply('layer_use', b);
            end
        end

        % ---- the paper and the outputs
        function paper(P, key, value)
            % A field of the paper as the panel sends it; 'fitscale' takes the largest scale
            % at which the drawing fits, 'centre' lets the paper follow the drawing again.
            D = P.Desk;
            switch key
                case 'fitscale'
                    [value, ~] = gbd.sketch.out.proposal(D.S.Model);
                    if isnan(value)
                        tooLarge(P, D.S.Model, gbd.sketch.out.layout(D.S.Model));
                        return
                    end
                    D.answer(D.S.apply('paper', struct('scale', value)));
                    D.say('info', 'sketchpage_scale_set', gbd.sketch.paperScales(value));
                    return
                case 'centre'
                    [key, value] = deal('at', []);
                case 'scale'
                    value = str2double(value);
                case 'upright'
                    value = strcmp(value, 'standing');
            end
            D.answer(D.S.apply('paper', struct(key, value)));
        end

        function W = sheetOf(P)
            % The drawing on its paper, [] when there is nothing to show or it does not fit.
            M = P.Desk.S.Model;
            W = [];
            if isempty(gbd.sketch.geom.flat(M).entities)
                P.Desk.say('error', 'sketchpage_empty');
                return
            end
            page = gbd.sketch.out.page(M, language(P.Ctx));
            if page.fits
                W = page;
            else
                tooLarge(P, M, page);
            end
        end

        function tooLarge(P, M, L)
            % Why the drawing does not fit on its paper, and which scale or paper would do.
            now = {M.paper.size, gbd.sketch.paperScales(M.paper.scale)};
            [scale, size1] = gbd.sketch.out.proposal(M);
            if ~isempty(M.paper.at) && all(L.need <= L.room)
                next = {'sketchpage_over_place'};
            elseif isnan(scale) && isempty(size1)
                next = {'sketchpage_over_none'};
            elseif isempty(size1)
                next = {'sketchpage_over_scale', gbd.sketch.paperScales(scale)};
            elseif isnan(scale)
                next = {'sketchpage_over_size', size1};
            else
                next = {'sketchpage_over_both', gbd.sketch.paperScales(scale), size1};
            end
            n = num2cell(round([L.need, L.room]));
            tell(P, 'error', [{'sketchpage_over'}, now, n], next);
        end

        function toFile(P, kind)
            % The drawing as a PDF, a picture or a DXF file the user names.
            M = P.Desk.S.Model;
            D = P.Desk;
            if strcmp(kind, 'dxf')
                if isempty(M.entities)
                    D.say('error', 'sketchpage_empty');
                    return
                end
            else
                W = sheetOf(P);
                if isempty(W)
                    return
                end
            end
            file = askFile(P, ['.' kind]);
            if isempty(file)
                return
            end
            [~, name, ext] = fileparts(file);
            look = {[name ext], M.paper.size, gbd.sketch.paperScales(M.paper.scale)};
            try
                switch kind
                    case 'pdf'
                        gbd.sketch.out.pdf(file, W);
                        done = {[{'sketchpage_pdf_done'}, look]};
                        ok = gbd.report.checkPdf(file).ok;
                    case 'png'
                        dpi = gbd.sketch.out.png(file, W);
                        done = {[{'sketchpage_png_done'}, look, {dpi}]};
                        ok = isfile(file);
                    case 'dxf'
                        [ok, notes] = gbd.sketch.out.dxf(file, M, language(P.Ctx));
                        done = {{'sketchpage_dxf_done', [name ext]}};
                        for one = notes
                            done{end + 1} = one; %#ok<AGROW>
                        end
                end
            catch err
                ok = false;
                if strcmp(err.identifier, 'gbd:sketch:font')
                    D.say('error', 'sketchpage_font_missing');
                    return
                elseif ~strcmp(err.identifier, 'gbd:io:write')
                    reportError(P.Ctx, err);
                end
            end
            if ok
                tell(P, 'info', done{:});
            else
                D.say('error', 'sketchpage_output_failed', [name ext]);
            end
        end

        function askPrinter(P)
            % The printers of this computer in the view; a click on one prints (printOn).
            if isempty(sheetOf(P))
                return
            end
            names = P.Opts.printers();
            if isempty(names)
                P.Desk.say('error', 'sketchpage_print_none');
            else
                offer(P, 'printers', 'print', names, names);
            end
        end

        function toPrinter(P, printer)
            W = sheetOf(P);
            if isempty(W)
                return
            end
            Q = P.Desk.S.Model.paper;
            more = {};
            if strcmp(printer, 'Microsoft Print to PDF')    % it would ask in a window of its own
                more = {askFile(P, '.pdf')};
                if isempty(more{1})
                    return
                end
            end
            [how, why] = P.Opts.print(W, printer, more{:});
            args = struct('printed', {{printer, Q.size, gbd.sketch.paperScales(Q.scale)}}, ...
                'no_paper', {{printer, Q.size}}, 'failed', {{why}});
            tone = 'error';
            if strcmp(how, 'printed')
                tone = 'info';
            end
            P.Desk.say(tone, ['sketchpage_print_' how], args.(how){:});
        end

        function offer(P, title, op, ids, names)
            % A question in the view with a button for each answer; a click on one comes back
            % as the message op with its id.
            P.Offered = struct('title', title, 'op', op);
            P.Offered.items = cellfun(@(i, n) struct('id', i, 'name', n), ids, names, 'UniformOutput', false);
            send(P, 'Offer', P.Offered);
        end

        function toCatia(P, kind)
            % The lines as the sketch of a part, or the paper as a drawing, in CATIA.
            M = P.Desk.S.Model;
            ext = '.CATPart';
            if strcmp(kind, 'drawing')
                ext = '.CATDrawing';
                if isempty(sheetOf(P))
                    return
                end
            end
            file = askFile(P, ext);
            if isempty(file)
                return
            end
            P.Desk.say('info', 'sketchpage_catia_busy');
            refresh(P);
            drawnow
            D = P.Desk;
            [~, name] = fileparts(file);
            try
                r = P.Opts.catia(M, kind, file, language(P.Ctx));
            catch err
                if ~any(strcmp(err.identifier, {'gbd:io:write', 'gbd:cad:staging'}))
                    reportError(P.Ctx, err);
                end
                D.say('error', 'sketchpage_output_failed', [name ext]);
                return
            end
            switch r.state
                case 'done'
                    said = {'sketchpage_catpart_done', name, r.curves, round(r.length, 3), file};
                    if strcmp(kind, 'drawing')
                        said = {'sketchpage_catdrawing_done', name, M.paper.size, ...
                            gbd.sketch.paperScales(M.paper.scale), r.curves, r.texts, file};
                    end
                    tell(P, 'info', said, {['sketchpage_catia_opened_' r.opened]});
                case 'off'
                    tell(P, 'error', struct('tr', r.tr, 'en', r.en), {'sketchpage_catia_off'});
                case 'nothing'
                    D.say('error', 'sketchpage_catia_nothing');
                case 'timeout'
                    D.say('error', 'sketchpage_catia_timeout', round(r.text));
                case 'failed'
                    D.say('error', 'sketchpage_catia_failed', r.step, r.text);
                case 'differs'
                    what = gbd.calc.shared.say('sketchpage_catia_count', r.want(1), r.curves);
                    if r.want(1) == r.curves
                        what = gbd.calc.shared.say('sketchpage_catia_length', round(r.want(2), 3), round(r.length, 3));
                    end
                    D.say('error', 'sketchpage_catia_differs', what);
            end
        end

        function file = askFile(P, ext)
            % The file for an output, under the name of the drawing; '' when the user gives up.
            name = P.Desk.S.Model.paper.title;
            if ~isempty(P.File)
                [~, name] = fileparts(P.File);
            elseif ~isempty(P.Name)
                name = P.Name;
            elseif isempty(name)
                name = gbd.ui.str('sketchpage_file_name', language(P.Ctx));
            end
            name = regexprep(name, '[<>:"/\\|?*\x00-\x1f]', '_');
            file = askSaveFile(P.Ctx, ext, [name ext]);
            if ~isempty(file) && ~endsWith(file, ext, 'IgnoreCase', true)
                file = [file, ext];
            end
        end

        function tell(P, tone, varargin)
            % A message of several sentences: rows {key, args ...} of the dictionary or texts
            % with tr and en.
            t = {'', ''};
            for part = varargin
                one = part{1};
                if isstruct(one)
                    one = {one.tr, one.en};
                else
                    one = gbd.calc.shared.say(one{:});
                end
                t = strtrim(strcat(t, {' '}, one));
            end
            P.Desk.tellBoth(tone, t);
        end

        function property(P, key, value)
            % A field of the properties: of the one entity selected, or the layer of all.
            D = P.Desk;
            ids = D.S.Selection;
            if strcmp(key, 'layer')
                D.answer(D.S.modify(ids, struct('layer', char(value))));
                return
            elseif ~isscalar(ids)
                return
            end
            e = D.S.get(ids);
            if strcmp(key, 'driving')
                how = 'free';
                if isequal(value, true)
                    how = 'drive';
                end
                editDimension(P, ids, how, gbd.sketch.measure(e));
                return
            end
            [change, ok] = changeOf(e, key, value);
            if ~ok
                D.say('error', 'sketchpage_bad_number');
            else
                D.answer(D.S.modify(ids, change));
            end
        end

        function editDimension(P, id, how, value)
            % The value of a dimension: 'drive' changes what it measures, 'free' lets it
            % measure again, 'text' shows another text and changes nothing else.
            D = P.Desk;
            switch how
                case 'drive'
                    v = number(value);
                    if isnan(v)
                        D.say('error', 'sketchpage_bad_number');
                    else
                        D.answer(D.S.apply('drive', struct('id', id, 'value', v)));
                    end
                case 'free'
                    D.answer(D.S.apply('drive', struct('id', id, 'value', [])));
                otherwise
                    D.answer(D.S.modify(id, struct('props', struct('text', strtrim(char(value))))));
            end
        end

        % ---- what the view gets
        function refresh(P)
            % The view up to date: texts after a change of the language, the entities that
            % changed, the state of the tool. The drawing goes to the project as well.
            lang = language(P.Ctx);
            M = P.Desk.S.Model;
            if ~strcmp(P.ShownLang, lang)
                P.Setup = setupOf(P, lang);
                send(P, 'Setup', P.Setup);
                P.Shown = [];
                P.ShownLang = lang;
            end
            if isempty(P.Shown) || P.Desk.S.Revision ~= P.Shown.revision
                P.Drawing = entitiesOf(P, M, lang);
                if ~isempty(P.Drawing)
                    send(P, 'Drawing', P.Drawing);
                end
                P.Shown = struct('revision', P.Desk.S.Revision, 'model', M);
            end
            P.State = stateOf(P, lang);
            send(P, 'State', P.State);
            if P.Unfitted
                P.Unfitted = false;
                send(P, 'Fit', struct());
            end
            keep(P);
        end

        function send(P, name, data)
            if P.Ready
                sendEventToHTMLSource(P.View, name, jsonencode(data));
            end
        end

        function keep(P)
            % The drawing with the project; an empty one on the paper of a new drawing leaves
            % nothing there.
            S = P.Desk.S;
            if S.Revision == P.Kept
                return
            end
            if isempty(S.Model.entities) && numel(S.Model.layers) == numel(gbd.sketch.fixedLayers()) ...
                    && isequal(S.Model.paper, gbd.sketch.paper())
                if ~isempty(toolInputs(P.Ctx, P.Id))
                    setToolInputs(P.Ctx, P.Id, []);
                end
            else
                in = toStruct(S);
                if ~isempty(P.Sheet)
                    in.sheet = jsonencode(P.Sheet);
                end
                setToolInputs(P.Ctx, P.Id, in);
            end
            P.Kept = S.Revision;
            P.Given = toolInputs(P.Ctx, P.Id);
        end

        function s = setupOf(P, lang)
            % The ribbon with its texts, the commands and the words of the view.
            groups = P.RIBBON;
            out = outputs(P);
            if ~isempty(out)
                groups(end + 1, :) = {'output', reshape(out(1:2, 1), 1, []), reshape(out(3:end, 1), 1, [])};
            end
            C = gbd.sketch.commands();
            s = struct();
            s.lang = lang;
            s.ribbon = cell(1, size(groups, 1));
            for k = 1:size(groups, 1)
                g = struct('id', groups{k, 1}, 'title', gbd.ui.str(['sketchpage_group_' groups{k, 1}], lang));
                all1 = [groups{k, 2}, groups{k, 3}];
                g.tools = cell(1, numel(all1));
                for j = 1:numel(all1)
                    t = struct('id', all1{j}, 'big', j <= numel(groups{k, 2}), ...
                        'title', gbd.ui.str(['sketchpage_tool_' all1{j}], lang), ...
                        'tip', gbd.ui.str(['sketchpage_tip_' all1{j}], lang));
                    at = strcmp(C(:, 1), all1{j});
                    t.words = {};
                    if any(at)
                        t.words = C{at, 2};
                    end
                    g.tools{j} = t;
                end
                s.ribbon{k} = g;
            end
            s.commands = cell(1, size(C, 1));       % what the command line completes
            for k = 1:size(C, 1)
                s.commands{k} = struct('id', C{k, 1}, 'title', gbd.ui.str(['sketchpage_tool_' C{k, 1}], lang));
                s.commands{k}.words = C{k, 2};
            end
            T = gbd.ui.str(lang);
            s.text = struct();
            for f = reshape(fieldnames(T), 1, [])
                if startsWith(f{1}, 'sketchpage_ui_')
                    s.text.(f{1}(numel('sketchpage_ui_') + 1:end)) = T.(f{1});
                end
            end
        end

        function s = entitiesOf(P, M, lang)
            % The entities of the drawing for the canvas: all of them, or those that changed
            % since it was shown. The pieces of the curves stand in columns: P their nine
            % numbers (gbd.sketch.geom.pieces), I the entity, L its layer, N the number of
            % the piece in the entity (0 inside a block); marks holds the lines and texts of
            % dimensions, texts and signs. [] when nothing changed.
            E = M.entities;
            ids = [E.id];
            names = {M.layers.name};
            whole = true;
            rows = 1:numel(E);
            gone = zeros(1, 0);
            if ~isempty(P.Shown)
                old = P.Shown.model;
                oldIds = [old.entities.id];
                [in, at] = ismember(ids, oldIds);
                gone = oldIds(~ismember(oldIds, ids));
                order = [oldIds(ismember(oldIds, ids)), ids(~in)];
                % another scale of the paper draws every text and sign anew
                if isequal(order, ids) && isequal(names, {old.layers.name}) && isequaln(M.blocks, old.blocks) ...
                        && M.paper.scale == old.paper.scale
                    whole = false;
                    same = in;
                    for k = find(in)
                        same(k) = isequaln(E(k), old.entities(at(k)));
                    end
                    rows = find(~same);
                end
            end
            s = [];
            if ~whole && isempty(rows) && isempty(gone)
                return
            end
            s = struct();
            s.whole = whole;
            s.layers = names;
            s.gone = gone;
            s.ids = ids(rows);
            type = {E(rows).type};
            s.types = type;
            [~, own] = ismember({E(rows).layer}, names);
            s.own = own;
            curve = ismember(type, {'line', 'polyline', 'circle', 'arc'});
            [Q, row, nr] = gbd.sketch.geom.scene(M, rows(curve));
            [~, layerOf] = ismember({E.layer}, names);
            I = reshape(ids(row), [], 1);
            L = reshape(layerOf(row), [], 1);
            marks = cell(1, 0);
            for k = rows(~curve)
                for e = leaves(M, E(k))             % a placed block as what it shows
                    [~, on] = ismember(e.layer, names);
                    R = gbd.sketch.geom.pieces(e.type, e.geom);
                    if ~isempty(R)
                        Q = [Q; R]; %#ok<AGROW>
                        I = [I; repmat(ids(k), size(R, 1), 1)]; %#ok<AGROW>
                        L = [L; repmat(on, size(R, 1), 1)]; %#ok<AGROW>
                        nr = [nr; zeros(size(R, 1), 1)]; %#ok<AGROW>
                    else
                        m = struct('i', ids(k), 'l', on);
                        m.x = drawnWith(gbd.sketch.prims(M, e, lang));
                        marks{end + 1} = m; %#ok<AGROW>
                    end
                end
            end
            s.P = reshape(Q.', 1, []);
            s.I = I.';
            s.L = L.';
            s.N = nr.';
            s.marks = marks;
        end

        function s = stateOf(P, lang)
            % The state of the tool, the selection, the layers and the settings.
            D = P.Desk;
            M = D.S.Model;
            pickLang = 1 + strcmp(lang, 'en');
            s = struct();
            s.tool = D.Tool;
            s.wants = D.wants();
            s.title = gbd.ui.str(['sketchpage_tool_' D.Tool], lang);
            [key, args] = D.ask();
            t = gbd.calc.shared.say(key, args{:});
            s.ask = t{pickLang};
            v = D.preview();
            v.pts = rowsOf(v.pts);
            v.from = rowsOf(v.from);
            v.ortho = rowsOf(v.ortho);
            v.via = rowsOf(v.via);
            if ~isempty(v.base)
                v.base.p = rowsOf(v.base.p);
                v.base.ref = [];
            end
            s.view = v;
            s.modes = D.modes();
            s.allModes = D.Modes;
            s.Snap = D.Snap;
            s.Ortho = D.Ortho;
            s.Auto = D.Auto;
            s.sel = num2cell(D.S.Selection);
            s.picks = num2cell([D.Picks.id]);
            s.grips = cell(1, 0);
            E = D.S.get(D.S.Selection);
            if numel(E) <= 20 && strcmp(D.Tool, 'select')
                for e = E
                    for one = gbd.sketch.grips(e).'
                        s.grips{end + 1} = [e.id, one.'];
                    end
                end
            end
            s.note = [];
            if ~isempty(D.Note)
                s.note = struct('tone', D.Note.tone, 'text', D.Note.(lang));
            end
            [s.undo, s.redo] = D.S.steps();
            s.count = numel(M.entities);
            s.file = fileName(P, lang);
            s.changed = changed(P);
            s.options = optionFields(D, lang);
            s.layers = layerRows(M, lang);
            s.fields = propertyFields(M, E, lang);
            s.ties = tieRows(M, D.S.Selection, lang);
            L = gbd.sketch.out.layout(M, [0 0 0 0]);
            s.paper = struct('w', L.size(1), 'h', L.size(2), 's', M.paper.scale, 'frame', M.paper.frame, ...
                'area', L.area, 'block', L.block, 'at', M.paper.at, 'size', M.paper.size, ...
                'text', gbd.sketch.paperScales(M.paper.scale));
            s.paperFields = paperFields(M.paper, lang);
        end

        function name = fileName(P, lang)
            name = P.Name;
            if ~isempty(P.File)
                [~, name] = fileparts(P.File);
            elseif isempty(name)
                name = gbd.ui.str('sketchpage_untitled', lang);
            end
        end
    end
end

% ==================================================================== messages of the view
function p = point(v)
% A point of a message as [x y], [] for none.
p = reshape(double(v), 1, []);
if numel(p) ~= 2 || ~all(isfinite(p))
    p = [];
end
end

function c = clickOf(a)
% The fields of a click the desk takes. type '' means that the canvas showed no snap point;
% a hit of 0 that nothing was under the cursor.
c = struct();
for f = {'tol', 'grid', 'add', 'typed'}
    if isfield(a, f{1})
        c.(f{1}) = a.(f{1});
    end
end
if isfield(a, 'at') && ~isempty(point(a.at))
    c.at = point(a.at);
end
if isfield(a, 'type')
    c.type = '';
    if ischar(a.type)
        c.type = reshape(a.type, 1, []);
    end
end
if isfield(a, 'hit') && isnumeric(a.hit) && isscalar(a.hit) && a.hit > 0
    c.hit = a.hit;
end
end

function v = number(v)
% A number typed with a decimal point or comma, NaN for anything else.
if ischar(v) || isstring(v)
    t = strrep(strtrim(char(v)), '−', '-');      % as the page writes a number
    if isempty(regexp(t, '^[+-]?(\d+([.,]\d*)?|[.,]\d+)$', 'once'))
        v = NaN;
    else
        v = str2double(strrep(t, ',', '.'));
    end
elseif ~isnumeric(v) || ~isscalar(v)
    v = NaN;
end
v = double(v);
end

function [M, msg, ok] = readDrawing(file)
% The drawing in a file; ok is false when there is none in it.
M = gbd.sketch.empty();
msg = gbd.sketch.refusal();
fid = fopen(file, 'r', 'n', 'UTF-8');
ok = fid >= 0;
if ~ok
    return
end
text = fread(fid, [1 Inf], '*char');
fclose(fid);
[M, msg] = gbd.sketch.decode(text);
ok = ~isempty(text) && (isempty(msg) || ~strcmp(msg.key, 'load_bad'));
end

% ==================================================================== the canvas
function c = rowsOf(p)
% Points one to a row as a list of [x y], a list for a single one too.
c = reshape(num2cell(p, 2), 1, []);
end

function L = leaves(M, e)
% An entity, or what a placed block shows, blocks inside it too.
if ~strcmp(e.type, 'block')
    L = e;
    return
end
L = M.entities([]);
for f = gbd.sketch.geom.contents(M, e)
    L = [L, leaves(M, f)]; %#ok<AGROW>
end
end

function x = drawnWith(p)
% The elements of gbd.cad.drw.prim for the canvas: [0 x1 y1 x2 y2 ...] a path, [1 x y r] a
% circle, [2 x y r a0 a1] an arc, a text with its place, height, anchor and angle.
x = cell(1, numel(p));
for k = 1:numel(p)
    q = p(k);
    switch q.type
        case 'line'
            x{k} = [0, reshape(q.p.', 1, [])];
        case 'circle'
            x{k} = [1, q.p, q.r];
        case 'arc'
            x{k} = [2, q.p, q.r, q.a0, q.a1];
        otherwise
            x{k} = struct('s', q.text, 'p', q.p, 'h', q.h, 'a', q.anchor, 'r', sum(q.a0));      % [] is 0
    end
end
end

% ==================================================================== panels
function s = shownNumber(v, lang)
% A length or an angle as the fields show it, to a millionth.
s = '';
if isfinite(v)
    s = gbd.cad.drw.fmtValue(round(v, 6), lang);
end
end

function f = field(key, label, kind, value, choices)
% One line of a panel: kind 'number', 'text', 'choice', 'flag' or 'shown' (not to edit).
f = struct('key', key, 'label', label, 'kind', kind, 'value', value);
f.choices = {};
if nargin > 4
    f.choices = choices;
end
end

function L = optionFields(D, lang)
% The settings of the tool in use.
L = cell(1, 0);
for name = D.options()
    v = D.Opt.(name{1});
    label = gbd.ui.str(['sketchpage_opt_' name{1}], lang);
    choices = {};
    if islogical(v)
        kind = 'flag';
    elseif isnumeric(v)
        kind = 'number';
        v = shownNumber(v, lang);
    else
        kind = 'text';
        choices = choicesOf(D, name{1}, lang);
        if ~isempty(choices)
            kind = 'choice';
        end
    end
    L{end + 1} = field(name{1}, label, kind, v, choices); %#ok<AGROW>
end
end

function C = choicesOf(D, name, lang)
% The values a setting takes and their names, {} for a free text.
C = {};
values = {};
switch name
    case {'circle', 'arc'}
        values = {'centre', 'three'};
    case 'part'
        values = {'stays', 'goes'};
    case 'piece'
        values = {'line', 'tangent', 'three'};
    case 'pattern'
        values = {'lines', 'cross'};
    case 'tip'
        values = {'arrow', 'dot', 'none'};
    case {'characteristic', 'zone', 'modifier'}
        C = frameChoices(name, lang);
    case 'name'
        if strcmp(D.Tool, 'insert')
            for b = D.S.Model.blocks
                C{end + 1} = {b.name, b.name}; %#ok<AGROW>
            end
        end
end
for v = values
    C{end + 1} = {v{1}, gbd.ui.str(['sketchpage_pick_' name '_' v{1}], lang)}; %#ok<AGROW>
end
end

function C = frameChoices(name, lang)
% The values of a field of a tolerance frame, under the names of the tolerance page.
switch name
    case 'zone'
        values = {'width', 'dia'};
    case 'modifier'
        values = {'none', 'mmc', 'lmc'};
    otherwise
        values = reshape(cellstr(gbd.calc.gdt.rules().characteristic), 1, []);
end
C = cellfun(@(v) {v, gbd.ui.str(['choice_gdt_' name '_' v], lang)}, values, 'UniformOutput', false);
end

function L = paperFields(P, lang)
% The paper and the texts of its title block as the lines of the panel.
say = @(k) gbd.ui.str(['sketchpage_paper_' k], lang);
sizes = reshape(fieldnames(gbd.sketch.paperSize()), 1, []);
[s, text] = gbd.sketch.paperScales();
if ~any(abs(s - P.scale) < 1e-9)                    % one a file brought
    [s, order] = sort([s, P.scale], 'descend');
    text = [text, {gbd.sketch.paperScales(P.scale)}];
    text = text(order);
end
value = @(x) sprintf('%.12g', x);
ways = {'lying', 'standing'};
L = {field('size', say('size'), 'choice', P.size, cellfun(@(t) {t, t}, sizes, 'UniformOutput', false)), ...
    field('upright', say('upright'), 'choice', ways{1 + P.upright}, cellfun(@(t) {t, say(t)}, ways, 'UniformOutput', false)), ...
    field('scale', say('scale'), 'choice', value(P.scale), arrayfun(@(k) {value(s(k)), text{k}}, 1:numel(s), 'UniformOutput', false)), ...
    field('frame', say('frame'), 'flag', P.frame), field('color', say('color'), 'flag', P.color)};
if P.frame
    for f = {'title', 'number', 'author', 'material', 'revision', 'date'}
        L{end + 1} = field(f{1}, gbd.ui.str(['sketchpage_block_' f{1}], lang), 'text', P.(f{1})); %#ok<AGROW>
    end
end
end

function L = layerRows(M, lang)
% The layers as the list shows them.
L = cell(1, numel(M.layers));
fixed = gbd.sketch.fixedLayers();
on = {M.entities.layer};
for k = 1:numel(M.layers)
    y = M.layers(k);
    L{k} = struct('name', y.name, 'title', gbd.sketch.layerTitle(y, lang), 'color', y.color, ...
        'linetype', y.linetype, 'width', y.width, 'visible', y.visible, 'locked', y.locked, 'current', strcmp(y.name, M.current), ...
        'fixed', any(strcmp(y.name, fixed)), 'count', nnz(strcmp(on, y.name)));
end
end

function L = propertyFields(M, E, lang)
% The properties of what is selected.
L = cell(1, 0);
if isempty(E)
    return
end
say = @(k) gbd.ui.str(['sketchpage_prop_' k], lang);
num = @(k, v) field(k, say(k), 'number', shownNumber(v, lang));
read = @(k, v) field(k, say(k), 'shown', v);
names = {M.layers.name};
layers = cell(1, numel(names));
for k = 1:numel(names)
    layers{k} = {names{k}, gbd.sketch.layerTitle(M.layers(k), lang)};
end
same = unique({E.layer});
on = '';
if isscalar(same)
    on = same{1};
end
L{end + 1} = field('layer', say('layer'), 'choice', on, layers);
if numel(E) > 1
    L = [{read('count', shownNumber(numel(E), lang))}, L];
    return
end
e = E;
g = e.geom;
q = e.props;
L = [{read('type', gbd.ui.str(['sketchpage_type_' e.type], lang))}, L];
switch e.type
    case 'line'
        d = g.p(2, :) - g.p(1, :);
        L = [L, {num('x1', g.p(1, 1)), num('y1', g.p(1, 2)), num('x2', g.p(2, 1)), num('y2', g.p(2, 2)), ...
            num('length', norm(d)), num('angle', atan2d(d(2), d(1)))}];
    case 'circle'
        L = [L, {num('cx', g.p(1)), num('cy', g.p(2)), num('r', g.r), num('d', 2 * g.r)}];
    case 'arc'
        L = [L, {num('cx', g.p(1)), num('cy', g.p(2)), num('r', g.r), num('a0', g.a0), num('a1', g.a1)}];
    case 'polyline'
        L = [L, {read('corners', shownNumber(size(g.p, 1), lang)), field('closed', say('closed'), 'flag', g.closed)}];
    case 'point'
        L = [L, {num('px', g.p(1)), num('py', g.p(2))}];
    case 'text'
        L = [L, {field('text', say('text'), 'text', q.text), num('px', g.p(1)), num('py', g.p(2)), num('h', g.h), num('dir', g.dir)}];
    case 'leader'
        L = [L, {field('text', say('text'), 'text', q.text), num('h', g.h)}];
    case 'dim'
        measured = shownNumber(round(gbd.sketch.measure(e), 3), lang);
        L = [L, {read('measured', measured), field('driving', say('driving'), 'flag', q.driving), ...
            field('before', say('before'), 'text', q.before), field('text', say('dimtext'), 'text', q.text), ...
            field('after', say('after'), 'text', q.after), num('h', g.h)}];
    case 'gdt'
        L = [L, {field('characteristic', say('characteristic'), 'choice', q.characteristic, ...
            frameChoices('characteristic', lang)), ...
            field('zone', say('zone'), 'choice', q.zone, frameChoices('zone', lang)), ...
            num('value', q.value), ...
            field('modifier', say('modifier'), 'choice', q.modifier, frameChoices('modifier', lang)), ...
            field('datums', say('datums'), 'text', strjoin(q.datums, ' ')), num('h', g.h)}];
    case 'datum'
        L = [L, {field('letter', say('letter'), 'text', q.letter), num('dir', g.dir), num('h', g.h)}];
    case 'surface'
        L = [L, {num('Ra', q.Ra), num('h', g.h)}];
    case 'hatch'
        names = {'lines', 'cross'};
        L = [L, {field('pattern', say('pattern'), 'choice', q.pattern, cellfun(@(v) ...
            {v, gbd.ui.str(['sketchpage_pick_pattern_' v], lang)}, names, 'UniformOutput', false)), ...
            num('slant', g.angle), num('gap', g.gap)}];
    case 'block'
        L = [L, {read('name', q.name), num('px', g.p(1)), num('py', g.p(2)), num('dir', g.angle), num('scale', g.scale)}];
end
I = gbd.sketch.geom.info(M, e.id);
if isfinite(I.length) && ~strcmp(e.type, 'line')
    L{end + 1} = read('path', shownNumber(round(I.length, 3), lang));
end
if isfinite(I.area)
    L{end + 1} = read('area', shownNumber(round(I.area, 3), lang));
end
end

function [c, ok] = changeOf(e, key, value)
% What a field of the properties changes in an entity (gbd.sketch.apply, 'modify').
g = e.geom;
c = struct();
ok = true;
texts = {'text', 'before', 'after', 'letter', 'characteristic', 'zone', 'modifier', 'pattern'};
if any(strcmp(key, texts))
    c.props.(key) = char(value);
    return
elseif strcmp(key, 'datums')
    c.props.datums = regexp(upper(char(value)), '[^\s,;|]+', 'match');
    return
elseif strcmp(key, 'closed')
    c.geom.closed = isequal(value, true);
    return
end
v = number(value);
ok = isfinite(v);
if ~ok
    return
end
p = g.p;
switch key
    case {'x1', 'y1', 'x2', 'y2'}
        p(str2double(key(2)), 1 + (key(1) == 'y')) = v;
        c.geom.p = p;
    case {'cx', 'px'}
        c.geom.p = [v, p(2)];
    case {'cy', 'py'}
        c.geom.p = [p(1), v];
    case 'length'
        c.geom.p = [p(1, :); p(1, :) + v * (p(2, :) - p(1, :)) / norm(p(2, :) - p(1, :))];
    case 'angle'
        c.geom.p = [p(1, :); p(1, :) + norm(p(2, :) - p(1, :)) * [cosd(v), sind(v)]];
    case 'd'
        c.geom.r = v / 2;
    case {'r', 'h', 'a0', 'a1', 'scale', 'gap'}
        c.geom.(key) = v;
    case 'slant'
        c.geom.angle = mod(v, 180);
    case 'dir'
        if strcmp(e.type, 'block')
            c.geom.angle = v;
        else
            c.geom.dir = v;
        end
    case {'value', 'Ra'}
        c.props.(key) = v;
    otherwise
        ok = false;
end
end

function L = tieRows(M, ids, lang)
% The constraints of the entities selected, each with its name and the places it ties.
L = cell(1, 0);
if isempty(ids) || numel(ids) > 50
    return
end
for c = M.constraints
    if ~any(ismember(c.refs(:, 1), ids))
        continue
    end
    at = cell(1, 0);
    for r = c.refs.'
        e = M.entities([M.entities.id] == r(1));
        q = [];
        P = gbd.sketch.geom.pieces(e.type, e.geom);
        if any(strcmp(c.type, {'coincident', 'on', 'fixed'})) || size(P, 1) < r(2) || r(2) < 1
            q = gbd.sketch.geom.featureAt(e, r(2));
        end
        if isempty(q) && r(2) >= 1 && r(2) <= size(P, 1)
            half = gbd.sketch.geom.lengths(P(r(2), :)) / 2;
            q = gbd.sketch.geom.part(P(r(2), :), half, 2 * half);
        end
        if ~isempty(q)
            at{end + 1} = q(1:2); %#ok<AGROW>
        end
    end
    one = struct('id', c.id, 'type', c.type, 'title', gbd.ui.str(['sketchpage_tool_constrain_' c.type], lang));
    one.at = at;
    L{end + 1} = one; %#ok<AGROW>
end
end
