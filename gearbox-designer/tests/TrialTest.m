classdef TrialTest < matlab.unittest.TestCase
%TRIALTEST Other thicknesses of the gear bodies tried from the full check: the new design beside the present
%   one, what got worse or better, and the way back, before and after the new one is taken. The checks are
%   stand-ins (auditSample), the designs are real.

    methods (Test)
        function testNothingChangesBeforeTheAnswer(tc)
            app = window(tc);
            was = massOf(app);
            tryChange(app, 'gear_modes', {'ring_rim_m'}, 5);
            T = openTrial(app);
            tc.assertNotEmpty(T, app.StatusBar.Text);
            tc.verifyTrue(isnan(app.Result.params.ring_rim_m));
            tc.verifyEqual(massOf(app), was);
            tc.verifyFalse(resultsStale(app));
            tc.verifyNumElements(runHistory(app), 2);
            P = toolPage(app, 'design.compare');
            tc.verifyEqual(P.X.D.b.params.ring_rim_m, 5);
            tc.verifyEqual(barHeight(P), 'fit');
            tc.verifyEqual({char(P.KeepButton.Visible), char(P.BackButton.Visible), char(P.ReturnButton.Visible)}, {'on', 'on', 'off'});
            for text = {'3,5 × modül', '5 × modül', 'bütün koşullar yeni tasarımda da sağlanıyor'}
                tc.verifySubstring(P.Trial.Body, text{1});
            end
            tc.verifyEqual(T.mass(1), was, 'AbsTol', 1e-9);
            tc.verifyGreaterThan(T.mass(2), was);
            tc.verifySubstring(P.Trial.Body, gbd.ui.amountText(round(T.mass(2), 2), 'kg', 'tr'));
            % the old one stays
            endTrial(app, false);
            tc.verifyEmpty(openTrial(app));
            tc.verifyEqual(massOf(app), was);
            tc.verifyEqual(barHeight(P), 0);
            tc.verifySubstring(app.StatusBar.Text, 'Eski tasarım duruyor');
        end

        function testTheNewDesignIsKeptAndTheOldOneComesBack(tc)
            app = window(tc);
            was = massOf(app);
            old = designCheck(app);
            tryChange(app, 'gear_modes', 'ring_rim_m', 5);
            T = openTrial(app);
            endTrial(app, true);
            tc.verifyEqual(app.Result.params.ring_rim_m, 5);
            tc.verifyFalse(resultsStale(app));
            tc.verifyEqual(massOf(app), gbd.arch.massOf(T.res.R.best));
            tc.verifyGreaterThan(massOf(app), was);
            tc.verifyEqual(app.Fields.ring_rim_m.Value, '5');
            tc.verifyEqual(designCheck(app), T.after, 'its check is there, none has to be made');
            P = toolPage(app, 'design.compare');
            tc.verifyEqual(barHeight(P), 'fit');
            tc.verifyEqual({char(P.KeepButton.Visible), char(P.ReturnButton.Visible)}, {'off', 'on'});
            % one click
            P.ReturnButton.ButtonPushedFcn(P.ReturnButton, []);
            tc.verifyTrue(isnan(app.Result.params.ring_rim_m));
            tc.verifyFalse(resultsStale(app));
            tc.verifyEqual(massOf(app), was);
            tc.verifyEqual(app.Fields.ring_rim_m.Value, '');
            tc.verifyEqual(designCheck(app), old);
            tc.verifyEqual(barHeight(P), 0);
            tc.verifyEmpty(openTrial(app));
        end

        function testOtherInputsEndTheTrial(tc)
            app = window(tc);
            tryChange(app, 'gear_modes', 'ring_rim_m', 5);
            tc.assertNotEmpty(openTrial(app));
            endTrial(app, true);
            tc.assertNotEmpty(openTrial(app));
            P = toolPage(app, 'design.compare');
            setValue(app, 'SH_min', 1.25);
            tc.verifyEqual(barHeight(P), 0);
            tc.verifyEmpty(openTrial(app));
            tryChange(app, 'gear_modes', 'ring_rim_m', 6);          % not beside a design of other inputs
            tc.verifyEmpty(openTrial(app));
            tc.verifySubstring(app.StatusBar.Text, 'Girdiler değişti');
        end

        function testWithoutADesignTheReasonIsSaid(tc)
            app = window(tc);
            was = massOf(app);
            app.RunFcn = @(reg) struct('ok', false, 'message', 'Rulman sığmıyor.', 'message_en', 'No bearing fits.');
            tryChange(app, 'gear_modes', 'planet_rim_m', 11);
            tc.verifyEmpty(openTrial(app));
            tc.verifySubstring(app.StatusBar.Text, 'Rulman sığmıyor.');
            tc.verifyEqual(massOf(app), was);
            tc.verifyNumElements(runHistory(app), 1);
        end

        function testTheFieldsOfTheRow(tc)
            % the page reads the numbers in the format of the language; only what is another thickness counts
            app = window(tc);
            P = toolPage(app, 'design.audit');
            said = {'planet_rim_m=üç', 'bir sayı değil'; 'planet_rim_m=25', 'en çok 12'; ...
                'planet_rim_m=3|ring_rim_m=3,5|web_ratio=', 'zaten var'};
            for k = 1:size(said, 1)
                press(P, ['try:gear_modes|' said{k, 1}]);
                tc.verifyEmpty(openTrial(app));
                tc.verifySubstring(app.StatusBar.Text, said{k, 2});
            end
            tc.verifyNumElements(runHistory(app), 1);
            press(P, 'try:gear_modes|planet_rim_m=3|ring_rim_m=4,5|web_ratio=0,25');
            T = openTrial(app);
            tc.assertNotEmpty(T);
            tc.verifyEqual({T.check, T.ids, T.values}, {'gear_modes', {'ring_rim_m'}, 4.5});
        end

        function testTheFieldsADesignHas(tc)
            % two planetary stages: the fields of the rims know both modules, and the numbers of the gears
            % are those of their rows
            res = designCase('M2');
            plan = gbd.cad.partPlan(res, struct());
            [x, G] = gbd.audit.gearRows(res, plan.parts);
            tc.verifyEqual({G.state}, {x.state});
            tc.verifyEqual({G.name_en}, {x.part_en});
            tc.verifyTrue(all([G.f] > 0) && all([G.away] >= 0) && all([G.safety] > 0));
            for y = x
                tc.verifyNotEmpty(regexp(y.detail_tr, 'data-in="planet_rim_m" data-mm="[\d.]+\|[\d.]+" value="[\d,]+"', 'once'));
                tc.verifyNotEmpty(regexp(y.detail_en, 'data-in="ring_rim_m" data-mm="[\d.]+\|[\d.]+" value="[\d.]+"', 'once'));
                tc.verifyEqual(count(y.detail_tr, 'data-trial='), 1);
            end
        end

        function testWhatGotWorseIsNamed(tc)
            % the new design fails two conditions, then its check is stopped after the first subject
            app = window(tc);
            app.AuditFcn = @(res, opt) auditSample('fail');
            tryChange(app, 'gear_modes', 'ring_rim_m', 5);
            T = openTrial(app);
            D = gbd.audit.changes(T.before, T.after);
            tc.verifyEqual(sort({D.worse.id}), {'shaft_yield', 'torsion_modes'});
            tc.verifyEmpty(D.better);
            tc.verifyEqual(diff(D.counts), [-2 2 0]);
            back = gbd.audit.changes(T.after, T.before);
            tc.verifyEqual(sort({back.better.id}), {'shaft_yield', 'torsion_modes'});
            body = toolPage(app, 'design.compare').Trial.Body;
            tc.verifySubstring(body, 'kötüleşen koşul sayısı: 2');
            tc.verifySubstring(body, gbd.ui.esc(D.worse(1).name_tr));
            stopped = gbd.audit.changes(T.before, auditSample('stopped'));
            tc.verifyEmpty(stopped.worse);
            tc.verifyGreaterThan(stopped.unread, 0);
            T.after = auditSample('stopped');
            for lang = {'tr', 'en'}
                tc.verifySubstring(gbd.tools.design.trialHtml(T, lang{1}), sprintf(gbd.ui.str('comparepage_trial_unread', lang{1}), stopped.unread));
            end
        end

        function testTheGearsStandSideBySide(tc)
            app = window(tc);
            tryChange(app, 'gear_modes', 'ring_rim_m', 5);
            T = openTrial(app);
            g = struct('id', {'sun', 'ring'}, 'name_tr', {'Güneş', 'Halka'}, 'name_en', {'Sun', 'Ring gear'}, ...
                'state', {'pass', 'not_evaluated'}, 'f', {30400, 4120.4}, 'away', {Inf, 0}, 'safety', {99, 0.82});
            T.before.gears = g;
            [g(2).f, g(2).away, g(2).safety, g(2).state] = deal(5230, 14.2, 2.4, 'pass');
            T.after.gears = g;
            body = gbd.tools.design.trialHtml(T, 'en');
            for text = {'<td>Ring gear</td><td>4,120 Hz → <b>5,230 Hz</b></td><td>inside the range → <b>14.2 %</b></td><td>0.82 → <b>2.4</b></td>', ...
                    '<td>Not evaluated → <b>Passed</b></td>', '<td>Sun</td><td>30,400 Hz</td><td>no resonance</td><td>—</td><td>Passed</td>'}
                tc.verifySubstring(body, text{1});
            end
        end

        function testTheTeethStay(tc)
            % the thickness is advised for the gears of this design: the trial builds these gears with it, and
            % does not search. The design kept is one the user chose, not the one its inputs find
            app = window(tc);
            was = gbd.arch.choice(app.Result, app.Result.R.best, '');
            app.RunFcn = @gbd.run;
            tryChange(app, 'gear_modes', 'ring_rim_m', 4.25);
            T = openTrial(app);
            tc.assertNotEmpty(T, app.StatusBar.Text);
            tc.verifyEqual(T.why, {'', ''});
            tc.verifySubstring(gbd.tools.design.trialHtml(T, 'en'), 'The teeth stayed the same');
            tc.verifyEqual(T.res.arch, was.arch);
            now = gbd.arch.choice(T.res, T.res.R.best, '');
            tc.verifyEqual(now.teeth, was.teeth);
            tc.verifyEqual([now.stage.mn], [was.stage.mn]);
            tc.verifyEqual([now.stage.psi], [was.stage.psi], 'AbsTol', 1e-12);
            tc.verifyEqual(gbd.arch.gearBody(T.res.R.in).ring_rim_m, 4.25);
            tc.verifyGreaterThan(T.mass(2), T.mass(1));
            tc.verifyEmpty(T.res.goal);
            endTrial(app, true);
            tc.verifyEqual(app.Result.choice.teeth, was.teeth);
            tc.verifyFalse(resultsStale(app));
        end

        function testOtherTeethWhereTheseDoNotAllowIt(tc)
            % a planet rim of 5 modules leaves no room for a bearing with enough life in the T700's planets:
            % another gearbox is searched, and the page says what the same teeth fail at
            app = window(tc);
            app.RunFcn = @gbd.run;
            tryChange(app, 'gear_modes', 'planet_rim_m', 5);
            T = openTrial(app);
            tc.assertNotEmpty(T, app.StatusBar.Text);
            tc.verifySubstring(T.why{2}, 'at least');
            tc.verifyEmpty(T.res.choice);
            tc.verifyEqual(gbd.arch.gearBody(T.res.R.in).planet_rim_m, 5);
            for lang = {'tr', 'en'}
                s = gbd.tools.design.trialHtml(T, lang{1});
                tc.verifySubstring(s, gbd.ui.esc(T.why{1 + strcmp(lang{1}, 'en')}));
                tc.verifySubstring(s, gbd.ui.str('diffwords_q_L_nm', lang{1}));     % the symbol in words
            end
        end

        function testAChosenDesignKeepsItsTeeth(tc)
            app = window(tc);
            res = app.Result;
            app.RunFcn = @gbd.run;
            chooseDesign(app, gbd.arch.choice(res, res.R.designs(2), ''));
            tc.assertTrue(app.Result.ok);
            teeth = app.Result.choice.teeth;
            tc.assertNotEqual(teeth, gbd.arch.choice(res, res.R.best, '').teeth);
            tryChange(app, 'gear_modes', 'ring_rim_m', 5);
            T = openTrial(app);
            tc.assertNotEmpty(T, app.StatusBar.Text);
            tc.verifyEqual(T.res.choice.teeth, teeth);
            tc.verifyEqual(gbd.arch.gearBody(T.res.R.in).ring_rim_m, 5);
        end
    end
end

function app = window(tc)
app = GearboxDesigner('Visible', 'off', 'HistoryFile', '', 'SettingsFile', '', 'RecoveryFolder', '');
tc.addTeardown(@() delete(app));
app.RunFcn = @cachedRun;
app.AuditFcn = @(res, opt) auditSample('pass');
loadExample(app, 'study_t700');
compute(app);
tc.assertTrue(app.Result.ok);
checkDesign(app, 'fast');
end

function m = massOf(app)
m = gbd.arch.massOf(app.Result.R.best);
end

function h = barHeight(P)
% The row of the page that holds the trial.
h = P.TrialText.Parent.Parent.RowHeight{2};
end
