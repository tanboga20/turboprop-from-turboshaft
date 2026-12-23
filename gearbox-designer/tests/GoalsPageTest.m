classdef GoalsPageTest < matlab.unittest.TestCase
    %GOALSPAGETEST The goal before the run and the designs after it: the panel of the goal on the
    %   page Engine and mission (gbd.tools.design.EnginePage), the pages Goals (GoalsPage) and
    %   Design result (ResultPage), and a design chosen from the list going through the whole window.
    %   The search itself is GoalSearchTest's; here its result is made up from the designs of the
    %   study (goalSample).

    methods (Test)
        function testGoalIsChosenBeforeTheRun(tc)
            app = window(tc);
            P = toolPage(app, 'design.engine');
            tc.verifySubstring(P.GoalLine.Body, 'En hafif');                    % what an empty form starts with
            loadExample(app, 'study_t700');
            tc.verifySubstring(P.GoalLine.Body, 'En hafif');
            tc.verifyEqual(char(P.Fields.goal_mass_pct.Visible), 'off');        % the lightest needs none
            pick(P.Pictures.objective, 'efficiency');
            tc.verifyEqual(inputState(app).values.objective, 'efficiency');
            tc.verifySubstring(P.GoalLine.Body, 'En verimli');
            tc.verifySubstring(P.GoalLine.Body, '%50');
            takeMass(P, '25');
            tc.verifyEqual(inputState(app).values.goal_mass_pct, 25);
            takeMass(P, 'free');
            tc.verifyEqual(inputState(app).values.goal_mass_mode, 'free');
            tc.verifySubstring(P.GoalLine.Body, 'ütle sınırı yok');
            enterInput(app, 'goal_eta_min_pct', '98,5');
            tc.verifySubstring(P.GoalLine.Body, '%98,5');
            tc.verifyEqual(char(P.Fields.goal_w_mass.Visible), 'off');
            pick(P.Pictures.objective, 'mix');
            chooseInput(app, 'goal_mix', 'own');
            tc.verifyEqual(char(P.Fields.goal_w_mass.Visible), 'on');
            tc.verifyTrue(focusField(P, 'goal_life_min_h'));
            [out, why] = gbd.tools.design.missingGoals('tr');       % what the app cannot search for is refused
            for k = 1:numel(out)
                pick(P.Pictures.objective, out{k});
                tc.verifyEqual(inputState(app).values.objective, 'mix');
                tc.verifyEqual(P.GoalNote.Text, why{k});
            end
        end

        function testAnErrorIsNotCalledNoDesign(tc)
            ctx = StubContext();
            ctx.Result = designCase('M1');
            [ctx.Result.ok, ctx.Result.R] = deal(false, []);
            [ctx.Result.message, ctx.Result.message_en] = deal('Beklenmeyen hata: deneme', 'Unexpected error: trial');
            P = goalsPage(tc, ctx);
            tc.verifySubstring(P.Lead.Body, gbd.ui.str('goalpage_error', 'tr'));
            tc.verifySubstring(P.Lead.Body, 'deneme');
            tc.verifyFalse(contains(P.Lead.Body, gbd.ui.str('goalpage_none', 'tr')));
            [ctx.Result.message, ctx.Result.message_en] = deal('M1: bir neden', 'M1: a reason');
            relabel(P);
            tc.verifySubstring(P.Lead.Body, gbd.ui.str('goalpage_none', 'tr'));
            tc.verifySubstring(P.Lead.Body, 'bir neden');
        end

        function testNarrowPageHasTheGoalUnderTheSteps(tc)
            app = window(tc);
            P = toolPage(app, 'design.engine');
            for w = [1440, 1028, 1440]
                app.UIFigure.Position(3:4) = [w, 760];
                narrow = w < 1300;
                t = tic;                % a hidden window hands the new width on a moment later
                while ancestorIs(P.GoalPanel, P.StepPanels(1).Parent) ~= narrow && toc(t) < 20
                    pause(0.2);
                    layoutNow(P);
                end
                tc.verifyEqual(ancestorIs(P.GoalPanel, P.StepPanels(1).Parent), narrow, sprintf('%d', w));
                showFlatPanel(P, true);
                showFlatPanel(P, false);
            end
        end

        function testEachCardSaysWhatItGainsAndLoses(tc)
            ctx = StubContext();
            ctx.Result = designCase('M1');
            ctx.Goal = goalSample(ctx.Result);
            P = goalsPage(tc, ctx);
            n = numel(ctx.Goal.designs);
            tc.assertGreaterThan(n, 1);
            for lang = {'tr', 'en'}
                ctx.Lang = lang{1};
                relabel(P);
                body = P.Found.Cards.Body;
                tc.verifyEqual(count(body, '<div class="card'), n);
                tc.verifyEqual(count(body, 'data-click="choose:'), n - 1);      % not that of the design shown
                tc.verifySubstring(body, gbd.ui.str('goalpage_gain', lang{1}));
                tc.verifySubstring(body, gbd.ui.str('goalpage_lose', lang{1}));
                tc.verifySubstring(body, gbd.ui.str('auditpage_state_none', lang{1}));
                tc.verifyEmpty(regexp([body P.Found.Steps.Body P.Lead.Body], '%[sd]|NaN', 'once'));
            end
            press(P, 'choose:1');
            tc.verifyEqual(ctx.Asked{end}, ctx.Goal.designs(1).choice);
            tc.verifyEmpty(ctx.Errors);
        end

        function testStepsSayWhenMoreMassBuysNothing(tc)
            F = goalSample(designCase('M1'));
            [heads, rows, picks, text] = gbd.tools.design.stepRows(F, 'tr');
            tc.verifyEqual(size(rows), [5, numel(heads)]);
            tc.verifyEqual(rows{2, 4}, gbd.ui.str('goalpage_step_none', 'tr'));
            tc.verifyEqual(rows{4, 4}, gbd.ui.str('goalpage_step_same', 'tr'));
            tc.verifyEqual(picks, [0 0 1 0 0]);
            tc.verifySubstring(text, '%20 daha az');
        end

        function testWhatIsMissingIsSaid(tc)
            % no result, no design, a design without a search, old inputs: the page says which
            ctx = StubContext();
            P = goalsPage(tc, ctx);
            tc.verifySubstring(P.Lead.Body, 'Önce Motor ve görev sayfasında');
            res = designCase('M1');
            bad = res;
            [bad.ok, bad.R, bad.message, bad.message_en] = deal(false, [], 'Verim sınırı çok yüksek.', 'The efficiency limit is too high.');
            ctx.Result = bad;
            designChanged(P);
            tc.verifySubstring(P.Lead.Body, 'Bu girdilere uygun tasarım bulunamadı');
            tc.verifySubstring(P.Lead.Body, 'Verim sınırı çok yüksek.');
            press(P, 'conditions');
            tc.verifyEqual(ctx.GoneTo, 'objective');
            ctx.Result = res;
            designChanged(P);
            tc.verifySubstring(P.Lead.Body, 'arama yapılmadı');
            tc.verifyEmpty(P.Found.Cards.Body);
            ctx.Goal = goalSample(res);
            ctx.Stale = true;
            designChanged(P);
            tc.verifySubstring(P.Lead.Body, 'Girdiler değişti');
            tc.verifyEqual(exportWhy(P), 'page_export_stale');
        end

        function testChoosingMovesEveryPage(tc)
            app = window(tc);
            loadExample(app, 'study_t700');
            app.AutoCheck = true;                                   % the lightest designs beside it
            app.AuditFcn = @(~, ~) auditSample('pass');
            compute(app);
            light = app.Result.R.best.mass.total;
            F = goalOf(app);
            tc.assertGreaterThan(numel(F.designs), 1);
            app.RunFcn = @gbd.run;
            chooseDesign(app, F.designs(2).choice);
            tc.verifyEqual(app.Result.mode, 'chosen');
            tc.verifyEqual(app.Result.R.best.mass.total, F.designs(2).mass, 'RelTol', 1e-9);
            tc.verifyEqual(numel(goalOf(app).designs), numel(F.designs));       % the list stays
            tc.verifyEqual(designCheck(app).tier, 'fast');          % and the new design was checked
            R = toolPage(app, 'design.result');
            tc.verifySubstring(R.Lead.Body, 'sen seçtin');
            press(R, 'back');
            tc.verifyEqual(app.Result.R.best.mass.total, light, 'RelTol', 1e-9);
            chooseDesign(app, F.designs(2).choice);
            file = [tempname '.rgbproj.json'];                      % the project opens on the design chosen
            tc.addTeardown(@() delete(file));
            app.AutoCheck = false;
            saveProject(app, file);
            newProject(app);
            openProject(app, file);
            tc.verifyEqual(app.Result.R.best.mass.total, F.designs(2).mass, 'RelTol', 1e-9);
            setValue(app, 'L10_req_h', 6000);                       % new inputs: the choice is old
            tc.verifyTrue(resultsStale(app));
            chooseDesign(app, F.designs(1).choice);                 % nothing until it is calculated again
            tc.verifyTrue(resultsStale(app));
        end

        function testStopKeepsWhatWasThere(tc)
            app = window(tc);
            loadExample(app, 'study_t700');
            compute(app);
            before = app.Result;
            app.RunFcn = @gbd.run;
            app.StopFcn = @() true;
            setValue(app, 'L10_req_h', 6000);
            compute(app);
            tc.verifyEqual(app.Result.revision, before.revision);
            tc.verifySubstring(app.StatusBar.Text, 'Önceki sonuç duruyor');
            tc.verifyTrue(isComputeEnabled(app));
        end

        function testReport(tc)
            ctx = StubContext();
            ctx.Result = designCase('M1');
            for F = {goalSample(ctx.Result), gbd.goal.others(ctx.Result)}
                ctx.Goal = F{1};
                P = goalsPage(tc, ctx);
                B = document(P);
                gbd.report.doc.validate(B);
                for lang = {'tr', 'en'}
                    tc.verifySubstring(gbd.report.doc.html(B, lang{1}), gbd.ui.str('goalpage_doc_designs', lang{1}));
                end
                arrayfun(@gbd.report.validateDataset, datasets(P));
            end
        end
    end
end

function P = goalsPage(tc, ctx)
fig = uifigure('Visible', 'off', 'Position', [40 40 1100 760]);
tc.addTeardown(@() delete(fig));
P = gbd.tools.design.GoalsPage(uipanel(fig, 'Position', [0 0 1100 760], 'BorderType', 'none'), ctx);
end

function app = window(tc)
app = GearboxDesigner('Visible', 'off', 'HistoryFile', '', 'SettingsFile', '', 'RecoveryFolder', '');
tc.addTeardown(@() delete(app));
app.RunFcn = @cachedRun;
end

function tf = ancestorIs(h, parent)
tf = h.Parent == parent;
end
