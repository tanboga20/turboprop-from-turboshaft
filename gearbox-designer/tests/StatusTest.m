classdef StatusTest < matlab.unittest.TestCase
    %STATUSTEST The page Status of the parts (gbd.status, gbd.tools.design.StatusPage): what each step
    %   of a design reads before and after it is done, and after each kind of change: an input, a
    %   material, another design, the sizes of the housing, an edited part, the accessory gearbox and
    %   the parts of CATIA; its page, its report and the sheet of the workbook, in both languages.
    %
    %   The design is that of the study, its quick check a real one. The finite element results are none.

    properties
        ctx
        folder
    end

    methods (TestMethodSetup)
        function open(tc)
            f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            tc.folder = f.Folder;
            tc.ctx = StubContext();
            tc.ctx.Result = designCase('M1');
            tc.ctx.FeaFolders = {'', tc.folder};
        end
    end

    methods (Test)
        function testNothingDoneAfterTheRun(tc)
            T = steps(tc);
            [rows, columns] = gbd.status.steps();
            tc.verifySize(T, [numel(rows), numel(columns)]);
            tc.verifyEqual(state(T, 'gears', 'size'), 'done');
            tc.verifyEqual(state(T, 'housing', 'size'), 'todo');
            tc.verifyEqual(state(T, 'gears', 'strength'), 'todo');
            tc.verifyEqual(state(T, 'gears', 'fea'), 'todo');
            tc.verifyEqual(state(T, 'gears', 'catia'), 'todo');
            tc.verifyEqual(state(T, 'agb', 'size'), 'none');
            tc.verifyFalse(any(strcmp({T.state}, 'again')), 'nothing was done before');
            for t = reshape(T, 1, [])
                tc.verifyNotEmpty(t.why_tr, [t.row ' ' t.step]);
                tc.verifyNotEmpty(t.why_en, [t.row ' ' t.step]);
                tc.verifyEqual(isempty(t.act), isempty(t.do_en), [t.row ' ' t.step]);
                if any(strcmp(t.state, {'todo', 'again'}))
                    tc.verifyNotEmpty(t.act, [t.row ' ' t.step]);
                end
                if ~isempty(t.page)
                    tc.verifyTrue(any(strcmp({gbd.tools.catalog().id}, t.page)), t.page);
                end
            end
        end

        function testEveryConditionOfTheCheckHasItsCell(tc)
            % no condition that fails is left out of the table
            A = quick();
            tc.ctx.Check = A;
            T = steps(tc);
            tc.verifyNotEqual(state(T, 'gears', 'strength'), 'none');
            R = A.checks;
            for id = {'shaft', 'bearing'}
                for k = find(strcmp({R.checks.tool}, ['calc.' id{1}]))
                    [R.checks(k).state, R.checks(k).value] = deal('finding', NaN);
                end
            end
            A.checks = R;
            tc.ctx.Check = A;
            T = steps(tc);
            tc.verifyEqual(state(T, 'shafts', 'strength'), 'finding');
            tc.verifyEqual(state(T, 'bearings', 'strength'), 'finding');
            tc.verifyEqual(cellAt(T, 'shafts', 'strength').act, 'conditions');
        end

        function testConditionsStandWhereTheirPartIs(tc)
            % the rim of a gear is no question for a bearing that is bought
            A = quick();
            rims = strcmp({A.checks.checks.tool}, 'production.dfm') & startsWith({A.checks.checks.id}, 'rim_');
            tc.assertTrue(any(rims));
            tc.ctx.Check = A;
            T = steps(tc);
            for row = {'planets', 'bearings'}
                tc.verifyFalse(contains(cellAt(T, row{1}, 'drawing').why_en, 'rim'), row{1});
            end
            for part = {'Input shaft, ring between two bearings', 'Intermediate shaft, spacer 1'}
                tc.verifyEqual(gbd.status.rowOf(part{1}), 'shafts');
            end
        end

        function testChangedInput(tc)
            tc.ctx.Check = quick();
            steps(tc);
            tc.ctx.Stale = true;
            tc.ctx.Typed = struct('n_out_rpm', '1');
            t = cellAt(steps(tc), 'gears', 'size');
            d = gbd.params.definitions();
            d = d(strcmp({d.id}, 'n_out_rpm'));
            tc.verifyEqual({t.state, t.act}, {'again', 'calc'});
            tc.verifySubstring(t.why_tr, d.label_tr);
            tc.verifySubstring(t.why_en, d.label_en);
            % calculated anew for it: the sizes are done, what was checked is to be checked again
            res = tc.ctx.Result;
            res.params.n_out_rpm = res.params.n_out_rpm + 1;
            [tc.ctx.Result, tc.ctx.Check, tc.ctx.Stale, tc.ctx.Typed] = deal(res, [], false, struct());
            T = steps(tc);
            tc.verifyEqual(state(T, 'gears', 'size'), 'done');
            for t = reshape(T(strcmp({T.step}, 'strength')), 1, [])
                if strcmp(t.state, 'again')
                    tc.verifySubstring(t.why_en, d.label_en);
                    tc.verifyEqual(t.act, 'fast');
                end
            end
            tc.verifyTrue(any(strcmp({T(:, 2).state}, 'again')));
            % another engine is another gearbox: nothing of it was done before
            res.params.engine_id = 'pt6a_1971';
            tc.ctx.Result = res;
            tc.verifyFalse(any(strcmp({steps(tc).state}, 'again')));
        end

        function testChangedMaterial(tc)
            tc.ctx.Check = quick();
            steps(tc);
            tc.ctx.Stale = true;
            tc.ctx.Typed = struct('mat_gear', 'x');
            t = cellAt(steps(tc), 'gears', 'material');
            if strcmp(t.state, 'again')
                tc.verifyEqual({t.why_tr, t.why_en}, whyOf('material', 'mat_gear'));
            else
                tc.verifyFail(['the material of the gears reads ' t.state]);
            end
        end

        function testAnotherDesignOfTheList(tc)
            tc.ctx.Check = quick();
            steps(tc);
            res = tc.ctx.Result;
            res.R.best.mass.total = res.R.best.mass.total + 0.5;
            [tc.ctx.Result, tc.ctx.Check] = deal(res, []);
            T = steps(tc);
            x = T(strcmp({T.state}, 'again'));
            tc.verifyNotEmpty(x);
            tc.verifyEqual(unique({x.why_tr}), {gbd.ui.str('statuspage_why_design', 'tr')});
        end

        function testSizesOfTheHousing(tc)
            n = numel(gbd.calc.housingfea.zoneNames());
            S = struct('of', gbd.tools.cad.designMark(tc.ctx.Result), 'walls', table(repmat(6, n, 1), repmat(7, n, 1), ...
                'VariableNames', {'before', 'after'}));
            tc.ctx.setToolInputs('cad.mounts', S);
            tc.verifyEqual(state(steps(tc), 'housing', 'size'), 'done');
            % sized with other bearings than are chosen now: to be done again
            S.bearings = 'prop_qj 100 150 24';
            tc.ctx.setToolInputs('cad.mounts', S);
            t = cellAt(steps(tc), 'housing', 'size');
            tc.verifyEqual({t.state, t.act}, {'again', 'housing'});
            S.bearings = '';
            tc.ctx.setToolInputs('cad.mounts', S);
            tc.verifyEqual(state(steps(tc), 'housing', 'size'), 'done');
            % the plates of the planet carrier: left out without the toolbox, and then the step is not done
            gbd.calc.shared.toolbox('pde', false);
            tc.addTeardown(@() gbd.calc.shared.toolbox('pde', []));
            t = cellAt(steps(tc), 'carrier', 'size');
            tc.verifyEqual({t.state, t.why_en}, {'uncertain', gbd.calc.shared.toolbox('pde').reason_en});
            gbd.calc.shared.toolbox('pde', true);
            t = cellAt(steps(tc), 'carrier', 'size');
            tc.verifyEqual({t.state, t.act}, {'todo', 'housing'});
            S.carriers = table(1, 10, 'VariableNames', {'stage', 't_mm'});
            tc.ctx.setToolInputs('cad.mounts', S);
            tc.verifyEqual(state(steps(tc), 'carrier', 'size'), 'done');
            res = tc.ctx.Result;                                 % the sizes stay with the design they are of
            res.R.best.mass.total = res.R.best.mass.total + 0.5;
            tc.ctx.Result = res;
            t = cellAt(steps(tc), 'housing', 'size');
            tc.verifyEqual({t.state, t.act}, {'again', 'housing'});
        end

        function testEditedPart(tc)
            tc.ctx.Check = quick();
            steps(tc);
            [S, p] = weakerShaft(tc.ctx.Result);
            tc.ctx.setToolInputs('cad.partedit', S);
            t = cellAt(steps(tc), 'shafts', 'strength');
            tc.verifyEqual({t.state, t.act}, {'again', 'edit'});
            tc.verifySubstring(t.why_tr, p.name_tr);
            tc.verifySubstring(t.why_en, p.name_en);
            tc.verifyNotEqual(state(steps(tc), 'gears', 'strength'), 'again');
        end

        function testPartsOfCatia(tc)
            tc.ctx.OutputFolder = tc.folder;
            S = gbd.tools.cad.JobState.of(tc.ctx);
            designChanged(S, tc.ctx);
            writeJob(S, fullfile(tc.folder, 'ara'), struct());
            T = steps(tc);
            tc.verifyEqual(state(T, 'gears', 'catia'), 'todo');
            tc.verifyEqual(cellAt(T, 'gears', 'catia').why_en, gbd.ui.str('statuspage_catia_written', 'en'));
            runJob(S, struct(), @builtJob);
            T = steps(tc);
            tc.verifyEqual(state(T, 'gears', 'catia'), 'done');
            tc.verifyEqual(state(T, 'shafts', 'catia'), 'done');
            % a part changed after CATIA has drawn it
            tc.ctx.setToolInputs('cad.partedit', weakerShaft(tc.ctx.Result));
            designChanged(S, tc.ctx);
            t = cellAt(steps(tc), 'shafts', 'catia');
            tc.verifyEqual({t.state, t.act}, {'again', 'catia'});
            tc.verifyEqual(t.why_en, gbd.ui.str('statuspage_why_edit', 'en'));
        end

        function testSentencesNameTheButtons(tc)
            % the sentence that says what to press has the button as its page writes it
            keys = {'calc', 'ui_compute'; 'fast', 'auditpage_run_fast'; 'final', 'auditpage_run_final'; ...
                'fea', 'fea_calculate_all'; 'housing', 'ladder_compute'; 'draw', 'drawpage_write'; 'catia', 'cadpages_run'; ...
                'catia', 'cadpages_tab_build'; 'box', 'agbpage_run'};
            for k = 1:size(keys, 1)
                [page, text] = gbd.status.actions(keys{k, 1});
                for j = 1:2
                    lang = {'tr', 'en'};
                    button = strtrim(erase(gbd.ui.str(keys{k, 2}, lang{j}), '(%s)'));
                    tc.verifySubstring(text{j}, button);
                    tc.verifySubstring(text{j}, gbd.ui.str(['tool_' strrep(page, '.', '_') '_title'], lang{j}));
                end
            end
        end

        function testPageInBothLanguages(tc)
            P = page(tc);
            tc.verifySubstring(P.Lead.Body, gbd.ui.str('statuspage_empty', 'tr'));      % not shown yet
            tc.ctx.Opened = 'design.status';
            shown(P, true);
            tc.verifySize(table(P), size(steps(tc)));
            for lang = {'tr', 'en'}
                tc.ctx.Lang = lang{1};
                relabel(P);
                tc.verifySubstring(P.Matrix.Body, gbd.ui.str('statuspage_state_todo', lang{1}));
                tc.verifySubstring(P.Todo.Body, gbd.ui.str('statuspage_do_fast', lang{1}));
            end
            press(P, 'cad.mounts');
            tc.verifyEqual(tc.ctx.Opened, 'cad.mounts');
            tc.verifyEmpty(tc.ctx.Errors);
            D = datasets(P);
            tc.verifyEqual({D.id}, {'status_table', 'status_open'});
            tc.verifyNotEmpty(document(P));
        end

        function testReportAndWorkbook(tc)
            T = gbd.status.now(tc.ctx);
            for lang = {'tr', 'en'}
                C = gbd.status.cells(T, lang{1});
                tc.verifySize(C, size(T) + 1);
                text = fileread(gbd.report.writeHtml(tc.ctx.Result, fullfile(tc.folder, lang{1}), lang{1}, [], T));
                tc.verifySubstring(text, '<section class="card" id="status">');
                tc.verifySubstring(text, C{2, 1});
                book = gbd.report.writeWorkbook(fullfile(tc.folder, [lang{1} '.xlsx']), tc.ctx.Result, [], lang{1}, [], [], T);
                sheet = gbd.ui.str('statuspage_doc_title', lang{1});
                tc.verifyTrue(any(strcmp(cellstr(sheetnames(book)), sheet)));
                tc.verifyEqual(readcell(book, 'Sheet', sheet), C);
            end
            text = fileread(gbd.report.writeHtml(tc.ctx.Result, fullfile(tc.folder, 'none'), 'en'));
            tc.verifyFalse(contains(text, 'id="status"'));
            tc.verifyEmpty(gbd.status.now(StubContext()));
        end
    end
