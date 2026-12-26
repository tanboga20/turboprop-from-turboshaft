classdef SketchSheetTest < matlab.unittest.TestCase
    %SKETCHSHEETTEST A sheet of the design that is opened to be edited: what the drawing
    %   workspace may change on it (gbd.sketch.fromSheet), what goes back to the design
    %   (gbd.sketch.toOverrides, gbd.sketch.background) and the way there and back between the pages
    %   Drawings and Drawing workspace. The drawing as a DXF file is in SketchOutputTest and
    %   SketchDxfTest.

    properties
        ctx
    end

    methods (TestMethodSetup)
        function open(tc)
            tc.ctx = StubContext();
            tc.ctx.Result = designCase('M1');
        end
    end

    methods (Test)
        function testFromSheetLocksViewsAndKeysAnnotations(tc)
            for id = {'pinion', 'assembly'}
                D = gbd.cad.drawingPlan(gbd.cad.partPlan(tc.ctx.Result), struct('res', tc.ctx.Result, 'include', {id}));
                sheet = D.sheets(1);
                [M, base] = gbd.sketch.fromSheet(sheet, gbd.sketch.empty());
                plain = gbd.sketch.fromSheet(sheet);
                tc.verifyNumElements(M.entities, numel(plain.entities), id{1});
                locked = {M.layers([M.layers.locked]).name};
                tc.verifyEqual(sort(locked), {'CERCEVE', 'P-INCE', 'P-KESIM', 'P-OLCU', 'P-TARAMA', 'P-YARDIMCI', ...
                    'P-YAZI', 'PAFTA'});
                keys = arrayfun(@(e) e.props.key, M.entities, 'UniformOutput', false);
                free = ~ismember({M.entities.layer}, locked);
                tc.verifyEqual(free, ~strcmp(keys, '#'), 'open is what a proposal decides, nothing else');
                tc.verifyEqual([base.entities.id], [M.entities(free).id]);
                % the same picture: every line of the copy without locks is there
                tc.verifyEqual(gbd.sketch.geom.extent(gbd.sketch.geom.flat(M)), ...
                    gbd.sketch.geom.extent(gbd.sketch.geom.flat(plain)), 'AbsTol', 1e-9);
                tc.verifyEqual(gbd.sketch.decode(gbd.sketch.encode(M)), M, 'the project keeps it whole');
                ov = gbd.sketch.toOverrides(M, base);
                tc.verifyEmpty(ov.changes, 'nothing was changed');
                tc.verifyEmpty(ov.added);
                tc.verifyEqual(ov.left, 0);
            end
            tc.verifyEmpty(base.entities, 'the assembly has no tolerances of its own');
            % the keys are those of the proposals of the sheet
            [~, base, sheet] = pinion(tc);
            T = sheet.proposals;
            known = [{T.fits.key}, {T.frames.key}, {T.surfaces.key}, {T.classes.key}];
            for e = base.entities
                tc.verifyTrue(all(ismember(strsplit(e.props.key, '|'), known)), e.props.key);
            end
            tc.verifyEqual(nnz(strcmp({base.entities.type}, 'gdt')), sum(arrayfun(@(m) numel(m.frames), sheet.marks)));
        end

        function testEditedToleranceBecomesOverride(tc)
            [M, base] = pinion(tc);
            [N, e] = changed(tc, M, 'gdt', struct('value', 0.05, 'datums', {{'B'}}));
            f = changed1(tc, N, 'surface', struct('Ra', 1.6));
            N = f.M;
            d = M.entities(arrayfun(@(x) strcmp(x.type, 'dim') && ~strcmp(x.props.key, '#') && ~isempty(x.props.after), M.entities));
            tc.assertNotEmpty(d, 'the gear has a fit');
            [N, msg] = gbd.sketch.apply(N, 'modify', struct('ids', d(1).id, 'props', struct('after', ' h6')));
            tc.assertEmpty(msg);
            ov = gbd.sketch.toOverrides(N, base);
            tc.verifyEqual(ov.left, 0);
            tc.verifyEmpty(ov.added);
            for one = {e.props.key, 'value_mm', 0.05; e.props.key, 'datums', 'B'; f.e.props.key, 'Ra', 1.6
                    d(1).props.key, 'class', 'h6'}.'
                for key = strsplit(one{1}, '|')
                    at = strcmp({ov.changes.key}, key{1}) & strcmp({ov.changes.field}, one{2});
                    tc.assertEqual(nnz(at), 1, [key{1} ' ' one{2}]);
                    tc.verifyEqual(ov.changes(at).value, one{3});
                end
            end
            % a frame that was erased is taken off, one that was moved stays where the app puts it
            N = gbd.sketch.apply(M, 'erase', struct('ids', e.id));
            ov = gbd.sketch.toOverrides(N, base);
            tc.verifyEqual(unique({ov.changes.field}), {'remove'});
            tc.verifyEqual(sort({ov.changes.key}), sort(strsplit(e.props.key, '|')));
            N = gbd.sketch.apply(M, 'move', struct('ids', e.id, 'by', [5 5]));
            ov = gbd.sketch.toOverrides(N, base);
            tc.verifyEmpty(ov.changes);
            tc.verifyEqual(ov.left, 1);
            % a copy of a frame is a new sign of the drawing
            N = gbd.sketch.apply(M, 'copy', struct('ids', e.id, 'by', [5 5]));
            ov = gbd.sketch.toOverrides(N, base);
            tc.verifyEmpty(ov.changes);
            tc.verifyNumElements(ov.added.entities, 1);
        end

        function testNewGeometryGoesToBackground(tc)
            [M, base, sheet] = pinion(tc);
            [N, msg] = gbd.sketch.apply(M, 'add', struct('entities', [ ...
                entity('line', struct('p', [0 0; 40 30]), struct()), ...
                entity('circle', struct('p', [10 0], 'r', 5), struct()), ...
                entity('text', struct('p', [0 60], 'h', 5, 'dir', 30), struct('text', 'Deneme yazısı'))]));
            tc.assertEmpty(msg);
            ov = gbd.sketch.toOverrides(N, base);
            tc.verifyEmpty(ov.changes);
            tc.verifyNumElements(ov.added.entities, 3);
            tc.verifyFalse(any(startsWith({ov.added.layers.name}, 'P-')));
            [p, box] = gbd.sketch.background(ov.added, 'tr');
            % where it was drawn: the origin of the drawing is that of the main view
            o = sheet.views(1).origin;
            s = sheet.scale;
            line = p(strcmp({p.type}, 'line'));
            tc.verifyEqual(line(1).p, o + s * [0 0; 40 30], 'AbsTol', 1e-9);
            circle = p(strcmp({p.type}, 'circle'));
            tc.verifyEqual([circle.p, circle.r], [o + s * [10 0], 5 * s], 'AbsTol', 1e-9);
            text = p(strcmp({p.type}, 'text'));
            tc.verifyEqual({text.text, text.a0}, {'Deneme yazısı', 30});
            tc.verifyGreaterThan(box(3) - box(1), 40 * s - 1e-9);
            % the plan puts it on the sheet, and it is in the file CATIA reads
            A = struct('partId', 'pinion', 'drawing', gbd.sketch.encode(ov.added));
            D = gbd.cad.drawingPlan(gbd.cad.partPlan(tc.ctx.Result), struct('res', tc.ctx.Result, 'include', {{'pinion'}}, ...
                'added', A));
            tc.verifyEqual(D.sheets(1).added, numel(p));
            tc.verifyEqual(D.sheets(1).prims(end - numel(p) + 1:end), p);
            t = gbd.cad.drw.sheetRecords(D.sheets(1));
            tc.verifySubstring(t, 'Deneme yazısı');
            codes = {D.findings.code};
            tc.verifyFalse(any(strcmp(codes, 'added_outside')));
            % opened again it lies where it was, open to every change
            [M2, base2] = gbd.sketch.fromSheet(D.sheets(1), ov.added);
            again = gbd.sketch.toOverrides(M2, base2);
            tc.verifyEqual(gbd.sketch.background(again.added, 'tr'), p, 'AbsTol', 1e-9);
            % beyond the paper: a finding
            [far, ~] = gbd.sketch.apply(M, 'add', struct('entities', entity('line', struct('p', [0 0; 5000 0]), struct())));
            A.drawing = gbd.sketch.encode(gbd.sketch.toOverrides(far, base).added);
            D = gbd.cad.drawingPlan(gbd.cad.partPlan(tc.ctx.Result), struct('res', tc.ctx.Result, 'include', {{'pinion'}}, ...
                'added', A));
            tc.verifyTrue(any(strcmp({D.findings.code}, 'added_outside')));
        end

        function testDashedLinesComeAsStrokes(tc)
            M = gbd.sketch.empty();
            M = gbd.sketch.apply(M, 'add', struct('entities', ...
                entity('line', struct('p', [0 0; 100 0]), struct(), 'YARDIMCI')));
            p = gbd.sketch.background(M, 'tr');
            tc.verifyGreaterThan(numel(p), 4);
            x = vertcat(p.p);
            long = sum(vecnorm(x(2:2:end, :) - x(1:2:end, :), 2, 2));
            tc.verifyLessThan(long, 100);
            tc.verifyGreaterThan(long, 50);
            tc.verifyEqual(max(x(:, 1)) - min(x(:, 1)), 100, 'AbsTol', 12);
        end

        function testWayThereAndBackBetweenThePages(tc)
            P = drawings(tc);
            id = P.List1;
            page = P.page;
            editSheet(page);
            tc.verifyEqual(tc.ctx.Opened, 'cad.sketch');
            W = workspace(tc);
            tc.verifyEqual(W.Sheet.id, id);
            tc.verifySubstring(W.Desk.Note.tr, id);
            tool(W, 'to_sheet');
            tc.verifySubstring(W.Desk.Note.tr, 'değişen bir şey yok');
            % a value changed and a line drawn
            e = W.Desk.S.Model.entities(strcmp({W.Desk.S.Model.entities.type}, 'gdt'));
            key = strsplit(e(1).props.key, '|');
            tc.assertEmpty(W.Desk.S.apply('modify', struct('ids', e(1).id, 'props', struct('value', 0.05))));
            tc.assertEmpty(W.Desk.S.apply('add', struct('entities', entity('line', struct('p', [0 0; 10 10]), struct()))));
            tool(W, 'to_sheet');
            tc.verifyEqual(W.Desk.Note.tone, 'info', W.Desk.Note.tr);
            tc.verifySubstring(W.Desk.Note.tr, id);
            S = gbd.tools.cad.DrawingState.of(tc.ctx);
            tc.verifyEqual(S.Changes.value_mm(strcmp(S.Changes.key, key{1})), 0.05);
            tc.verifyEqual(S.Added.partId, {W.Sheet.partId});
            tc.verifyEqual(sheet(S, tc.ctx, id).added, 1);
            now = W.Desk.S.Model.entities(strcmp({W.Desk.S.Model.entities.type}, 'gdt'));
            tc.verifyTrue(any(arrayfun(@(x) isequal(x.props.value, 0.05), now)));
            tool(W, 'to_sheet');
            tc.verifySubstring(W.Desk.Note.tr, id, 'the added line is there still');
            tc.verifyEqual(S.Added.partId, {W.Sheet.partId});
            % the page Drawings shows it, and through the project file it comes again
            shown(page, true);
            tc.verifyEqual(page.Rows(strcmp({page.Rows.key}, key{1})).item.value_mm, 0.05);
            in = {toolInputs(tc.ctx, 'cad.drawings'), toolInputs(tc.ctx, 'cad.sketch')};
            tools = containers.Map('KeyType', 'char', 'ValueType', 'any');
            tools('cad.drawings') = struct('inputs', in{1});
            tools('cad.sketch') = struct('inputs', in{2});
            Q = gbd.project.decode(gbd.project.encode(struct('schema', 'rgbproj', 'version', 1, 'units', 'SI-mm', ...
                'language', 'tr', 'design', struct('inputs', struct()), 'tools', tools, ...
                'ui', struct('lastTool', 'cad.drawings'))));
            other = StubContext();
            other.Result = tc.ctx.Result;
            for t = {'cad.drawings', 'cad.sketch'}
                other.setToolInputs(t{1}, Q.tools(t{1}).inputs);
            end
            designChanged(gbd.tools.cad.JobState.of(other), other);     % as the pages do when they open
            S = gbd.tools.cad.DrawingState.of(other);
            tc.verifyEqual(sheet(S, other, id).added, 1);
            W2 = workspace(tc, other);
            tc.verifyEqual(W2.Sheet.id, id);
            % the added line erased in the workspace leaves the sheet
            line = W.Desk.S.Model.entities(~arrayfun(@(x) isfield(x.props, 'key'), W.Desk.S.Model.entities));
            tc.assertNumElements(line, 1);
            tc.assertEmpty(W.Desk.S.apply('erase', struct('ids', line.id)));
            tool(W, 'to_sheet');
            S = gbd.tools.cad.DrawingState.of(tc.ctx);
            tc.verifyEmpty(S.Added);
            tc.verifyEqual(sheet(S, tc.ctx, id).added, 0);
            tc.verifyEmpty(tc.ctx.Errors);
        end

        function testFreeDrawingGoesOntoASheet(tc)
            W = workspace(tc);
            tool(W, 'to_sheet');
            tc.verifySubstring(W.Desk.Note.tr, 'Çizim boş');
            tc.assertEmpty(W.Desk.S.apply('add', struct('entities', entity('line', struct('p', [0 0; 10 10]), struct()))));
            tool(W, 'to_sheet');
            items = [W.Offered.items{:}];
            tc.verifyEqual(W.Offered.op, 'to_sheet');
            receive(W, 'to_sheet', struct('id', items(1).id));
            tc.verifyEqual(W.Desk.Note.tone, 'info', W.Desk.Note.tr);
            S = gbd.tools.cad.DrawingState.of(tc.ctx);
            tc.verifyEqual(sheet(S, tc.ctx, items(1).id).added, 1);
            tc.verifyEmpty(W.Sheet, 'the drawing stays a drawing of its own');
            % a second one asks first
            tc.ctx.Confirm = false;
            tc.assertEmpty(W.Desk.S.apply('add', struct('entities', entity('line', struct('p', [0 0; 10 0]), struct()))));
            receive(W, 'to_sheet', struct('id', items(1).id));
            tc.verifyEqual(sheet(S, tc.ctx, items(1).id).added, 1);
            tc.ctx.Confirm = true;
            receive(W, 'to_sheet', struct('id', items(1).id));
            tc.verifyEqual(sheet(S, tc.ctx, items(1).id).added, 2);
            tc.verifyEmpty(tc.ctx.Errors);
        end

        function testPictureOfTheWindowWaitsForTheWorkspace(tc)
            % the page is open before its view is loaded: at once the picture has no ribbon
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            app = GearboxDesigner('SettingsFile', fullfile(folder, 'settings.json'), ...
                'RecoveryFolder', fullfile(folder, 'recovery'));
            tc.addTeardown(@() delete(app));
            openTool(app, 'cad.sketch');
            P = toolPage(app, 'cad.sketch');
            exportScreenshot(app, fullfile(folder, 'app.png'));
            tc.verifyTrue(P.Ready);
            tc.verifyTrue(isfile(fullfile(folder, 'app.png')));
            tc.verifyEmpty(app.LastError);
        end

        function testOpenDrawingIsNotLostUnasked(tc)
            W = workspace(tc);
            tc.assertEmpty(W.Desk.S.apply('add', struct('entities', entity('line', struct('p', [0 0; 10 10]), struct()))));
            receive(W, 'everything');
            mine = toolInputs(tc.ctx, 'cad.sketch');
            P = drawings(tc);
            tc.ctx.Confirm = false;
            editSheet(P.page);
            tc.verifyEqual(toolInputs(tc.ctx, 'cad.sketch'), mine);
            tc.ctx.Confirm = true;
            editSheet(P.page);
            shown(W, true);                                 % the page is there already
            tc.verifyEqual(W.Sheet.id, P.List1);
            tc.ctx.Confirm = false;                         % a sheet without a change is no loss
            choose(P.page, P.List2);
            editSheet(P.page);
            shown(W, true);
            tc.verifyEqual(W.Sheet.id, P.List2);
            tc.ctx.Result = [];                             % the design is gone
            tool(W, 'to_sheet');
            tc.verifySubstring(W.Desk.Note.tr, 'şimdiki tasarımda yok');
            tc.verifyEmpty(tc.ctx.Errors);
        end
    end

    methods
        function [M, base, sheet] = pinion(tc)
            D = gbd.cad.drawingPlan(gbd.cad.partPlan(tc.ctx.Result), struct('res', tc.ctx.Result, 'include', {{'pinion'}}));
            sheet = D.sheets(1);
            [M, base] = gbd.sketch.fromSheet(sheet, gbd.sketch.empty());
        end

        function W = workspace(tc, ctx)
            if nargin < 2
                ctx = tc.ctx;
            end
            f = uifigure('Visible', 'off', 'Position', [50 50 1150 700]);
            tc.addTeardown(@() delete(f));
            W = gbd.tools.cad.SketchPage(uipanel(uigridlayout(f, [1 1]), 'BorderType', 'none'), ctx);
        end

        function P = drawings(tc)
            f = uifigure('Visible', 'off', 'Position', [50 50 1200 760]);
            tc.addTeardown(@() delete(f));
            P.page = gbd.tools.cad.DrawingsPage(uipanel(uigridlayout(f, [1 1]), 'BorderType', 'none'), tc.ctx, ...
                struct('probe', @(o) struct('state', 'not_running', 'version', '', 'msg_tr', '', 'msg_en', '', ...
                'action_tr', '', 'action_en', ''), 'background', false));
            tc.addTeardown(@() delete(P.page));
            ids = P.page.SheetTable.Data(:, 1);
            [P.List1, P.List2] = deal(ids{1}, ids{2});
        end
    end
end

function e = entity(type, geom, props, layer)
e = struct('type', type, 'geom', geom, 'props', props, 'layer', '');
if nargin > 3
    e.layer = layer;
end
end

function [N, e] = changed(tc, M, type, props)
% The drawing with the first entity of a type and a key changed, and that entity.
e = M.entities(arrayfun(@(x) strcmp(x.type, type) && ~strcmp(x.props.key, '#'), M.entities));
tc.assertNotEmpty(e, type);
e = e(1);
[N, msg] = gbd.sketch.apply(M, 'modify', struct('ids', e.id, 'props', props));
tc.assertEmpty(msg);
end

function R = changed1(tc, M, type, props)
[R.M, R.e] = changed(tc, M, type, props);
end
