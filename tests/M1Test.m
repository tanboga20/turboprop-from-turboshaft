classdef M1Test < matlab.unittest.TestCase
%M1TEST The M1 adapter: search without files, input mapping, screening and trace.
%   The first five tests cover the search against the legacy run, the study through the
%   adapter, the design torque, a ratio outside the range of M1 and no tooth set found
%   (the failure tests also check the English message; each message writes its numbers
%   in the format of its language, Turkish 6,93 and English 6.93). The others cover the
%   ratio window and the other properties of M1 in the architecture catalog, the
%   mapping onto the legacy inputs, a coaxial layout, the trace of a failed run, sets
%   without a valid design, the mass limit, duplicate planet counts, a failed check,
%   malformed inputs, the content of the study trace and its texts (shared study run of
%   the class setup), and the legacy lines its citations point at.

    properties (Constant)
        Ids = {'derived.torque', 'derived.ratio', 'derived.tip', 'arch.m1.screen', ...
            'teeth.rules', 'stage1', 'stage2', 'layout.shafts', 'layout.bearings', ...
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
            tc.verifyEqual(reshape(rec.ids(), 1, []), {'derived.torque','derived.ratio','derived.tip','arch.m1.screen','teeth.rules', ...
                'stage1','stage2','layout.shafts','layout.bearings','layout.critical','mass','select'});
        end

        function testDesignTorqueDrivesLegacyInputs(tc)
            S = studyRegistry().toStruct(); S.T_design_Nm = 450;    % toStruct değeri; adaptör bunu kullanır
            in = gbd.arch.m1.toLegacyInputs(S);
            tc.verifyEqual(in.T_PT, 450, 'AbsTol', 1e-12);
            tc.verifyEqual(in.P / 1e3, 1036.726, 'AbsTol', 1e-3);
            tc.verifyEqual(in.K_over, 1.375, 'AbsTol', 1e-12);
        end

        function testRatioOutsideM1Range(tc)                 % no crash: the allowed range
            S = studyRegistry().toStruct(); S.n_out_rpm = 12000; S.n_prop_rpm = 2000;   % i = 6
            [R, ok, msg, msg_en] = gbd.arch.m1.run(S, gbd.trace.Recorder());
            tc.verifyFalse(ok); tc.verifyEmpty(R); tc.verifySubstring(msg, '6,93'); tc.verifySubstring(msg_en, '6.93');
            verifyBilingual(tc, msg, msg_en, 'ratio range');
        end

        function testNoToothSetFound(tc)                     % no crash: the allowed range
            S = studyRegistry().toStruct(); S.planet_counts = 5; S.n_prop_rpm = 660;   % i = 33,3: beş planet sığmaz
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
            % its propeller axis and rotation, one power path, the inputs only it reads
            tc.verifyEqual({M1.axis, M1.rotation, M1.paths}, {'offset', 'opposite', 1});
            tc.verifyEqual(M1.reads, {'planet_counts'});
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
            tc.verifyEqual([in.L10_req, in.m_max, in.SH_min, in.SF_min], [20000, 90, 1.3, 1.6]);
            % every other value stays that of rgb_inputs
            tc.verifyEqual(in.f.sFlim1, base.f.sFlim1);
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
        function testCoaxialScreenedOut(tc)
            S = studyRegistry().toStruct(); S.axis_layout = 'coaxial';
            rec = gbd.trace.Recorder();
            [R, ok, msg, msg_en] = gbd.arch.m1.run(S, rec);
            tc.verifyFalse(ok); tc.verifyEmpty(R);
            tc.verifySubstring(msg, 'coaxial'); tc.verifySubstring(msg, '6,93');
            verifyBilingual(tc, msg, msg_en, 'offset propeller axis');
            % the axis named as given, then the allowed ratio range; nothing more
            tc.verifySubstring(msg, 'M1 kaçık eksen ister (axis_layout = coaxial). M1''in izinli oran aralığı:');
            tc.verifySubstring(msg_en, 'M1 needs an offset propeller axis (axis_layout = coaxial). Allowed ratio range of M1:');
            tc.verifyEqual(reshape(rec.ids(), 1, []), tc.Ids(1:4));
            c = entryOf(rec.entries(), 'arch.m1.screen').checks;
            tc.verifyEqual([c.pass], [true true false]);   % ratio range met, offset axis not
        end

        function testScreenFailureKeepsTraceSoFar(tc)     % the trace up to the stop
            S = studyRegistry().toStruct(); S.n_out_rpm = 12000; S.n_prop_rpm = 2000;   % i = 6
            rec = gbd.trace.Recorder();
            [~, ~, msg, msg_en] = gbd.arch.m1.run(S, rec);
            tc.verifySubstring(msg, '37,16'); tc.verifySubstring(msg, '6,00');
            verifyBilingual(tc, msg, msg_en, 'ratio range');
            tc.verifyEqual(reshape(rec.ids(), 1, []), tc.Ids(1:4));
            c = entryOf(rec.entries(), 'arch.m1.screen').checks;
            tc.verifyEqual([c.pass], [false true true]);   % below the smallest M1 ratio
        end

        function testNoToothSetTrace(tc)                  % the trace up to the stop
            S = studyRegistry().toStruct(); S.planet_counts = 5; S.n_prop_rpm = 660;
            rec = gbd.trace.Recorder();
            [R, ok, msg, msg_en] = gbd.arch.m1.run(S, rec);
            tc.verifyFalse(ok); tc.verifyEmpty(R); tc.verifySubstring(msg, '6,93');
            verifyBilingual(tc, msg, msg_en, 'tooth set');
            tc.verifySubstring(msg_en, 'counted once for each planet count');   % the counting basis
            tc.verifyEqual(reshape(rec.ids(), 1, []), tc.Ids(1:5));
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
            tc.verifyEqual(reshape(rec.ids(), 1, []), tc.Ids(1:5));
            tc.verifyGreaterThan(valueOf(entryOf(rec.entries(), 'teeth.rules').outputs, 'n_gap'), 0);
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
            tc.verifyEqual(reshape(rec.ids(), 1, []), tc.Ids(1:11));   % no select entry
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

        function testFailedCheckStopsTheRun(tc)
            % a check that fails ends the run there, naming the check (S edited by hand:
            % a cruise tip Mach number above the limit)
            S = studyRegistry().toStruct(); S.M_tip_cruise = 0.9;
            rec = gbd.trace.Recorder();
            [R, ok, msg, msg_en] = gbd.arch.m1.run(S, rec);
            tc.verifyFalse(ok); tc.verifyEmpty(R);
            tc.verifyEqual(reshape(rec.ids(), 1, []), tc.Ids(1:3));
            tc.verifySubstring(msg, 'derived.tip'); tc.verifySubstring(msg, 'M_tip');
            verifyBilingual(tc, msg, msg_en, 'check failed');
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
            tc.verifyTrue(any(strcmp(entryOf(E, 'derived.tip').inputs.name, 'a_0')));
            ms = entryOf(E, 'mass');
            tc.verifyFalse(contains(ms.formula_tex, 'P\,L_g') || contains(ms.formula_tex, 'A_u'));   % P and A_u written out
            tc.verifySubstring(ms.note_en, 'stage 4');
            tc.verifySubstring(ms.note_tr, '4. aşama');
            tq = entryOf(E, 'derived.torque').outputs;
            tc.verifyTrue(any(strcmp(tq.name, 'T_prop,design')) && ~any(strcmp(tq.name, 'T_prop')));
            tc.verifyTrue(any(strcmp(tq.name, 'P_design')) && ~any(strcmp(tq.name, 'P')));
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
            base = rgb_inputs();
            tc.verifyEqual(valueOf(entryOf(E, 'derived.torque').outputs, 'T_design'), base.T_PT);
            tc.verifyEqual(valueOf(entryOf(E, 'derived.torque').outputs, 'P_design'), 895);
            tc.verifyEqual(valueOf(entryOf(E, 'derived.torque').outputs, 'T_prop,design'), base.T_prop);
            tc.verifyEqual(valueOf(entryOf(E, 'derived.ratio').outputs, 'i_target'), base.i_target);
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

        function testFormulasRenderWithLatex(tc)
            % the report draws every formula with MATLAB's own LaTeX interpreter
            fig = figure('Visible', 'off');
            tc.addTeardown(@() close(fig));
            ax = axes(fig);
            for e = reshape(tc.Study.E, 1, [])
                tc.verifyLessThan(numel(e.formula_tex) + 2, 1200, e.id);   % the interpreter's limit
                lastwarn('');
                h = text(ax, 0, 0.5, ['$' e.formula_tex '$'], 'Interpreter', 'latex');
                drawnow;
                [~, id] = lastwarn;
                tc.verifyEmpty(id, e.id);
                tc.verifyGreaterThan(h.Extent(3), 0, e.id);
                delete(h);
            end
        end

        % ---- the texts of the trace
        function testReferencesNameTheirDocuments(tc)
            % every part of every reference, in both languages, names a document a
            % reader can find: the earlier project's public files (its final report with
            % section and page, its code paths, its requirements v1 and assumptions v1),
            % a standard, a book or this app's own code; never the unpublished Phase 1
            % report or a dated decision. A requirement or assumption id that an entry
            % uses (sources, notes, reference) is named in its reference with that document
            docs = ['turboprop-from-turboshaft |ISO \d|ICAO|gbd\.params\.definitions|' ...
                'Lynwander, Gear Drive Systems|Gudmundsson, General Aviation Aircraft Design|' ...
                'Shigley''s Mechanical Engineering Design'];
            months = ['(Ocak|Şubat|Mart|Nisan|Mayıs|Haziran|Temmuz|Ağustos|Eylül|Ekim|Kasım|' ...
                'Aralık|January|February|March|April|May|June|July|August|September|October|' ...
                'November|December) \d{4}'];
            requirements = struct('tr', 'turboprop-from-turboshaft gereksinimler v1, ', ...
                'en', 'turboprop-from-turboshaft requirements v1, ');
            assumptions = struct('tr', 'turboprop-from-turboshaft varsayımlar v1, ', ...
                'en', 'turboprop-from-turboshaft assumptions v1, ');
            for e = reshape(tc.Study.E, 1, [])
                used = strjoin([{e.note_tr, e.note_en, e.reference_tr, e.reference_en}, ...
                    reshape(e.inputs.source, 1, [])], ' ');
                ids = reshape(unique(regexp(used, '\<(SYS|LD|STR|DYN)-\d{2}\>', 'match')), 1, []);
                assumed = reshape(unique(regexp(used, '\<A-\d{2}\>', 'match')), 1, []);
                for lang = {'tr', 'en'}
                    ref = e.(['reference_' lang{1}]);
                    what = [e.id ' ' lang{1}];
                    for part = strsplit(ref, '; ')
                        tc.verifyNotEmpty(regexp(part{1}, docs, 'once'), [what ': ' part{1}]);
                    end
                    tc.verifyEmpty(regexp(ref, ['Faz 1 rapor|Phase 1 report|Proje sahibi|' months], 'once'), what);
                    if ~isempty(ids)
                        tc.verifySubstring(ref, requirements.(lang{1}), what);
                    end
                    if ~isempty(assumed)
                        tc.verifySubstring(ref, assumptions.(lang{1}), what);
                    end
                    for id = [ids, assumed]
                        tc.verifySubstring(ref, id{1}, what);
                    end
                end
            end
        end

        function testNumbersInTheFormatOfTheirLanguage(tc)
            % the Turkish notes and references write decimals with a comma (2,5 m), the
            % English ones with a point (2.5 m)
            for e = reshape(tc.Study.E, 1, [])
                for t = {e.note_tr, e.reference_tr}
                    tc.verifyEmpty(regexp(t{1}, '\d\.\d', 'match'), [e.id ': ' t{1}]);
                end
                for t = {e.note_en, e.reference_en}
                    tc.verifyEmpty(regexp(t{1}, '\d,\d', 'match'), [e.id ': ' t{1}]);
                end
            end
            b = entryOf(tc.Study.E, 'layout.bearings');
            tc.verifySubstring(b.note_tr, '2,5 m');
            tc.verifySubstring(b.note_tr, '1,07 τ_j');
            tc.verifySubstring(b.note_en, '2.5 m');
        end

        function testNamesAndUnitsInNoLanguage(tc)
            % the quantity names, check names and units of the trace read the same in
            % both languages: symbols and unit symbols, no Turkish word
            for e = reshape(tc.Study.E, 1, [])
                cells = [e.inputs.name; e.outputs.name; reshape({e.checks.quantity}, [], 1); ...
                    e.inputs.unit; e.outputs.unit];
                bad = cells(~cellfun(@isempty, regexp(cells, ...
                    '[ığşçöüİĞŞÇÖÜ]|dizisi|jant|spektrum|modül|evet', 'once')));
                tc.verifyEmpty(bad, e.id);
            end
        end

        function testTraceSymbolsAndSources(tc)
            % the shaft notes write the limit-load torque K_tr T, not T_lim (the engine's
            % torque limit in derived.torque); Y_M of stage 2 cites both legacy fields it
            % stands for; the disc masses of the critical speeds cite where they are
            % computed; the rim of the planet bearing is in mm; a parameter not given says
            % so in the words of the dictionary; ISO 76 backs the static rating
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
            tq = entryOf(E, 'derived.torque').inputs;
            tc.verifyEqual(tq.source{strcmp(tq.name, 'T_lim')}, ...
                ['parametre: T_lim_Nm ' gbd.ui.str('src_not_given', 'tr')]);
        end

        function testCitedLegacyLinesHoldTheirCalls(tc)        % atıf kaymasın
            % the lines of the legacy file that the disc masses of layout.critical cite
            lines = readlines(which('rgb_layout'));
            tc.verifySubstring(lines(47), "rgb_mass('pinion'");
            tc.verifySubstring(lines(48), "rgb_mass('gear2'");
        end

        % ---- what the notes say about the inputs
        function testTorqueLimitBelowTakeoffTorqueRemarked(tc)
            % a certified torque limit below the take-off torque contradicts the power and
            % speed: the note of derived.torque says so, and the design torque stays T_TO
            reg = studyRegistry();
            reg.set('T_lim_Nm', 300);                              % T_TO = 388.48 N·m
            reg.set('planet_counts', 5);                           % a quick run: it stops at
            reg.set('n_prop_rpm', 660);                            % teeth.rules
            rec = gbd.trace.Recorder();
            gbd.arch.m1.run(reg.toStruct(), rec);
            e = entryOf(rec.entries(), 'derived.torque');
            tc.verifyEqual(valueOf(e.outputs, 'T_design'), valueOf(e.outputs, 'T_TO'));
            tc.verifySubstring(e.note_tr, 'T_lim, T_TO''dan küçük');
            tc.verifySubstring(e.note_en, 'T_lim is below T_TO');
            study = entryOf(tc.Study.E, 'derived.torque');        % not given: no remark
            tc.verifyFalse(contains(study.note_tr, 'T_TO''dan küçük'));
            tc.verifyFalse(contains(study.note_en, 'below T_TO'));
        end

        function testGearSteelChangesOnlyTheContactLimit(tc)
            % gear_steel sets sigma_Hlim; the notes of both stages say that sigma_Flim stays
            for id = {'stage1', 'stage2'}
                e = entryOf(tc.Study.E, id{1});
                tc.verifySubstring(e.note_tr, 'gear_steel bu sürümde yalnız σ_Hlim''i değiştirir', id{1});
                tc.verifySubstring(e.note_en, 'In this version gear_steel changes only σ_Hlim', id{1});
            end
        end

        function testInputsTheSizingDoesNotUse(tc)
            % P_MC_kW, aircraft_type, MTOW_kg, prop_config and prop_blades are required but
            % the M1 sizing of this version does not read them: each changed alone gives
            % the same legacy inputs, all changed together the same design, and the note
            % of derived.torque names them
            ids = gbd.arch.m1.unusedInputs();
            tc.verifyEqual(ids, {'P_MC_kW', 'aircraft_type', 'MTOW_kg', 'prop_config', 'prop_blades'});
            other = struct('P_MC_kW', 700, 'aircraft_type', 'crewed', 'MTOW_kg', 20000, ...
                'prop_config', 'tractor', 'prop_blades', 4);
            base = gbd.arch.m1.toLegacyInputs(studyRegistry().toStruct());
            changed = studyRegistry();
            for id = ids
                one = studyRegistry();
                one.set(id{1}, other.(id{1}));
                tc.assertEmpty(one.conflicts(), id{1});
                tc.verifyEqual(gbd.arch.m1.toLegacyInputs(one.toStruct()), base, id{1});
                changed.set(id{1}, other.(id{1}));
            end
            rec = gbd.trace.Recorder();
            [R, ok, msg] = gbd.arch.m1.run(changed.toStruct(), rec);
            tc.assertTrue(ok, msg);
            L = tc.Study.R.best;
            tc.verifyEqual(R.best.t, L.t);                         % tooth set and planet count
            tc.verifyEqual(R.best.mass.total, L.mass.total, 'AbsTol', 1e-12);
            tc.verifyEqual(R.n_sets, tc.Study.R.n_sets);
            tc.verifyEqual(R.n_designs, tc.Study.R.n_designs);
            e = entryOf(rec.entries(), 'derived.torque');
            for id = ids
                tc.verifySubstring(e.note_tr, id{1});
                tc.verifySubstring(e.note_en, id{1});
            end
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

function e = entryOf(E, id)
% The trace entry with the given id.
e = E(strcmp({E.id}, id));
assert(isscalar(e), 'M1Test: no single trace entry %s', id);
end

function x = valueOf(T, name)
% The value of the row with the given name in an inputs or outputs table.
k = find(strcmp(T.name, name));
assert(isscalar(k), 'M1Test: no single row %s', name);
x = T.value{k};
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
