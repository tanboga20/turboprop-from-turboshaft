classdef AuditPageTest < matlab.unittest.TestCase
    %AUDITPAGETEST The page of the full check (gbd.tools.design.AuditPage) and what it says
    %   (gbd.audit.verdict): the answer first, what fails first, what was not evaluated never as
    %   passed; the limits of a company; the check the window makes, its stop and its place in the
    %   project; its report. The checks are made up (auditSample), the design is that of the study.

    methods (Test)
        function testWhatTheAnswerSays(tc)
            % each kind of check: its state, and that what was not evaluated is said beside it
            cases = {[], 'none', 'na'; 'pass', 'fast_pass', 'ok'; 'fail', 'fast_fail', 'fail'; 'final', 'final_pass', 'ok'; ...
                'missing', 'final_pass', 'warn'; 'stopped', 'stopped', 'warn'};
            for k = 1:size(cases, 1)
                A = [];
                if ~isempty(cases{k, 1})
                    A = auditSample(cases{k, 1});
                end
                v = gbd.audit.verdict(A);
                tc.verifyEqual({v.id, v.tone}, cases(k, 2:3));
                tc.verifyNotEmpty(v.name_tr);
                tc.verifyNotEmpty(v.text_en);
                if ~isempty(A)
                    tc.verifySubstring(v.open_tr, gbd.ui.fmt(A.counts.not_evaluated, 'tr'));
                end
            end
            v = gbd.audit.verdict(auditSample('missing'));
            tc.verifyEqual(v.missing, 1);
            tc.verifySubstring(v.name_tr, 'eksiği var');            % a gap is no whole pass
            v = gbd.audit.verdict(auditSample('fail'));
            tc.verifyEqual({v.failed.id}, {'torsion_modes', 'shaft_yield'});    % the farthest beyond first
            tc.verifySubstring(v.answer_tr, 'Hayır');
        end

        function testPageBeforeAnyCheck(tc)
            ctx = StubContext();
            P = page(tc, ctx);
            tc.verifySubstring(P.Answer.Body, 'Kontrol edilecek bir tasarım yok');
            tc.verifyEqual(char(P.FinalButton.Enable), 'off');
            tc.verifyEqual(exportWhy(P), 'page_export_no_design');
            ctx.Result = designCase('M1');
            designChanged(P);
            tc.verifySubstring(P.Answer.Body, 'Daha bilinmiyor');
            tc.verifyEqual(exportWhy(P), 'auditpage_export_none');
            k = gbd.audit.criteria();                               % every condition is listed, none as met
            tc.verifyEqual(count(P.Rows.Body, '<tr class="row '), numel(k));
            tc.verifyEqual(count(P.Rows.Body, '<tr class="row not_evaluated"'), numel(k));
        end

        function testWhatFailsComesFirst(tc)
            ctx = StubContext();
            ctx.Result = designCase('M1');
            ctx.Check = auditSample('fail');
            P = page(tc, ctx);
            for lang = {'tr', 'en'}
                ctx.Lang = lang{1};
                relabel(P);
                body = P.Fails.Body;
                tc.verifyEqual(count(body, '<div class="card'), 2);
                k = gbd.audit.criteria();
                yield = k(strcmp({k.id}, 'shaft_yield'));
                tc.verifySubstring(body, gbd.ui.prose(yield.(['name_' lang{1}]), 'html'));
                tc.verifySubstring(body, gbd.ui.str('auditpage_fail_cure', lang{1}));
                cure = gbd.audit.cures();
                tc.verifySubstring(body, gbd.ui.prose(cure(strcmp({cure.id}, 'thicker_shaft')).(['what_' lang{1}]), 'html'));
                tc.verifySubstring(P.Rows.Body, gbd.ui.str('auditpage_word_fail', lang{1}));
                tc.verifyEmpty(regexp(body, '%[sd]', 'once'));
                tc.verifyEmpty(regexp(P.Rows.Body, '%[sd]|NaN', 'once'));
            end
            press(P, 'tool:calc.shaft');
            tc.verifyEqual(ctx.Opened, 'calc.shaft');
            start(P, 'final');
            tc.verifyEqual(ctx.Asked{end}, 'final');
            tc.verifyEmpty(ctx.Errors);
        end

        function testAnOpenConditionSaysWhyInItsRow(tc)
            ctx = StubContext();
            ctx.Result = designCase('M1');
            A = auditSample('pass');
            at = strcmp({A.rows.id}, 'bearing_speed');              % a speed and a limit, and still open
            tc.assertEqual(nnz(at), 1);
            [A.rows(at).state, A.rows(at).cause] = deal('not_evaluated', 'data');
            [A.rows(at).value, A.rows(at).limit] = deal(968000, 1.5e6);
            ctx.Check = A;
            P = page(tc, ctx);
            for word = {'üreticinin onayı gerekir', 'uygulama hesaplamıyor', 'ayrıntılı kontrolde bakılır'}
                tc.verifySubstring(P.Rows.Body, word{1});
            end
            row = extractBetween(string(P.Rows.Body), 'data-row="', '</tr>');
            row = row(contains(row, 'data-state="not_evaluated"'));
            tc.verifyNotEmpty(row);
            for r = reshape(row, 1, [])
                tc.verifyTrue(contains(extractAfter(r, '<td class="state">'), '<span class="muted">'), extractBefore(r, '"'));
            end
        end

        function testLimitEdited(tc)
            ctx = StubContext();
            ctx.Result = designCase('M1');
            ctx.Check = auditSample('pass');
            P = page(tc, ctx);
            press(P, 'limit:shaft_yield|1,25|Şirket kuralı 7');
            tc.verifyEqual(ctx.Limits.shaft_yield, struct('value', 1.25, 'source', 'Şirket kuralı 7'));
            tc.verifySubstring(P.Rows.Body, 'Şirket kuralı 7');
            press(P, 'limit:shaft_yield|bir|');                     % no number: the limit stays
            tc.verifyEqual(ctx.Limits.shaft_yield.value, 1.25);
            tc.verifyEqual(ctx.Status.tone, 'error');
            press(P, 'own:shaft_yield');
            tc.verifyEmpty(fieldnames(ctx.Limits));
        end

        function testReport(tc)
            ctx = StubContext();
            ctx.Result = designCase('M1');
            for kind = {'fail', 'final'}
                ctx.Check = auditSample(kind{1});
                P = page(tc, ctx);
                tc.verifyEmpty(exportWhy(P));
                B = document(P);
                gbd.report.doc.validate(B);
                for lang = {'tr', 'en'}
                    html = gbd.report.doc.html(B, lang{1});
                    v = gbd.audit.verdict(ctx.Check);
                    tc.verifySubstring(html, v.(['answer_' lang{1}]));
                end
                D = datasets(P);
                arrayfun(@gbd.report.validateDataset, D);
                rows = D(strcmp({D.id}, 'audit_rows'));
                tc.verifyEqual(height(rows.T), numel(gbd.audit.criteria()));
            end
        end

        function testTheWindowChecksAndKeeps(tc)
            % the window's own check: kept for the design, stopped by the user, its limits in the project
            app = window(tc);
            app.AuditFcn = @(res, opt) sampled(res, opt);
            compute(app);
            tc.assertTrue(app.Result.ok);
            tc.verifyEmpty(designCheck(app));                       % a hidden window checks nothing by itself
            checkDesign(app, 'fast');
            tc.verifyEqual(designCheck(app).tier, 'fast');
            tc.verifySubstring(toolPage(app, 'design.result').Lead.Body, 'Hızlı kontrolden geçti');
            app.StopFcn = @() true;
            checkDesign(app, 'final');                              % stopped: the whole quick one stays
            tc.verifyTrue(designCheck(app).complete);
            tc.verifySubstring(app.StatusBar.Text, 'durduruldu');
            app.StopFcn = @() false;
            app.AutoCheck = true;
            automatic(toolPage(app, 'design.audit'), true);
            compute(app);
            tc.verifyEqual(designCheck(app).tier, 'final');
            setOwnLimits(app, struct('shaft_yield', struct('value', 1.3, 'source', 'kural')));
            file = [tempname '.rgbproj.json'];
            tc.addTeardown(@() delete(file));
            app.AutoCheck = false;
            saveProject(app, file);
            newProject(app);
            tc.verifyEmpty(fieldnames(ownLimits(app)));
            openProject(app, file);
            tc.verifyEqual(ownLimits(app).shaft_yield, struct('value', 1.3, 'source', 'kural'));
            setValue(app, 'P_TO_kW', 1100);                         % new inputs: the page says it is old
            P = toolPage(app, 'design.audit');
            tc.verifySubstring(P.StateLabel.Text, 'Girdiler değişti');
        end
    end
end

function P = page(tc, ctx)
fig = uifigure('Visible', 'off', 'Position', [40 40 1100 760]);
tc.addTeardown(@() delete(fig));
P = gbd.tools.design.AuditPage(uipanel(fig, 'Position', [0 0 1100 760], 'BorderType', 'none'), ctx);
end

function app = window(tc)
app = GearboxDesigner('Visible', 'off', 'HistoryFile', '', 'SettingsFile', '', 'RecoveryFolder', '');
tc.addTeardown(@() delete(app));
app.RunFcn = @cachedRun;
loadExample(app, 'study_t700');
end

function A = sampled(~, opt)
kind = 'pass';
if strcmp(opt.tier, 'final')
    kind = 'final';
end
if opt.Progress(struct('k', 1, 'K', 4, 'title_tr', 'Mil', 'title_en', 'Shaft'))
    kind = 'stopped';
end
A = auditSample(kind);
end
