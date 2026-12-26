classdef MaintenancePageTest < matlab.unittest.TestCase
    %MAINTENANCEPAGETEST The page of the maintenance plan (gbd.tools.production.MaintenancePage)
    %   in a hidden window with a stand-in for the shell: what it shows, the percentage and the
    %   values of the user's own with the project, the files it writes and its words.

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
        end
    end

    methods (Test)
        function testCatalogHasTheTool(tc)
            T = gbd.tools.catalog();
            e = T(strcmp({T.id}, 'production.maintenance'));
            tc.assertNumElements(e, 1);
            tc.verifyEqual(func2str(e.build), 'gbd.tools.production.MaintenancePage');
            tc.verifyEqual({e.title_tr, e.title_en}, {'Bakım planı', 'Maintenance plan'});
        end

        function testPageWithAndWithoutADesign(tc)
            tc.ctx.Result = [];
            P = page(tc);
            tc.verifyFalse(logical(P.Work.Visible));
            tc.verifyTrue(logical(P.DesignButton.Visible));
            tc.verifyEmpty(P.M);
            tc.verifyEmpty(document(P));
            tc.verifyEmpty(datasets(P));
            % the design arrives
            tc.ctx.Result = designCase('M1');
            designChanged(P);
            tc.verifyTrue(logical(P.Work.Visible));
            M = P.M;
            tc.verifyEqual(size(P.Jobs.Data, 1), numel(M.jobs));
            tc.verifyEqual(size(P.Limits.Data, 1), numel(M.wear));
            tc.verifyEqual(size(P.Unknowns.Data, 1), numel(M.unknowns));
            tc.verifyEqual(size(P.Torques.Data, 1), numel(M.torques));
            tc.verifyEqual(size(P.Lines.Data, 1), numel(M.monitoring));
            tc.verifyEqual(size(P.Events.Data, 1), numel([M.events.zones]));
            tc.verifySubstring(P.Period.Text, gbd.ui.fmt(M.period.value, 'tr'));
            tc.verifyEqual(P.PeriodNote.Text, M.period.reason_tr);
            tc.verifyEqual(P.Why.Value{1}, M.why.text_tr{1});
            tc.verifyEmpty(tc.ctx.Errors);
            % and goes again
            tc.ctx.Result = [];
            designChanged(P);
            tc.verifyFalse(logical(P.Work.Visible));
            tc.verifyEmpty(document(P), 'no handbook of a design that is gone');
        end

        function testReliabilitySetsThePeriod(tc)
            P = page(tc);
            tc.verifyEqual(P.Reliability.ItemsData, 90:99);
            tc.verifyEqual(P.Reliability.Value, 93);
            before = P.M.period.value;
            wear = P.M.wear;
            clock = tic;
            setReliability(P, 98);
            tc.verifyLessThan(toc(clock), 12, 'only what depends on it is worked out again');
            tc.verifyLessThan(P.M.period.value, before);
            tc.verifyEqual(P.M.wear, wear);
            tc.verifyEqual(P.M.pct, 98);
            tc.verifySubstring(P.Period.Text, gbd.ui.fmt(P.M.period.value, 'tr'));
            tc.verifyEqual(tc.ctx.toolInputs('production.maintenance').reliability_pct, 98);
            % the reuse gives the same plan as a new one
            fresh = gbd.maint.plan(designCase('M1'), P.M.P, [], struct('reliability_pct', 98));
            for f = {'period', 'jobs', 'why', 'unknowns', 'wear'}
                tc.verifyEqual(P.M.(f{1}), fresh.(f{1}), f{1});
            end
        end

        function testTaskOpensItsReason(tc)
            P = page(tc);
            selectJob(P, 'oil_change');
            j = P.M.jobs(strcmp({P.M.jobs.id}, 'oil_change'));
            shown = strjoin(P.JobDetail.Value, newline);
            for text = {j.what_tr, j.why_tr, j.interval.reason_tr, j.found_tr, j.interval.examples(1).text_tr}
                tc.verifySubstring(shown, text{1});
            end
            row = find(strcmp({P.M.jobs.id}, 'oil_change'));
            tc.verifyEqual(P.Jobs.Selection, row);
            selectLimit(P, 'tooth_stage1_pinion');
            w = P.M.wear(strcmp({P.M.wear.id}, 'tooth_stage1_pinion'));
            tc.verifyEqual(P.LimitDetail.Value{1}, w.reason_tr);
            tc.verifyFalse(logical(P.LimitRow.Visible), 'a calculated limit is not written over');
        end

        function testFilters(tc)
            P = page(tc);
            J = P.M.jobs;
            setFilter(P, 'line', 'all');
            tc.verifyEqual(size(P.Jobs.Data, 1), nnz(strcmp({J.level}, 'line')));
            setFilter(P, 'shop', 'hours');
            basis = arrayfun(@(j) j.interval.basis, J, 'UniformOutput', false);
            tc.verifyEqual(size(P.Jobs.Data, 1), nnz(strcmp({J.level}, 'shop') & ismember(basis, {'computed', 'input', 'published'})));
            setFilter(P, 'line', 'hours');                  % the filter after a change of oil
            tc.verifyEqual(P.Jobs.Data{1, 1}, J(strcmp({J.id}, 'oil_type_filter')).no);
            setFilter(P, 'all', 'none');
            tc.verifyEqual(size(P.Jobs.Data, 1), nnz(strcmp(basis, 'none')));
        end

        function testOwnIntervalSurvivesTheProject(tc)
            P = page(tc);
            setOwnInterval(P, 'oil_change', 300);
            limit = P.M.wear(find(strcmp({P.M.wear.basis}, 'none'), 1)).id;
            setOwnLimit(P, limit, 0.05);
            setReliability(P, 95);
            j = P.M.jobs(strcmp({P.M.jobs.id}, 'oil_change'));
            tc.verifyEqual({j.interval.value, j.interval.basis}, {300, 'input'});
            row = P.Jobs.Data(j.no, :);
            tc.verifyEqual(row{5}, gbd.ui.str('maintdoc_basis_input', 'tr'), 'marked as the user''s own');
            % into a project file and back, on a new page
            S = tc.ctx.toolInputs('production.maintenance');
            text = gbd.project.encode(struct('tools', containers.Map({'production.maintenance'}, {struct('inputs', S)})));
            back = gbd.project.decode(text);
            other = StubContext();
            other.Result = designCase('M1');
            other.setToolInputs('production.maintenance', back.tools('production.maintenance').inputs);
            Q = page(tc, other);
            j = Q.M.jobs(strcmp({Q.M.jobs.id}, 'oil_change'));
            tc.verifyEqual({j.interval.value, Q.M.pct}, {300, 95});
            tc.verifyEqual(Q.M.wear(strcmp({Q.M.wear.id}, limit)).limit, 0.05);
            tc.verifyEqual(Q.Reliability.Value, 95);
            % taken away again: nothing is left for the project
            setOwnInterval(P, 'oil_change', []);
            setOwnLimit(P, limit, []);
            setReliability(P, []);
            tc.verifyEmpty(tc.ctx.toolInputs('production.maintenance'));
            tc.verifyEqual(P.M.jobs(strcmp({P.M.jobs.id}, 'oil_change')).interval.basis, 'none');
            tc.verifyEqual(P.M.pct, 93);
        end

        function testTypedValues(tc)
            P = page(tc);
            selectJob(P, 'oil_change');
            for bad = {'', 'üç yüz', '0', '-5'}
                P.OwnField.Value = bad{1};
                P.Buttons.own.ButtonPushedFcn([], []);
                tc.verifyEqual(P.Message.Text, gbd.ui.str('maintpage_own_bad', 'tr'), bad{1});
                tc.verifyEmpty(tc.ctx.toolInputs('production.maintenance'));
            end
            P.OwnField.Value = '1.250,5';
            P.Buttons.own.ButtonPushedFcn([], []);
            tc.verifyEqual(tc.ctx.toolInputs('production.maintenance').own_oil_change, 1250.5);
            tc.verifyEqual(P.OwnField.Value, '1.250,5');
            P.Buttons.own_clear.ButtonPushedFcn([], []);
            tc.verifyEmpty(tc.ctx.toolInputs('production.maintenance'));
            id = P.M.wear(find(strcmp({P.M.wear.basis}, 'none'), 1)).id;
            selectLimit(P, id);
            tc.verifyTrue(logical(P.LimitRow.Visible));
            P.LimitField.Value = '0,08';
            P.Buttons.limit.ButtonPushedFcn([], []);
            tc.verifyEqual(P.M.wear(strcmp({P.M.wear.id}, id)).limit, 0.08);
            tc.verifyEmpty(tc.ctx.Errors);
        end

        function testCalculatorsFeedThePlan(tc)
            % the bolt the user has calculated and the sudden stop of the torsion tool
            P = page(tc);
            t = P.M.torques(strcmp({P.M.torques.id}, 'joint_bolt'));
            tc.verifyEqual(t.basis, 'computed');
            thread = t.size;                                    % the bolts of the housing joint, as the design has them
            S = gbd.calc.bolt.spec();
            in = cell2struct({S.inputs.default}, {S.inputs.id}, 2);
            [in.thread, in.strength_class] = deal(thread, 'c10_9');
            tc.ctx.setToolInputs('calc.bolt', in);
            tc.ctx.setToolResult('calc.bolt', gbd.calc.bolt.compute(in));
            stop = struct('id', 'stop_torque', 'value', 9000, 'limit', 12000, 'state', 'pass', 'reason_tr', '', 'reason_en', '');
            tc.ctx.setToolResult('advanced.torsion', struct('checks', stop));
            P = page(tc);
            t = P.M.torques(strcmp({P.M.torques.id}, 'joint_bolt'));
            tc.verifyEqual({t.basis, t.class}, {'user', '10.9'});
            tc.verifyEqual(P.M.events(strcmp({P.M.events.id}, 'sudden_stop')).value, 9000);
            tc.verifyFalse(ismember('stop', {P.M.unknowns.id}));
        end

        function testFiles(tc)
            P = page(tc);
            tc.ctx.SaveFile = '';
            tc.verifyEqual(save(P, 'xlsx'), '', 'the user gives up');
            tc.ctx.SaveFile = fullfile(tc.folder, 'plan.xlsx');
            file = save(P, 'xlsx');
            tc.verifyEqual(file, tc.ctx.SaveFile);
            back = gbd.maint.readBack(struct('pdf', '', 'html', '', 'xlsx', file), P.M, 'tr');
            tc.verifyTrue(back.ok, back.why_en);
            % the shell prints the handbook
            tc.ctx.PdfFcn = @printed;
            tc.ctx.SaveFile = fullfile(tc.folder, 'kitap.pdf');
            tc.verifyEqual(save(P, 'pdf'), tc.ctx.SaveFile);
            tc.verifyTrue(isfile(tc.ctx.SaveFile));
            tc.verifyEqual(P.Message.Text, sprintf(gbd.ui.str('maintpage_saved', 'tr'), tc.ctx.SaveFile));
            % without Edge the page stays and the message says so
            tc.ctx.PdfFcn = @(~, ~) deal(false, 'no_edge');
            file = save(P, 'pdf');
            tc.verifyEqual(file, fullfile(tc.folder, 'kitap.html'));
            tc.verifyTrue(isfile(file));
            tc.verifySubstring(P.Message.Text, 'Edge');
            tc.verifyEqual(tc.ctx.OutputMessage.tone, 'error');
            B = document(P);
            tc.verifyEqual(B.sections(1).id, 'unknowns');
            tc.verifyGreaterThan(numel(datasets(P)), 10);
        end

        function testRelabel(tc)
            P = page(tc);
            selectJob(P, 'gears');
            selectLimit(P, 'backlash_stage1');
            tc.ctx.Lang = 'en';
            relabel(P);
            tc.verifyEqual(P.Jobs.ColumnName{2}, 'Job');
            tc.verifySubstring(P.Period.Text, 'Overhaul: every');
            tc.verifySubstring(P.JobDetail.Value{1}, 'Inspection of the gears');
            tc.verifyEqual(P.Reliability.Items{1}, '90 %');
            tc.verifyEqual(P.Reliability.Value, 93);
            tc.verifyEqual(P.Unknowns.ColumnName{2}, 'Where to find out?');
            for t = visibleTexts(P.Root)
                tc.verifyEmpty(regexp(t{1}, '\S*[ığşİĞŞ]\S*', 'match'), t{1});
            end
        end

        function testNoRawIds(tc)
            for code = {'M1', 'M3', 'P2'}
                other = StubContext();
                if strcmp(code{1}, 'P2')
                    other.Result = plainCase('M2');
                else
                    other.Result = designCase(code{1});
                end
                P = page(tc, other);
                for lang = {'tr', 'en'}
                    other.Lang = lang{1};
                    relabel(P);
                    for d = {'chance', 'share', 'period', 'section'}
                        selectDrawing(P, d{1});
                    end
                    for t = visibleTexts(P.Root)
                        tc.verifyEmpty(notationLeaks(t{1}), t{1});
                        tc.verifyEmpty(rawIds(t{1}, lang{1}), t{1});
                        tc.verifyFalse(contains(t{1}, {'%s', '%%', 'NaN'}), t{1});
                    end
                end
                tc.verifyEmpty(other.Errors, code{1});
            end
        end
    end
end

% ---------------------------------------------------------------- helpers

function P = page(tc, ctx)
% The page in a hidden window that goes with the test.
if nargin < 2
    ctx = tc.ctx;
end
f = uifigure('Visible', 'off', 'Position', [50 50 1280 800]);
tc.addTeardown(@() delete(f));
g = uigridlayout(f, [1 1], 'Padding', [0 0 0 0]);
P = gbd.tools.production.MaintenancePage(uipanel(g, 'BorderType', 'none'), ctx);
end

function [ok, why] = printed(html, pdf)
% A stand-in for the printer: a file in the place of the PDF.
ok = isfile(html);
why = '';
fid = fopen(pdf, 'w');
fwrite(fid, '%PDF-1.4');
fclose(fid);
end
