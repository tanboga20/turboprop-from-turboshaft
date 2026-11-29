classdef RunTest < matlab.unittest.TestCase
%RUNTEST The top-level run API gbd.run and the summary text gbd.report.summaryText.
%   The first three tests cover the study run, a conflict that blocks the run and the
%   mass in the summary. The others cover both input forms
%   (registry and struct), the study with either propeller axis allowed (axis_layout
%   'any'), the revision, the sources of the values (res.sources, which
%   the generated script names), every way a run stops before or in M1 (each
%   with its Turkish and English message), the English summary, the number formats of
%   the summary (each language's, or a decimal point for the report), a planet count
%   without a design within the mass limit and an invalid language (shared study run of the
%   class setup).

    properties
        Reg     % study registry
        Study   % gbd.run(Reg)
    end

    methods (TestClassSetup)
        function runStudy(tc)
            tc.Reg = studyRegistry();
            tc.Study = gbd.run(tc.Reg);
        end
    end

    methods (Test)
        % ---- the study run, a conflict, the summary
        function testStudyRun(tc)
            tc.verifyTrue(tc.Study.ok);
            tc.verifyEqual(numel(tc.Study.trace), 12);
        end

        function testConflictBlocksRun(tc)
            S = tc.Reg.toStruct(); S.n_prop_rpm = 1750;
            res = gbd.run(S);
            tc.verifyFalse(res.ok);
            tc.verifySubstring(res.message, 'M_tip');
            tc.verifySubstring(res.message_en, 'M_tip');
            tc.verifySubstring(res.message, 'n_prop_rpm');
        end

        function testSummaryHasMass(tc)
            % the English text: the total mass with two decimals and a decimal point (the
            % Turkish text writes a comma)
            res = tc.Study;
            tc.verifySubstring(gbd.report.summaryText(res, 'en'), sprintf('%.2f kg', res.R.best.mass.total));
        end

        % ---- the result fields and both input forms
        function testResultFieldsOnSuccess(tc)
            res = tc.Study;
            tc.verifyEqual(res.message, '');
            tc.verifyEqual(res.message_en, '');
            tc.verifyEqual(res.params, tc.Reg.toStruct());
            tc.verifyEqual(res.revision, tc.Reg.revision());
            tc.verifyEqual(res.R.best.mass.total, 78.71, 'AbsTol', 0.01);
        end

        function testStructGivesSameResultAsRegistry(tc)
            res = gbd.run(tc.Reg.toStruct());       % derived fields are ignored
            tc.verifyTrue(res.ok);
            tc.verifyEqual(res.R.best.mass.total, tc.Study.R.best.mass.total, 'AbsTol', 1e-12);
            tc.verifyEqual(res.params, tc.Study.params);
            tc.verifyEqual(numel(res.trace), 12);
            % one set call per non-derived field, so the revision counts them
            defs = gbd.params.definitions();
            tc.verifyEqual(res.revision, nnz(~strcmp({defs.kind}, 'derived')));
        end

        function testEitherAxisRunsTheStudy(tc)
            % axis_layout 'any' asks for no particular axis: the study's M1 still runs,
            % the screening passes its axis and M1, and the design is the study's
            reg = studyRegistry();
            reg.set('axis_layout', 'any');
            tc.assertEmpty(reg.conflicts());
            res = gbd.run(reg);
            tc.assertTrue(res.ok, res.message_en);
            tc.verifyEqual(res.R.best.mass.total, 78.71, 'AbsTol', 0.01);
            e = entryOf(res.trace, 'arch.screen');
            tc.verifyEqual(valueOf(e.outputs, 'axis_ok,M1'), 1);
            tc.verifyEqual(valueOf(e.outputs, 'pass,M1'), 1);
            tc.verifyTrue(all([e.checks.pass]));
        end

        function testSourcesOfParameters(tc)
            % the source of every value at run time (the generated script names them)
            res = tc.Study;
            tc.verifyEqual(fieldnames(res.sources), fieldnames(res.params));
            for f = fieldnames(res.params)'
                tc.verifyEqual(res.sources.(f{1}), tc.Reg.source(f{1}), f{1});
            end
            S = tc.Reg.toStruct(); S.n_prop_rpm = 1750;     % stops at the conflict
            res = gbd.run(S);
            tc.verifyEqual(res.sources.P_TO_kW, 'betik');
            tc.verifyEqual(res.sources.T_TO_Nm, 'hesap');
            tc.verifyEqual(gbd.run(42).sources, struct());
        end

        function testRegistryNotModified(tc)
            r0 = tc.Reg.revision(); S0 = tc.Reg.toStruct();
            gbd.run(tc.Reg);
            tc.verifyEqual(tc.Reg.revision(), r0);
            tc.verifyEqual(tc.Reg.toStruct(), S0);
        end

        function testRegistryConflictBlocksRun(tc)
            reg = studyRegistry(); reg.set('n_prop_rpm', 1750);
            res = gbd.run(reg);
            tc.verifyFalse(res.ok);
            tc.verifyEqual(res.revision, reg.revision());
            tc.verifySubstring(res.message, 'M_tip_max');
            tc.verifyEmpty(res.R);
            tc.verifyEmpty(res.trace);
            % both messages list the input in conflict and the inputs it conflicts with
            C = reg.conflicts();
            ids = strjoin([{C(1).id}, C(1).with], ', ');
            tc.verifySubstring(res.message, ['- ' ids ': ']);
            tc.verifySubstring(res.message_en, ['- ' ids ': ']);
            tc.verifySubstring(res.message, 'h_cruise_m');          % named only in that list
            tc.verifyFalse(contains(C(1).msg_tr, 'h_cruise_m'));
        end

        % ---- stops before M1
        function testUnknownFieldNamed(tc)
            S = tc.Reg.toStruct(); S.no_such_param = 3; S.other_bad = 1;
            res = gbd.run(S);
            tc.verifyFalse(res.ok);
            tc.verifySubstring(res.message, 'no_such_param');
            tc.verifySubstring(res.message, 'other_bad');
            tc.verifySubstring(res.message_en, 'no_such_param');
            tc.verifyEmpty(res.R);
            tc.verifyEmpty(res.trace);
        end

        function testWrongTypeDoesNotThrow(tc)
            S = tc.Reg.toStruct(); S.D_prop_m = 'big';
            res = gbd.run(S);
            tc.verifyFalse(res.ok);
            tc.verifySubstring(res.message, 'D_prop_m');
            tc.verifyEmpty(res.R);
        end

        function testBlankInputNamesStep(tc)
            S = tc.Reg.toStruct(); S.D_prop_m = [];
            res = gbd.run(S);
            tc.verifyFalse(res.ok);
            tc.verifySubstring(res.message, 'D_prop_m');
            tc.verifySubstring(res.message, '1. adım');
            tc.verifySubstring(res.message_en, 'D_prop_m');
            tc.verifySubstring(res.message_en, 'Step 1');
            tc.verifyEmpty(res.R);
            tc.verifyEmpty(res.trace);
        end

        function testNotStructOrRegistryDoesNotThrow(tc)
            res = gbd.run(42);
            tc.verifyFalse(res.ok);
            tc.verifyNotEmpty(res.message);
            tc.verifyNotEmpty(res.message_en);
        end

        % ---- stop inside M1
        function testM1FailureReturnsItsMessages(tc)
            % the forced run ends with M1's own message; its trace holds the three shared
            % entries, the screening and M1's entries up to the stop
            reg = studyRegistry(); reg.set('m_max_kg', 60);
            res = gbd.run(reg);
            tc.verifyFalse(res.ok);
            rec = gbd.trace.Recorder();
            [~, ok, msg, msg_en] = gbd.arch.m1.run(reg.toStruct(), rec);
            tc.verifyFalse(ok);
            tc.verifyEqual(res.message, msg);
            tc.verifyEqual(res.message_en, msg_en);
            tc.verifyEmpty(res.R);
            tc.verifyEqual(numel(res.trace), numel(rec.entries()) + 4);
            tc.verifyEqual(gbd.report.summaryText(res, 'tr'), msg);
            tc.verifyEqual(gbd.report.summaryText(res, 'en'), msg_en);
        end

        % ---- the summary
        function testSummaryContentTurkish(tc)
            % Turkish number format: a decimal comma
            txt = gbd.report.summaryText(tc.Study, 'tr');
            b = tc.Study.R.best;
            comma = @(s) strrep(s, '.', ',');
            tc.verifySubstring(txt, 'Mimari');
            tc.verifySubstring(txt, sprintf('%d', b.t.z1));
            tc.verifySubstring(txt, sprintf('%d', b.t.zr));
            tc.verifySubstring(txt, comma(sprintf('%.2f mm', b.s1.mn)));
            tc.verifySubstring(txt, comma(sprintf('%.2f mm', b.s2.m)));
            tc.verifySubstring(txt, comma(sprintf('%.2f', minSH(b))));
            tc.verifySubstring(txt, comma(sprintf('%.2f', minSF(b))));
            tc.verifySubstring(txt, comma(sprintf('%.2f kg', b.mass.total)));
            tc.verifyFalse(contains(txt, 'kütle sınırı içinde tasarım yok'));
        end

        function testSummaryWithDecimalPoint(tc)
            % the HTML report asks for a decimal point in both languages; the rows are the
            % lines of the text as name and value
            [txt, rows] = gbd.report.summaryText(tc.Study, 'tr', 'point');
            b = tc.Study.R.best;
            tc.verifySubstring(txt, sprintf('%.2f mm', b.s1.mn));
            tc.verifySubstring(txt, sprintf('%.2f kg', b.mass.total));
            tc.verifyEmpty(regexp(txt, '\d,\d', 'match'));
            tc.verifyEqual(size(rows, 2), 2);
            lines = splitlines(txt);
            tc.verifyNumElements(lines, size(rows, 1));
            tc.verifyEqual(lines{1}, [rows{1, 1} ': ' rows{1, 2}]);
            tc.verifyError(@() gbd.report.summaryText(tc.Study, 'tr', 'comma'), 'gbd:report:numbers');
        end

        function testSummaryContentEnglish(tc)
            txt = gbd.report.summaryText(tc.Study, 'en');
            b = tc.Study.R.best;
            tc.verifySubstring(txt, 'Architecture');
            tc.verifySubstring(txt, sprintf('%.2f kg', b.mass.total));
            tc.verifySubstring(txt, sprintf('%.2f', minSH(b)));
            tc.verifySubstring(txt, sprintf('%.2f', minSF(b)));
            tc.verifyFalse(contains(txt, 'Mimari'));
        end

        function testSummaryListsEveryPlanetCount(tc)
            txt = gbd.report.summaryText(tc.Study, 'en');
            for N = [3 4 5]
                tc.verifySubstring(txt, sprintf('N = %d', N));
            end
        end

        function testPlanetCountWithoutDesignWithinMassLimit(tc)
            reg = studyRegistry(); reg.set('m_max_kg', 80);   % the lightest N = 3 design is 80.78 kg
            res = gbd.run(reg);
            tc.assertTrue(res.ok);
            tc.assertEmpty(res.R.best_N{1});
            tc.assertGreaterThan(res.R.n_designs(1), 0);
            tc.verifySubstring(gbd.report.summaryText(res, 'tr'), 'kütle sınırı içinde tasarım yok');
            tc.verifySubstring(gbd.report.summaryText(res, 'en'), 'no design within the mass limit');
            % the notes of the selection name that value as the trace shows it: a dash
            k = find(strcmp({res.trace.id}, 'select'));
            e = res.trace(k);
            tc.verifyFalse(contains([e.note_tr e.note_en], 'NaN'));
            tc.verifySubstring(e.note_tr, 'tire (—)');
            tc.verifySubstring(e.note_en, 'a dash (—)');
            tc.verifySubstring(gbd.report.entryHtml(e, k, 'tr', []), '<td>m_total,N=3</td><td class="num">—</td>');
        end

        function testInvalidLanguage(tc)
            tc.verifyError(@() gbd.report.summaryText(tc.Study, 'de'), 'gbd:report:lang');
            tc.verifyError(@() gbd.report.summaryText(tc.Study, 1), 'gbd:report:lang');
        end
    end
end

function s = minSH(b)
s = min([b.s1.r.S_H, b.s2.S_H_sp, b.s2.S_H_ring]);
end

function s = minSF(b)
s = min([b.s1.r.S_F1, b.s1.r.S_F2, b.s2.S_F_sun, b.s2.S_F_planet_sp, b.s2.S_F_planet_pr, b.s2.S_F_ring]);
end
