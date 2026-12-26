classdef ScreenTest < matlab.unittest.TestCase
%SCREENTEST The architecture screening gbd.arch.screen and the run that stops on it.
%   No search runs here: the screening is called directly, with the real catalog or with
%   stand-ins (stubCatalog), or gbd.run screens out a stand-in architecture. The tests
%   cover the screening entry of the study (windows, sources, texts), a forced
%   architecture screened out by gbd.run, a ratio outside the window of M1, a coaxial
%   propeller axis (M1 screened out, M4 in), the direction of rotation and the request
%   of a forced run, a window written rounded inward in the reason, the published limit
%   rows of the stages (none without stages) with
%   the English sources of every stage, and the count of an automatic screening.
%   The parameter model holds the rules of the screening for the real catalog, so the
%   cases it refuses (a ratio outside every window, an axis no architecture gives) reach
%   gbd.run only as conflicts, before the trace: they are screened here directly.

    methods (Test)
        function testScreenEntryForTheStudy(tc)
            [V, e] = gbd.arch.screen(studyRegistry().toStruct(), gbd.arch.catalog());
            tc.verifyTrue(V(strcmp({V.code}, 'M1')).pass);
            tc.verifyEqual(valueOf(e.outputs, 'i_lo,M1'), 6.933); tc.verifyEqual(valueOf(e.outputs, 'i_hi,M1'), 37.156);
            tc.verifyEqual(valueOf(e.outputs, 'pass,M1'), 1);
            for ref = {e.reference_tr, e.reference_en}
                tc.verifySubstring(ref{1}, 'NASA RP-1152'); tc.verifySubstring(ref{1}, 'Lynwander');
            end
            tc.verifySubstring(e.reference_tr, 'PDF s. 9'); tc.verifySubstring(e.reference_en, 'PDF p. 9');
            % the published second stage of the PT6A, the reason for the wide planetary
            % range, with its place and its tooth counts, in each language's numbers
            tc.verifySubstring(e.reference_tr, 'SAE 710433, Tablo 2, PDF s. 5');
            tc.verifySubstring(e.reference_en, 'SAE 710433, Table 2, PDF p. 5');
            tr = strjoin(e.guide_tr.assumptions, ' ');
            en = strjoin(e.guide_en.assumptions, ' ');
            tc.verifySubstring(tr, '(SAE 710433, Tablo 2, PDF s. 5: ');
            tc.verifySubstring(en, '(SAE 710433, Table 2, PDF p. 5: ');
            tc.verifySubstring(tr, '46/19/84, 1 + 84/46 = 2,83');
            tc.verifySubstring(en, '46/19/84, 1 + 84/46 = 2.83');
            verifyTraceTexts(tc, e);
        end

        function testForcedArchitectureScreenedOut(tc)
            % with the real catalog a ratio outside the window of a forced M1 is a
            % conflict of the parameters (no trace); the stand-in M1 has the window
            % [14 37]: the parameter model (the real M1) accepts 12.94, the screening
            % removes it
            res = gbd.run(gbd.lib.studyCase(), 'Catalog', stubCatalog(struct('code', 'M1', 'window', [14 37])));
            tc.verifyFalse(res.ok); tc.verifyEqual(res.trace(end).id, 'arch.screen'); tc.verifyNumElements(res.trace, 4);
            c = res.trace(end).checks(end);
            tc.verifyEqual(c.quantity, 'pass,M1'); tc.verifyFalse(c.pass);
            tc.verifySubstring(res.message, 'yalnız 14 – 37 aralığındaki oranları'); tc.verifySubstring(res.message_en, '12.94');
            % the forced architecture names itself and its reason; no design, no candidate run
            tc.verifySubstring(res.message, '- M1: '); tc.verifySubstring(res.message_en, '- M1: ');
            tc.verifyEmpty(res.R); tc.verifyEqual(res.arch, '');
            tc.verifyEqual({res.candidates.status}, {'screened'});
        end

        function testRatioOutsideTheM1Window(tc)
            S = studyRegistry().toStruct(); S.n_out_rpm = 12000; S.n_prop_rpm = 2000;   % i = 6
            [V, e] = gbd.arch.screen(S, gbd.arch.catalog());
            v = V(strcmp({V.code}, 'M1'));
            tc.verifyFalse(v.ratio_ok); tc.verifyTrue(v.axis_ok); tc.verifyFalse(v.pass);
            tc.verifySubstring(v.reason_tr, '6,00'); tc.verifySubstring(v.reason_tr, '6,933 – 37,156');
            tc.verifySubstring(v.reason_en, '6.933 – 37.156');
            verifySays(tc, v.reason_tr, {6.00, 6.933, 37.156, 'oran', 'aralık'});
            verifySays(tc, v.reason_en, {6.00, 6.933, 37.156, 'ratio', 'range'});
            c = e.checks(end);
            tc.verifyEqual(c.quantity, 'pass,M1'); tc.verifyEqual(c.op, '=='); tc.verifyFalse(c.pass);
            tc.verifyEqual(valueOf(e.outputs, 'ratio_ok,M1'), 0);
            tc.verifyEqual(valueOf(e.inputs, 'i_target'), 6);
        end

        function testCoaxialAxisScreensOutM1AndInM4(tc)
            S = studyRegistry().toStruct(); S.axis_layout = 'coaxial';
            [V, e] = gbd.arch.screen(S, gbd.arch.catalog());
            v = V(strcmp({V.code}, 'M1'));
            tc.verifyFalse(v.axis_ok); tc.verifyTrue(v.ratio_ok); tc.verifyFalse(v.pass);
            % the axis M1 needs against the axis asked for, nothing more: the input by its
            % label and its value by the name of the choice, as the window names them
            verifySays(tc, v.reason_tr, {'kaçıklı', 'eş eksenli'});
            verifySays(tc, v.reason_en, {'offset', 'coaxial'});
            tc.verifyEqual(valueOf(e.outputs, 'axis_ok,M1'), 0);
            tc.verifyEqual(valueOf(e.outputs, 'pass,M1'), 0);
            % an automatic run at a ratio inside the window of M4, the coaxial
            % architecture, screens M4 in and M1 out
            S.architecture = 'auto'; S.n_out_rpm = 9000; S.n_prop_rpm = 1500;      % i = 6
            [V, e] = gbd.arch.screen(S, gbd.arch.catalog());
            m4 = V(strcmp({V.code}, 'M4'));
            tc.verifyEqual([m4.axis_ok, m4.rot_ok, m4.ratio_ok, m4.pass], true(1, 4));
            tc.verifyEqual(m4.reason_tr, '');
            tc.verifyFalse(V(strcmp({V.code}, 'M1')).pass);
            tc.verifyEqual([valueOf(e.outputs, 'i_lo,M4'), valueOf(e.outputs, 'i_hi,M4')], [2.566 10]);
            tc.verifyEqual(valueOf(e.outputs, 'n_pass'), 1);
            tc.verifyTrue(all([e.checks.pass]));
        end

        function testReasonWritesTheWindowRoundedInward(tc)
            % a window whose ends have more than three decimals is written rounded inward,
            % its lower end up and its upper end down, in the reason as in the guide
            C = stubCatalog(struct('code', {'M1', 'W'}, 'window', {[2 100], [2.0004 7.9996]}));
            S = studyRegistry().toStruct(); S.architecture = 'auto';
            [V, e] = gbd.arch.screen(S, C);
            verifySays(tc, V(2).reason_tr, {12.94, 2.001, 7.999, 'oran', 'aralık'});
            verifySays(tc, V(2).reason_en, {12.94, 2.001, 7.999, 'ratio', 'range'});
            tc.verifySubstring(strjoin([e.guide_tr.design, e.guide_tr.meaning], ' '), '2,001 – 7,999');
        end

        function testRatioJustOutsideReadsAsOutside(tc)
            % a target ratio just above the window of M0 (2 – 4) is written with as many
            % decimals as it takes to read as outside it, not as 4,00
            S = studyRegistry().toStruct(); S.architecture = 'auto'; S.prop_rotation = 'opposite';
            S.n_out_rpm = 4003; S.n_prop_rpm = 1000;                                  % i = 4.003
            V = gbd.arch.screen(S, gbd.arch.catalog());
            v = V(strcmp({V.code}, 'M0'));
            tc.assertFalse(v.ratio_ok);
            verifySays(tc, v.reason_tr, {4.003, 2, 4, 'oran', 'aralık'});
            verifySays(tc, v.reason_en, {4.003, 2, 4, 'ratio', 'range'});
            S.n_out_rpm = 40004; S.n_prop_rpm = 10000;                                % i = 4.0004
            V = gbd.arch.screen(S, gbd.arch.catalog());
            tc.verifySubstring(V(strcmp({V.code}, 'M0')).reason_en, 'ratio needed is 4.0004.');
            % a ratio inside a window keeps its two decimals
            tc.verifyEqual(gbd.arch.ratioText(3.5, [2 4], 'tr'), '3,50');
        end

        function testRotationAndRequest(tc)
            % a direction of rotation the architecture does not give screens it out; a
            % forced run leaves every other architecture unrequested
            C = stubCatalog(struct('code', {'M1', 'B'}, 'rotation', {'opposite', 'same'}));
            S = studyRegistry().toStruct(); S.prop_rotation = 'opposite'; S.architecture = 'auto';
            [V, e] = gbd.arch.screen(S, C);
            tc.verifyEqual([V.rot_ok], [true false]); tc.verifyEqual([V.forced_ok], [true true]);
            tc.verifyEqual([V.pass], [true false]);
            verifySays(tc, V(2).reason_tr, {'pervane', 'aynı yön', 'ters yön'});
            verifySays(tc, V(2).reason_en, {'rotat'});
            tc.verifyEqual(V(1).reason_tr, ''); tc.verifyEqual(V(1).reason_en, '');
            tc.verifyEqual({e.checks.quantity}, {'n_pass'}); tc.verifyTrue(e.checks.pass);
            S.architecture = 'M1'; S.prop_rotation = 'any';
            V = gbd.arch.screen(S, C);
            tc.verifyEqual([V.forced_ok], [true false]); tc.verifyEqual([V.pass], [true false]);
            verifySays(tc, V(2).reason_tr, {'mimari', gbd.arch.genericName('M1', 'tr')});
            verifySays(tc, V(2).reason_en, {'none', 'architecture', gbd.arch.genericName('M1', 'en')});
            % a code without a short name (a stand-in) by its code alone
            S.architecture = 'B';
            V = gbd.arch.screen(S, C);
            verifySays(tc, V(1).reason_en, {'none', 'architecture'});
            for v = V
                for r = {v.reason_tr, v.reason_en}
                    tc.verifyEmpty(regexp(r{1}, '[a-z]+_[a-z]', 'once'), r{1});   % no parameter id
                end
            end
        end

        function testPublishedLimitsOfTheStages(tc)
            % one input row per stage type of the catalog with its published ratio limits
            % and its source (the planetary stage of M4 is of the type of M1's second
            % stage: one row for both; the two spur stages of M3 give one row), and the
            % planet counts with their limit when a planetary stage is there; the English
            % page names the source of every stage of the catalog in English. A catalog
            % without stages (the stand-ins) has no such row
            C = gbd.arch.catalog();
            M1 = C(strcmp({C.code}, 'M1'));
            M3 = C(strcmp({C.code}, 'M3'));
            [~, e] = gbd.arch.screen(studyRegistry().toStruct(), C);
            tc.verifyEqual(e.inputs.name', {'i_target', 'axis_layout', 'prop_rotation', 'architecture', ...
                'i_parallel,helical', 'i_planetary', 'i_parallel,spur', 'planet_counts'});
            tc.verifyEqual(valueOf(e.inputs, 'i_parallel,helical'), [1 10]);
            tc.verifyEqual(valueOf(e.inputs, 'i_planetary'), [2 10]);
            tc.verifyEqual(valueOf(e.inputs, 'i_parallel,spur'), [1 5]);
            tc.verifyEqual(valueOf(e.inputs, 'planet_counts'), [3 4 5]);
            src = e.inputs.source;
            tc.verifyEqual(src(5:6)', {M1.stages.ref_tr});
            tc.verifyEqual(src(7), {M3.stages(1).ref_tr});
            tc.verifySubstring(src{8}, 'AGMA 6123-C16 Tablo 7');
            txt = textOf(gbd.report.entryHtml(e, 4, 'en', [], 'lang'));
            stages = [C.stages];
            tc.verifyGreaterThan(numel(stages), numel(M1.stages));     % not M1's stages alone
            for ref = {stages.ref_en}
                tc.verifySubstring(txt, ref{1});
            end
            tc.verifySubstring(txt, 'AGMA 6123-C16 Table 7');
            for w = {'Tablo', 'PDF s.', 'bölüm'}
                tc.verifyFalse(contains(txt, w{1}), w{1});
            end
            [~, e] = gbd.arch.screen(studyRegistry().toStruct(), stubCatalog(struct('code', 'A')));
            tc.verifyEqual(e.inputs.name', {'i_target', 'axis_layout', 'prop_rotation', 'architecture'});
        end

        function testAutomaticScreeningCountsTheCandidates(tc)
            % every architecture with its window and rules in the outputs, n_pass the
            % number that pass; an automatic run needs one
            C = stubCatalog(struct('code', {'A', 'B', 'C'}, 'window', {[2 8], [14 37], [10 20]}));
            S = studyRegistry().toStruct(); S.architecture = 'auto';
            [V, e] = gbd.arch.screen(S, C);
            tc.verifyEqual({V.code}, {'A', 'B', 'C'});
            tc.verifyEqual([V.pass], [false false true]); tc.verifyEqual({V.window}, {[2 8], [14 37], [10 20]});
            verifySays(tc, V(1).reason_tr, {12.94, 2, 8, 'oran', 'aralık'});        % whole ends bare
            tc.verifyEqual(valueOf(e.outputs, 'n_pass'), 1);
            tc.verifyEqual(cellfun(@(c) valueOf(e.outputs, ['i_lo,' c]), {V.code}), [2 14 10]);
            tc.verifyEqual(cellfun(@(c) valueOf(e.outputs, ['pass,' c]), {V.code}), [0 0 1]);
            c = e.checks(end);
            tc.verifyEqual({c.quantity, c.op, c.limit}, {'n_pass', '>=', 1}); tc.verifyTrue(c.pass);
            tc.verifyEqual(valueOf(e.inputs, 'architecture'), 'auto');
        end
    end
end
