classdef M1SpurTest < matlab.unittest.TestCase
%M1SPURTEST M1 with a spur first stage: the input stage1_tooth = 'spur'.
%   The class setup runs the study once with a spur first stage (gbd.lib.studyCase with
%   stage1_tooth 'spur', a forced M1 run) and, as an automatic run, a faster spur case
%   whose pitch line speed limit removes every design; it times each. The tests cover
%   the mapping onto the legacy inputs (the helix angle alone changes; the other factors
%   stay those of the helical stage), the study run and its trace (the factors and
%   forces of a spur stage, the unloaded QJs of the first-stage shafts, the pitch line
%   speed limit of a spur stage, the notes and the texts), the description and the
%   drawing of its design, its screening, a tooth the input does not know, and the fast
%   case: the candidate the limit stops and how the report names it. No other search
%   runs here: the helical default keeps the study, which AcceptanceTest, MultiRunTest
%   and M1Test pin.

    properties
        Spur        % gbd.run of the study with stage1_tooth = 'spur'
        SpurTime    % its run time [s]
        Fast        % gbd.run of an automatic spur case above the pitch line speed limit
        FastTime    % its run time [s]
    end

    methods (TestClassSetup)
        function runTheSpurStudy(tc)
            S = gbd.lib.studyCase();
            S.stage1_tooth = 'spur';
            t = tic;
            tc.Spur = gbd.run(S);
            tc.SpurTime = toc(t);
        end

        function runTheFastSpurCase(tc)
            % the study with a spur first stage at 35000 rpm and a propeller of 1.6 m at
            % 2700 rpm (i = 12.96, no conflict), an automatic run: every design
            % runs its first stage above 100 m/s. The propeller turns
            % against the engine, so M1 is the one candidate (M3, which turns it the
            % same way, gives a design at this ratio)
            S = gbd.lib.studyCase();
            S.stage1_tooth = 'spur';
            S.architecture = 'auto';
            S.n_out_rpm = 35000;
            S.D_prop_m = 1.6;
            S.n_prop_rpm = 2700;
            S.prop_rotation = 'opposite';
            t = tic;
            tc.Fast = gbd.run(S);
            tc.FastTime = toc(t);
        end
    end

    methods (Test)
        function testSpurMapsOntoLegacyInputs(tc)
            S = studyRegistry().toStruct(); S.stage1_tooth = 'spur';
            in = gbd.arch.m1.toLegacyInputs(S); ref = rmfield(rgb_inputs(), 'm_max'); ref.beta1 = 0;
            tc.verifyEqual(in, ref);
        end

        function testSpurStudyRuns(tc)
            res = tc.Spur;                                            % studyCase, stage1_tooth = 'spur'
            tc.verifyLessThan(tc.SpurTime, 50);                       % twice the M1 budget (~25 s)
            tc.verifyTrue(res.ok, res.message_en);
            d = gbd.arch.m1.describe(res.R.best, 'tr'); tc.verifySubstring(d.short, 'düz');
            s1 = entryOf(res.trace, 'stage1');
            tc.verifyEqual(valueOf(s1.outputs, 'Z_β'), 1); tc.verifyEqual(valueOf(s1.outputs, 'F_a1'), 0);
            tc.verifyEqual(valueOf(s1.outputs, 'ε_β'), 0); tc.verifySubstring(s1.title_tr, 'düz');
            b = entryOf(res.trace, 'layout.bearings');
            tc.verifyEqual([valueOf(b.outputs, 'C_req,in,QJ'), valueOf(b.outputs, 'C_req,mid,QJ')], [0 0]);
            tc.verifyEqual(valueOf(entryOf(res.trace, 'select').inputs, 'v_max,1'), 100);
            verifyTraceTexts(tc, res.trace);
        end

        function testPitchLineLimitOfASpurStage(tc)
            % every design of the spur run carries the limits of a spur first stage and
            % of the spur planetary stage, 100 m/s each; stage1 shows its limit and
            % checks against it, and its helix angle of 0 comes from stage1_tooth
            res = tc.Spur;
            tc.assertTrue(res.ok, res.message_en);
            keys = [res.R.designs.key];
            tc.verifyEqual(unique(reshape([keys.v_max], 2, []).', 'rows'), [100 100]);
            s1 = entryOf(res.trace, 'stage1');
            tc.verifyEqual(valueOf(s1.inputs, 'v_max,1'), 100);
            c = s1.checks(strcmp({s1.checks.quantity}, 'v_1'));
            tc.verifyEqual({c.op, c.limit}, {'<=', 100});
            tc.verifyTrue(c.pass);
            tc.verifyEqual(valueOf(s1.inputs, 'β_1'), 0);
            tc.verifyEqual(s1.inputs.source{strcmp(s1.inputs.name, 'β_1')}, 'parametre: stage1_tooth = spur');
            tc.verifyEqual(res.R.best.s1.g.beta, 0);
            tc.verifyEqual(valueOf(s1.outputs, 'Y_β'), 1);
        end

        function testNotesOfTheSpurStage(tc)
            % the first stage says that its other factors are those of the helical stage
            % and gives the limit of a spur stage; the bearings say that the QJs of the
            % first-stage shafts carry no load and still count in the mass; the selection
            % names the spur first stage with its limit
            E = tc.Spur.trace;
            s1 = entryOf(E, 'stage1');
            verifySays(tc, s1.title_en, {'stage', 'offset', 'spur', 'module', 'face width', 'safety factor'});
            tc.verifySubstring(s1.note_tr, 'helisel kademeninkidir');
            verifySays(tc, s1.note_en, {'helical', 'stage'});
            verifySays(tc, s1.note_tr, {'v_1', 'v_max,1', 100, 'm/s', 200, 'düz dişli', 'helis', 'kademe'});
            verifySays(tc, s1.note_en, {'v_1', 'v_max,1', 100, 'm/s', 200, 'spur', 'stage', 'helical'});
            tc.verifyFalse(contains(s1.note_tr, 'v_max,1 = 200'));
            tc.verifyFalse(contains(s1.note_en, 'v_max,1 = 200'));
            b = entryOf(E, 'layout.bearings');
            verifySays(tc, b.note_tr, {'QJ', 'yük'});
            tc.verifySubstring(b.note_en, 'carry no load');
            for note = {b.note_tr, b.note_en}
                tc.verifySubstring(note{1}, 'm_bearings');
                tc.verifySubstring(note{1}, 'rgb_layout.m:84-87');
            end
            sel = entryOf(E, 'select');
            tc.verifySubstring(sel.note_tr, '(v_1, düz, v_max,1 = 100 m/s)');
            tc.verifySubstring(sel.note_en, '(v_1, spur, v_max,1 = 100 m/s)');
            tc.verifyFalse(contains(sel.note_tr, 'helisel, v_max,1'));
        end

        function testSpurDesignNamedInBothLanguages(tc)
            % the name and the short name of a spur design name its tooth type; the
            % summary shows that name; the short name of the architecture's choice in the
            % app names none
            res = tc.Spur;
            tc.assertTrue(res.ok, res.message_en);
            L = res.R.best;
            tr = gbd.arch.m1.describe(L, 'tr');
            en = gbd.arch.m1.describe(L, 'en');
            tc.verifyEqual({tr.name, tr.short}, {'M1, kaçık düz birinci kademe + planet kademesi', ...
                'kaçık düz birinci kademe + planet'});
            tc.verifyEqual({en.name, en.short}, {'M1, offset spur first stage + planetary stage', ...
                'offset spur first stage + planetary'});
            verifySays(tc, gbd.report.summaryText(res, 'tr'), {'M1', 'kademe', 'planet'});
            verifySays(tc, gbd.report.summaryText(res, 'en'), {'M1', 'offset', 'spur', 'stage', 'planet'});
            verifySays(tc, gbd.ui.str('arch_M1_short', 'tr'), {'kademe', 'planet'});
        end

        function testSpurDrawnWithStraightTeeth(tc)
            % the pinion and the gear of a spur design have straight teeth: the profile
            % at one face of each is that at the other. The same design with the helix
            % angle of the helical stage twists them, which this comparison would show.
            fig = figure('Visible', 'off');
            tc.addTeardown(@() close(fig));
            ax = axes(fig);
            L = tc.Spur.R.best;
            gbd.viz.drawM1(ax, L);
            for part = {'pinion', 'gear'}
                h = findobj(ax, 'Tag', part{1}, 'Type', 'surface');
                tc.assertNumElements(h, 1, part{1});
                tc.verifyEqual(h.YData(end, :), h.YData(1, :), 'AbsTol', 1e-9, part{1});
                tc.verifyEqual(h.ZData(end, :), h.ZData(1, :), 'AbsTol', 1e-9, part{1});
            end
            L.s1.g.beta = deg2rad(15);
            gbd.viz.drawM1(ax, L);
            h = findobj(ax, 'Tag', 'pinion', 'Type', 'surface');
            tc.verifyGreaterThan(max(abs(h.YData(end, :) - h.YData(1, :))), 1e-3);
        end

        function testScreeningShowsTheSpurStage(tc)
            % the first stage of M1 takes its tooth from stage1_tooth: the screening of
            % the spur run shows the published limits of a spur parallel stage, 1 to 5,
            % with their source, beside those of the helical stage of M0; the window of M1
            % holds for either tooth
            e = entryOf(tc.Spur.trace, 'arch.screen');
            tc.verifyEqual(e.inputs.name', {'i_target', 'axis_layout', 'prop_rotation', 'architecture', ...
                'i_parallel,helical', 'i_parallel,spur', 'i_planetary', 'planet_counts'});
            tc.verifyEqual(valueOf(e.inputs, 'i_parallel,spur'), [1 5]);
            tc.verifyEqual(valueOf(e.inputs, 'i_parallel,helical'), [1 10]);
            verifySays(tc, e.inputs.source{strcmp(e.inputs.name, 'i_parallel,spur')}, {'NASA RP-1152', 1, 9});
            tc.verifyEqual([valueOf(e.outputs, 'i_lo,M1'), valueOf(e.outputs, 'i_hi,M1')], [6.933 37.156]);
            tc.verifyTrue(all([e.checks.pass]));
        end

        function testSpurCandidateStoppedByThePitchLineLimit(tc)
            % the fast case: M1 gives no design; its own trace ends at stage1 on the
            % failing v_1 <= v_max check of the design it shows, the lightest valid one
            % (v_1 = 113.62 m/s), and its reason names the pitch line speed limit with
            % the design nearest to it among those it removed (v = 111.33 m/s). With no
            % design to describe, the comparison of the report names M1 by its code and
            % short name, as the architecture choice reads, with no tooth type, in both
            % languages
            res = tc.Fast;
            tc.verifyLessThan(tc.FastTime, 50);                       % twice the M1 budget (~25 s)
            tc.assertFalse(res.ok);
            tc.assertEqual(res.mode, 'auto');
            c = res.candidates(strcmp({res.candidates.code}, 'M1'));
            tc.assertEqual(c.status, 'failed');
            tc.verifyEmpty(c.R);
            e = c.trace(end);
            tc.verifyEqual(e.id, 'stage1');
            k = e.checks(strcmp({e.checks.quantity}, 'v_1'));
            tc.verifyEqual({k.op, k.limit, k.pass}, {'<=', 100, false});
            tc.verifyEqual(k.value, 113.62, 'AbsTol', 0.005);
            verifySays(tc, c.reason_en, {'pitch line speed', 'limit'});
            tc.verifySubstring(c.reason_en, 'it is 111.33 m/s and may be at most 100 m/s');
            tc.verifySubstring(c.reason_tr, 'çevre hızı sınırı aşıyor');
            tc.verifySubstring(c.reason_tr, 'hız 111,33 m/s çıktı, en çok 100 m/s olabilir');
            names = struct('tr', 'M1 · kaçık birinci kademe + planet', 'en', 'M1 · offset first stage + planetary');
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            for lang = {'tr', 'en'}
                L = lang{1};
                html = fileread(gbd.report.writeHtml(res, fullfile(folder, L), L), 'Encoding', 'UTF-8');
                cmp = regexp(html, '<section class="card" id="arch-compare">.*?</section>', 'match', 'once');
                row = regexp(cmp, '<tr[^>]*><td>(<a [^>]*>)?M1(</a>)?</td>.*?</tr>', 'match', 'once');
                tc.assertNotEmpty(row, L);
                tc.verifySubstring(row, ['<td>' names.(L) '</td>'], L);
                tc.verifyEmpty(regexp(row, 'helisel|helical', 'match', 'once'), L);
                tc.verifyEqual(gbd.arch.genericName('M1', L), names.(L), L);
            end
            tc.verifyEqual(gbd.arch.genericName('S1', 'en'), '—');     % a code without a dictionary row
        end

        function testUnknownToothDoesNotThrow(tc)
            % a tooth the input does not know (a struct edited by hand: the parameter
            % model refuses it) is no helix angle: the mapping raises, the run says why
            S = studyRegistry().toStruct(); S.stage1_tooth = 'bevel';
            tc.verifyError(@() gbd.arch.m1.toLegacyInputs(S), 'gbd:arch:tooth');
            [R, ok, msg, msg_en] = gbd.arch.m1.run(S, gbd.trace.Recorder());
            tc.verifyFalse(ok); tc.verifyEmpty(R);
            tc.verifySubstring(msg, 'stage1_tooth'); tc.verifySubstring(msg_en, 'stage1_tooth');
            tc.verifyError(@() studyRegistry().set('stage1_tooth', 'bevel'), 'gbd:params:value');
        end
    end
end