end

% ================================================================ local functions

function T = steps(tc)
T = gbd.status.table(gbd.status.facts(tc.ctx, tc.ctx.Steps), tc.ctx.Steps);
end

function t = cellAt(T, row, step)
t = T(strcmp({T.row}, row) & strcmp({T.step}, step));
end

function s = state(T, row, step)
s = cellAt(T, row, step).state;
end

function A = quick()
% The quick check of the design of the study, run once.
persistent kept
if isempty(kept)
    kept = gbd.audit.run(designCase('M1'), struct('tier', 'fast', 'limits', struct()));
end
A = kept;
end

function w = whyOf(what, id)
d = gbd.params.definitions();
d = d(strcmp({d.id}, id));
w = gbd.calc.shared.say(['statuspage_why_' what], {d.label_tr, d.label_en});
end

function [S, p] = weakerShaft(res)
% The inputs of the part editor with a shaft of the design made thinner than its strength check.
parts = gbd.cad.partPlan(res).parts;
for p = parts(strcmp({parts.kind}, 'shaft'))
    if ~gbd.cad.edit.takes(p)
        continue
    end
    E = gbd.cad.edit.fromPart(p);
    for k = find(strcmp({E.items.type}, 'step'))
        for d = [0.97, 0.93, 0.88] * E.items(k).d
            F = gbd.cad.edit.change(E, E.items(k).id, 'd', d);
            if any(startsWith({gbd.cad.edit.check(F, p).code}, 'strength'))
                S = gbd.cad.edit.store([], F, p);
                return
            end
        end
    end
end
error('StatusTest:shaft', 'No shaft of the design becomes weaker.');
end

function R = builtJob(J, ~)
% The result of a CATIA that built every part as planned: its reports are made from the plan.
for p = reshape(J.plan.parts, 1, [])
    for folder = {J.stage, J.user}
        gbd.io.writeAtomic(fullfile(folder{1}, 'GeriOkuma', [p.file '.csv']), cadPartReport(p));
    end
end
R = struct('job', J, 'compare', gbd.cad.compare(J.plan, J.stage), 'report', [], 'reason_tr', '', 'reason_en', '');
end

function P = page(tc)
fig = uifigure('Visible', 'off', 'Position', [40 40 1160 860]);
tc.addTeardown(@() delete(fig));
g = uigridlayout(fig, [1 1], 'Padding', 0);
P = gbd.tools.design.StatusPage(uipanel(g, 'BorderType', 'none'), tc.ctx);
end
