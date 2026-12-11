classdef CalcSharedTest < matlab.unittest.TestCase
%CALCSHAREDTEST The shared helpers of the calculators (gbd.calc.shared): two-language
%   texts with numbers in the format of each language, the input checks with their
%   direction and range, the overall state of a list of checks, a check against a limit,
%   the headline, the oil viscosity fit of ASTM D341, and the common test of a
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
            tc.verifySubstring(w.action_tr, 'artırın');
            tc.verifySubstring(w.action_tr, gbd.ui.fmt(5, 'tr'));
            tc.verifySubstring(w.action_en, 'increase');
            tc.verifySubstring(w.action_en, gbd.ui.fmt(5, 'en'));
            tc.verifySubstring(w.msg_tr, 'Mil çapı');
            tc.verifySubstring(w.msg_en, 'Shaft diameter');
            tc.verifyEqual(bad, {'d_mm'});

            in.d_mm = 600;
            w = gbd.calc.shared.checkInputs(in, S);
            tc.verifyEqual({w.code, w.field}, {'calc_input_high', 'd_mm'});
            tc.verifySubstring(w.action_tr, 'azaltın');
            tc.verifySubstring(w.action_tr, gbd.ui.fmt(500, 'tr'));
            tc.verifySubstring(w.action_en, 'decrease');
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
            tc.verifyEqual({w.action_tr, w.action_en}, {'Mil çapı: bir sayı girin.', 'Shaft diameter: enter a number.'});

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
            tc.verifyEqual(w.action_en, 'Shaft diameter: enter a whole number, for example 6.');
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
            tc.verifySubstring(c.reason_tr, '≥');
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
            tc.verifySubstring(c.reason_tr, '≤');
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
