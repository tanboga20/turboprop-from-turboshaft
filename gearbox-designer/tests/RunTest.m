classdef RunTest < matlab.unittest.TestCase
%RUNTEST The top-level run API gbd.run and the summary text gbd.report.summaryText.
%   The first three tests cover the study run, a conflict that blocks the run and the
%   mass in the summary. The others cover both input forms
%   (registry and struct), the study with either propeller axis allowed (axis_layout
%   'any'), the revision, the sources of the values (res.sources, which
%   the generated script names), every way a run stops before or in M1 (each
%   with its Turkish and English message; a value the parameter model refuses in
%   English words), the English summary, the number formats of the summary (each
%   language's, or a decimal point for the report), the lines of the study's summary as
%   the description of M1 gives them, the summary of an automatic run of stand-ins (its
%   candidates, no safety factor or axis offset of a stand-in), a planet count without a
%   design within the limits, an invalid language (shared study run of the class
%   setup) and the T56-A-1 case (the shaft safety its summary names, the notice of an
%   aeroplane above CS 23).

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
            tc.verifyEqual(numel(tc.Study.trace), 13);          % layout.sizes among them
        end

        function testConflictBlocksRun(tc)
            S = tc.Reg.toStruct(); S.n_prop_rpm = 1750;
            res = gbd.run(S);
            tc.verifyFalse(res.ok);
            % the inputs by their labels, never by their ids
            tc.verifySubstring(res.message, labelOf('M_tip_max', 'tr'));
            tc.verifySubstring(res.message_en, labelOf('M_tip_max', 'en'));
            tc.verifySubstring(res.message, labelOf('n_prop_rpm', 'tr'));
            tc.verifySubstring(res.message_en, labelOf('n_prop_rpm', 'en'));
            tc.verifyEmpty(rawIds(res.message, 'tr')); tc.verifyEmpty(rawIds(res.message_en, 'en'));
        end

        function testSummaryHasMass(tc)
            % the English text: the total mass with two decimals and a decimal point (the
            % Turkish text writes a comma)
            res = tc.Study;
            tc.verifySubstring(gbd.report.summaryText(res, 'en'), sprintf('%.2f kg', gbd.arch.massOf(res.R.best)));
        end

        % ---- the result fields and both input forms
        function testResultFieldsOnSuccess(tc)
            res = tc.Study;
            tc.verifyEqual(res.message, '');
            tc.verifyEqual(res.message_en, '');
            tc.verifyEqual(res.params, tc.Reg.toStruct());
            tc.verifyEqual(res.revision, tc.Reg.revision());
            tc.verifyEqual(gbd.arch.massOf(res.R.best), studyPins().drawn, 'AbsTol', 1e-6);
        end

        function testStructGivesSameResultAsRegistry(tc)
            res = gbd.run(tc.Reg.toStruct());       % derived fields are ignored
            tc.verifyTrue(res.ok);
            tc.verifyEqual(res.R.best.mass.total, tc.Study.R.best.mass.total, 'AbsTol', 1e-12);
            tc.verifyEqual(res.params, tc.Study.params);
            tc.verifyEqual(numel(res.trace), 13);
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
            tc.verifyEqual(gbd.arch.massOf(res.R.best), studyPins().drawn, 'AbsTol', 1e-6);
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

        function testAConflictNamesItsInputsOnce(tc)
            % a message that lists the inputs to change is not followed by the same list, and
            % no input stands there by its id
            reg = gbd.params.Registry();
            gbd.lib.applyExample(reg, 'ct7_9');
            reg.set('axis_layout', 'coaxial');
            reg.set('architecture', 'M4');                          % its ratios end at 10
            res = gbd.run(reg);
            tc.verifyFalse(res.ok);
            for lang = {'tr', 'en'; 'message', 'message_en'}
                text = res.(lang{2});
                tc.verifyEqual(count(text, labelOf('axis_layout', lang{1})), 1, text);
                tc.verifyEqual(count(text, labelOf('architecture', lang{1})), 1, text);
                tc.verifyEmpty(regexp(text, '(?<!\w)architecture(?!\w)', 'match', 'once'), text);
            end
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
            tc.verifySubstring(res.message, labelOf('M_tip_max', 'tr'));
            tc.verifyEmpty(res.R);
            tc.verifyEmpty(res.trace);
            % both messages start with the input in conflict and end with the inputs it
            % conflicts with (each by its label)
            C = reg.conflicts();
            list = @(lang) strjoin(cellfun(@(id) labelOf(id, lang), C(1).with, 'UniformOutput', false), ', ');
            tc.verifySubstring(res.message, ['- ' labelOf(C(1).id, 'tr') ' = 1.750 rpm.']);
            tc.verifySubstring(res.message_en, ['- ' labelOf(C(1).id, 'en') ' = 1,750 rpm.']);
            tc.verifySubstring(res.message, ['İlgili girdiler: ' list('tr') '.']);
            tc.verifySubstring(res.message_en, ['Inputs involved: ' list('en') '.']);
            tc.verifySubstring(res.message, labelOf('h_cruise_m', 'tr'));   % named only in that list
            tc.verifyFalse(contains(C(1).msg_tr, 'h_cruise_m'));
            tc.verifyEmpty(rawIds(res.message, 'tr')); tc.verifyEmpty(rawIds(res.message_en, 'en'));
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
            tc.verifySubstring(res.message, ['Şu girdiler boş: ' labelOf('D_prop_m', 'tr') '.']);
            tc.verifySubstring(res.message, 'Adım 1');
            tc.verifySubstring(res.message_en, ['These inputs are empty: ' labelOf('D_prop_m', 'en') '.']);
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
            reg = studyRegistry(); reg.set('offset_min_mm', 2000);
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
            tc.verifySubstring(txt, 'Düzen');
            tc.verifySubstring(txt, sprintf('%d', b.t.z1));
            tc.verifySubstring(txt, sprintf('%d', b.t.zr));
            tc.verifySubstring(txt, comma(sprintf('%.2f mm', b.s1.mn)));
            tc.verifySubstring(txt, comma(sprintf('%.2f mm', b.s2.m)));
            tc.verifySubstring(txt, comma(sprintf('%.2f', minSH(b))));
            tc.verifySubstring(txt, comma(sprintf('%.2f', minSF(b))));
            tc.verifySubstring(txt, comma(sprintf('%.2f kg', gbd.arch.massOf(b))));
            for w = {gbd.ui.str('sum_no_set', 'tr'), gbd.ui.str('sum_no_valid', 'tr'), gbd.ui.str('sum_no_within', 'tr')}   % every group has a design
                tc.verifyFalse(contains(txt, w{1}), w{1});
            end
        end

        function testSummaryWithDecimalPoint(tc)
            % the HTML report asks for a decimal point in both languages; the rows are the
            % lines of the text as name and value
            [txt, rows] = gbd.report.summaryText(tc.Study, 'tr', 'point');
            b = tc.Study.R.best;
            tc.verifySubstring(txt, sprintf('%.2f mm', b.s1.mn));
            tc.verifySubstring(txt, sprintf('%.2f kg', gbd.arch.massOf(b)));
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
            tc.verifySubstring(txt, 'Arrangement');
            tc.verifySubstring(txt, sprintf('%.2f kg', gbd.arch.massOf(b)));
            tc.verifySubstring(txt, sprintf('%.2f', minSH(b)));
            tc.verifySubstring(txt, sprintf('%.2f', minSF(b)));
            tc.verifyFalse(contains(txt, 'Düzen'));
        end

        function testSummaryListsEveryPlanetCount(tc)
            txt = gbd.report.summaryText(tc.Study, 'en');
            for N = [3 4 5]
                tc.verifySubstring(txt, sprintf('N = %d', N));
            end
        end

        function testSummaryLinesOfTheStudy(tc)
            % the lines before the first heading, which the card of the app shows: the
            % architecture with its label, the tooth counts and the modules as the
            % description of M1 gives them (the catalog's fixed handle), the axis offset
            % of the offset first stage, the total mass, the lowest gear safety factors
            % and the shaft safety nearest to its limit (from layout.shafts); then, under
            % the heading of the selected design of each group, its mass for each planet
            % count of M1
            res = tc.Study;
            C = gbd.arch.catalog();
            M1 = C(strcmp({C.code}, 'M1'));
            tc.verifyEqual(func2str(M1.describe), 'gbd.arch.m1.describe');
            tc.verifyEqual(func2str(M1.draw), 'gbd.viz.drawM1');
            b = res.R.best;
            d = gbd.arch.m1.describe(b, 'tr');
            comma = @(s) strrep(s, '.', ',');
            verifySays(tc, d.name, {'M1', 'helis', 'kademe', 'planet'});
            verifySays(tc, d.short, {'kademe', 'planet'});
            tc.verifyEqual(d.teeth, sprintf('z_1/z_2 = %d/%d · z_s/z_p/z_r = %d/%d/%d · N = %d', ...
                b.t.z1, b.t.z2, b.t.zs, b.t.zp, b.t.zr, b.t.N));
            tc.verifyEqual(d.modules, comma(sprintf('m_n = %.2f mm · m = %.2f mm', b.s1.mn, b.s2.m)));
            tc.verifyEqual(d.line, sprintf(['1. kademe (pinyon/çark): %d/%d diş, normal modül %s mm · ' ...
                '2. kademe (güneş/planet/halka): %d/%d/%d diş, %d planet, modül %s mm'], ...
                b.t.z1, b.t.z2, comma(sprintf('%.2f', b.s1.mn)), b.t.zs, b.t.zp, b.t.zr, b.t.N, ...
                comma(sprintf('%.2f', b.s2.m))));
            tc.verifyEqual([d.offset, d.ratio], [b.s1.g.a, b.t.i]);
            verifySays(tc, gbd.arch.m1.describe(b, 'en').name, {'M1', 'offset', 'helical', 'stage', ...
                'planet'});
            [~, rows] = gbd.report.summaryText(res, 'tr');
            T = gbd.ui.str('tr');
            tc.verifyEqual(rows(1:10, 1)', {T.sum_architecture, T.sum_teeth, T.sum_modules, ...
                T.sum_offset, T.sum_mass, T.mass_search, T.sum_safety, T.sum_safety_full, T.sum_shaft_safety, ...
                T.sum_per_group});
            tc.verifyEqual(rows(1:5, 2)', {[d.name ' · ' gbd.arch.labelWord('M1', 'tr')], d.teeth, d.modules, ...
                comma(sprintf('%.2f mm', b.s1.g.a)), comma(sprintf('%.2f kg', gbd.arch.massOf(b)))});
            tc.verifyEqual(rows{7, 2}, sprintf(T.sum_safety_value, comma(sprintf('%.2f', minSH(b))), ...
                comma(sprintf('%.2f', minSF(b)))));
            % the same factors with the design torque for the whole life (Z_NT = Y_NT = 0.85),
            % by hand from the stresses of the trace: the flank of the sun-planet mesh
            % 1500·0.85·0.95/(1.0098·1077.74) = 1.1130 and the root of a planet at the sun,
            % whose teeth bend both ways (0.7), 2·500·0.7·0.85/336.78 = 1.7667
            tc.verifyEqual(rows{8, 2}, sprintf(T.sum_safety_full_value, '1,11', '1,77'));
            [name, shaft, value, limit] = lowestShaft(b, res.R.in);
            tc.verifyEqual(rows{9, 2}, sprintf(T.sum_shaft_value, T.(['sum_shaft_' shaft]), name, ...
                comma(sprintf('%.3f', value)), comma(sprintf('%g', limit))));
            tc.verifyEqual(rows(11:end, 1)', {'  N = 3', '  N = 4', '  N = 5'});
            tc.verifyFalse(any(strcmp(rows(:, 1), T.sum_architectures)));     % a forced run
            % the heading names the selected design of each group
            verifySays(tc, T.sum_per_group, {'seçilen', 'tasarım'});
            verifySays(tc, gbd.ui.str('sum_per_group', 'en'), {'selected', 'design'});
            tc.verifyEqual(rows(13, :), {'  N = 5', [gbd.ui.fmt(studyPins().drawn_N(3), 'tr', 'Decimals', 2) ' kg']});
            N5 = arrayfun(@(D) D.t.N == 5, res.R.designs);
            tc.verifyEqual(min(arrayfun(@(D) D.mass.total, res.R.designs(N5))), studyPins().estimate_N(3), 'RelTol', 5e-3);
            [txt, rows] = gbd.report.summaryText(res, 'en');
            verifySays(tc, txt, {3, 'selected', 'design'});
            tc.verifyEqual(rows(13, :), {'  N = 5', [gbd.ui.fmt(studyPins().drawn_N(3), 'en', 'Decimals', 2) ' kg']});
        end

        function testRefusedValueInEnglish(tc)
            % a value the parameter model refuses: the English message says in English
            % what the input takes, from the kind of its definition (a finite real
            % number, a row of them, one of the listed choices), with no Turkish letter;
            % the Turkish one keeps the registry's text
            S = tc.Reg.toStruct(); S.n_prop_rpm = 'fast';
            res = gbd.run(S);
            tc.verifyFalse(res.ok); tc.verifyEmpty(res.trace);
            tc.verifyEqual(res.message_en, 'Invalid value (n_prop_rpm): expected a finite real number.');
            tc.verifyEmpty(regexp(res.message_en, '[ığşçöüİĞŞÇÖÜ]', 'match', 'once'));
            tc.verifyEqual(res.message, 'Geçersiz değer (n_prop_rpm): n_prop_rpm bu değeri alamaz. Beklenen: bir sayı.');
            S = tc.Reg.toStruct(); S.stage1_tooth = 'double_helical';
            res = gbd.run(S);
            verifySays(tc, res.message_en, {'stage', 'helical', 'spur'});
            S = tc.Reg.toStruct(); S.planet_counts = {3, 4};
            res = gbd.run(S);
            tc.verifyEqual(res.message_en, 'Invalid value (planet_counts): expected a row of finite real numbers.');
            S = tc.Reg.toStruct(); S.P_TO_kW = NaN;               % a required number not given
            res = gbd.run(S);
            tc.verifyEqual(res.message_en, 'Invalid value (P_TO_kW): expected a finite real number.');
        end

        function testT56CaseNamesTheShaftAndTheManoeuvre(tc)
            % the T56-A-1 inputs (power, speeds, torque limit, propeller, thrust, MTOW)
            % with a spur first stage, forced to M1: the summary names the shaft safety
            % nearest to its limit, and the notice on the study's fixed assumptions adds
            % that its gyroscopic manoeuvre is a CS 23 rule, as the MTOW of 56,000 kg is
            % above the 8,618 kg of that code. With a 1P moment of the size of its
            % propeller torque (11.5 kN·m), added to the gyroscopic moment as the propeller is
            % above 2.74 m (AMC 23.371(a)), the propeller shaft's n_u is 1.8021 and its fatigue
            % safety n_f 1.5163; the input shaft's fatigue safety n_f = 1.5033 against its
            % minimum of 1.5 is both the lowest of the safeties of layout.shafts and the
            % nearest to its limit, and the row names that one
            S = gbd.lib.studyCase();
            values = {'P_TO_kW', 2580.1; 'P_MC_kW', 2580.1; 'n_out_rpm', 13800; 'n_prop_rpm', 1104; ...
                'T_lim_Nm', 2322; 'prop_blades', 4; 'D_prop_m', 4.115; 'prop_mass_kg', 453.6; ...
                'prop_Ip_kgm2', 203.4; 'stage1_tooth', 'spur'; 'thrust_N', 38477; 'MTOW_kg', 56000};
            for j = 1:size(values, 1)
                S.(values{j, 1}) = values{j, 2};
            end
            S.M_1P_Nm = 2000 * 2322 * 12.5 / exampleInputs().T_prop;
            S.mission_F_N = [0.9 0.15 0.1] * 38477;
            res = gbd.run(S);
            tc.assertTrue(res.ok, res.message_en);
            e = entryOf(res.trace, 'layout.shafts');
            q = {e.checks.quantity};
            value = @(id) e.checks(strcmp(q, id)).value;
            tc.verifyEqual([value('n_u,prop'), value('n_f,in'), value('n_f,prop')], [1.8021 1.5033 1.5163], ...
                'AbsTol', 5e-5);
            tc.verifyEqual(min([e.checks.value]), value('n_f,in'));              % the lowest value
            [~, k] = min([e.checks.value] ./ [e.checks.limit]);                 % nearest to its limit
            tc.verifyEqual(q{k}, 'n_f,in');
            [name, shaft] = lowestShaft(res.R.best, res.R.in);                  % from the design itself
            tc.verifyEqual(q{k}, [name ',' shaft]);
            for lang = {'tr', 'en'}
                L = lang{1};
                T = gbd.ui.str(L);
                [~, rows] = gbd.report.summaryText(res, L);
                row = rows(strcmp(rows(:, 1), T.sum_shaft_safety), 2);
                tc.verifyEqual(row, {sprintf(T.sum_shaft_value, T.sum_shaft_in, 'n_f', ...
                    gbd.ui.fmt(value('n_f,in'), L, 'Decimals', 3), gbd.ui.fmt(1.5, L))}, L);
                tc.verifyTrue(gbd.lib.differsFromStudy(res.params, res.arch), L);
                tc.verifyTrue(endsWith(gbd.lib.dataNotice(res, L), sprintf(T.note_study_mtow, gbd.ui.fmt(56000, L))), L);
            end
            % the shaft safety has three decimals, so a value just above its limit does
            % not read as the limit (1,004 against 1 would read 1,00 with two)
            [~, rows] = gbd.report.summaryText(res, 'tr');
            tc.verifySubstring(rows{strcmp(rows(:, 1), gbd.ui.str('sum_shaft_safety', 'tr')), 2}, '1,503');
            [~, rows] = gbd.report.summaryText(res, 'en', 'point');
            tc.verifySubstring(rows{strcmp(rows(:, 1), gbd.ui.str('sum_shaft_safety', 'en')), 2}, '1.503');
            verifySays(tc, gbd.lib.dataNotice(res, 'tr'), {56000, 8618, 'kg', 'CS 23', 'yalnız', 'geçerli değil'});
            verifySays(tc, gbd.lib.dataNotice(res, 'en'), {56000, 8618, 'kg', 'CS 23', 'only', 'does not hold'});
        end

        function testSummaryOfAnAutoRun(tc)
            % an automatic run of stand-ins (A screened out by its axis, B without a tooth
            % set, C ranked and shown): the heading of the architectures and a line for
            % each, the screened out one with its reason; a stand-in's trace holds no
            % stage entry and its offset is NaN, so the summary has no safety factor and
            % no axis offset
            C = stubCatalog(struct('code', {'A', 'B', 'C'}, 'axis', {'coaxial', 'offset', 'offset'}, ...
                'fail', {'', 'noset', ''}));
            S = gbd.lib.studyCase();
            S.architecture = 'auto';
            res = gbd.run(S, 'Catalog', C);
            tc.assertTrue(res.ok, res.message_en);
            tc.assertEqual(res.arch, 'C');
            for lang = {'tr', 'en'}
                L = lang{1};
                T = gbd.ui.str(L);
                [txt, rows] = gbd.report.summaryText(res, L);
                lines = splitlines(txt);
                tc.verifyEqual(nnz(strcmp(lines, [T.sum_architectures ':'])), 1, L);
                head = find(strcmp(lines, [T.sum_architectures ':']));
                for code = {'A', 'B', 'C'}
                    tc.verifyEqual(nnz(startsWith(lines(head + 1:end), ['  ' code{1} ': '])), 1, [L ' ' code{1}]);
                end
                c = res.candidates;
                tc.verifySubstring(lines{startsWith(lines, '  A: ')}, c(1).(['reason_' L]), L);
                tc.verifySubstring(lines{startsWith(lines, '  B: ')}, c(2).(['reason_' L]), L);
                tc.verifySubstring(lines{startsWith(lines, '  C: ')}, gbd.ui.fmt(50, L, 'Decimals', 2), L);
                tc.verifyEqual(rows(1:5, 1)', {T.sum_architecture, T.sum_teeth, T.sum_modules, ...
                    T.mass_search, T.sum_per_group}, L);
                tc.verifyEqual(rows{1, 2}, [C(3).describe(res.R.best, L).name ' · ' ...
                    T.arch_label_experimental], L);
                tc.verifyFalse(contains(txt, T.sum_safety), L);
                tc.verifyFalse(contains(txt, T.sum_offset), L);
            end
        end

        function testPlanetCountWithoutDesignWithinTheLimits(tc)
            % a planet count with valid designs, none of them within the limits, beside
            % counts that have some. No input of the study was found that leaves one count
            % so, therefore the designs of the study with N = 3 get a pitch line speed
            % limit below their speeds; the selection and its entry are made of them by the
            % functions of the run
            res = tc.Study;
            D = res.R.designs;
            group = arrayfun(@(d) find(d.t.N == [3 4 5]), D);
            for j = find(group == 1)
                D(j).key.v_max = [10 10];
            end
            lim = struct('offset_min', NaN);
            sel = gbd.arch.select.apply(D, group, 3, lim, 'label_lightest_plv');
            res.R.best_N = sel.best_N;
            tc.assertEmpty(res.R.best_N{1});
            tc.assertGreaterThan(res.R.n_designs(1), 0);
            searched = res.R.best.key;                          % before its shafts were sized
            searched.mass = res.R.sized.mass_from;
            tc.verifyEqual(sel.best.key, searched);             % the design of the study has N = 5
            % its valid designs are all above the limit: the group says so, not that it
            % has no design or no tooth set
            [~, rows] = gbd.report.summaryText(res, 'tr');
            verifySays(tc, strjoin(rows(strcmp(rows(:, 1), '  N = 3'), 2), ' '), {'sınır', 'tasarım', 'dışında'});
            [~, rows] = gbd.report.summaryText(res, 'en');
            verifySays(tc, strjoin(rows(strcmp(rows(:, 1), '  N = 3'), 2), ' '), {'outside', 'design', 'limit'});
            % the notes of the selection name that value as the trace shows it: a dash
            k = find(strcmp({res.trace.id}, 'select'));
            e = res.trace(k);
            tc.verifyFalse(contains([e.note_tr e.note_en], 'NaN'));
            tc.verifySubstring(e.note_tr, 'tire (—)');
            tc.verifySubstring(e.note_en, 'a dash (—)');
            e = gbd.arch.entries.select('select', gbd.arch.entries.texts(e.title_tr, e.title_en, e.formula_tex, ...
                e.reference_tr, e.reference_en, e.note_tr, e.note_en), 'the study', D, group, ...
                {'N=3', 'N=4', 'N=5'}, lim, sel, cell(0, 3), res.R.in);
            tc.verifySubstring(gbd.report.entryHtml(e, k, 'tr', []), ...
                ['<td>' gbd.ui.prose('m_total,N=3', 'html') '</td><td class="num">—</td>']);
        end

        function testGearSteelGradeSetsBothFatigueLimits(tc)
            % each gear steel choice is a grade of ISO 6336-5 with its own contact and
            % bending fatigue limits: carb_1500 MQ (1,500 and 500 MPa, those of
            % rgb_inputs), carb_1300 ML (1,300 and 312 MPa). With carb_1300 the study
            % takes a first stage of 29/100 teeth and 2.25 mm, whose pinion has by hand
            % S_F,1 = 2·312·0.9016/369.05 = 1.524 over the mission
            S = tc.Reg.toStruct();
            in = gbd.arch.baseInputs(S);
            tc.verifyEqual([in.f.sHlim1, in.f.sHlim2, in.f.sFlim1, in.f.sFlim2], [1500 1500 500 500]);
            S.gear_steel = 'carb_1300';
            in = gbd.arch.baseInputs(S);
            tc.verifyEqual([in.f.sHlim1, in.f.sHlim2, in.f.sFlim1, in.f.sFlim2], [1300 1300 312 312]);
            res = gbd.run(S);
            tc.assertTrue(res.ok, res.message_en);
            e = entryOf(res.trace, 'stage1');
            tc.verifyEqual(valueOf(e.outputs, 'S_F,1'), 2 * 312 * 0.90159 / 369.0507, 'AbsTol', 0.001);
            tc.verifyEqual(valueOf(e.inputs, 'σ_Flim'), 312);
            % the names of the choices give the grade and both limits
            verifySays(tc, gbd.ui.str('choice_gear_steel_carb_1300', 'tr'), {1300, 312, 'MPa', 'çelik'});
            verifySays(tc, gbd.ui.str('choice_gear_steel_carb_1300', 'en'), {1300, 312, 'MPa', 'steel'});
            verifySays(tc, gbd.ui.str('choice_gear_steel_carb_1500', 'tr'), {1500, 500, 'MPa', 'çelik'});
            verifySays(tc, gbd.ui.str('choice_gear_steel_carb_1500', 'en'), {1500, 500, 'MPa', 'steel'});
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

function [name, shaft, value, limit] = lowestShaft(b, in)
% The shaft safety of design b nearest to its limit (n_f >= nf_min, n_y >= 1,
% n_u >= 1 on the input, intermediate and propeller shafts), from the design itself.
shafts = {'in', b.inp.sh; 'mid', b.mid.sh; 'prop', b.prop.sh};
rows = cell(0, 4);
for j = 1:3
    [code, sh] = shafts{j, :};
    rows = [rows; {'n_f', code, sh.n_f, in.nf_min; 'n_y', code, sh.n_yield, 1; 'n_u', code, sh.n_ult, 1}]; %#ok<AGROW>
end
[~, k] = min(cell2mat(rows(:, 3)) ./ cell2mat(rows(:, 4)));
[name, shaft, value, limit] = rows{k, :};
end

function s = labelOf(id, lang)
% The label of input id in lang (gbd.params.definitions).
defs = gbd.params.definitions();
s = defs(strcmp({defs.id}, id)).(['label_' lang]);
end
