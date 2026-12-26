classdef CalcSharedTest < matlab.unittest.TestCase
%CALCSHAREDTEST The shared helpers of the calculators (gbd.calc.shared): two-language
%   texts with numbers in the format of each language, the rounded numbers of an advice, the
%   input checks with their direction and range, the overall state of a list of checks, a check against a limit,
%   the headline, the oil viscosity fit of ASTM D341, the oil library, and the common test of a
%   calculator (verifyCalcBasics) on the stand-in calculator.

    methods (Test)
        function testSayFormatsNumbersPerLanguage(tc)
            t = gbd.calc.shared.say('calc_input_low', {'Diş sayısı', 'Tooth count'}, 1703.5);
            tc.verifySubstring(t{1}, '1.703,5');
            tc.verifySubstring(t{2}, '1,703.5');
            tc.verifySubstring(t{1}, 'Diş sayısı');
            tc.verifySubstring(t{2}, 'Tooth count');
            tc.verifySize(t, [1 2]);
        end

        function testAdvisedRoundsToTheSafeSide(tc)
            % three digits, up for a value to reach, down for one to stay below; a round
            % number is not moved, whatever binary leaves of it
            advised = @(x, way) gbd.calc.shared.advised(x, way);
            tc.verifyEqual(advised(135.93, 'up'), {'136', '136'});
            tc.verifyEqual(advised(63157, 'up'), {'63.200', '63,200'});
            tc.verifyEqual(advised(1989.4, 'down'), {'1.980', '1,980'});
            tc.verifyEqual(advised(0.29811, 'up'), {'0,299', '0.299'});
            tc.verifyEqual(advised(3.1855, 'up'), {'3,19', '3.19'});
            for x = [0.07 1.13 2.48 136 223 1980 63200]
                for way = {'up', 'down'}
                    [~, y] = advised(x, way{1});
                    tc.verifyEqual(y, x, 'RelTol', 1e-12);
                end
            end
            tc.verifyEqual(advised(0, 'up'), {'0', '0'});
            tc.verifyEqual(advised(NaN, 'up'), {'NaN', 'NaN'});
            tc.verifyEqual(advised(Inf, 'up'), {'∞', '∞'});
        end

        function testSayKeepsAPercentSignWithoutArguments(tc)
            % lone or doubled in the dictionary, the text after it is not lost
            t = gbd.calc.shared.say('mass_src_afdd00');
            tc.verifyThat(t{1}, matlab.unittest.constraints.EndsWithSubstring('ortalama hata %8,6)'));
            tc.verifyThat(t{2}, matlab.unittest.constraints.EndsWithSubstring('average error 8.6 %)'));
            t = gbd.calc.shared.say('maintdoc_fig_pct_axis');
            tc.verifyThat(t{1}, matlab.unittest.constraints.EndsWithSubstring('(%)'));
        end

        function testCheckInputsWarnsWithDirectionAndRange(tc)
            S = stubcalc.spec();
            in = gbd.calc.defaults(S);
            [w, bad] = gbd.calc.shared.checkInputs(in, S);
            tc.verifyEmpty(w);
            tc.verifyEmpty(bad);

            in.d_mm = [];
            [w, bad] = gbd.calc.shared.checkInputs(in, S);
            tc.verifyEqual({w.code}, {'calc_input_missing'});
            tc.verifyEqual({w.field}, {'d_mm'});
            tc.verifyEqual({w.severity}, {'warning'});
            tc.verifyEqual(bad, {'d_mm'});

            in.d_mm = 1;
            [w, bad] = gbd.calc.shared.checkInputs(in, S);
            tc.verifyEqual({w.code, w.field, w.severity}, {'calc_input_low', 'd_mm', 'warning'});
            tc.verifySubstring(w.action_tr, 'artır');
            tc.verifySubstring(w.action_tr, gbd.ui.fmt(5, 'tr'));
            tc.verifySubstring(w.action_en, 'Raise');
            tc.verifySubstring(w.action_en, gbd.ui.fmt(5, 'en'));
            tc.verifySubstring(w.msg_tr, 'Mil çapı');
            tc.verifySubstring(w.msg_en, 'Shaft diameter');
            tc.verifyEqual(bad, {'d_mm'});

            in.d_mm = 600;
            w = gbd.calc.shared.checkInputs(in, S);
            tc.verifyEqual({w.code, w.field}, {'calc_input_high', 'd_mm'});
            tc.verifySubstring(w.action_tr, 'azalt');
            tc.verifySubstring(w.action_tr, gbd.ui.fmt(500, 'tr'));
            tc.verifySubstring(w.action_en, 'Reduce');
            tc.verifySubstring(w.action_en, gbd.ui.fmt(500, 'en'));

            for x = {NaN, Inf, 'abc'}
                in.d_mm = x{1};
                w = gbd.calc.shared.checkInputs(in, S);
                tc.verifyEqual({w.code, w.field}, {'calc_input_missing', 'd_mm'});
                tc.verifyNotEmpty(w.action_tr);
                tc.verifyNotEmpty(w.action_en);
            end

            % only the ids given are checked
            [w, bad] = gbd.calc.shared.checkInputs(in, S, {'P_kW'});
            tc.verifyEmpty(w);
            tc.verifyEmpty(bad);

            % an optional input (default []) left empty gives no warning; out of its range it does
            S2 = S;
            S2.inputs(end + 1) = S.inputs(strcmp({S.inputs.id}, 'd_mm'));
            S2.inputs(end).id = 'di_mm';
            S2.inputs(end).default = [];
            S2.inputs(end).lo = 0;
            in2 = gbd.calc.defaults(S2);
            tc.verifyEmpty(gbd.calc.shared.checkInputs(in2, S2));
            in2.di_mm = -1;
            w = gbd.calc.shared.checkInputs(in2, S2);
            tc.verifyEqual({w.code, w.field}, {'calc_input_low', 'di_mm'});

            % a missing number states its range: both bounds, the one bound it has, or none
            in = gbd.calc.defaults(S);
            in.d_mm = NaN;
            w = gbd.calc.shared.checkInputs(in, S);
            tc.verifySubstring(w.action_tr, [gbd.ui.fmt(5, 'tr') ' ile ' gbd.ui.fmt(500, 'tr')]);
            tc.verifySubstring(w.action_en, ['between ' gbd.ui.fmt(5, 'en') ' and ' gbd.ui.fmt(500, 'en')]);
            S3 = S;
            k = strcmp({S.inputs.id}, 'd_mm');
            S3.inputs(k).hi = [];
            w = gbd.calc.shared.checkInputs(in, S3);
            tc.verifySubstring(w.action_tr, ['en az ' gbd.ui.fmt(5, 'tr')]);
            tc.verifySubstring(w.action_en, ['at least ' gbd.ui.fmt(5, 'en')]);
            S3 = S;
            S3.inputs(k).lo = [];
            w = gbd.calc.shared.checkInputs(in, S3);
            tc.verifySubstring(w.action_tr, ['en çok ' gbd.ui.fmt(500, 'tr')]);
            tc.verifySubstring(w.action_en, ['at most ' gbd.ui.fmt(500, 'en')]);
            S3.inputs(k).hi = [];
            w = gbd.calc.shared.checkInputs(in, S3);
            tc.verifyEqual({w.action_tr, w.action_en}, {'“Mil çapı” için bir sayı gir.', 'Enter a number for “Shaft diameter”.'});

            % a choice outside its list is an error; a table with a NaN cell a warning
            in = gbd.calc.defaults(S);
            in.gear_steel = 'unobtainium';
            w = gbd.calc.shared.checkInputs(in, S);
            tc.verifyEqual({w.code, w.field, w.severity}, {'calc_input_choice', 'gear_steel', 'error'});
            in = gbd.calc.defaults(S);
            in.spectrum.share_pct(2) = NaN;
            [w, bad] = gbd.calc.shared.checkInputs(in, S);
            tc.verifyEqual({w.code, w.field, w.severity}, {'calc_input_table', 'spectrum', 'warning'});
            tc.verifyEqual(bad, {'spectrum'});
            in.spectrum.share_pct(2) = -5;
            tc.verifyEqual({gbd.calc.shared.checkInputs(in, S).code}, {'calc_input_table'});
            in.spectrum = in.spectrum([], :);
            tc.verifyEqual({gbd.calc.shared.checkInputs(in, S).code}, {'calc_input_table'});

            % each warning passes the contract and names an input of the page
            in = gbd.calc.defaults(S);
            in.d_mm = [];
            in.n_rpm = 1e6;
            in.gear_steel = 'x';
            [w, bad] = gbd.calc.shared.checkInputs(in, S);
            tc.verifyEqual(bad, {'n_rpm', 'd_mm', 'gear_steel'});
            out = struct('headline', struct('label_tr', 'a', 'label_en', 'b', 'value', NaN, 'unit', '', ...
                'state', 'not_evaluated'), 'summary_tr', 'a', 'summary_en', 'b', 'rows', gbd.calc.row(), ...
                'checks', gbd.calc.check(), 'warnings', w, 'figures', {{}}, 'zero_load', false);
            tc.verifyWarningFree(@() gbd.calc.validateOut(out, S));
        end

        function testCheckInputsRejectsAFractionOfAWholeNumber(tc)
            % an input marked whole (integer true) takes whole values only: a fraction is an
            % error on its field naming the whole values next to it within its range; a
            % value out of range gets the range warning first
            S = stubcalc.spec();
            [S.inputs.integer] = deal(false);
            k = strcmp({S.inputs.id}, 'd_mm');
            S.inputs(k).integer = true;
            in = gbd.calc.defaults(S);
            [w, bad] = gbd.calc.shared.checkInputs(in, S);
            tc.verifyEmpty(w);
            tc.verifyEmpty(bad);
            in.d_mm = 60.4;
            [w, bad] = gbd.calc.shared.checkInputs(in, S);
            tc.verifyEqual({w.code, w.field, w.severity}, {'calc_input_integer', 'd_mm', 'error'});
            tc.verifyEqual(bad, {'d_mm'});
            tc.verifySubstring(w.msg_tr, 'tam sayı');
            tc.verifySubstring(w.msg_en, 'whole number');
            tc.verifySubstring(w.msg_en, gbd.ui.fmt(60.4, 'en'));
            tc.verifySubstring(w.action_tr, [gbd.ui.fmt(60, 'tr') ' ya da ' gbd.ui.fmt(61, 'tr')]);
            tc.verifySubstring(w.action_en, [gbd.ui.fmt(60, 'en') ' or ' gbd.ui.fmt(61, 'en')]);
            % a whole number written as a decimal is a whole number
            in.d_mm = 60.0;
            tc.verifyEmpty(gbd.calc.shared.checkInputs(in, S));
            % the whole values named stay within the range
            S.inputs(k).lo = 5.2;
            in.d_mm = 5.5;
            w = gbd.calc.shared.checkInputs(in, S);
            tc.verifyEqual(w.code, 'calc_input_integer');
            verifySays(tc, w.action_en, {6, 'diameter', 'input'});
            % out of range: the range warning
            in.d_mm = 600.5;
            tc.verifyEqual(gbd.calc.shared.checkInputs(in, S).code, 'calc_input_high');
            % the page definition: the flag is true only on a number
            gbd.calc.validateSpec(S);
            S.inputs(strcmp({S.inputs.id}, 'gear_steel')).integer = true;
            tc.verifyError(@() gbd.calc.validateSpec(S), 'gbd:calc:spec');
            S.inputs(strcmp({S.inputs.id}, 'gear_steel')).integer = 'yes';
            tc.verifyError(@() gbd.calc.validateSpec(S), 'gbd:calc:spec');
        end

        function testOverallState(tc)
            c = @(state) gbd.calc.check('c', {'a', 'b'}, state, 1, 1, '', {'neden', 'reason'});
            tc.verifyEqual(gbd.calc.shared.overallState({}), 'not_evaluated');
            tc.verifyEqual(gbd.calc.shared.overallState(gbd.calc.check()), 'not_evaluated');
            tc.verifyEqual(gbd.calc.shared.overallState([c('pass'), c('pass')]), 'pass');
            tc.verifyEqual(gbd.calc.shared.overallState([c('pass'), c('not_evaluated')]), 'not_evaluated');
            tc.verifyEqual(gbd.calc.shared.overallState([c('not_evaluated'), c('finding')]), 'finding');
        end

        function testLimitCheck(tc)
            L = {'Güvenlik', 'Safety'};
            why = {'Çap girilmemiş.', 'The diameter is not given.'};
            c = gbd.calc.shared.limitCheck('S', L, 1.3, 1.2, '–', 'min', why);
            tc.verifyEqual({c.id, c.state, c.label_tr, c.label_en, c.unit}, {'S', 'pass', 'Güvenlik', 'Safety', '–'});
            tc.verifyEqual([c.value c.limit], [1.3 1.2]);
            tc.verifySubstring(c.reason_tr, gbd.ui.fmt(1.3, 'tr'));
            tc.verifySubstring(c.reason_tr, gbd.ui.fmt(1.2, 'tr'));
            tc.verifySubstring(c.reason_en, gbd.ui.fmt(1.3, 'en'));
            tc.verifySubstring(c.reason_tr, 'en az');
            c = gbd.calc.shared.limitCheck('S', L, 1.1, 1.2, '–', 'min', why);
            tc.verifyEqual(c.state, 'finding');
            tc.verifySubstring(c.reason_en, gbd.ui.fmt(1.1, 'en'));
            c = gbd.calc.shared.limitCheck('S', L, NaN, 1.2, '–', 'min', why);
            tc.verifyEqual(c.state, 'not_evaluated');
            tc.verifyEqual({c.reason_tr, c.reason_en}, why);
            c = gbd.calc.shared.limitCheck('S', L, [], 1.2, '–', 'min', why);
            tc.verifyEqual(c.state, 'not_evaluated');
            tc.verifyTrue(isnan(c.value));
            c = gbd.calc.shared.limitCheck('s', L, 90, 100, 'MPa', 'max', why);
            tc.verifyEqual(c.state, 'pass');
            tc.verifySubstring(c.reason_tr, 'en çok');
            tc.verifyEqual(gbd.calc.shared.limitCheck('s', L, 110, 100, 'MPa', 'max', why).state, 'finding');
            c = gbd.calc.shared.limitCheck('s', L, 90, [], 'MPa', 'max', why);
            tc.verifyEqual(c.state, 'not_evaluated');
            tc.verifyTrue(isnan(c.limit));
            tc.verifyEqual({c.reason_tr, c.reason_en}, why);
        end

        function testHeadline(tc)
            c = @(state) gbd.calc.check('c', {'a', 'b'}, state, 1, 1, '', {'neden', 'reason'});
            h = gbd.calc.shared.headline({'Güvenlik', 'Safety'}, 1.4, '–', [c('pass'), c('finding')]);
            tc.verifyEqual(fieldnames(h).', {'label_tr', 'label_en', 'value', 'unit', 'state'});
            tc.verifyEqual({h.label_tr, h.label_en, h.value, h.unit, h.state}, {'Güvenlik', 'Safety', 1.4, '–', 'finding'});
            h = gbd.calc.shared.headline({'Güvenlik', 'Safety'}, [], '–', c('not_evaluated'));
            tc.verifyTrue(isnan(h.value));
            tc.verifyEqual(h.state, 'not_evaluated');
            % no load: an infinite safety is kept (the page shows ∞ with its cause) and
            % nothing is judged
            h = gbd.calc.shared.headline({'Güvenlik', 'Safety'}, Inf, '–', c('pass'));
            tc.verifyEqual(h.value, Inf);
            tc.verifyEqual(h.state, 'not_evaluated');
            h = gbd.calc.shared.headline({'Güvenlik', 'Safety'}, Inf, '–', [c('pass'), c('finding')]);
            tc.verifyEqual(h.state, 'finding');
        end

        function testHeadlineNamesTheCheckThatFails(tc)
            % the main result keeps its limit and the headline is red: it says which check
            % fails, with that check's value; a main result beyond its own limit says so itself
            check = @(id, value) gbd.calc.shared.limitCheck(id, {['Mil ' id], ['Shaft ' id]}, value, 100, 'N·m', 'max', {'', ''});
            label = {'Uzaklık', 'Distance'};
            h = gbd.calc.shared.headline(label, 11.66, '–', [check('a', 90), check('b', 250)], {'min', 10});
            tc.verifyEqual(h.value, 11.66);
            tc.verifyEqual(lineOf(h, 'tr'), 'Sağlanmayan kontrol: “Mil b”. 250 N·m çıktı, en çok 100 N·m olabilir.');
            tc.verifyEqual(lineOf(h, 'en'), 'Check not met: “Shaft b”. It is 250 N·m and must be at most 100 N·m.');
            h = gbd.calc.shared.headline(label, 11.66, '–', [check('a', 190), check('b', 250)], {'min', 10});
            tc.verifySubstring(lineOf(h, 'tr'), 'Sağlanmayan 2 kontrolün ilki: “Mil a”. 190 N·m');
            h = gbd.calc.shared.headline(label, 9.4, '–', [check('a', 90), check('b', 250)], {'min', 10});
            tc.verifyFalse(isfield(h, 'line_tr'));
            tc.verifyEqual(lineOf(h, 'tr'), 'Uzaklık: 9,4 (en az 10 olmalı)');
            h = gbd.calc.shared.headline(label, 11.66, '–', check('a', 90), {'min', 10});
            tc.verifyFalse(isfield(h, 'line_tr'));
        end

        function testLimitCheckWithoutLoad(tc)
            % a safety or a life without load is +Inf: kept, not evaluated, with the reason
            % that names the zero load (gbd.ui.notEvaluated); an infinite value that no
            % zero load explains is not evaluated either, its reason the general one
            L = {'Güvenlik', 'Safety'};
            c = gbd.calc.shared.limitCheck('S', L, Inf, 1.2, '–', 'min', {}, true);
            tc.verifyEqual(c.state, 'not_evaluated');
            tc.verifyEqual(c.value, Inf);
            tc.verifyEqual({c.reason_tr, c.reason_en}, gbd.ui.notEvaluated(Inf, 'zero_load'));
            tc.verifyFalse(contains(c.reason_en, 'Inf'));
            c = gbd.calc.shared.limitCheck('p', L, Inf, 100, 'MPa', 'max', {});
            tc.verifyEqual(c.state, 'not_evaluated');
            tc.verifyEqual({c.reason_tr, c.reason_en}, gbd.ui.notEvaluated(Inf));
        end

        function testWaltherFit(tc)
            nu = @(T) gbd.calc.shared.walther(24.2, 4.97, T);
            tc.verifyEqual(nu([40 100]), [24.2 4.97], 'RelTol', 1e-12);
            tc.verifyEqual(nu([60 80 120]), [12.5725 7.5173 3.5378], 'RelTol', 5e-5);   % fit solved by hand
            tc.verifyTrue(isnan(gbd.calc.shared.walther(4, 24.2, 60)));                % nu40 < nu100: invalid
            tc.verifyTrue(all(isnan(gbd.calc.shared.walther(NaN, 4.97, [40 60]))));
            tc.verifyTrue(isnan(gbd.calc.shared.walther(24.2, [], 60)));
            tc.verifyTrue(isnan(gbd.calc.shared.walther(24.2, 0.2, 60)));            % below the range of the fit
            tc.verifySize(nu([40; 60; 80]), [3 1]);
        end

        function testOilProperties(tc)
            % the oil of the T700 example at 132 °C, from a separate Python calculation
            o = struct('nu40', 27.6, 'nu100', 5.1, 'rho15', 1003.5, 'alpha_rho', 7e-4, 'cp', 2000);
            P = gbd.calc.shared.oil(o, 132);
            tc.verifyEqual(fieldnames(P)', {'nu', 'eta', 'rho', 'cp', 'name'});
            tc.verifyEqual([P.nu P.rho P.eta], [2.9696 921.313 2.73593], 'RelTol', 1e-3);
            tc.verifyEqual(P.cp, 2000);
            P = gbd.calc.shared.oil(o, [40; 100]);
            tc.verifyEqual(P.nu, [27.6; 5.1], 'RelTol', 1e-12);
            tc.verifyEqual(P.eta, [27.2119; 4.81334], 'RelTol', 1e-3);
            % the library: ids once, the numbers of each row given back at their temperatures
            T = gbd.calc.shared.oil();
            ids = cellstr(T.id)';
            tc.verifyTrue(all(ismember({'mil23699', 'mil7808'}, ids)));
            tc.verifyEqual(numel(unique(ids)), numel(ids));
            for k = 1:height(T)
                id = ids{k};
                P = gbd.calc.shared.oil(id, [15 40 100]);
                tc.verifyEqual(P.nu(2:3), [T.nu40(k) T.nu100(k)], 'RelTol', 1e-12, id);
                tc.verifyEqual(P.rho(1), T.rho15(k), id);
                tc.verifyEqual(P.eta, P.nu .* P.rho / 1000, 'RelTol', 1e-12, id);
                tc.verifyTrue(all(diff(P.rho) < 0) && all(diff(P.nu) < 0), id);
                tc.verifyEqual(P.name, char(T.name(k)), id);
                tc.verifyEqual(P.cp, T.cp(k), id);
                tc.verifyTrue(T.nu40(k) > T.nu100(k) && T.rho15(k) > 850 && T.rho15(k) < 1100 ...
                    && T.cp(k) > 1500 && T.cp(k) < 2500, id);
                tc.verifyGreaterThan(strlength(strtrim(T.note(k))), 0, id);
            end
            % the oil of the plain bearing calculator, whose data sheet both cite
            P = gbd.calc.shared.oil('mil23699', 15);
            k = strcmp(ids, 'mil23699');
            tc.verifyEqual([T.nu40(k) T.nu100(k) P.rho], [24.2 4.97 974.9]);
            % no value rather than an error: an unknown oil, a temperature without a value
            P = gbd.calc.shared.oil('yok_boyle', [40 100]);
            tc.verifyEqual(P, struct('nu', [NaN NaN], 'eta', [NaN NaN], 'rho', [NaN NaN], 'cp', NaN, 'name', ''));
            tc.verifyTrue(isnan(gbd.calc.shared.oil([], 40).nu));
            P = gbd.calc.shared.oil('mil7808', [NaN Inf -300 40]);
            tc.verifyEqual(isnan(P.rho), [true true true false]);
            tc.verifyEqual(isnan(P.eta), [true true true false]);
            tc.verifyTrue(isnan(gbd.calc.shared.oil('mil7808', []).eta));
        end

        function testPercentSaysNoMoreThanTheTestsBehindIt(tc)
            % whole percent; at the ends only that it is less than 1 or more than 99
            tc.verifyEqual(gbd.calc.shared.percent(0.337), {'34', '34'});
            tc.verifyEqual(gbd.calc.shared.percent(0.002), gbd.calc.shared.say('film_share_low'));
            tc.verifyEqual(gbd.calc.shared.percent(0.998), gbd.calc.shared.say('film_share_high'));
        end

        function testAKeptResultGoesWithItsInputsAndTheLibrary(tc)
            % both stores give what they made once, make it anew for another input, and forget
            % everything when a library file changes while the app is open
            made = containers.Map({'n'}, {0});
            once = {@(key) gbd.calc.shared.remember('test_kept', key, @() counted(made)), ...
                @(key) gbd.calc.shared.known('test_kept', key, @() counted(made))};
            file = fullfile(fileparts(fileparts(which('gbd.lib.readLibrary'))), '..', 'data', 'zz_test_kept.csv');
            tc.addTeardown(@() delete(file));
            for f = once
                f{1}({1, 'a'});
                n = made('n');
                f{1}({1, 'a'});
                tc.verifyEqual(made('n'), n, 'the same inputs again');
                for key = {{1 + eps, 'a'}, {1, 'b'}, {[1 1], 'a'}, {[], 'a'}, {NaN, 'a'}}
                    f{1}(key{1});
                    n = n + 1;
                    tc.verifyEqual(made('n'), n, 'another input');
                end
                f{1}({NaN, 'a'});
                tc.verifyEqual(made('n'), n, 'no number is the same as no number');
                h = fopen(file, 'a');
                fprintf(h, 'id;value\n');
                fclose(h);
                pause(1.2);
                f{1}({NaN, 'a'});
                tc.verifyGreaterThan(made('n'), n, 'a library file has changed');
                pause(5.2);                     % the tables have been read again by now
                gbd.lib.state();
                pause(1.2);
                f{1}({NaN, 'a'});
                n = made('n');
                pause(1.2);
                f{1}({NaN, 'a'});
                tc.verifyEqual(made('n'), n, 'the library has come to rest');
            end
        end

        function testKeptResultsDoNotGrowWithoutEnd(tc)
            made = containers.Map({'n'}, {0});
            [~] = gbd.lib.state();
            for k = 1:9
                gbd.calc.shared.remember('test_few', {k}, @() counted(made));
            end
            gbd.calc.shared.remember('test_few', {9}, @() counted(made));
            tc.verifyEqual(made('n'), 9);
            gbd.calc.shared.remember('test_few', {1}, @() counted(made));   % the ninth has pushed it out
            tc.verifyEqual(made('n'), 10);
            made('n') = 0;
            for k = 1:5001
                gbd.calc.shared.known('test_many', {k}, @() counted(made));
            end
            gbd.calc.shared.known('test_many', {5001}, @() counted(made));
            tc.verifyEqual(made('n'), 5001);
            gbd.calc.shared.known('test_many', {1}, @() counted(made));     % the store has begun anew
            tc.verifyEqual(made('n'), 5002);
        end

        function testCalcBasicsOnTheStub(tc)
            % the common test of every calculator, run on the stand-in (which takes nothing
            % from an empty design)
            S = stubcalc.spec();
            S.fromDesign = [];
            bad = struct('field', {'d_mm', 'n_rpm', 'P_kW'}, 'value', {[], -1, 1e6}, 'set', {[], [], ...
                struct('d_mm', 80)});
            verifyCalcBasics(tc, S, @stubcalc.compute, bad);
        end
    end
end

% ---------------------------------------------------------------- helpers

function s = lineOf(h, lang)
% The line of the headline h as page and report write it.
[~, ~, s] = gbd.ui.resultCause(struct('zero_load', false, 'headline', h), lang);
end

function n = counted(made)
% How often something was made.
n = made('n') + 1;
made('n') = n; %#ok<NASGU>
end
