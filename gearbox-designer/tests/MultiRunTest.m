classdef MultiRunTest < matlab.unittest.TestCase
%MULTIRUNTEST The run over the architectures of a catalog, gbd.run, and its shared entries.
%   The class setup runs the study once (forced to M1) and times it. The tests cover that
%   run and its trace, the automatic run of the study (the selection added), the ranking
%   of real architectures run together (M1, M2, M3 and M4 at a ratio all four windows hold),
%   the ranking of stand-in candidates by mass alone, candidates that drop out for
%   different reasons (screened out, no tooth set, an error) and none left, a ratio
%   between the windows, the progress calls (and a progress function that raises), the
%   lookup of a catalog entry by its code, the candidates a forced run does not
%   request, the stand-ins' views, the shared entries every run starts with (their
%   values, texts and checks: the static tip Mach number always below one, a failed check
%   that would stop the run), the notes on a torque limit and on the inputs no sizing of
%   this version reads.

    properties
        Forced      % designCase('M1'): the study, a forced M1 run
        ForcedTime  % its run time [s]
    end

    methods (TestClassSetup)
        function runTheStudy(tc)
            t = tic;
            tc.Forced = designCase('M1');
            tc.ForcedTime = toc(t);
        end
    end

    methods (Test)
        % ---- the study, forced and automatic
        function testForcedStudyTrace(tc)
            res = tc.Forced; tc.verifyLessThan(tc.ForcedTime, 500);  % M1 takes about 25 s: only a runaway trips it
            tc.verifyTrue(res.ok); tc.verifyEqual(res.mode, 'forced'); tc.verifyEqual(res.arch, 'M1');
            tc.verifyEqual({res.trace.id}, withSizes({'derived.torque','derived.ratio','derived.tip','arch.screen', ...
                'teeth.rules','stage1','stage2','layout.shafts','layout.bearings','layout.critical','mass','select'}, res));
            tc.verifyEqual(res.R.n_designs, [1860 2830 416]);
            % the forced candidate with its own trace, every other architecture of the
            % catalog not requested (no run, no trace), and the catalog of the run
            tc.verifyEqual({res.catalog.code}, {gbd.arch.catalog().code});
            tc.verifyEqual({res.candidates.code}, {res.catalog.code});
            forced = strcmp({res.candidates.code}, 'M1');
            c = res.candidates(forced);
            tc.verifyEqual({c.code, c.status, c.rank}, {'M1', 'ranked', 1});
            tc.verifyEqual(c.mass, gbd.arch.massOf(res.R.best));
            tc.verifyEqual({c.trace.id}, {res.trace(5:end).id});
            others = res.candidates(~forced);
            tc.verifyNotEmpty(others);
            tc.verifyEqual(unique({others.status}), {'not_requested'});
            tc.verifyTrue(all(arrayfun(@(o) isempty(o.trace) && isempty(o.R), others)));
        end

        function testAutoStudyAddsTheSelection(tc)
            % the catalog with M1 alone: once M3 is in the catalog the study ratio also
            % falls in its window
            C = gbd.arch.catalog(); C = C(strcmp({C.code}, 'M1'));
            S = gbd.lib.studyCase(); S.architecture = 'auto'; res = gbd.run(S, 'Catalog', C);
            tc.verifyEqual(res.trace(end).id, 'arch.select'); tc.verifyEqual(res.arch, 'M1');
            tc.verifyEqual(res.R.best.mass.total, tc.Forced.R.best.mass.total, 'AbsTol', 1e-12);
            tc.verifyTrue(res.ok); tc.verifyEqual(res.mode, 'auto');
            e = res.trace(end);
            tc.verifyEqual(valueOf(e.outputs, 'rank,M1'), 1);
            tc.verifyEqual(valueOf(e.outputs, 'm_total,M1'), gbd.arch.massOf(res.R.best));
            tc.verifyEqual(valueOf(e.outputs, 'n_ranked'), 1);
            tc.verifySubstring(strjoin(e.guide_tr.assumptions, ' '), 'Kütleler çizilen parçalarındır');
            tc.verifySubstring(strjoin(e.guide_en.assumptions, ' '), 'The masses are those of the drawn parts');
            verifyTraceTexts(tc, e);
        end

        function testRealArchitecturesRankedTogether(tc)
            % the real catalog, any axis and rotation, a ratio inside the windows of M1, M2,
            % M3 and M4 (i = 8 at 6,000 rpm, where the roller planet bearings of M2's first
            % stage pass): the four are screened in and run, those that give a design are
            % ranked by the mass of the drawn parts of their selected designs, the lightest
            % first, and the first is shown, its entries followed by arch.select
            S = gbd.lib.studyCase();
            [S.architecture, S.axis_layout, S.prop_rotation] = deal('auto', 'any', 'any');
            [S.n_out_rpm, S.n_prop_rpm] = deal(6000, 750);                % i = 8
            t0 = tic;
            res = gbd.run(S);
            tc.verifyLessThan(toc(t0), 20 * (25 + 30 + 30 + 3));         % what M1, M2, M3 and M4 take: only a runaway trips it
            tc.assertTrue(res.ok, res.message_en);
            C = gbd.arch.catalog();
            passed = arrayfun(@(a) a.window(1) <= 8 && 8 <= a.window(2), C);
            tc.verifyEqual({C(passed).code}, {'M1', 'M2', 'M3', 'M4'});
            tc.verifyTrue(all(ismember({res.candidates(passed).status}, {'ranked', 'failed'})));
            ranked = res.candidates(strcmp({res.candidates.status}, 'ranked'));
            tc.assertGreaterThanOrEqual(numel(ranked), 2, strjoin({res.candidates.reason_en}, ' | '));
            % the order of the ranking is that of the selection rule over the keys
            keys = arrayfun(@(c) c.R.best.key, ranked);
            [keys.mass] = ranked.mass;
            idx = gbd.arch.select.order(keys);
            tc.verifyTrue(issorted([ranked(idx).mass]));
            tc.verifyEqual([ranked(idx).rank], 1:numel(ranked));
            tc.verifyEqual(res.arch, ranked(idx(1)).code);
            tc.verifyEqual(gbd.arch.massOf(res.R.best), ranked(idx(1)).mass);
            tc.verifyEqual(res.trace(end).id, 'arch.select');
            e = res.trace(end);
            for c = reshape(ranked, 1, [])
                tc.verifyEqual(valueOf(e.outputs, ['rank,' c.code]), c.rank, c.code);
                tc.verifyEqual(valueOf(e.outputs, ['m_total,' c.code]), c.mass, c.code);
            end
            tc.verifyEqual(valueOf(e.outputs, 'n_ranked'), numel(ranked));
            verifyGuide(tc, res.trace);
            verifyTraceTexts(tc, res.trace);
        end

        % ---- candidates of stand-in catalogs
        function testTheLightestLeadsWhateverItsTeeth(tc)
            C = stubCatalog(struct('code', {'S1','S2','S3'}, 'mass', {50.0, 50.3, 52.0}, ...
                'hunt', {false, true, true}, 'err', {0.001, 0.004, 0}, 'fail', {'','',''}));
            res = gbd.run(autoStudy(), 'Catalog', C);
            tc.verifyEqual(res.arch, 'S1');                              % the lightest, whatever its teeth
            tc.verifyEqual([res.candidates.rank], [1 2 3]);
            % the shown candidate's entries between the screening and the selection
            tc.verifyEqual({res.trace.id}, {'derived.torque','derived.ratio','derived.tip','arch.screen', ...
                'teeth.rules','select','arch.select'});
            tc.verifyEqual(res.R.best.mass.total, 50);
            tc.verifyEqual([res.candidates.mass], [50.0 50.3 52.0]);
            e = res.trace(end);
            tc.verifyEqual(cellfun(@(c) valueOf(e.outputs, ['rank,' c]), {'S1','S2','S3'}), [1 2 3]);
            tc.verifyEqual(cellfun(@(c) valueOf(e.outputs, ['h,' c]), {'S1','S2','S3'}), [0 1 1]);
            tc.verifyEqual(cellfun(@(c) valueOf(e.outputs, ['Δi/i,' c]), {'S1','S2','S3'}), [0.1 0.4 0], ...
                'AbsTol', 1e-12);
            tc.verifyFalse(any(strcmp(e.outputs.name, 'n_band')));
            verifySays(tc, e.note_en, {'none'});
        end

        function testFailingCandidatesListedWithReasons(tc)
            C = stubCatalog(struct('code', {'A','B','C'}, 'axis', {'coaxial','offset','offset'}, 'fail', {'','noset',''}));
            res = gbd.run(autoStudy(), 'Catalog', C);                  % A screened out (axis), B finds no set, C ranked
            tc.verifyTrue(res.ok); tc.verifyEqual(res.arch, 'C');
            tc.verifyEqual({res.candidates.status}, {'screened','failed','ranked'});
            tc.verifySubstring(res.trace(end).note_tr, '- A:'); tc.verifySubstring(res.trace(end).note_tr, '- B:');
            tc.verifySubstring(res.trace(end).note_en, '- A:');
            % each reason in both languages
            tc.verifySubstring(res.trace(end).note_tr, ...
                '- A: Bu düzende pervane motorla aynı eksendedir. Şu seçim buna uymuyor: Pervane ekseninin yeri = Kaçık (motor eksenine paralel).');
            tc.verifySubstring(res.trace(end).note_en, '- B: no tooth set');
            tc.verifyEqual({res.candidates(1:2).reason_tr}, ...
                {'Bu düzende pervane motorla aynı eksendedir. Şu seçim buna uymuyor: Pervane ekseninin yeri = Kaçık (motor eksenine paralel).', 'takım yok'});
            tc.verifyEqual(res.candidates(3).reason_tr, '');
        end

        function testCandidateErrorDoesNotStopTheOthers(tc)
            res = gbd.run(autoStudy(), 'Catalog', stubCatalog(struct('code', {'C','D'}, 'fail', {'','error'})));
            tc.verifyEqual(res.arch, 'C'); tc.verifyEqual(res.candidates(2).status, 'failed');
            tc.verifySubstring(res.candidates(2).reason_en, 'boom');   % the stand-in raises error('stub:boom', 'boom')
            tc.verifySubstring(res.candidates(2).reason_tr, 'boom');
            tc.verifyTrue(res.ok); tc.verifyEmpty(res.candidates(2).R); tc.verifyTrue(isnan(res.candidates(2).rank));
        end

        function testIncompleteDesignKeyFailsItsCandidateOnly(tc)
            % a run whose selected design lacks a field of the design key drops out with a
            % reason naming the field; the other candidate is ranked and shown
            C = stubCatalog(struct('code', {'A', 'B'}, 'mass', {40, 50}));
            full = C(1).run;
            C(1).run = @(S, rec, varargin) withoutKeyField(full, S, rec, 'hunt');
            res = gbd.run(autoStudy(), 'Catalog', C);
            tc.verifyTrue(res.ok, res.message_en); tc.verifyEqual(res.arch, 'B');
            tc.verifyEqual({res.candidates.status}, {'failed', 'ranked'});
            a = res.candidates(1);
            verifySays(tc, a.reason_tr, {'seçilen', 'tasarım'});
            verifySays(tc, a.reason_en, {'selected', 'design'});
            tc.verifyEmpty(a.R); tc.verifyTrue(isnan(a.mass));
            tc.verifyEqual(res.candidates(2).rank, 1);
            verifySays(tc, res.trace(end).note_en, {'selected', 'design'});
        end

        function testNoCandidateLeft(tc)
            res = gbd.run(autoStudy(), 'Catalog', stubCatalog(struct('code', {'A','B'}, 'axis', {'coaxial','offset'}, ...
                'fail', {'','noset'})));
            tc.verifyFalse(res.ok); tc.verifySubstring(res.message, '- A:'); tc.verifySubstring(res.message, '- B:');
            tc.verifySubstring(res.message_en, '- A:'); tc.verifyEqual(res.trace(end).id, 'arch.select');
            tc.verifyFalse(res.trace(end).checks(end).pass);
            % the head of the message, no design, no shown architecture
            verifySays(tc, res.message, {'yok', 'mimari', 'geçerli', 'tasarım'});
            verifySays(tc, res.message_en, {'none', 'architecture', 'valid', 'design'});
            tc.verifyEmpty(res.R); tc.verifyEqual(res.arch, '');
            tc.verifyEqual({res.trace.id}, {'derived.torque','derived.ratio','derived.tip','arch.screen','arch.select'});
            % a run message that names its architecture first, as gbd.arch.select.causes
            % words it, is listed with the code once, in the message and in the note
            C = stubCatalog(struct('code', {'A','B'}, 'axis', {'coaxial','offset'}));
            C(2).run = @(S, rec, varargin) deal([], false, 'B: 7 diş takımı bulundu', 'B: 7 tooth sets found');
            res = gbd.run(autoStudy(), 'Catalog', C);
            tc.verifyFalse(res.ok);
            tc.verifySubstring(res.message_en, [newline '- B: 7 tooth sets found']);
            tc.verifySubstring(res.message, [newline '- B: 7 diş takımı bulundu']);
            tc.verifyFalse(contains([res.message res.message_en res.trace(end).note_en], 'B: B:'));
            tc.verifyEqual(res.candidates(2).reason_en, 'B: 7 tooth sets found');   % the run's own message
            % the state of the candidate in the summary, the window and the report, too
            tc.verifyEqual(gbd.report.candidateText(res.candidates(2), 'en'), ...
                [gbd.ui.str('arch_status_failed', 'en') '. 7 tooth sets found']);
        end

        function testRatioInTheGapNamesEveryWindow(tc)
            % stand-in windows [2 8] and [14 37]; the study's i = 12.94 lies between
            % them (the hull of the real M1 accepts it)
            res = gbd.run(autoStudy(), 'Catalog', stubCatalog(struct('code', {'A','B'}, 'window', {[2 8], [14 37]})));
            tc.verifyFalse(res.ok); tc.verifySubstring(res.message, 'yalnız 2 – 8 aralığındaki');   % whole ends bare
            tc.verifySubstring(res.message, 'yalnız 14 – 37 aralığındaki'); tc.verifySubstring(res.message_en, 'in the range 14 – 37');
            tc.verifyFalse(entryOf(res.trace, 'arch.screen').checks(end).pass);
            % the screening stops the run: no candidate runs, no selection
            tc.verifyEqual(res.trace(end).id, 'arch.screen');
            verifySays(tc, res.message, {12.94, 2, 8, 'oran', 'aralık'});
            verifySays(tc, res.message_en, {12.94, 14, 37, 'ratio', 'range'});
            tc.verifyEqual({res.candidates.status}, {'screened', 'screened'});
        end

        function testProgressBeforeEachCandidate(tc)
            % f(code, k, K) for each architecture that passed the screening, in catalog
            % order: k of the K that run
            seen = containers.Map({'calls'}, {cell(0, 3)});
            C = stubCatalog(struct('code', {'A', 'B', 'C'}, 'window', {[2 100], [2 8], [2 100]}));
            res = gbd.run(autoStudy(), 'Catalog', C, 'Progress', @(code, k, K) note(seen, code, k, K));
            tc.verifyTrue(res.ok);
            tc.verifyEqual(seen('calls'), {'A', 1, 2; 'C', 2, 2});
        end

        function testProgressThatRaisesStopsTheRun(tc)
            % the run does not guard its progress function: one that raises stops the run
            % as an unexpected error does. A candidate that ran keeps its result; the
            % one whose call raised and those after it are marked as not run, with a
            % reason in each language; the screened one keeps its state
            C = stubCatalog(struct('code', {'A', 'B', 'C', 'D'}, 'window', {[2 100], [2 8], [2 100], [2 100]}));
            res = gbd.run(autoStudy(), 'Catalog', C, 'Progress', @(code, k, K) raiseAt(k, 2));
            tc.verifyFalse(res.ok);
            tc.verifyEqual(res.message, 'Beklenmeyen hata: progress stopped');
            tc.verifyEqual(res.message_en, 'Unexpected error: progress stopped');
            tc.verifyEqual(res.arch, '');
            tc.verifyEqual({res.candidates.status}, {'ranked', 'screened', 'not_run', 'not_run'});
            tc.verifyEqual(res.candidates(1).mass, 50);
            tc.verifyNotEmpty(res.candidates(1).R);
            for k = 3:4
                c = res.candidates(k);
                tc.verifyEqual({c.reason_tr, c.reason_en}, {'Hesap, sıra bu düzene gelmeden beklenmeyen bir hatayla durdu.', ...
                    'The calculation stopped with an unexpected error before it reached this arrangement.'}, c.code);
                tc.verifyEmpty(c.R, c.code);
                tc.verifyTrue(isnan(c.mass) && isnan(c.rank), c.code);
                tc.verifyEmpty(c.trace, c.code);
            end
        end

        function testCatalogEntryByCode(tc)
            % one lookup finds the entry of a code in a catalog, the real one or a run's;
            % a code the catalog does not hold is a named error
            C = gbd.arch.catalog();
            for k = 1:numel(C)
                tc.verifyEqual(gbd.arch.byCode(C, C(k).code), C(k), C(k).code);
            end
            tc.verifyEqual(gbd.arch.byCode(C, "M1").code, 'M1');
            S = stubCatalog(struct('code', {'A', 'B'}));
            tc.verifyEqual(gbd.arch.byCode(S, 'B').code, 'B');
            tc.verifyError(@() gbd.arch.byCode(C, 'X9'), 'gbd:arch:unknown');
            tc.verifyError(@() gbd.arch.byCode(S, 'M1'), 'gbd:arch:unknown');
        end

        function testForcedRunLeavesTheOthersUnrequested(tc)
            % the study forces M1: only it is screened in and run, there is no selection
            C = stubCatalog(struct('code', {'M1', 'S2'}));
            res = gbd.run(gbd.lib.studyCase(), 'Catalog', C);
            tc.verifyTrue(res.ok); tc.verifyEqual(res.mode, 'forced'); tc.verifyEqual(res.arch, 'M1');
            tc.verifyEqual({res.candidates.status}, {'ranked', 'not_requested'});
            tc.verifySubstring(res.candidates(2).reason_tr, ['Dişli düzeni = ' gbd.arch.genericName('M1', 'tr')]);
            tc.verifySubstring(res.candidates(2).reason_en, ['Gear arrangement = ' gbd.arch.genericName('M1', 'en')]);
            tc.verifyEqual({res.trace.id}, {'derived.torque','derived.ratio','derived.tip','arch.screen', ...
                'teeth.rules','select'});
            tc.verifyEqual(res.R.best.key.mass, 50);
            tc.verifyEqual({res.catalog.code}, {'M1', 'S2'});
            tc.verifyEmpty(res.candidates(2).trace);
        end

        function testStandInDescribesAndDraws(tc)
            res = gbd.run(autoStudy(), 'Catalog', stubCatalog(struct('code', 'S1')));
            tc.assertTrue(res.ok);
            a = res.catalog(strcmp({res.catalog.code}, res.arch));
            tc.verifyEqual(a.describe(res.R.best, 'tr').name, 'Taslak S1');
            tc.verifyEqual(a.describe(res.R.best, 'en').name, 'Stub S1');
            fig = figure('Visible', 'off');
            tc.addTeardown(@() close(fig));
            p = a.draw(axes(fig), res.R.best);
            tc.verifyEqual(p.parts, {'shaft'});
            tc.verifyNumElements(findobj(fig, 'Tag', 'shaft', 'Type', 'surface'), 1);
            tc.verifyEqual({res.catalog.paths, res.catalog.reads}, {1, {}});
            tc.verifyEmpty(res.catalog.stages);
        end

        % ---- the shared entries
        function testSharedEntriesOfTheStudy(tc)
            % the values behind the formulas of the three entries every run starts with,
            % and their texts
            E = reshape(tc.Forced.trace(1:3), 1, []);
            tc.verifyEqual({E.id}, {'derived.torque','derived.ratio','derived.tip'});
            base = exampleInputs();
            tq = entryOf(E, 'derived.torque').outputs;
            tc.verifyEqual(valueOf(tq, 'T_design'), base.T_PT);
            tc.verifyEqual(valueOf(tq, 'P_design'), 895);
            tc.verifyEqual(valueOf(tq, 'T_prop,design'), base.T_prop);
            tc.verifyTrue(any(strcmp(tq.name, 'T_prop,design')) && ~any(strcmp(tq.name, 'T_prop')));
            tc.verifyTrue(any(strcmp(tq.name, 'P_design')) && ~any(strcmp(tq.name, 'P')));
            tc.verifyEqual(valueOf(entryOf(E, 'derived.ratio').outputs, 'i_target'), base.i_target);
            tc.verifyTrue(any(strcmp(entryOf(E, 'derived.tip').inputs.name, 'a_0')));
            for e = E
                tc.verifyNotEmpty(strtrim(e.formula_tex), e.id);
                tc.verifyGreaterThan(height(e.inputs), 0, e.id);
                tc.verifyGreaterThan(height(e.outputs), 0, e.id);
                tc.verifyTrue(all([e.checks.pass]), e.id);
                tc.verifyEqual(isempty(e.note_tr), ~strcmp(e.id, 'derived.torque'), e.id);   % the guide says the rest
            end
            % the same entries as gbd.arch.sharedEntries gives for the study, the stage
            % steps of derived.torque completed with the stage entries of the run
            S = tc.Forced.params;
            want = gbd.arch.sharedEntries(S, gbd.arch.m1.toLegacyInputs(S));
            stages = tc.Forced.trace(~cellfun(@isempty, regexp({tc.Forced.trace.id}, '^stage\d+$', 'once')));
            tc.verifyEqual({stages.id}, {'stage1', 'stage2'});
            want(1) = gbd.arch.sharedEntries('stages', want(1), stages);
            want = gbd.arch.entries.ownEntries(want, S, gbd.arch.m1.toLegacyInputs(S));   % as gbd.run words every entry
            tc.verifyEqual(want, E);
            verifyTraceTexts(tc, E);
        end

        function testStaticTipMachAlwaysChecked(tc)
            % M_tip,0 < 1 with or without a static limit; with M_tip_static_max given
            % that limit is checked as well
            tip = entryOf(tc.Forced.trace, 'derived.tip');
            c = tip.checks(strcmp({tip.checks.quantity}, 'M_tip,0'));
            tc.verifyEqual({c.op}, {'<'}); tc.verifyEqual([c.limit], 1); tc.verifyTrue(all([c.pass]));
            tc.verifySubstring(strjoin(tip.guide_tr.assumptions, ' '), '1''den küçük olması her zaman kontrol edilir');
            tc.verifySubstring(strjoin(tip.guide_en.assumptions, ' '), 'always checks that the tip Mach number on the ground is below 1');
            tc.verifySubstring(tip.formula_tex, 'M_{tip,0} = \frac{\pi D\,n_{prop}/60}{a_0} < 1');
            reg = studyRegistry(); reg.set('M_tip_static_max', 0.8);
            S = reg.toStruct();
            E = gbd.arch.sharedEntries(S, gbd.arch.m1.toLegacyInputs(S));
            tip = entryOf(E, 'derived.tip');
            c = tip.checks(strcmp({tip.checks.quantity}, 'M_tip,0'));
            tc.verifyEqual({c.op}, {'<', '<='}); tc.verifyEqual([c.limit], [1 0.8]);
            tc.verifyEqual([c.value], [S.M_tip_static S.M_tip_static]);
        end

        function testFailedCheckStopsTheRun(tc)
            % a check of a shared entry that fails is what stops a run there: with S
            % edited by hand (a cruise tip Mach number above the limit, which the
            % parameter model does not allow) the check of derived.tip fails, and its
            % message names the step and the check
            S = studyRegistry().toStruct(); S.M_tip_cruise = 0.9;
            E = gbd.arch.sharedEntries(S, gbd.arch.m1.toLegacyInputs(S));
            tc.verifyEqual({E.id}, {'derived.torque','derived.ratio','derived.tip'});
            tc.verifyEmpty([E(1:2).checks]);                       % the torque and ratio entries check nothing
            tip = entryOf(E, 'derived.tip');
            c = tip.checks(strcmp({tip.checks.quantity}, 'M_tip'));
            tc.verifyFalse(c.pass); tc.verifyEqual(c.value, 0.9);
            [msg, msg_en] = gbd.trace.checkMessage(tip);
            verifySays(tc, msg, {'pervane', 'Mach'}); verifySays(tc, msg, {'M_tip', 0.9, S.M_tip_max});
            verifySays(tc, msg_en, {'M_tip', 0.9, 'step'});
            tc.verifyFalse(contains([msg msg_en], 'derived.tip'));
        end

        % ---- what the notes say about the inputs
        function testTorqueLimitBelowTakeoffTorqueRemarked(tc)
            % a certified torque limit below the take-off torque contradicts the power and
            % speed: the note of derived.torque says so, and the design torque stays T_TO
            reg = studyRegistry();
            reg.set('T_lim_Nm', 300);                              % T_TO = 388.48 N·m
            reg.set('planet_counts', 5);                           % a quick run: M1 stops at
            reg.set('n_prop_rpm', 660);                            % teeth.rules
            res = gbd.run(reg);
            tc.assertFalse(res.ok);
            tc.assertEqual(res.trace(end).id, 'teeth.rules');
            e = entryOf(res.trace, 'derived.torque');
            tc.verifyEqual(valueOf(e.outputs, 'T_design'), valueOf(e.outputs, 'T_TO'));
            tc.verifySubstring(e.note_tr, 'tork sınırı (T_lim) kalkış torkundan (T_TO) küçük');
            tc.verifySubstring(e.note_en, 'torque limit of the engine (T_lim) is below the take-off torque (T_TO)');
            study = entryOf(tc.Forced.trace, 'derived.torque');   % not given: no remark
            tc.verifyFalse(contains(study.note_tr, 'kalkış torkundan (T_TO) küçük'));
            tc.verifyFalse(contains(study.note_en, 'below the take-off torque (T_TO)'));
        end

        function testTorqueLimitNotGivenSaysSo(tc)
            % a parameter not given says so in the words of the dictionary
            tq = entryOf(tc.Forced.trace, 'derived.torque').inputs;
            tc.verifyEqual(tq.source{strcmp(tq.name, 'T_lim')}, ...
                ['parametre: T_lim_Nm ' gbd.ui.str('src_not_given', 'tr')]);
        end

        function testInputsTheSizingDoesNotUse(tc)
            % prop_config is required but no sizing of this version reads it, MTOW_kg not
            % where the category of the aircraft and the 1P moment are given (axis_layout, prop_rotation and architecture are read by the
            % screening and the run; prop_blades by the gyroscopic moment of a two-bladed
            % propeller): each changed alone gives the same legacy inputs, all changed
            % together the same design, and the note of derived.torque names them
            tc.verifyEqual(gbd.arch.unusedInputs(), {'prop_config'});
            tc.verifyEqual(gbd.arch.unusedInputs(studyRegistry().toStruct()), {'prop_config'});
            S = givenCategory().toStruct();
            ids = gbd.arch.unusedInputs(S);
            tc.verifyEqual(ids, {'MTOW_kg', 'prop_config'});
            S.M_1P_Nm = NaN;                                       % left to its estimate
            tc.verifyEqual(gbd.arch.unusedInputs(S), {'prop_config'});
            e = entryOf(tc.Forced.trace, 'derived.torque');
            tc.verifyFalse(contains(e.note_tr, 'prop_blades') || contains(e.note_en, 'prop_blades'));
            other = struct('MTOW_kg', 20000, 'prop_config', 'tractor');
            base = gbd.arch.m1.toLegacyInputs(givenCategory().toStruct());
            tc.verifyEqual(gbd.arch.m1.toLegacyInputs(studyRegistry().toStruct()), base);   % CS 23 by its mass
            changed = givenCategory();
            for id = ids
                one = givenCategory();
                one.set(id{1}, other.(id{1}));
                tc.assertEmpty(one.conflicts(), id{1});
                tc.verifyEqual(gbd.arch.m1.toLegacyInputs(one.toStruct()), base, id{1});
                changed.set(id{1}, other.(id{1}));
            end
            % the maximum continuous power does not size anything either, but the losses are
            % computed at it (gbd.calc.efficiency)
            one = studyRegistry();
            one.set('P_MC_kW', 700);
            tc.verifyEqual(gbd.arch.m1.toLegacyInputs(one.toStruct()), base);
            changed.set('P_MC_kW', 700);
            res = gbd.run(changed);
            tc.assertTrue(res.ok, res.message_en);
            L = tc.Forced.R.best;
            tc.verifyEqual(res.R.best.t, L.t);                     % tooth set and planet count
            tc.verifyEqual(res.R.best.mass.total, L.mass.total, 'AbsTol', 1e-12);
            tc.verifyEqual(res.R.n_sets, tc.Forced.R.n_sets);
            tc.verifyEqual(res.R.n_designs, tc.Forced.R.n_designs);
            e = entryOf(res.trace, 'derived.torque');
            % named by their labels, not by their ids
            verifySays(tc, e.note_tr, {'kalkış', 'kütle', 'pervanenin konumu'});
            verifySays(tc, e.note_en, {'take-off', 'mass', 'none', 'input'});
            for id = ids
                tc.verifyFalse(contains([e.note_tr e.note_en], id{1}), id{1});
            end
            tc.verifySubstring(e.note_tr, 'bu sürümde'); tc.verifySubstring(e.note_en, 'in this version');
        end

        function testInputOfAnEarlierVersionIsDropped(tc)
            % a saved run or a script of an earlier version may still carry the inputs
            % aircraft_type and m_max_kg, which the parameter model no longer has: the run
            % drops them without a word and computes the study as before, also
            % with a mass below that design; any other unknown field still stops the run
            S = gbd.lib.studyCase();
            S.aircraft_type = 'crewed';
            S.m_max_kg = 60;
            res = gbd.run(S);
            tc.assertTrue(res.ok, res.message_en);
            tc.verifyFalse(any(isfield(res.params, {'aircraft_type', 'm_max_kg'})));
            tc.verifyFalse(any(isfield(res.sources, {'aircraft_type', 'm_max_kg'})));
            tc.verifyEqual(res.R.best.t, tc.Forced.R.best.t);
            tc.verifyEqual(res.R.best.mass.total, tc.Forced.R.best.mass.total, 'AbsTol', 1e-12);
            S.no_such_input = 1;
            res = gbd.run(S);
            tc.verifyFalse(res.ok);
            tc.verifyEqual(res.message_en, 'Unknown parameter fields: no_such_input.');
        end

        function testMessagesNameNoParameterId(tc)
            % the messages a reader sees name every input by its label, never by its id
            % (rawIds): those of inputs in conflict and of a blank input (gbd.run), the
            % conflict list of the app (gbd.ui.conflictHtml), and the messages and
            % candidate reasons of runs that the pitch line speed limit or the minimum axis
            % offset stops (gbd.arch.select.emptyMessage, gbd.arch.select.causes). The messages
            % about a field of a struct that gbd.run cannot take (an unknown field, a value
            % of the wrong kind) name the field as the caller wrote it, and are not checked
            regs = {studyRegistry(), studyRegistry(), studyRegistry()};
            regs{1}.set('n_prop_rpm', 1750);                  % above the tip Mach limit
            regs{2}.set('architecture', 'M4'); regs{2}.set('axis_layout', 'offset');
            regs{2}.set('prop_rotation', 'opposite');          % M4 is coaxial, turns the same way
            regs{3}.set('L10_req_h', []);                      % a required input left blank
            runs = cellfun(@gbd.run, regs, 'UniformOutput', false);
            S = gbd.lib.studyCase(); [S.stage1_tooth, S.P_TO_kW, S.P_MC_kW] = deal('spur', 6000, 6000);
            runs{end + 1} = gbd.run(S);
            S = gbd.lib.studyCase(); S.offset_min_mm = 2000;
            runs{end + 1} = gbd.run(S);
            for k = 1:numel(runs)
                res = runs{k};
                tc.verifyFalse(res.ok, sprintf('case %d', k));
                tc.verifyEmpty(rawIds(res.message, 'tr'), res.message);
                tc.verifyEmpty(rawIds(res.message_en, 'en'), res.message_en);
                for c = reshape(res.candidates, 1, [])
                    tc.verifyEmpty(rawIds(c.reason_tr, 'tr'), c.reason_tr);
                    tc.verifyEmpty(rawIds(c.reason_en, 'en'), c.reason_en);
                end
            end
            for k = 1:2
                for lang = {'tr', 'en'}
                    [~, lines] = gbd.ui.conflictHtml(regs{k}, regs{k}.conflicts(), lang{1});
                    tc.assertNotEmpty(lines);
                    tc.verifyEmpty(rawIds(strjoin(lines, newline), lang{1}), strjoin(lines, newline));
                end
            end
        end
    end
end

function S = autoStudy()
% The study as an automatic run: every architecture that passes the screening is searched.
S = gbd.lib.studyCase();
S.architecture = 'auto';
end

function note(seen, code, k, K)
% A progress call of gbd.run, recorded in seen (a containers.Map, so the caller sees it).
seen('calls') = [seen('calls'); {code, k, K}]; %#ok<NASGU> a handle: the caller reads it
end

function raiseAt(k, stop)
% A progress function of gbd.run that raises at its call number stop.
if k == stop
    error('test:progress', 'progress stopped');
end
end

function [R, ok, msg, msg_en] = withoutKeyField(run, S, rec, field)
% The architecture run with one field of the key of its selected design taken out.
[R, ok, msg, msg_en] = run(S, rec);
R.best.key = rmfield(R.best.key, field);
end

function reg = givenCategory()
% The inputs of the study with the category of the aircraft chosen.
reg = studyRegistry();
reg.set('aircraft_category', 'cs23');
end
