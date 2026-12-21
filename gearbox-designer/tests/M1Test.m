classdef M1Test < matlab.unittest.TestCase
%M1TEST The M1 architecture run: search without files, input mapping and its own trace.
%   The first four tests cover the search against the legacy run, the study through the
%   architecture run (its eight entries), the design torque and no tooth set found (the
%   failure tests also check the English message; each message writes its numbers in
%   the format of its language, Turkish 6,933 and English 6.933). The others cover the
%   ratio window, the stages and the other properties of M1 in the architecture catalog,
%   the mapping onto the legacy inputs, the trace of a failed run, sets without a valid
%   design (the most frequent cause named with the best value it reaches), the mass
%   limit (also when the designs it removes run above the pitch line speed limit too),
%   duplicate planet counts, malformed inputs, the result fields and design key the run
%   adds, the content of the study trace, pinned by a fixture, and its texts (shared
%   study run of the class setup), a first stage on the floor of its search ranges, and
%   the legacy lines its citations point at. The
%   entries every run starts with and the screening belong to gbd.run (MultiRunTest,
%   ScreenTest).

    properties (Constant)
        Ids = {'teeth.rules', 'stage1', 'stage2', 'layout.shafts', 'layout.bearings', ...
            'layout.critical', 'mass', 'select'};
    end

    properties
        Study   % the study run through the adapter: R, ok, msg, msg_en and the trace entries E
    end

    methods (TestClassSetup)
        function runStudy(tc)
            rec = gbd.trace.Recorder();
            [R, ok, msg, msg_en] = gbd.arch.m1.run(studyRegistry().toStruct(), rec);
            tc.Study = struct('R', R, 'ok', ok, 'msg', msg, 'msg_en', msg_en, 'E', rec.entries());
        end
    end

    methods (Test)
        % ---- search, adapter and screening
        function testSearchEqualsLegacyRun(tc)
            useLegacyWorkFolder(tc);    % run_rgb_sizing runs test_rgb_sizing, which reads calc/tests/
            in = rgb_inputs();
            out = fullfile(pwd, 'out');                   %#ok<NASGU> used by the evalc expression
            [~, R1] = evalc('run_rgb_sizing(out, in)');   % keeps its printed summary out of the log
            R2 = rgb_search(in);
            tc.verifyEqual(R2.n_designs, R1.n_designs);
            tc.verifyEqual(R2.best.mass.total, R1.best.mass.total, 'AbsTol', 1e-12);
            % the same fields, sets, per-N selection and overall selection
            tc.verifyEqual(fieldnames(R2), fieldnames(R1));
            tc.verifyEqual(R2.n_sets, R1.n_sets);
            tc.verifyEqual(cellfun(@(L) L.mass.total, R2.best_N), ...
                cellfun(@(L) L.mass.total, R1.best_N), 'AbsTol', 1e-12);
            tc.verifyEqual(R2.best.t, R1.best.t);
        end

        function testStudyThroughAdapter(tc)
            rec = gbd.trace.Recorder(); [R, ok] = gbd.arch.m1.run(studyRegistry().toStruct(), rec);
            tc.verifyTrue(ok); tc.verifyEqual(R.n_designs, [2054 3158 521]);
            % Recorder.ids gives a column (TraceTest); compared here as a row
            tc.verifyEqual(reshape(rec.ids(), 1, []), {'teeth.rules', ...
                'stage1','stage2','layout.shafts','layout.bearings','layout.critical','mass','select'});
        end

        function testDesignTorqueDrivesLegacyInputs(tc)
            S = studyRegistry().toStruct(); S.T_design_Nm = 450;    % a value of toStruct; the adapter uses it
            in = gbd.arch.m1.toLegacyInputs(S);
            tc.verifyEqual(in.T_PT, 450, 'AbsTol', 1e-12);
            tc.verifyEqual(in.P / 1e3, 1036.726, 'AbsTol', 1e-3);
            tc.verifyEqual(in.K_over, 1.375, 'AbsTol', 1e-12);
        end

        function testNoToothSetFound(tc)                     % no crash: the allowed range
            S = studyRegistry().toStruct(); S.planet_counts = 5; S.n_prop_rpm = 660;   % i = 33.3: five planets do not fit
            [~, ok, msg, msg_en] = gbd.arch.m1.run(S, gbd.trace.Recorder());
            tc.verifyFalse(ok); tc.verifyNotEmpty(msg);
            verifyBilingual(tc, msg, msg_en, 'tooth set');
        end

        % ---- ratio limits and input mapping
        function testRatioRangeEqualsParameterModel(tc)
            % the window of M1 in the architecture catalog, which bounds the propeller
            % speed in the parameter model, is the ratio range of its tooth-count search
            [lo, hi] = gbd.arch.m1.ratioRange(rgb_inputs());
            C = gbd.arch.catalog();
            M1 = C(strcmp({C.code}, 'M1'));
            tc.assertNumElements(M1, 1);
            tc.verifyEqual(M1.window, [lo, hi]);
            tc.verifyEqual([lo, hi], [6.933, 37.156]);
            % its propeller axis and rotation, one power path, the inputs only it reads,
            % its run
            tc.verifyEqual({M1.axis, M1.rotation, M1.paths}, {'offset', 'opposite', 1});
            tc.verifyEqual(M1.reads, {'planet_counts', 'stage1_tooth', 'offset_min_mm'});
            tc.verifyEqual(func2str(M1.run), 'gbd.arch.m1.run');
        end

        function testStagesGiveTheWindow(tc)
            % the two stages of M1: the stage ratios its search ranges give and their
            % published limits; the window is the product of the ends of each stage
            % range within its limit, rounded outward to 0.001. The first stage takes the
            % tooth stage1_tooth asks for (tooth 'input') and the narrower limits of a
            % helical and a spur parallel stage, so the window holds for either tooth
            in = rgb_inputs();
            [C, types] = gbd.arch.catalog();
            M1 = C(strcmp({C.code}, 'M1'));
            st = M1.stages;
            tc.verifyEqual({st.kind}, {'parallel', 'planetary'});
            tc.verifyEqual({st.tooth}, {'input', 'spur'});
            tc.verifyEqual(st(1).search, in.u1_range);
            tc.verifyEqual(st(2).search, [2 + 2 * min(in.zp_range) / max(in.zs_range), ...
                2 + 2 * max(in.zp_range) / min(in.zs_range)], 'RelTol', 1e-15);
            % the stage types with their published limits: a parallel helical stage 1 to
            % 10 and a spur one 1 to 5 (NASA RP-1152, Table 1), a planetary one 2 to 10
            % (Lynwander)
            tc.verifyEqual({types.kind; types.tooth; types.published}, ...
                {'parallel', 'parallel', 'planetary'; 'helical', 'spur', 'spur'; [1 10], [1 5], [2 10]});
            tc.verifyEqual({types.ref_tr}, [repmat({'NASA RP-1152 (Tablo 1, PDF s. 9)'}, 1, 2), ...
                {'Lynwander, Gear Drive Systems (bölüm 9)'}]);
            tc.verifyEqual({st.published}, {[1 5], [2 10]});
            S = reshape([st.search], 2, []);
            P = reshape([st.published], 2, []);
            window = [floor(1000 * prod(max(S(1, :), P(1, :)))), ceil(1000 * prod(min(S(2, :), P(2, :))))] / 1000;
            tc.verifyEqual(window, M1.window);
            for t = types(strcmp({types.kind}, 'parallel'))      % either tooth: the same window
                P(:, 1) = t.published.';
                tc.verifyEqual([floor(1000 * prod(max(S(1, :), P(1, :)))), ...
                    ceil(1000 * prod(min(S(2, :), P(2, :))))] / 1000, M1.window, t.tooth);
            end
            tc.verifySubstring(st(1).ref_tr, 'NASA RP-1152'); tc.verifySubstring(st(1).ref_en, 'PDF p. 9');
            tc.verifySubstring(st(2).ref_tr, 'Lynwander'); tc.verifySubstring(st(2).ref_en, 'chapter 9');
        end

        function testStudyMapsOntoLegacyInputs(tc)
            % the study values give the verified step 1.3 inputs exactly
            in = gbd.arch.m1.toLegacyInputs(studyRegistry().toStruct());
            tc.verifyEqual(in, rgb_inputs());
        end

        function testParametersMappedOntoLegacyInputs(tc)
            S = studyRegistry().toStruct();
            S.T_design_Nm = 450;  S.K_transient = 1.5;  S.n_prop_rpm = 1500;
            S.prop_mass_kg = 80;  S.prop_Ip_kgm2 = 20;  S.M_gyro_Nm = 8000;  S.thrust_N = 10000;
            S.planet_counts = [3 5];  S.L10_req_h = 20000;  S.gear_steel = 'carb_1300';
            S.m_max_kg = 90;  S.SH_min = 1.3;  S.SF_min = 1.6;
            in = gbd.arch.m1.toLegacyInputs(S);
            base = rgb_inputs();
            tc.verifyEqual([in.n_PT, in.n_prop], [22000, 1500]);
            tc.verifyEqual(in.i_target, 22000 / 1500, 'RelTol', 1e-15);
            tc.verifyEqual(in.P, 450 * 22000 * 2 * pi / 60, 'RelTol', 1e-15);
            tc.verifyEqual(in.T_prop, 450 * 22000 / 1500, 'RelTol', 1e-12);
            tc.verifyEqual(in.K_over, 1.5);
            tc.verifyEqual([in.m_prop, in.Ip_prop, in.M_gyro, in.thrust], [80, 20, 8000, 10000]);
            tc.verifyEqual(in.thrust_spectrum(:, 1), base.thrust_spectrum(:, 1));
            tc.verifyEqual(in.thrust_spectrum(:, 2), [9e3; 1.5e3; 1e3], 'RelTol', 1e-15);
            tc.verifyEqual(in.N_list, [3 5]);
            tc.verifyEqual(in.Kgam, [1.00 1.19]);
            tc.verifyEqual([in.f.sHlim1, in.f.sHlim2], [1300, 1300]);
            tc.verifyEqual([in.f.sFlim1, in.f.sFlim2], [312, 312]);     % the ML grade of carb_1300
            tc.verifyEqual([in.L10_req, in.m_max, in.SH_min, in.SF_min], [20000, 90, 1.3, 1.6]);
            % every other value stays that of rgb_inputs
            tc.verifyEqual(in.ring_sHlim, base.ring_sHlim);
            tc.verifyEqual(in.modules, base.modules);
            tc.verifyEqual(in.select_band, base.select_band);
        end

        function testDuplicatePlanetCountsActLikeUnique(tc)
            % [3 3 5] searched N = 3 twice and broke the n_gap self-check of teeth.rules
            S = studyRegistry().toStruct(); S.planet_counts = [5 3 3];
            in = gbd.arch.m1.toLegacyInputs(S);
            tc.verifyEqual(in.N_list, [3 5]);
            tc.verifyEqual(in.Kgam, [1.00 1.19]);
            S.planet_counts = [3 3 5];
            rec = gbd.trace.Recorder();
            [R, ok, msg] = gbd.arch.m1.run(S, rec);
            tc.verifyTrue(ok, msg);
            tc.verifyEqual(R.n_sets, [2183 893]);        % as the study's N = 3 and N = 5
            tc.verifyEqual(R.n_designs, [2054 521]);
            e = entryOf(rec.entries(), 'teeth.rules');
            tc.verifyTrue(all([e.checks.pass]));
        end

        % ---- runs that stop, and malformed inputs
        function testNoToothSetTrace(tc)                  % the trace up to the stop
            S = studyRegistry().toStruct(); S.planet_counts = 5; S.n_prop_rpm = 660;
            rec = gbd.trace.Recorder();
            [R, ok, msg, msg_en] = gbd.arch.m1.run(S, rec);
            tc.verifyFalse(ok); tc.verifyEmpty(R); tc.verifySubstring(msg, '6,93');
            verifyBilingual(tc, msg, msg_en, 'tooth set');
            tc.verifySubstring(msg_en, 'counted once for each planet count');   % the counting basis
            tc.verifyEqual(reshape(rec.ids(), 1, []), tc.Ids(1));
            e = entryOf(rec.entries(), 'teeth.rules');
            tc.verifyEqual(valueOf(e.outputs, 'n_gap'), 0);
            tc.verifyFalse(all([e.checks.pass]));
        end

        function testSetsWithoutValidDesign(tc)           % the trace up to the stop
            % a propeller inertia at the top of its range gives a gyroscopic moment no
            % propeller shaft up to 200 mm carries: tooth sets exist, valid designs do not
            reg = studyRegistry(); reg.set('prop_Ip_kgm2', 5000); reg.set('planet_counts', 3);
            tc.assertEmpty(reg.conflicts());
            rec = gbd.trace.Recorder();
            [R, ok, msg, msg_en] = gbd.arch.m1.run(reg.toStruct(), rec);
            tc.verifyFalse(ok); tc.verifyEmpty(R); tc.verifySubstring(msg, '6,93');
            verifyBilingual(tc, msg, msg_en, 'valid design');
            tc.verifyEqual(reshape(rec.ids(), 1, []), tc.Ids(1));
            tc.verifyGreaterThan(valueOf(entryOf(rec.entries(), 'teeth.rules').outputs, 'n_gap'), 0);
        end

        function testNoValidDesignNamesTheDominantCause(tc)
            % no tooth set gives a valid design: the message gives each cause with the
            % number of tooth sets it stops, the most frequent first, the planetary stage
            % by its criterion (gear safety factors, planet gap, planet bearing life or
            % its static safety), then the best value the most frequent cause reaches
            % against its limit. The numbers are counted here by sizing the sets of
            % tooth_sets in turn, the module loops of size_stage1 and size_stage2 opened
            % up, then rgb_layout (causeCounts below).
            % Safety factors of 4 (with 3 the search still finds designs, far above the
            % mass limit): the planetary gears of most sets reach them only at the larger
            % modules, at which the planet bearing then misses its life; the gyroscopic
            % moment of
            % testSetsWithoutValidDesign, which no propeller shaft carries; the window's
            % floor of i = 7.0 (n_out_rpm 11900), whose sets all fail on the life of the
            % planet bearing, the best 2,915 h against 12,000 h.
            S = studyRegistry().toStruct(); S.SH_min = 4; S.SF_min = 4;
            reg = studyRegistry(); reg.set('prop_Ip_kgm2', 5000); reg.set('planet_counts', 3);
            floor7 = studyRegistry(); floor7.set('n_out_rpm', 11900);
            tc.assertEmpty(floor7.conflicts());
            cases = {S, reg.toStruct(), floor7.toStruct()};
            dominant = {'stage2_L10', 'shaft', 'stage2_L10'};
            words = struct( ...
                'stage1_gears', 'the first stage passes with no module (gear safety factors)', ...
                'stage2_gears', 'the second stage passes with no module (gear safety factors)', ...
                'stage2_gap',   'the second stage passes with no module (planet gap)', ...
                'stage2_L10',   'the second stage passes with no module (planet bearing life)', ...
                'stage2_s0',    'the second stage passes with no module (planet bearing static safety)', ...
                'shaft',        'a shaft finds no diameter up to the largest one', ...
                'DN',           'a main bearing exceeds the DN limit', ...
                'critical',     'a shaft misses the critical speed margin');
            for j = 1:numel(cases)
                rec = gbd.trace.Recorder();
                [R, ok, msg, msg_en] = gbd.arch.m1.run(cases{j}, rec);
                tc.verifyFalse(ok); tc.verifyEmpty(R);
                tc.verifyEqual(reshape(rec.ids(), 1, []), tc.Ids(1));
                [n, best, valid] = causeCounts(gbd.arch.m1.toLegacyInputs(cases{j}));
                tc.assertEqual(valid, 0);
                ids = fieldnames(n)';
                count = cellfun(@(id) n.(id), ids);
                [~, k] = sort(count, 'descend');                 % equal counts keep their order
                k = k(count(k) > 0);
                tc.verifyEqual(ids{k(1)}, dominant{j});
                parts = arrayfun(@(i) sprintf('%s: %s', words.(ids{i}), gbd.ui.fmt(count(i), 'en')), k, ...
                    'UniformOutput', false);
                tc.verifySubstring(msg_en, sprintf(['M1: %s tooth sets found, but none gives a valid design. ' ...
                    'Causes (with the number of sets): %s. Best value of the dominant cause: %s. Allowed ratio ' ...
                    'range of M1: 6.933 – 37.156.'], gbd.ui.fmt(sum(count), 'en'), strjoin(parts, '; '), ...
                    readingText(best.(ids{k(1)}), 'en')));
                tc.verifySubstring(msg, ['Baskın nedenin en iyi değeri: ' readingText(best.(ids{k(1)}), 'tr') '.']);
                tc.verifySubstring(msg, gbd.ui.fmt(count(k(1)), 'tr'));
                tc.verifySubstring(msg, '6,933 – 37,156');
                verifyBilingual(tc, msg, msg_en, 'valid design');
            end
            % the window's floor: the best life of the planet bearing over its 24 sets
            [~, best] = causeCounts(gbd.arch.m1.toLegacyInputs(cases{3}));
            tc.verifyEqual(best.stage2_L10.value, 2915.01, 'AbsTol', 0.005);
            tc.verifySubstring(msg, 'L_10,mis = 2.915 h < 12.000 h');
            tc.verifySubstring(msg_en, 'L_10,mis = 2,915 h < 12,000 h');
        end

        function testMassLimitRemovesDesignsAboveThePitchLineSpeed(tc)
            % 6000 kW with a spur first stage and the study's mass limit of 100 kg: the
            % mass limit removes every valid design, and every one of them runs its first
            % stage above the 100 m/s of a spur stage too. The run stops at the mass entry
            % on its check m_total <= m_max with the message of the mass limit, which also
            % counts the designs the pitch line speed limit would remove; the first
            % stage of the design shown, the lightest valid one, fails its speed check,
            % which does not stop the run. The counts are taken here from the search.
            reg = studyRegistry();
            reg.set('P_TO_kW', 6000); reg.set('P_MC_kW', 6000); reg.set('stage1_tooth', 'spur');
            tc.assertEmpty(reg.conflicts());
            S = reg.toStruct();
            rec = gbd.trace.Recorder();
            [R, ok, msg, msg_en] = gbd.arch.m1.run(S, rec);
            tc.verifyFalse(ok); tc.verifyEmpty(R);
            tc.verifyEqual(reshape(rec.ids(), 1, []), tc.Ids(1:7));
            E = rec.entries();
            e = entryOf(E, 'mass');
            tc.verifyEqual({e.checks(~[e.checks.pass]).quantity}, {'m_total'});
            s1 = entryOf(E, 'stage1');
            tc.verifyEqual({s1.checks(~[s1.checks.pass]).quantity}, {'v_1'});
            tc.verifyEqual(s1.inputs.source{1}, gbd.ui.str('label_lightest', 'tr'));
            found = rgb_search(gbd.arch.m1.toLegacyInputs(S));
            D = found.designs;
            n = numel(D);
            above = nnz(arrayfun(@(d) d.s1.r.v > 100 || d.s2.r_sp.v > 100, D));
            tc.assertEqual(nnz(arrayfun(@(d) d.mass.total > 100, D)), n);
            tc.verifyEqual([n above], [47 47]);
            lightest = min(arrayfun(@(d) d.mass.total, D));
            tc.verifyEqual(msg_en, sprintf(['The mass limit cannot be met: it removed all %d valid designs ' ...
                '(the gearbox mass limit m_max = 100.00 kg; the lightest valid design is %s kg); %d of them also exceed the pitch ' ...
                'line speed limit. No valid design is within the limit; raise the gearbox mass limit or change the inputs ' ...
                '(the mass model is rough, see the mass step).'], n, ...
                gbd.ui.fmt(lightest, 'en', 'Decimals', 2), above));
            tc.verifyEqual(msg, sprintf(['Kütle sınırı sağlanamıyor: sınır %d geçerli tasarımın hepsini eledi ' ...
                '(dişli kutusu kütle üst sınırı m_max = 100,00 kg; en hafif geçerli tasarım %s kg); bunlardan %d tasarım çevre hızı ' ...
                'sınırını da aşıyor. Sınırın altında geçerli tasarım yok; dişli kutusu kütle üst sınırını artırın ya da ' ...
                'girdileri değiştirin (kütle modeli kabadır, mass adımına bakın).'], n, ...
                gbd.ui.fmt(lightest, 'tr', 'Decimals', 2), above));
            verifyBilingual(tc, msg, msg_en, 'pitch line speed limit');
            verifyTraceTexts(tc, E);
        end

        function testFirstStageOnTheFloorOfTheSearch(tc)
            % the study at half its power: the selected design's first stage has the
            % smallest pinion of its range (z_1 = 25) and the smallest module (m_n = 2 mm)
            % with its safety factors above their minima, so its note says that the
            % search ranges set its size; the study's own first stage (z_1 = 31) does not
            % (testTraceEqualsTheFixture)
            reg = studyRegistry(); reg.set('P_TO_kW', 447.5); reg.set('P_MC_kW', 447.5);
            rec = gbd.trace.Recorder();
            [R, ok, msg] = gbd.arch.m1.run(reg.toStruct(), rec);
            tc.assertTrue(ok, msg);
            in = R.in;
            tc.verifyEqual([R.best.t.z1, R.best.s1.mn], [min(in.z1_range), min(in.modules)]);
            tc.verifyEqual([R.best.t.z1, R.best.s1.mn], [25 2]);
            e = entryOf(rec.entries(), 'stage1');
            tc.verifyTrue(endsWith(e.note_tr, [' Kademe arama aralıklarının tabanındadır: z_1 = 25 aralığının, ' ...
                'm_n = 2 mm modül listesinin en küçüğüdür ve emniyet katsayıları en düşük değerlerinin ' ...
                'üstündedir; kademenin boyutunu dayanımı değil arama aralıkları belirler.']), e.note_tr);
            tc.verifyTrue(endsWith(e.note_en, [' The stage sits on the floor of the search ranges: z_1 = 25 is ' ...
                'the smallest of its range and m_n = 2 mm the smallest module of the list, while its safety ' ...
                'factors are above their minima; the search ranges, not its strength, set the size of the ' ...
                'stage.']), e.note_en);
            tc.verifyTrue(all([e.checks.pass]));
            tc.verifyGreaterThan([valueOf(e.outputs, 'S_H'), valueOf(e.outputs, 'S_F,1')], [in.SH_min, in.SF_min]);
            verifyTraceTexts(tc, e);
            for note = {entryOf(tc.Study.E, 'stage1').note_tr, entryOf(tc.Study.E, 'stage1').note_en}
                tc.verifyFalse(contains(note{1}, 'tabanında') || contains(note{1}, 'floor'));
            end
        end

        function testMassLimitBelowLightest(tc)
            % m_max_kg filters the valid designs before the selection: none is left
            lightest = min(arrayfun(@(d) d.mass.total, tc.Study.R.designs));
            S = studyRegistry().toStruct(); S.m_max_kg = 60;
            rec = gbd.trace.Recorder();
            [R, ok, msg, msg_en] = gbd.arch.m1.run(S, rec);
            tc.verifyFalse(ok); tc.verifyEmpty(R);
            tc.verifySubstring(msg_en, '60.00');           % each in the format of its language
            tc.verifySubstring(msg_en, sprintf('%.2f', lightest));
            tc.verifySubstring(msg, '60,00');
            tc.verifySubstring(msg, strrep(sprintf('%.2f', lightest), '.', ','));
            verifyBilingual(tc, msg, msg_en, 'mass limit');
            tc.verifyEqual(reshape(rec.ids(), 1, []), tc.Ids(1:7));    % no select entry
            E = rec.entries();
            e = entryOf(E, 'mass');
            tc.verifyEqual(valueOf(e.outputs, 'm_total'), lightest);   % the lightest design
            tc.verifyEqual({e.checks.quantity}, {'m_total'});
            tc.verifyFalse(e.checks.pass);
            tc.verifySubstring(entryOf(E, 'stage1').inputs.source{1}, 'en hafif');
        end

        function testMassLimitInsideSelectionBand(tc)
            % the lightest valid design is 78.52 kg; the band choice without a limit is
            % 78.71 kg. With m_max_kg = 78.6 only the designs up to 78.6 kg are selectable.
            m = arrayfun(@(d) d.mass.total, tc.Study.R.designs);
            tc.assertLessThan(min(m), 78.6);
            tc.assertGreaterThan(tc.Study.R.best.mass.total, 78.6);
            S = studyRegistry().toStruct(); S.m_max_kg = 78.6;
            rec = gbd.trace.Recorder();
            [R, ok, msg, msg_en] = gbd.arch.m1.run(S, rec);
            tc.verifyTrue(ok, msg);
            tc.verifyEmpty(msg); tc.verifyEmpty(msg_en);
            tc.verifyLessThanOrEqual(R.best.mass.total, 78.6);
            tc.verifyEqual(R.n_designs, [2054 3158 521]);       % the valid designs do not change
            for j = 1:numel(R.best_N)                            % per planet count as well
                if ~isempty(R.best_N{j})
                    tc.verifyLessThanOrEqual(R.best_N{j}.mass.total, 78.6);
                end
            end
            E = rec.entries();
            tc.verifyEqual({E.id}, tc.Ids);
            tc.verifyTrue(all(arrayfun(@(e) all([e.checks.pass]), E)));
            tc.verifyEqual(valueOf(entryOf(E, 'select').outputs, 'm_total'), R.best.mass.total);
        end

        function testMalformedInputsDoNotThrow(tc)
            [R, ok, msg, msg_en] = gbd.arch.m1.run(struct('n_out_rpm', 22000), gbd.trace.Recorder());
            tc.verifyFalse(ok); tc.verifyEmpty(R);
            verifyBilingual(tc, msg, msg_en, 'could not be completed');
            S = studyRegistry().toStruct(); S.gear_steel = 'unknown_steel';
            [R, ok, msg, msg_en] = gbd.arch.m1.run(S, gbd.trace.Recorder());
            tc.verifyFalse(ok); tc.verifyEmpty(R);
            tc.verifySubstring(msg, 'gear_steel'); tc.verifySubstring(msg_en, 'gear_steel');
            verifyBilingual(tc, msg, msg_en, 'could not be completed');
        end

        % ---- the result
        function testResultHoldsTheGroupsAndTheDesignKey(tc)
            % the fields every architecture result has: the architecture, one group per
            % planet count, nothing pruned, and the key of each selected design (overall
            % and per planet count) by which designs and architectures are compared
            R = tc.Study.R;
            tc.verifyEqual(R.arch, 'M1');
            tc.verifyEqual([R.groups.key], [3 4 5]);
            tc.verifyEqual({R.groups.label}, {'N = 3', 'N = 4', 'N = 5'});
            tc.verifyEqual(R.n_pruned, [0 0 0]);
            tc.verifyEqual(R.in, rgb_inputs());
            designs = [{R.best}, R.best_N];
            for j = 1:numel(designs)
                L = designs{j};
                k = L.key;
                tc.verifyEqual(fieldnames(k)', {'mass', 'ratio', 'ratio_err', 'hunt', 'v', 'v_max', 'offset'});
                tc.verifyEqual(k.mass, L.mass.total);
                tc.verifyEqual(k.ratio, L.t.i);
                tc.verifyEqual(k.ratio_err, abs(L.t.i / R.in.i_target - 1));
                tc.verifyEqual(k.hunt, L.t.hunt_sp && L.t.hunt_pr);
                tc.verifyEqual(k.v, [L.s1.r.v, L.s2.r_sp.v]);
                tc.verifyEqual(k.v_max, [200 100]);
                tc.verifyEqual(k.offset, L.s1.g.a);
            end
            tc.verifyEqual(R.best.key.mass, 78.71, 'AbsTol', 0.005);
        end

        % ---- the study trace
        function testStudyTraceEntries(tc)
            tc.verifyTrue(tc.Study.ok);
            tc.verifyEmpty(tc.Study.msg);                  % every check passes
            tc.verifyEmpty(tc.Study.msg_en);
            E = tc.Study.E;
            tc.verifyEqual({E.id}, tc.Ids);
            for e = reshape(E, 1, [])
                tc.verifyNotEmpty(strtrim(e.formula_tex), e.id);
                tc.verifyNotEmpty(strtrim(e.reference_tr), e.id);
                tc.verifyNotEmpty(strtrim(e.reference_en), e.id);
                tc.verifyTrue(iscell(e.inputs.value) && iscell(e.outputs.value), e.id);
                tc.verifyGreaterThan(height(e.inputs), 0, e.id);
                tc.verifyGreaterThan(height(e.outputs), 0, e.id);
                tc.verifyTrue(all([e.checks.pass]), e.id);
                tc.verifyTrue(ischar(e.note_tr) && ischar(e.note_en), e.id);
                tc.verifyEqual(isempty(e.note_tr), isempty(e.note_en), e.id);   % both languages
            end
            tc.verifyNotEmpty(entryOf(E, 'stage1').checks);
            tc.verifyNotEmpty(entryOf(E, 'mass').checks);
        end

        function testTraceShowsTheValuesBehindItsFormulas(tc)
            % every formula symbol has a value in its entry, or the note
            % defines it with the legacy file and line
            E = tc.Study.E;
            L = tc.Study.R.best;
            s1 = entryOf(E, 'stage1').outputs;
            for id = {'Z_H', 'Z_ε', 'Z_β', 'Z_B', 'Z_D', 'K_Fβ', 'Y_ε', 'Y_β', 'Y_FS,1', 'Y_FS,2'}
                tc.verifyTrue(any(strcmp(s1.name, id{1})), ['stage1 ' id{1}]);
            end
            tc.verifyEqual(valueOf(s1, 'Z_H'), L.s1.r.Z_H);
            s2 = entryOf(E, 'stage2').outputs;
            for j = {'sp', 'pr'}
                for id = {'z_1', 'z_2', 'd_1', 'Z_H', 'Z_ε', 'Z_β', 'Z_B', 'Z_D', 'K_Fβ', 'Y_ε', 'Y_β', 'Y_FS,1', 'Y_FS,2'}
                    tc.verifyTrue(any(strcmp(s2.name, [id{1} ',' j{1}])), ['stage2 ' id{1} ',' j{1}]);
                end
            end
            tc.verifyEqual(valueOf(s2, 'd_1,pr'), L.s2.g_pr.d1);
            sh = entryOf(E, 'layout.shafts');
            for x = {'in', 'mid', 'prop'}
                for id = {'σ_a', 'σ_m', 'S_e', 'σ_lim'}
                    tc.verifyTrue(any(strcmp(sh.outputs.name, [id{1} ',' x{1}])), ['shafts ' id{1} ',' x{1}]);
                end
            end
            tc.verifyEqual(valueOf(sh.outputs, 'S_e,prop'), L.prop.sh.S_e);
            tc.verifyEqual(valueOf(sh.inputs, 'g'), 9.81);
            tc.verifySubstring(sh.formula_tex, 'm_p g\,a_p}{1000}');   % N·mm to N·m, as rgb_layout
            tc.verifySubstring(sh.note_tr, 'shaft_check.m');
            tc.verifySubstring(entryOf(E, 'layout.critical').note_tr, 'critical_speed.m');
            ms = entryOf(E, 'mass');
            tc.verifyFalse(contains(ms.formula_tex, 'P\,L_g') || contains(ms.formula_tex, 'A_u'));   % P and A_u written out
            tc.verifySubstring(ms.note_en, 'stage 4');
            tc.verifySubstring(ms.note_tr, '4. aşama');
            tc.verifySubstring(entryOf(E, 'teeth.rules').note_en, 'once for each planet count');
        end

        function testStudyToothRuleCounts(tc)
            out = entryOf(tc.Study.E, 'teeth.rules').outputs;
            n = cellfun(@(id) valueOf(out, id), {'n_space', 'n_ratio', 'n_hunt_1', 'n_assembly', 'n_gap'});
            tc.verifyEqual(n, countRules(rgb_inputs()));     % independent, vectorized count
            tc.verifyEqual(n, [2954112 34086 19788 6774 6367]);
            perN = cellfun(@(N) valueOf(out, sprintf('n_sets,N=%d', N)), {3, 4, 5});
            tc.verifyEqual(perN, tc.Study.R.n_sets);
            tc.verifyEqual(sum(perN), 6367);
        end

        function testStudyTraceMatchesSelectedDesign(tc)
            E = tc.Study.E;
            L = tc.Study.R.best;
            tc.verifyEqual(valueOf(entryOf(E, 'stage1').outputs, 'm_n'), L.s1.mn);
            tc.verifyEqual(valueOf(entryOf(E, 'stage1').outputs, 'S_H'), L.s1.r.S_H);
            tc.verifyEqual(valueOf(entryOf(E, 'stage2').outputs, 'm'), L.s2.m);
            tc.verifyEqual(valueOf(entryOf(E, 'stage2').outputs, 'S_H,sp'), L.s2.S_H_sp);
            tc.verifyEqual(valueOf(entryOf(E, 'layout.shafts').outputs, 'd_o,prop'), L.prop.sh.d_o);
            tc.verifyEqual(valueOf(entryOf(E, 'layout.bearings').outputs, 'L_10,mis'), L.s2.brg.L10_mission);
            tc.verifyEqual(valueOf(entryOf(E, 'layout.critical').outputs, 'n_crit,in'), L.inp.n_cr);
            tc.verifyEqual(valueOf(entryOf(E, 'mass').outputs, 'm_total'), L.mass.total);
            sel = entryOf(E, 'select').outputs;
            tc.verifyEqual(cellfun(@(id) valueOf(sel, id), {'N', 'z_1', 'z_2', 'z_s', 'z_p', 'z_r'}), ...
                [L.t.N, L.t.z1, L.t.z2, L.t.zs, L.t.zp, L.t.zr]);
            tc.verifyEqual(valueOf(sel, 'm_total'), L.mass.total);
            m = cellfun(@(D) D.mass.total, tc.Study.R.best_N);
            tc.verifyEqual(cellfun(@(N) valueOf(sel, sprintf('m_total,N=%d', N)), {3, 4, 5}), m);
            tc.verifyEqual(m, [80.8 79.1 78.7], 'AbsTol', 0.05);   % Phase 1 result
        end

        function testTraceEqualsTheFixture(tc)
            % the M1 entries of the study are those of tests/fixtures/m1_study_trace.json,
            % written by the code before M1 moved onto the shared blocks, byte for byte,
            % but for the rows the limits of the selection add: in select the inputs
            % v_max,1, v_max,2 and offset_min, the outputs n_keep, n_plv and n_offset and
            % the check n_keep >= 1; in stage1 and stage2 the check v <= v_max. Exactly
            % these are taken out of the live trace (each must be there), and the rest is
            % written as the fixture was and compared with it.
            % Three texts of select are left out of the comparison as well: its formula
            % and its two notes. The fixture holds them as they were when the mass limit
            % was the only one, and they now describe the three limits (mass, pitch line
            % speed, minimum offset) and the counts that follow, so they must differ from
            % the fixture's; here they must name v_max and offset_min, and the fixture's
            % texts take their place before the bytes are compared.
            % The stage entries name the source of their pitch line speed limit: an input
            % row v_max,1 in stage1 and v_max,2 in stage2, a sentence at the end of their
            % notes and NASA RP-1152 at the end of their references and of the reference
            % of select. Their notes say that gear_steel chooses a grade with both limits,
            % in place of the fixture's sentence that it changed sigma_Hlim alone. Each of
            % these texts must be the fixture's text, that sentence replaced, followed by
            % exactly the added text below, so the old part stays byte for byte; the
            % fixture's text then takes its place. What the rating leaves out, the basis of
            % K_v and K_Hβ and what the propeller model leaves out are assumptions, which
            % the guide states: the note of layout.critical is the fixture's again. Each
            % mesh adds its limit of the face load factor, K_Hβ,lim, taken out like the
            % rows of the limits. The note of layout.bearings gives the basis of the
            % planet bearing's ratings as it has been checked since, the sentence written
            % below, in place of the fixture's sentence. For their guides layout.bearings
            % adds the operands of the propeller shaft reactions as input rows and mass the
            % propeller shaft's share of the shafts, m_shaft,prop, and the module m_n of the
            % first stage, taken out in turn. The references of the stages name the root
            % stress model and that of layout.bearings the gyroscopic load case: each is the
            % fixture's text with the part written below replaced.
            E = tc.Study.E;
            ref = struct('tr', '; NASA RP-1152, Tablo 1, PDF s. 9, dipnot a (çevre hızı sınırı)', ...
                'en', '; NASA RP-1152, Table 1, PDF p. 9, footnote a (pitch line speed limit)');
            added = struct('id', {'stage1', 'stage2', 'select'}, ...
                'reference_tr', {ref.tr, ref.tr, ref.tr}, 'reference_en', {ref.en, ref.en, ref.en}, ...
                'note_tr', {[' Çevre hızı sınırı v_1 ≤ v_max,1 = 200 m/s helisel kademenindir (düz kademede ' ...
                    '100 m/s): NASA RP-1152, Tablo 1, PDF s. 9, dipnot a (uçak, yüksek hassasiyet).'], ...
                    [' Çevre hızı sınırı v_sp ≤ v_max,2 = 100 m/s düz kademenindir (helisel kademede 200 m/s); ' ...
                    'planet kademesi düz dişlidir: NASA RP-1152, Tablo 1, PDF s. 9, dipnot a (uçak, yüksek ' ...
                    'hassasiyet).'], ''}, ...
                'note_en', {[' The pitch line speed limit v_1 ≤ v_max,1 = 200 m/s is that of a helical stage ' ...
                    '(100 m/s for a spur stage): NASA RP-1152, Table 1, PDF p. 9, footnote a (aircraft, high ' ...
                    'precision).'], ...
                    [' The pitch line speed limit v_sp ≤ v_max,2 = 100 m/s is that of a spur stage (200 m/s ' ...
                    'for a helical stage); the planetary stage is spur: NASA RP-1152, Table 1, PDF p. 9, ' ...
                    'footnote a (aircraft, high precision).'], ''});
            steel = struct('id', {'stage1', 'stage2'}, ...
                'was_tr', {['gear_steel bu sürümde yalnız σ_Hlim''i değiştirir; σ_Flim her seçimde ' ...
                    'rgb_inputs.f.sFlim1 olarak kalır.'], ['gear_steel bu sürümde yalnız σ_Hlim''i değiştirir ' ...
                    '(güneş ve planet); σ_Flim ile çemberin σ_Hlim,ring ve σ_Flim,ring değerleri ' ...
                    'rgb_inputs''taki gibi kalır.']}, ...
                'now_tr', {['Dişli çeliği girdisi, ISO 6336-5''in sementasyon çeliği kalite sınıfını seçer ve ' ...
                    'σ_Hlim ile σ_Flim''i birlikte değiştirir (MQ sınıfı: σ_Hlim 1500 ve σ_Flim 500 MPa; ML ' ...
                    'sınıfı: 1300 ve 312 MPa).'], ['Dişli çeliği girdisi güneşin ve planetin σ_Hlim ve ' ...
                    'σ_Flim değerlerini birlikte seçer (ISO 6336-5, sementasyon çeliği, MQ ya da ML sınıfı); ' ...
                    'çemberin σ_Hlim,ring ve σ_Flim,ring değerleri rgb_inputs''taki gibi kalır.']}, ...
                'was_en', {['In this version gear_steel changes only σ_Hlim; σ_Flim stays rgb_inputs.f.sFlim1 ' ...
                    'for every choice.'], ['In this version gear_steel changes only σ_Hlim (sun and planet); ' ...
                    'σ_Flim and the ring''s σ_Hlim,ring and σ_Flim,ring stay those of rgb_inputs.']}, ...
                'now_en', {['The gear steel input chooses the quality grade of case-carburised steel in ISO ' ...
                    '6336-5 and changes σ_Hlim and σ_Flim together (grade MQ: σ_Hlim 1500 and σ_Flim 500 MPa; ' ...
                    'grade ML: 1300 and 312 MPa).'], ['The gear steel input chooses σ_Hlim and σ_Flim of the ' ...
                    'sun and the planet together (ISO 6336-5, case-carburised steel, grade MQ or ML); the ' ...
                    'ring''s σ_Hlim,ring and σ_Flim,ring stay those of rgb_inputs.']});
            % The references of the stages name the root stress model as their guides do:
            % the root relation of the DIN 3990-3 method C type with the factors it takes
            % from ISO 6336-3:2019, in place of the fixture's ISO 6336-3:2019 alone.
            root = struct('was_tr', 'ISO 6336-3:2019, diş dibi gerilmesi (σ_F)', ...
                'now_tr', ['diş dibi gerilmesi (σ_F): DIN 3990-3 yöntem C türünden bir model (Y_FS·Y_ε, yük ' ...
                'diş ucunda) ve ISO 6336-3:2019 katsayıları (Y_β, Y_NT, Y_M)'], ...
                'was_en', 'ISO 6336-3:2019, tooth root stress (σ_F)', ...
                'now_en', ['tooth root stress (σ_F): a model of the DIN 3990-3 method C type (Y_FS·Y_ε, load at ' ...
                'the tooth tip) with the factors of ISO 6336-3:2019 (Y_β, Y_NT, Y_M)']);
            fixture = traceFixture('read', fullfile(fileparts(mfilename('fullpath')), 'fixtures', 'm1_study_trace.json'));
            for a = added
                k = find(strcmp({E.id}, a.id));
                was = entryOf(fixture, a.id);
                orig = was;
                c = steel(strcmp({steel.id}, a.id));
                for lang = {'tr', 'en'}
                    if ~isempty(c)                               % the sentence on gear_steel
                        tc.verifySubstring(was.(['note_' lang{1}]), c.(['was_' lang{1}]), a.id);
                        was.(['note_' lang{1}]) = strrep(was.(['note_' lang{1}]), c.(['was_' lang{1}]), ...
                            c.(['now_' lang{1}]));
                        f = ['reference_' lang{1}];               % the root stress model
                        tc.verifySubstring(was.(f), root.(['was_' lang{1}]), a.id);
                        was.(f) = strrep(was.(f), root.(['was_' lang{1}]), root.(['now_' lang{1}]));
                    end
                end
                for f = {'reference_tr', 'reference_en', 'note_tr', 'note_en'}
                    if isempty(a.(f{1}))
                        continue                                 % the notes of select: below
                    end
                    tc.verifyEqual(E(k).(f{1}), [was.(f{1}) a.(f{1})], [a.id ' ' f{1}]);
                    E(k).(f{1}) = orig.(f{1});
                end
            end
            k = find(strcmp({E.id}, 'layout.bearings'));        % the basis of the ratings
            was = entryOf(fixture, 'layout.bearings');
            basis = struct('now_tr', ['C ve C_0 ISO 281 ve ISO 76''yı izler; b_m = 1,1 ISO 281:2007 Tablo 6 ile aynıdır; f_c = 88, ' ...
                'ISO/TR 1281-1:2021 ile uyumludur ve ISO 281:2007 Tablo 7''de γ = D_w/D_pw = 0,160 için verilen ' ...
                '88,5 değerinin altındadır; dinamik yük sayısı ise pahları düşülmüş etkin makara boyu L_we ile ' ...
                'hesaplanır ve bu, aradaki payı tüketir; C_0 bağıntısı ISO 76:2006 metniyle denetlenmedi ' ...
                '(planet_bearing.m:28-32).'], ...
                'now_en', ['C and C_0 follow ISO 281 and ISO 76; b_m = 1.1 agrees with ISO 281:2007 Table 6; ' ...
                'f_c = 88 agrees with ISO/TR 1281-1:2021 and lies below the 88.5 that ISO 281:2007 Table 7 gives ' ...
                'for γ = D_w/D_pw = 0.160, but the rating uses the effective roller length L_we, less its ' ...
                'chamfers, which uses up that room; the C_0 relation has not been checked against the text of ' ...
                'ISO 76:2006 (planet_bearing.m:28-32).'], ...
                'was_tr', ['C ve C_0 ISO 281 ve ISO 76''yı izler; f_c = 88, ISO/TR 1281-1:2021 ile ' ...
                'uyumludur, b_m = 1,1 ve C_0 bağıntısı ise ISO 281:2007 ve ISO 76:2006 metinleriyle henüz ' ...
                'karşılaştırılmadı (planet_bearing.m:28-32).'], 'was_en', ['C and C_0 follow ISO 281 and ' ...
                'ISO 76; f_c = 88 agrees with ISO/TR 1281-1:2021, while b_m = 1.1 and the C_0 relation have not ' ...
                'yet been checked against the texts of ISO 281:2007 and ISO 76:2006 (planet_bearing.m:28-32).']);
            for lang = {'tr', 'en'}
                f = ['note_' lang{1}];
                tc.verifySubstring(was.(f), basis.(['was_' lang{1}]));
                tc.verifyEqual(E(k).(f), strrep(was.(f), basis.(['was_' lang{1}]), basis.(['now_' lang{1}])), f);
                E(k).(f) = was.(f);
            end
            % its reference names the gyroscopic load case the propeller reactions take
            gyro = struct('was_tr', 'SYS-04 (%110 geçici hız)', 'now_tr', 'SYS-04 (%110 geçici hız), LD-05 (jiroskopik yük)', ...
                'was_en', 'SYS-04 (110 % transient speed)', 'now_en', ['SYS-04 (110 % transient speed), LD-05 ' ...
                '(gyroscopic load)']);
            for lang = {'tr', 'en'}
                f = ['reference_' lang{1}];
                tc.verifySubstring(was.(f), gyro.(['was_' lang{1}]));
                tc.verifyEqual(E(k).(f), strrep(was.(f), gyro.(['was_' lang{1}]), gyro.(['now_' lang{1}])), f);
                E(k).(f) = was.(f);
            end
            % the operands of the propeller shaft reactions, added for its guide: each the
            % row of the same name of layout.shafts, value and source (each must be there)
            operands = {'m_p', 'g', 'n_z', 'M_gyro', 'M_1P', 'a_p', 'L_p', 'F_thrust'};
            shafts = entryOf(E, 'layout.shafts').inputs;
            for name = operands
                j = find(strcmp(shafts.name, name{1}));
                tc.verifyNotEmpty(j, ['layout.shafts lacks ' name{1}]);
                if ~isempty(j)
                    i = strcmp(E(k).inputs.name, name{1});
                    tc.verifyEqual({E(k).inputs.value{i}, E(k).inputs.source{i}}, ...
                        {shafts.value{j}, shafts.source{j}}, name{1});
                end
            end
            E(k).inputs = withoutRows(tc, E(k).inputs, operands);
            k = find(strcmp({E.id}, 'mass'));                  % the propeller shaft's share of m_shafts
            E(k).outputs = withoutRows(tc, E(k).outputs, {'m_shaft,prop'});
            % and the module of the first stage, for the housing's envelope D_z
            i = strcmp(E(k).inputs.name, 'm_n');
            tc.verifyEqual({E(k).inputs.value{i}, E(k).inputs.source{i}}, ...
                {valueOf(entryOf(E, 'stage1').outputs, 'm_n'), 'iz: stage1'});
            E(k).inputs = withoutRows(tc, E(k).inputs, {'m_n'});
            % the reference of layout.shafts names the edition of Shigley whose Marin
            % surface factor of a ground shaft (1.38, -0.067) the shafts take: the 11th, in
            % place of the fixture's 10th
            k = find(strcmp({E.id}, 'layout.shafts'));
            was = entryOf(fixture, 'layout.shafts');
            edition = struct('was_tr', '10. baskı', 'now_tr', '11. baskı', 'was_en', '10th edition', ...
                'now_en', '11th edition');
            for lang = {'tr', 'en'}
                f = ['reference_' lang{1}];
                tc.verifySubstring(was.(f), edition.(['was_' lang{1}]));
                tc.verifyEqual(E(k).(f), strrep(was.(f), edition.(['was_' lang{1}]), edition.(['now_' lang{1}])), f);
                E(k).(f) = was.(f);
            end
            k = find(strcmp({E.id}, 'layout.critical'));         % its note the fixture's again
            was = entryOf(fixture, 'layout.critical');
            tc.verifyEqual({E(k).note_tr, E(k).note_en}, {was.note_tr, was.note_en});
            k = find(strcmp({E.id}, 'stage1'));
            E(k).outputs = withoutRows(tc, E(k).outputs, {'K_Hβ,lim'});
            k = find(strcmp({E.id}, 'stage2'));
            E(k).outputs = withoutRows(tc, E(k).outputs, {'K_Hβ,lim,sp', 'K_Hβ,lim,pr'});
            k = find(strcmp({E.id}, 'stage1'));
            E(k).inputs = withoutRows(tc, E(k).inputs, {'v_max,1'});
            tc.verifyEqual(tc.Study.E(k).inputs.source{end}, 'NASA RP-1152, Tablo 1, PDF s. 9, dipnot a');
            tc.verifyEqual(tc.Study.E(k).inputs.source{end}, gbd.arch.entries.plvSource());
            k = find(strcmp({E.id}, 'stage2'));
            E(k).inputs = withoutRows(tc, E(k).inputs, {'v_max,2'});
            tc.verifyEqual(tc.Study.E(k).inputs.source{end}, gbd.arch.entries.plvSource());
            pinned = fullfile(fileparts(mfilename('fullpath')), 'fixtures', 'm1_study_trace.json');
            was = entryOf(traceFixture('read', pinned), 'select');
            k = find(strcmp({E.id}, 'select'));
            for f = {'formula_tex', 'note_tr', 'note_en'}
                tc.verifyNotEqual(E(k).(f{1}), was.(f{1}), f{1});
                E(k).(f{1}) = was.(f{1});
            end
            now = tc.Study.E(k);
            tc.verifySubstring(now.formula_tex, 'v_{max,j}'); tc.verifySubstring(now.formula_tex, 'offset_{min}');
            % the sets of the limits are D_m, D_v and D_e, so that K_v stays the symbol of
            % the dynamic factor of the stage entries
            tc.verifySubstring(now.formula_tex, 'D_m = \{k:\ m_k \le m_{max}\}');
            tc.verifySubstring(now.formula_tex, 'D_v = \{k \in D_m:');
            tc.verifySubstring(now.formula_tex, 'D_e = \{k \in D_v:');
            for note = {now.formula_tex, now.note_tr, now.note_en}
                tc.verifyEmpty(regexp(note{1}, 'K_(m|v|e)\>', 'match', 'once'), note{1});
            end
            for note = {now.note_tr, now.note_en}
                tc.verifySubstring(note{1}, 'v_max'); tc.verifySubstring(note{1}, 'offset_min');
                tc.verifySubstring(note{1}, 'NASA RP-1152');
                tc.verifySubstring(note{1}, 'n_keep = n_within − n_plv − n_offset');
                tc.verifySubstring(note{1}, 'm_k ≤ m_max (D_m).');
                tc.verifyFalse(contains(note{1}, 'm_max_kg'));   % the limit by its label, not its id
            end
            defs = gbd.params.definitions();
            d = defs(strcmp({defs.id}, 'm_max_kg'));
            tc.verifySubstring(now.note_tr, [d.label_tr ': m_k ≤ m_max (D_m).']);
            tc.verifySubstring(now.note_en, ['The ' lower(d.label_en(1)) d.label_en(2:end) ': m_k ≤ m_max (D_m).']);
            mass = entryOf(tc.Study.E, 'mass');
            tc.verifySubstring(mass.note_tr, [d.label_tr ' m_max (SYS-06)']);
            tc.verifySubstring(mass.note_en, ['The ' lower(d.label_en(1)) d.label_en(2:end) ' m_max (SYS-06)']);
            % the pitch line speed limits of select cite their source as the stage entries do
            for row = {'v_max,1', 'v_max,2'}
                tc.verifyEqual(now.inputs.source{strcmp(now.inputs.name, row{1})}, gbd.arch.entries.plvSource());
            end
            E(k).inputs = withoutRows(tc, E(k).inputs, {'v_max,1', 'v_max,2', 'offset_min'});
            E(k).outputs = withoutRows(tc, E(k).outputs, {'n_keep', 'n_plv', 'n_offset'});
            E(k).checks = withoutCheck(tc, E(k).checks, 'n_keep', '>=', 1);
            k = find(strcmp({E.id}, 'stage1'));
            E(k).checks = withoutCheck(tc, E(k).checks, 'v_1', '<=', 200);
            k = find(strcmp({E.id}, 'stage2'));
            E(k).checks = withoutCheck(tc, E(k).checks, 'v_sp', '<=', 100);
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            live = fullfile(folder, 'live.json');
            traceFixture('write', live, E);
            % entry by entry first, which names a difference; then the bytes
            tc.verifyEqual(traceFixture('read', live), traceFixture('read', pinned));
            tc.verifyTrue(isequal(bytesOf(live), bytesOf(pinned)), 'the trace differs from the fixture');
        end

        % ---- the texts of the trace
        function testTraceTexts(tc)
            % the formulas drawn by the LaTeX interpreter, references naming their
            % documents, notes in both languages with the numbers of each, names and units
            % in no language, no Turkish letter on the English page (verifyTraceTexts)
            verifyTraceTexts(tc, tc.Study.E);
        end

        function testRingTeethNamedAsACount(tc)
            % the Turkish teeth.rules method names z_r as the number of the ring's teeth
            e = entryOf(tc.Study.E, 'teeth.rules');
            tc.verifySubstring(e.guide_tr.method{1}, ['eş eksenli planet kademesinde çemberin diş sayısı ' ...
                'z_r = z_s + 2·z_p''dir;']);
            tc.verifyFalse(contains(strjoin(e.guide_tr.method, ' '), 'çemberin dişi'));
        end

        function testNumbersInTheFormatOfTheirLanguage(tc)
            % the Turkish notes write decimals with a comma (2,5 m), the English ones with
            % a point (2.5 m)
            b = entryOf(tc.Study.E, 'layout.bearings');
            tc.verifySubstring(b.note_tr, '2,5 m');
            tc.verifySubstring(b.note_tr, '1,07 τ_j');
            tc.verifySubstring(b.note_en, '2.5 m');
        end

        function testTraceSymbolsAndSources(tc)
            % the shaft notes write the limit-load torque K_tr T, not T_lim (the engine's
            % torque limit in derived.torque); Y_M of stage 2 cites both legacy fields it
            % stands for; the disc masses of the critical speeds cite where they are
            % computed; the rim of the planet bearing is in mm; ISO 76 backs the static
            % rating
            E = tc.Study.E;
            sh = entryOf(E, 'layout.shafts');
            for note = {sh.note_tr, sh.note_en}
                tc.verifySubstring(note{1}, '3 (1000 K_tr T/W_t)²');
                tc.verifyFalse(contains(note{1}, 'T_lim'));
            end
            s2 = entryOf(E, 'stage2').inputs;
            tc.verifyEqual(s2.source{strcmp(s2.name, 'Y_M')}, 'varsayım: rgb_inputs.f.YM1 = f.YM2 (güneş ve çember)');
            base = rgb_inputs();
            tc.verifyEqual(base.f.YM1, base.f.YM2);
            cr = entryOf(E, 'layout.critical').inputs;
            tc.verifyEqual(cr.source{strcmp(cr.name, 'm_d,in')}, 'rgb_mass(''pinion'') (rgb_layout.m:47)');
            tc.verifyEqual(cr.source{strcmp(cr.name, 'm_d,mid')}, 'rgb_mass(''gear2'') (rgb_layout.m:48)');
            b = entryOf(E, 'layout.bearings');
            tc.verifyEqual(valueOf(b.inputs, 'h_rim'), base.rim * tc.Study.R.best.s2.m, 'RelTol', 1e-15);
            tc.verifyEqual(b.inputs.unit{strcmp(b.inputs.name, 'h_rim')}, 'mm');
            for ref = {b.reference_tr, b.reference_en}
                tc.verifySubstring(ref{1}, 'ISO 76:2006');
            end
        end

        function testCitedLegacyLinesHoldTheirCalls(tc)        % the citations do not drift
            % the lines of the legacy file that the disc masses of layout.critical cite
            lines = readlines(which('rgb_layout'));
            tc.verifySubstring(lines(47), "rgb_mass('pinion'");
            tc.verifySubstring(lines(48), "rgb_mass('gear2'");
        end

        % ---- what the notes say about the inputs
        function testGearsAreCheckedOnTheirShafts(tc)
            % M1 checks its gears on their shafts as the other architectures do
            % (gbd.arch.layout.gearFit: the first-stage pinion on the input shaft, its gear
            % and the sun on the intermediate shaft), and the study is unchanged by it: no
            % design has a root circle inside its shaft or a rim under the root below
            % 1.2 h_t = 2.7 m_n, the thinnest being 2.75 m_n (the sun, z_s = 18, m = 4.5 mm,
            % on a 45 mm shaft, of 9 designs of 4 planets). The guide of layout.shafts states
            % the rule in both languages, and names no integral pinion in the study
            D = tc.Study.R.designs;
            rims = arrayfun(@(L) [L.s1.g.d1 - 2.5 * L.s1.mn - L.inp.sh.d_o, ...
                L.s1.g.d2 - 2.5 * L.s1.mn - L.mid.sh.d_o, L.s2.ds - 2.5 * L.s2.m - L.mid.sh.d_o] / 2 ...
                ./ [L.s1.mn, L.s1.mn, L.s2.m], D, 'UniformOutput', false);
            rims = vertcat(rims{:});                                 % s_R/m_n of each gear
            tc.verifyEqual(min(rims(:)), 2.75, 'AbsTol', 1e-12);
            thin = any(rims < 3 - 1e-12, 2);
            tc.verifyEqual(nnz(thin), 9);
            tc.verifyEqual(unique(arrayfun(@(L) L.t.N, D(thin))), 4);
            tc.verifyEqual(sum(tc.Study.R.n_designs), 5733);              % the study's count, unchanged
            E = tc.Study.E;
            e = E(strcmp({E.id}, 'layout.shafts'));
            tc.verifyTrue(any(strcmp(e.guide_en.method, gbd.ui.str('fit_rule', 'en'))));
            tc.verifyTrue(any(strcmp(e.guide_tr.method, gbd.ui.str('fit_rule', 'tr'))));
            tc.verifySubstring(gbd.ui.str('fit_rule', 'en'), 'the same check in every architecture');
            tc.verifyFalse(any(contains(e.guide_en.meaning, 'Integral pinion')));
            tc.verifyFalse(any(contains(e.guide_tr.meaning, 'Entegre pinyon')));
        end

        function testOffsetMinimumSizesTheFirstStageUp(tc)
            % with offset_min_mm given, the search sizes each first stage from the first
            % module whose centre distance reaches it (a loop of the arch layer, legacy
            % rgb_search untouched): 250 mm, above the largest centre distance of a 2 mm
            % first stage (z_1 40, z_2 152: 198.8 mm), gives a design at or above it, its
            % first stage listing the modules it was sized from, over the same tooth sets;
            % the heavier first stages weigh more than the study's 100 kg limit (the lightest
            % about 130 kg), which is raised to 200 kg
            S = studyRegistry().toStruct();
            S.offset_min_mm = 250;
            S.m_max_kg = 200;
            rec = gbd.trace.Recorder();
            [R, ok, ~, msg_en] = gbd.arch.m1.run(S, rec);
            tc.assertTrue(ok, msg_en);
            L = R.best;
            tc.verifyGreaterThanOrEqual(L.s1.g.a, 250);
            m = gbd.arch.stage.offsetModules(L.t.z1, L.t.z2, R.in.beta1, R.in.modules, 250);
            tc.assertNotEmpty(m);
            tc.verifyGreaterThan(m(1), min(R.in.modules));
            tc.verifyGreaterThanOrEqual(L.s1.mn, m(1));
            E = rec.entries();
            tc.verifyEqual(valueOf(E(strcmp({E.id}, 'stage1')).inputs, '{m_n}'), m);
            tc.verifyEqual(R.n_sets, tc.Study.R.n_sets);
        end

        function testSummaryFlagsPlanetaryMeshesWithoutHunting(tc)
            % the Phase 1 rule prefers hunting planetary meshes but may select a set
            % without them (the T56 example's 45/45/135): the summary then says so, with
            % the greatest common divisor; the study's 39/31/101 hunts and has no such line
            res = struct('ok', true, 'R', tc.Study.R, 'catalog', gbd.arch.catalog(), 'arch', 'M1', ...
                'trace', tc.Study.E, 'mode', 'forced', 'candidates', struct([]));
            for lang = {'tr', 'en'}
                T = gbd.ui.str(lang{1});
                [~, rows] = gbd.report.summaryText(res, lang{1});
                tc.verifyFalse(any(strcmp(rows(:, 1), T.sum_hunt_planet)), lang{1});
            end
            [res.R.best.t.zs, res.R.best.t.zp, res.R.best.t.zr] = deal(45, 45, 135);
            for lang = {'tr', 'en'}
                T = gbd.ui.str(lang{1});
                [~, rows] = gbd.report.summaryText(res, lang{1});
                line = rows(strcmp(rows(:, 1), T.sum_hunt_planet), 2);
                tc.assertNumElements(line, 1, lang{1});
                tc.verifyEqual(line{1}, sprintf(T.sum_hunt_planet_none, '45'), lang{1});
            end
        end

        function testGearSteelChoosesItsGrade(tc)
            % the gear steel input chooses a grade with both limits; the notes of both stages say so
            % (the study's grade, MQ, keeps the values of rgb_inputs)
            for id = {'stage1', 'stage2'}
                e = entryOf(tc.Study.E, id{1});
                tc.verifySubstring(e.note_tr, 'σ_Flim', id{1});
                tc.verifySubstring(e.note_tr, 'birlikte', id{1});
                tc.verifySubstring(e.note_en, 'together', id{1});
                tc.verifyFalse(contains(e.note_en, 'changes only σ_Hlim'), id{1});
            end
            tc.verifySubstring(entryOf(tc.Study.E, 'stage1').note_en, ...
                '(grade MQ: σ_Hlim 1500 and σ_Flim 500 MPa; grade ML: 1300 and 312 MPa)');
        end
    end
end

function useLegacyWorkFolder(tc)
% test_rgb_sizing, which run_rgb_sizing calls, reads calc/tests/step13_test_cases.csv
% relative to the working folder: work in a temporary folder that has it (removed after
% the test, with the files run_rgb_sizing writes).
root = fileparts(fileparts(mfilename('fullpath')));
f = tc.applyFixture(matlab.unittest.fixtures.WorkingFolderFixture);
mkdir(fullfile(f.Folder, 'calc', 'tests'));
copyfile(fullfile(root, 'legacy', 'tests', 'step13_test_cases.csv'), fullfile(f.Folder, 'calc', 'tests'));
end

function [n, best, valid] = causeCounts(in)
% The tooth sets of in by the first step of the sizing that stops them, the best value
% each cause reaches against its limit, and the number of valid designs: each set of
% tooth_sets through the module loops of size_stage1 and size_stage2, opened up here,
% then rgb_layout. A planetary stage that no module passes is stopped by the post gap
% when no module leaves it, else by its gear ratings when they pass at no module the post
% gap allows, else by its planet bearing: by the life or the static safety, whichever
% is nearer to its limit at the module where the bearing comes nearest. A reading is
% {name, value, limit, unit, op, shaft} of the check nearest to its limit; the best of a
% cause is the one nearest to passing over its sets.
ids = {'stage1_gears', 'stage2_gears', 'stage2_gap', 'stage2_L10', 'stage2_s0', 'shaft', 'DN', 'critical'};
n = cell2struct(num2cell(zeros(numel(ids), 1)), ids, 1);
best = cell2struct(cell(numel(ids), 1), ids, 1);
valid = 0;
pair = [];
for t = tooth_sets(in)
    if ~isequal(pair, [t.z1, t.z2])
        pair = [t.z1, t.z2];
        [s1, r1] = stage1Of(t.z1, t.z2, in);
    end
    if isempty(s1)
        [n, best] = counted(n, best, 'stage1_gears', r1);
        continue
    end
    [s2, cause, r2] = stage2Of(t, in);
    if isempty(s2)
        [n, best] = counted(n, best, cause, r2);
        continue
    end
    L = rgb_layout(t, s1, s2, in);
    if isempty(L)
        [n, best] = counted(n, best, 'shaft', shaftOf(t, s1, in));
        continue
    end
    DN = [L.inp.roller.DN, L.mid.roller.DN, L.prop.QJ.DN];
    k = in.ncr_margin * in.n_cont_max;
    n_lim = k * [L.inp.n, L.mid.n, in.n_prop];
    n_cr = [L.inp.n_cr, L.mid.n_cr, L.prop.n_cr];
    if any(DN > in.DN_max)
        [margin, j] = min(in.DN_max ./ DN);
        r = struct('name', 'DN', 'value', DN(j), 'limit', in.DN_max, 'unit', 'mm·rpm', 'op', '<=', ...
            'shaft', shaftCode(j), 'margin', margin);
        [n, best] = counted(n, best, 'DN', r);
    elseif any(n_cr < n_lim)
        [margin, j] = min(n_cr ./ n_lim);
        r = struct('name', 'n_crit', 'value', n_cr(j), 'limit', n_lim(j), 'unit', 'rpm', 'op', '>=', ...
            'shaft', shaftCode(j), 'margin', margin);
        [n, best] = counted(n, best, 'critical', r);
    else
        valid = valid + 1;
    end
end
end

function [n, best] = counted(n, best, id, r)
% One more set stopped by cause id with its reading r, kept when nearest to passing.
n.(id) = n.(id) + 1;
if isempty(best.(id)) || r.margin > best.(id).margin
    best.(id) = r;
end
end

function [s1, r] = stage1Of(z1, z2, in)
% The first stage as size_stage1 sizes it (size_stage1.m:15-29), and when no module
% passes the reading of its rating nearest to its minimum at the module nearest to
% passing.
fs = in.f;  fs.ZNT = in.ZNT_static;  fs.YNT = in.YNT_static;
[s1, r] = deal([]);
for mn = in.modules
    d1 = z1 * mn / cos(deg2rad(in.beta1));
    b = ceil(in.psi1 * d1);
    g = gear_geometry(z1, z2, mn, in.beta1, b, false, in.alpha_n);
    x = iso6336_lite(g, in.T_PT, in.n_PT, in.f);
    xs = iso6336_lite(g, in.K_over * in.T_PT, in.n_PT, fs);
    rows = {'S_H', x.S_H, in.SH_min; 'S_F,1', x.S_F1, in.SF_min; 'S_F,2', x.S_F2, in.SF_min; ...
        'S_H,st', xs.S_H, in.SH_min; 'S_F,1,st', xs.S_F1, in.SF_min; 'S_F,2,st', xs.S_F2, in.SF_min};
    if all(cell2mat(rows(:, 2)) >= cell2mat(rows(:, 3)))
        s1 = struct('mn', mn, 'b', b, 'g', g, 'r', x, 'rs', xs);
        return
    end
    r = nearest(r, rows, '–');
end
end

function [s2, cause, r] = stage2Of(t, in)
% The planetary stage as size_stage2 sizes it (size_stage2.m:20-29), and when no module
% passes its cause and the reading of it.
Ts = in.T_PT * t.u1;
ns = in.n_PT / t.u1;
[s2, gears, bearing] = deal([]);
tried = false;
for m = in.modules
    if m * t.gap < in.post_gap_min, continue, end
    tried = true;
    s = planet_stage(t.zs, t.zp, t.zr, t.N, m, ceil(in.psi2 * min(t.zs * m, t.zp * m)), Ts, ns, in);
    if s.gears_ok && s.bearing_ok
        [s2, cause, r] = deal(s, '', []);
        return
    elseif s.gears_ok
        bearing = nearest(bearing, {'L_10,mis', s.brg.L10_mission, in.L10_req, 'h'; 's_0', s.brg.s0, in.s0_min, '–'});
    else
        rows = cell(0, 3);
        for mesh = {'sp', s.r_sp, s.rs_sp; 'pr', s.r_pr, s.rs_pr}.'
            [k, x, xs] = mesh{:};
            rows = [rows; {['S_H,' k], x.S_H, in.SH_min; ['S_F,1,' k], x.S_F1, in.SF_min; ...
                ['S_F,2,' k], x.S_F2, in.SF_min; ['S_H,' k ',st'], xs.S_H, in.SH_min; ...
                ['S_F,1,' k ',st'], xs.S_F1, in.SF_min; ['S_F,2,' k ',st'], xs.S_F2, in.SF_min}]; %#ok<AGROW>
        end
        gears = nearest(gears, rows, '–');
    end
end
if ~tried
    g = max(in.modules) * t.gap;
    [cause, r] = deal('stage2_gap', struct('name', 'g_post', 'value', g, 'limit', in.post_gap_min, ...
        'unit', 'mm', 'op', '>=', 'shaft', '', 'margin', g / in.post_gap_min));
elseif isempty(bearing)
    [cause, r] = deal('stage2_gears', gears);
elseif strcmp(bearing.name, 'L_10,mis')
    [cause, r] = deal('stage2_L10', bearing);
else
    [cause, r] = deal('stage2_s0', bearing);
end
end

function r = nearest(r, rows, unit)
% Of the rows {name, value, minimum(, unit)} of one module, the one with the smallest
% value/minimum, which replaces r when that is larger than r's.
[margin, k] = min(cell2mat(rows(:, 2)) ./ cell2mat(rows(:, 3)));
if size(rows, 2) > 3
    unit = rows{k, 4};
end
if isempty(r) || margin > r.margin
    r = struct('name', rows{k, 1}, 'value', rows{k, 2}, 'limit', rows{k, 3}, 'unit', unit, 'op', '>=', ...
        'shaft', '', 'margin', margin);
end
end

function r = shaftOf(t, s1, in)
% The first shaft of rgb_layout without a diameter (the input, the intermediate, then
% the propeller shaft; rgb_layout.m:47-62, 106-114), with its criterion nearest to its
% limit at the largest diameter tried.
L1 = s1.b + in.span1_extra;
x = s1.r;
gears = {s1.g.d1 / 2, in.T_PT; s1.g.d2 / 2, in.T_PT * t.u1};
for j = 1:2
    [rg, T] = gears{j, :};
    M = sqrt((x.Ft * L1 / 4)^2 + (x.Fr * L1 / 4 + x.Fa * rg / 2)^2) / 1e3;
    loads = {T, M, x.Fa, in.K_over * T, in.K_over * M, in.K_over * x.Fa};
    if isempty(size_shaft(loads{:}, in.shaft_d0_stage1, in))
        r = shaftCriterion(shaft_check(200, 120, loads{:}, in), shaftCode(j), in);
        return
    end
end
a = in.prop_overhang;
M_lim = in.m_prop * in.nz_gyro * in.g * a / 1e3 + in.M_gyro;
M_alt = in.M_1P + in.m_prop * in.g * a / 1e3;
r = shaftCriterion(shaft_check(200, 120, in.T_prop, M_alt, in.thrust, in.K_over * in.T_prop, M_lim, ...
    in.thrust, in), 'prop', in);
end

function r = shaftCriterion(sh, shaft, in)
% The criterion of a shaft check nearest to its limit (STR-03: n_f >= nf_min, n_y >= 1,
% n_u >= 1).
r = nearest([], {'n_f', sh.n_f, in.nf_min; 'n_y', sh.n_yield, 1; 'n_u', sh.n_ult, 1}, '–');
r.shaft = shaft;
end

function s = shaftCode(j)
codes = {'in', 'mid', 'prop'};
s = codes{j};
end

function s = readingText(r, lang)
% A reading as the messages give it: the shaft in words when it has one, the check with
% its value and its limit, each with its unit, rounded away from each other (below a
% lower limit the value down and the limit up, above an upper one the other way round).
words = struct('in', {{'giriş mili', 'input shaft'}}, 'mid', {{'ara mil', 'intermediate shaft'}}, ...
    'prop', {{'pervane mili', 'propeller shaft'}});
if strcmp(r.op, '>=')
    [value, limit, rel] = deal('down', 'up', '<');
else
    [value, limit, rel] = deal('up', 'down', '>');
end
unit = '';
if ~strcmp(r.unit, '–')
    unit = [' ' r.unit];
end
s = sprintf('%s = %s%s %s %s%s', r.name, gbd.ui.fmt(r.value, lang, 'Round', value), unit, rel, ...
    gbd.ui.fmt(r.limit, lang, 'Round', limit), unit);
if ~isempty(r.shaft)
    s = [words.(r.shaft){1 + strcmp(lang, 'en')} ', ' s];
end
end

function T = withoutRows(tc, T, names)
% The inputs or outputs table T without the rows named, each of which it must hold once.
k = ismember(T.name, names);
tc.verifyEqual(sort(reshape(T.name(k), 1, [])), sort(names));
T = T(~k, :);
end

function c = withoutCheck(tc, c, quantity, op, limit)
% The checks c without the one check of quantity with op and limit, which they must hold.
k = strcmp({c.quantity}, quantity) & strcmp({c.op}, op) & [c.limit] == limit;
tc.verifyEqual(nnz(k), 1, quantity);
c = c(~k);
end

function b = bytesOf(file)
fid = fopen(file, 'r');
closer = onCleanup(@() fclose(fid));
b = fread(fid, [1 Inf], 'uint8=>uint8');
end

function verifyBilingual(tc, msg, msg_en, words_en)
% A Turkish message and its English version with the same numbers, each written in the
% number format of its language (Turkish 1.703,5, English 1,703.5).
tc.verifyNotEmpty(msg);
tc.verifyNotEmpty(msg_en);
tc.verifyNotEqual(msg_en, msg);
tc.verifySubstring(msg_en, words_en);
tc.verifyEqual(numbersIn(msg_en, 'en'), numbersIn(msg, 'tr'));
end

function x = numbersIn(s, lang)
% The numbers of a message, sorted and unique, read with the separators of lang: a dot
% groups thousands in Turkish and a comma marks its decimals, the other way round in
% English. A comma or dot that ends a sentence or a list item belongs to no number.
if strcmp(lang, 'tr')
    t = regexp(s, '\d[\d.]*(,\d+)?', 'match');
    t = strrep(strrep(t, '.', ''), ',', '.');
else
    t = regexp(s, '\d[\d,]*(\.\d+)?', 'match');
    t = strrep(t, ',', '');
end
x = unique(str2double(t));
end

function n = countRules(in)
% Sets in the search ranges, then those passing each tooth-count rule in turn (ratio
% window, first-stage hunting, assembly, planet tip gap), counted with array operations
% over (zs, zp) independently of tooth_sets and tooth_set_check.
[zs, zp] = ndgrid(in.zs_range, in.zp_range);
zr = zs + 2 * zp;
n = zeros(1, 5);
for z1 = in.z1_range
    for z2 = ceil(in.u1_range(1) * z1) : floor(in.u1_range(2) * z1)
        r1 = abs(z2 / z1 * (1 + zr ./ zs) / in.i_target - 1) <= in.i_tol;
        r2 = r1 & gcd(z1, z2) == 1;
        for N = in.N_list
            r3 = r2 & mod(zs + zr, N) == 0;
            r4 = r3 & (zs + zp) * sin(pi / N) - (zp + 2) >= in.tip_clear_min;
            n = n + [numel(zs), nnz(r1), nnz(r2), nnz(r3), nnz(r4)];
        end
    end
end
end
