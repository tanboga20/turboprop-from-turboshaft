classdef GoalsPageTest < matlab.unittest.TestCase
    %GOALSPAGETEST The goal before the run and the designs after it: the panel of the goal on the
    %   page Engine and mission (gbd.tools.design.EnginePage), the pages Goals (GoalsPage) and
    %   Design result (ResultPage), and a design chosen from the list going through the whole window.
    %   The search itself is GoalSearchTest's; here its result is made up from the designs of the
    %   study (goalSample).

    methods (Test)
        function testADroppedDesignOfTwoPlanetaryStages(tc)
            % its tooth counts are kept stage by stage
            % and nothing of the set beside them; a check of a stage has its sentence
            z = struct('zs', 36, 'zp', 54, 'zr', 144, 'N', 3, 'i', 4.833333, 'gap', 22.34421, 'huntsp', 0);
            one = struct('teeth', z, 'arch', 'M4', 'bound', 41, 'cause', 'mass', 'value', 43, 'limit', 42);
            two = one;
            [two.arch, two.teeth] = deal('M2', struct('stage1', z, 'stage2', struct('zs', 53, 'zp', 27, 'zr', 107, 'N', 4)));
            two.cause = 'stage2_film';
            F = struct('goal', struct('unit', 'kg'), 'log', [one, two]);
            for lang = {'tr', 'en'}
                [~, data] = gbd.tools.design.droppedRows(F, lang{1}, 12);
                tc.verifyEqual(size(data), [2 5]);
                tc.verifyEqual(data{1, 1}, 'M4: zs/zp/zr = 36/54/144 · N = 3');
                tc.verifyEqual(data{2, 1}, 'M2: zs/zp/zr = 36/54/144 · N = 3 | zs/zp/zr = 53/27/107 · N = 4');
                tc.verifySubstring(data{2, 3}, gbd.ui.str('goalpage_cause_film', lang{1}));
                tc.verifyFalse(contains(data{2, 3}, 'stage2'));
            end
        end

        function testGoalIsChosenBeforeTheRun(tc)
            app = window(tc);
            P = toolPage(app, 'design.engine');
            tc.verifySubstring(P.GoalLine.Body, 'En hafif');                    % what an empty form starts with
            loadExample(app, 'study_t700');
            tc.verifySubstring(P.GoalLine.Body, 'En hafif');
            tc.verifyEqual(char(P.Fields.goal_mass_pct.Visible), 'off');        % the lightest needs none
            tc.verifyEqual(char(P.Fields.goal_proof.Visible), 'on');            % its proof may be asked for
            tc.verifyEqual(char(P.Fields.goal_minutes.Visible), 'off');
            pick(P.Pictures.objective, 'efficiency');
            tc.verifyEqual(char(P.Fields.goal_proof.Visible), 'off');
            tc.verifyEqual(char(P.Fields.goal_minutes.Visible), 'on');          % how long it may be searched for
            enterInput(app, 'goal_minutes', '5');
            tc.verifyEqual(gbd.goal.seconds(inputState(app).values), 300);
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

        function testTheLightestDesignSaysWhetherItIsProven(tc)
            % the summary over the arrangements, the line of the page, and the button that asks for the
            % rest of the proof only where some is left
            ctx = StubContext();
            res = designCase('M1');
            one = struct('proven', true, 'kg', 80, 'left', 80, 'below', Inf, 'grown', false, 'warm', false);
            c = res.candidates(strcmp({res.candidates.status}, 'ranked'));
            c = [c(1), c(1)];
            [c(1).R.weighed.proof, c(2).R.weighed.proof] = deal(one, setfield(setfield(one, 'proven', false), 'kg', 95));
            for x = struct('left', {81, 78.5, 78.5, 81, 79.5}, 'grown', {false, false, true, false, false}, ...
                    'warm', {false, false, false, true, false}, 'proven', {true, false, false, true, false}, ...
                    'en', {'has proved', 'at most 1.50 kg', 'before the shafts became thicker', 'runs cooler', ...
                    'no design left that is more than 1 % lighter'}, ...
                    'tr', {'kanıtladı', 'en çok 1,50 kg', 'kalınlaşmadan önce', 'Daha serin çalışan', ...
                    'fazla hafif bir tasarım kalmadı'})
                [c(2).R.weighed.proof.left, c(2).R.weighed.proof.grown, c(2).R.weighed.proof.warm] = deal(x.left, x.grown, x.warm);
                res.candidates = c;
                P = gbd.arch.select.proofOf(res);
                tc.verifyEqual([P.proven, P.kg, P.left, P.grown, P.warm], [x.proven, 80, min(x.left, 80), x.grown, x.warm]);
                [ctx.Result, ctx.Goal, ctx.Asked] = deal(res, gbd.goal.others(res), {});
                page = goalsPage(tc, ctx);
                for lang = {'tr', 'en'}
                    ctx.Lang = lang{1};
                    designChanged(page);
                    tc.verifySubstring(page.Lead.Body, x.(lang{1}));
                    tc.verifySubstring(page.Lead.Body, gbd.ui.str('proof_housing', lang{1}));     % its mass is an estimate here
                    tc.verifyEqual(strcmp(page.SearchButton.Text, gbd.ui.str('proof_button', lang{1})), ~x.proven);
                end
                search(page);
                asked = {{{'goal_proof', 'complete'}, 'compute', {'goal_proof', 'part'}}, {'compute'}};     % here nothing is found
                tc.verifyEqual(ctx.Asked, asked{1 + x.proven});
            end
            ctx.Objective = 'quiet';                                          % another goal: its own search
            ctx.Asked = {};
            search(page);
            tc.verifyEqual(ctx.Asked, {'compute'});
            % a run that chose a design, or whose weighing did not ask, says nothing
            res.candidates(1).R.weighed.proof = [];
            tc.verifyEmpty(gbd.arch.select.proofOf(res));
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
                while ancestorIs(P.GoalPanel, P.StepPanels(1).Parent) ~= narrow && toc(t) < 100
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
                says = extractBefore(gbd.ui.str('goalpage_not_proven', lang{1}), '.');      % how long a search may take
                tc.verifySubstring(P.Lead.Body, sprintf(says, gbd.ui.fmt(gbd.goal.seconds() / 60, lang{1})));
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

        function testWhatStaysOpenIsSaidOnTheResult(tc)
            % the conditions the lightest design fails too stand on the result page with part, value
            % and limit; limits changed after the search are said
            res = designCase('M1');
            ctx = StubContext();
            [ctx.Result, ctx.Goal] = deal(res, goalSample(res));
            ctx.Goal.limits = struct();
            row = @(id, tr, en, value, limit, unit, sense, part_tr, part_en) struct('id', id, 'name_tr', tr, 'name_en', en, ...
                'value', value, 'limit', limit, 'unit', unit, 'sense', sense, 'part_tr', part_tr, 'part_en', part_en);
            ctx.Goal.open = [row('splines', 'Kama basıncı sınırı aşmıyor', 'The spline pressure keeps its limit', 155, 120, 'MPa', 'max', 'giriş', 'input'), ...
                row('rule', 'Bir kural', 'A rule', NaN, NaN, '', 'min', '', ''), ...
                row('bearing_life', 'Rulman ömrü', 'The bearing life', 3427, 8000, 'h', 'min', 'giriş mili', 'input shaft')];
            res.R.sized.searched = gbd.arch.massOf(res.R.best) - 9.3;       % its bearings came after the search
            ctx.Result = res;
            kg = @(m) gbd.ui.fmt(m, ctx.Lang, 'Decimals', 1);
            fig = uifigure('Visible', 'off', 'Position', [40 40 1100 760]);
            tc.addTeardown(@() delete(fig));
            P = gbd.tools.design.ResultPage(uipanel(fig, 'Position', [0 0 1100 760], 'BorderType', 'none'), ctx);
            render(P, res, false);
            for lang = {'tr', 'en'}
                ctx.Lang = lang{1};
                relabel(P);
                body = P.Lead.Body;
                T = @(key) gbd.ui.str(key, lang{1});
                for text = {T('goalpage_open'), T('goalpage_open_text'), '155', '120'}
                    tc.verifySubstring(body, text{1});
                end
                tc.verifyEqual(numel(strfind(body, '<li>')), 2);        % not the bearing: the design has got another
                tc.verifyFalse(contains(body, 'NaN'));
                tc.verifySubstring(body, sprintf(T('goalpage_settled'), kg(res.R.sized.searched), kg(gbd.arch.massOf(res.R.best))));
                tc.verifyFalse(contains(body, T('goalpage_open_changed')));
            end
            ctx.Limits = struct('shaft_yield', struct('value', 1.3, 'source', ''));
            designChanged(P);
            tc.verifySubstring(P.Lead.Body, T('goalpage_open_changed'));
            ctx.Goal.open = [];
            ctx.Goal.limits = ctx.Limits;
            designChanged(P);
            tc.verifyFalse(contains(P.Lead.Body, '<li>'));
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
            tc.verifyEqual(app.Result.choice.teeth, F.designs(2).choice.teeth);
            chosen = app.Result.R.best.mass.total;                  % sized for its temperatures: not lighter
            tc.verifyGreaterThanOrEqual(chosen, F.designs(2).mass*(1 - 1e-9));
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
            tc.verifyEqual(app.Result.R.best.mass.total, chosen, 'RelTol', 1e-9);
            setValue(app, 'L10_req_h', 6000);                       % new inputs: the choice is old
            tc.verifyTrue(resultsStale(app));
            chooseDesign(app, F.designs(1).choice);                 % nothing until it is calculated again
            tc.verifyTrue(resultsStale(app));
        end

        function testEveryPartOfTheSearchHasItsSentence(tc)
            % what the window writes while it searches: a sentence of its own for every part
            for lang = {'tr', 'en'}
                said = cellfun(@(p) gbd.ui.str(['goalpage_progress_' p], lang{1}), gbd.goal.parts(), 'UniformOutput', false);
                said{end + 1} = gbd.ui.str('goalpage_progress_busy', lang{1}); %#ok<AGROW>   a line of its own below them
                tc.verifyEqual(numel(unique(said)), numel(said));
            end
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

        function testStopWhileADesignIsSettledLeavesNoTrace(tc)
            % each part of the settling names itself in both languages, and a stop during it leaves
            % the app as it stood before the click: no half design is shown or kept. Each time the inputs
            % are others, since what was calculated until the stop before is still known
            app = window(tc);
            loadExample(app, 'pt6a_1971');
            setValue(app, 'architecture', 'M2');
            compute(app);
            tc.assertTrue(app.Result.ok);
            app.RunFcn = @(varargin) cachedRun(varargin{1});        % the words of the run itself do not come
            W = gbd.ui.str('tr');
            for part = {'size_heat_progress', 'size_grades_progress', 'width_weighed'; 2160, 2170, 2180}
                setValue(app, 'n_prop_rpm', part{2});
                stood = state(app);
                words = extractBefore(W.(part{1}), ':');            % up to the number
                if startsWith(words, '%s')
                    words = strtrim(strrep(words, '%s', ''));
                end
                app.StopFcn = @() contains(app.StatusBar.Text, words);
                computeAgain(app);
                tc.verifySubstring(app.StatusBar.Text, 'Önceki sonuç', part{1});
                tc.verifyEqual(state(app), stood, part{1});
            end
            app.StopFcn = @() false;                                % afterwards the design is found as ever
            computeAgain(app);
            tc.assertTrue(app.Result.ok);
            tc.verifyEqual(app.Result.params.n_prop_rpm, 2180);
            tc.verifyNotEmpty(app.Result.R.sized.running);
            tc.verifySize(historyTable(app), size(stood.history) + [1, 0]);
            % the designs of nearly equal mass come last: who stops them has the design all the same
            tc.verifyTrue(gbd.goal.hasNear(app.Result));
            words = extractBefore(W.near_progress, ':');
            app.StopFcn = @() contains(app.StatusBar.Text, words);
            [~] = gbd.calc.shared.remember('near_equal', tic, @() 0, 1);
            computeAgain(app);
            tc.assertTrue(app.Result.ok);
            tc.verifyEqual(app.Result.params.n_prop_rpm, 2180);
            tc.verifyFalse(gbd.goal.hasNear(app.Result));
            tc.verifyEmpty(app.LastError);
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

function s = state(app)
% What the user sees and could go on with.
s = struct('res', app.Result, 'mass', gbd.arch.massOf(app.Result.R.best), 'goal', {goalOf(app)}, 'stored', {storedResult(app)}, ...
    'history', {historyTable(app)}, 'card', app.ResultCard.HTMLSource, 'page', currentTool(app), 'stale', resultsStale(app), ...
    'enabled', isComputeEnabled(app));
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
