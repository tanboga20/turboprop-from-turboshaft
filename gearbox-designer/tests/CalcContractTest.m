classdef CalcContractTest < matlab.unittest.TestCase
%CALCCONTRACTTEST The calculator contract: the constructors of results, checks and
%   warnings (gbd.calc.row, check, warn), the default inputs of a page definition
%   (gbd.calc.defaults) and the validators every calculator test calls
%   (gbd.calc.validateSpec, gbd.calc.validateOut), run on the stand-in calculator
%   stubcalc: its definition passes, each kind of fault is named, and its compute never
%   throws on user input.

    methods (Test)
        function testConstructorsGiveTheContractFields(tc)
            r = gbd.calc.row('T', {'Tork', 'Torque'}, 'T', 5617.2, 'N·m', {'T = 9549 P/n', 'T = 9549 P/n'}, 'Shigley, bölüm 3');
            tc.verifyEqual(fieldnames(r)', {'id','label_tr','label_en','symbol','value','unit','method_tr','method_en','source'});
            tc.verifyEqual({r.label_tr, r.label_en, r.method_en, r.source}, {'Tork', 'Torque', 'T = 9549 P/n', 'Shigley, bölüm 3'});
            tc.verifyEqual(r.value, 5617.2);
            c = gbd.calc.check('c', {'a','b'}, 'pass', 1, 2, '–', {'',''});
            tc.verifyEqual(fieldnames(c)', ...
                {'id','label_tr','label_en','state','value','limit','unit','reason_tr','reason_en'});
            tc.verifyEqual({c.label_en, c.state, c.value, c.limit}, {'b', 'pass', 1, 2});
            w = gbd.calc.warn('w', 'd_mm', 'warning', {'a','b'}, {'c','d'});
            tc.verifyEqual(fieldnames(w)', {'code','field','severity','msg_tr','msg_en','action_tr','action_en'});
            tc.verifyEqual({w.field, w.msg_en, w.action_tr}, {'d_mm', 'b', 'c'});
            tc.verifyError(@() gbd.calc.check('c', {'a','b'}, 'ok', 1, 2, '', {'',''}), 'gbd:calc:state');
            tc.verifyError(@() gbd.calc.check('c', {'a','b'}, 'not_evaluated', NaN, 2, '', {'',''}), 'gbd:calc:reason');
            tc.verifyError(@() gbd.calc.check('c', {'a','b'}, 'not_evaluated', NaN, 2, '', {'neden',''}), 'gbd:calc:reason');
            % NaN value and limit are allowed; a check that is evaluated needs no reason
            c = gbd.calc.check('c', {'a','b'}, 'not_evaluated', NaN, NaN, '', {'neden', 'reason'});
            tc.verifyTrue(isnan(c.value) && isnan(c.limit));
            % without arguments: empty, with the fields, to start a list
            tc.verifySize(gbd.calc.row(), [0 0]);
            tc.verifyEqual(fieldnames(gbd.calc.row())', fieldnames(r)');
            tc.verifySize(gbd.calc.warn(), [0 0]);
            tc.verifyEqual(fieldnames(gbd.calc.warn())', fieldnames(w)');
            tc.verifySize(gbd.calc.check(), [0 0]);
            tc.verifyEqual(fieldnames(gbd.calc.check())', fieldnames(c)');
        end

        function testValidateSpecAcceptsTheStub(tc)
            S = stubcalc.spec();
            tc.verifyWarningFree(@() gbd.calc.validateSpec(S));
            % no design to take from is allowed too
            S.fromDesign = [];
            tc.verifyWarningFree(@() gbd.calc.validateSpec(S));
            % a choice may have no symbol (the choice and input symbol sweep), a number may not
            k = @(id) find(strcmp({S.inputs.id}, id));
            T = S; T.inputs(k('gear_steel')).symbol = '';
            tc.verifyWarningFree(@() gbd.calc.validateSpec(T));
            T = S; T.inputs(k('d_mm')).symbol = '';
            tc.verifyError(@() gbd.calc.validateSpec(T), 'gbd:calc:spec');
        end

        function testChoicesWithoutMeaninglessSymbols(tc)
            % a choice that stands for no quantity has no symbol and no unit: no arrow,
            % circle, letter or class name of the code as its symbol
            none = {'bearing', {'brg_mode', 'brg_type'}; 'shaft', {'shaft_model', 'shaft_method'}; ...
                'plainbearing', {'pb_material'}; 'shafthub', {'joint', 'spline_root', 'key_form', ...
                'fit_hole', 'fit_shaft'}; 'gearpair', {'pair_type', 'root_method'}};
            for j = 1:size(none, 1)
                S = feval(['gbd.calc.' none{j, 1} '.spec']);
                for id = none{j, 2}
                    d = S.inputs(strcmp({S.inputs.id}, id{1}));
                    tc.assertNumElements(d, 1, id{1});
                    tc.verifyEqual({d.type, d.symbol, d.unit}, {'choice', '', ''}, id{1});
                end
            end
        end

        function testValidateSpecNamesWhatIsWrong(tc)
            % each fault raises gbd:calc:spec with a message that names the input (or
            % the part) and the field
            S = stubcalc.spec();
            k = @(id) find(strcmp({S.inputs.id}, id));
            bad = {};
            T = S; T.inputs(k('d_mm')).symbol = 'd_mm';
            bad(end + 1, :) = {T, {'d_mm', 'symbol'}};
            T = S; T.inputs(k('n_rpm')).label_en = 'Shaft_speed';
            bad(end + 1, :) = {T, {'n_rpm', 'label_en'}};
            T = S; T.inputs(k('gear_steel')).choices{end + 1} = 'no_such_steel';
            bad(end + 1, :) = {T, {'gear_steel', 'choices', 'choice_gear_steel_no_such_steel'}};
            T = S; T.inputs(k('P_kW')).default = 6000;
            bad(end + 1, :) = {T, {'P_kW', 'default', 'above hi'}};
            T = S; T.inputs(k('P_kW')).default = 0.01;
            bad(end + 1, :) = {T, {'P_kW', 'default', 'below lo'}};
            T = S; T.inputs(k('d_mm')).default = []; T.inputs(k('d_mm')).lo = 600;
            bad(end + 1, :) = {T, {'d_mm', 'lo', 'above hi'}};
            T = S; T.inputs(k('d_mm')).id = '2d';
            bad(end + 1, :) = {T, {'Input 3', 'id', 'MATLAB name'}};
            T = S; T.inputs(k('gear_steel')).default = 'carb_9999';
            bad(end + 1, :) = {T, {'gear_steel', 'default', 'one of its values'}};
            T = S; t = T.inputs(k('spectrum')).default;
            t.Properties.VariableUnits = {};
            T.inputs(k('spectrum')).default = t;
            bad(end + 1, :) = {T, {'spectrum', 'VariableUnits'}};
            T = S; T.panels.formulas_tr{1} = '$T = 9549.297\,\frac{P}{n}$';
            bad(end + 1, :) = {T, {'formulas_tr', 'without $'}};
            T = S; T.coverage(1).state = 'full';
            bad(end + 1, :) = {T, {'coverage(1)', 'state'}};
            T = S; T.notes = 'a part of no meaning';
            bad(end + 1, :) = {T, {'notes'}};
            T = S; t = T.inputs(k('spectrum')).default;
            t = rmprop(t, 'label_en');
            T.inputs(k('spectrum')).default = t;
            bad(end + 1, :) = {T, {'spectrum', 'label_en'}};
            T = S; T.panels.formulas_en(end) = [];
            bad(end + 1, :) = {T, {'formulas_tr', 'formulas_en'}};
            T = S; T.coverage(2).reason_tr = '';
            bad(end + 1, :) = {T, {'coverage', 'reason_tr'}};
            T = S; T.inputs(k('n_rpm')).id = 'P_kW';
            bad(end + 1, :) = {T, {'P_kW', 'id'}};
            T = S; T.inputs(k('d_mm')).type = 'text';
            bad(end + 1, :) = {T, {'d_mm', 'type'}};
            T = S; T.inputs(k('d_mm')).section_en = '';
            bad(end + 1, :) = {T, {'d_mm', 'section_en'}};
            T = S; T.panels.howto_tr = {};
            bad(end + 1, :) = {T, {'panels', 'howto_tr'}};
            T = S; T.fromDesign = 'stubcalc.fromDesign';
            bad(end + 1, :) = {T, {'fromDesign'}};
            T = rmfield(S, 'coverage');
            bad(end + 1, :) = {T, {'coverage'}};
            for j = 1:size(bad, 1)
                err = verifyThrows(tc, @() gbd.calc.validateSpec(bad{j, 1}), 'gbd:calc:spec');
                for word = bad{j, 2}
                    tc.verifySubstring(err, word{1}, strjoin(bad{j, 2}, ' '));
                end
            end
        end

        function testValidateOutAcceptsTheStub(tc)
            % every output of the stub passes, with the default inputs and with broken ones
            S = stubcalc.spec();
            in = gbd.calc.defaults(S);
            changes = {{}, {'d_mm', []}, {'d_mm', 20}, {'n_rpm', -5}, {'P_kW', NaN}, ...
                {'gear_steel', ''}, {'spectrum', in.spectrum([], :)}, {'spectrum', shares(in.spectrum, [50; 40])}};
            for j = 1:numel(changes)
                x = in;
                if ~isempty(changes{j})
                    x.(changes{j}{1}) = changes{j}{2};
                end
                out = stubcalc.compute(x);
                tc.verifyWarningFree(@() gbd.calc.validateOut(out, S), sprintf('change %d', j));
                tc.verifyWarningFree(@() gbd.calc.validateOut(out), sprintf('change %d', j));
            end
            % the defaults pass the checks; a thin shaft and shares that do not add up do not
            out = stubcalc.compute(in);
            tc.verifyEqual(out.headline.state, 'pass');
            tc.verifyEqual(out.rows(1).value, 9549.297 * 1000 / 1700, 'RelTol', 1e-12);
            x = in;
            x.d_mm = 20;
            tc.verifyEqual(stubcalc.compute(x).headline.state, 'finding');
            x = in;
            x.spectrum = shares(in.spectrum, [50; 40]);
            out = stubcalc.compute(x);
            tc.verifyEqual(out.checks(strcmp({out.checks.id}, 'spectrum_sum')).state, 'finding');
        end

        function testValidateOutRejects(tc)
            % each fault raises gbd:calc:out with a message that names the part and the
            % field (the words below come from that rule's message only)
            S = stubcalc.spec();
            good = stubcalc.compute(gbd.calc.defaults(S));
            bad = {};
            out = good; out.checks(1).state = 'not_evaluated'; out.checks(1).reason_en = '';
            bad(end + 1, :) = {out, {'checks(1)', 'reason_en'}};
            out = good; out.checks(1).state = 'ok';
            bad(end + 1, :) = {out, {'checks(1)', 'state must be'}};
            out = good; out.warnings = gbd.calc.warn('w', 'd_mm', 'severe', {'a', 'b'}, {'c', 'd'});
            bad(end + 1, :) = {out, {'warnings(1)', 'severity'}};
            out = good; out.warnings = gbd.calc.warn('w', 'd_mm', 'warning', {'a', 'b'}, {'c', ''});
            bad(end + 1, :) = {out, {'warnings(1)', 'action_en'}};
            out = good; out.headline.value = NaN;
            bad(end + 1, :) = {out, {'headline.value', 'not NaN'}};
            out = good; out.headline.value = Inf;
            bad(end + 1, :) = {out, {'headline.value', 'infinite'}};
            out = good; out.checks(1).value = Inf;
            bad(end + 1, :) = {out, {'checks(1)', 'infinite', 'not evaluated'}};
            out = good; out.zero_load = 0;
            bad(end + 1, :) = {out, {'zero_load', 'true or false'}};
            out = rmfield(good, 'zero_load');
            bad(end + 1, :) = {out, {'zero_load'}};
            out = good; out.headline.state = 'passed';
            bad(end + 1, :) = {out, {'headline.state', 'not_evaluated'}};
            out = good; out.summary_en = '';
            bad(end + 1, :) = {out, {'summary_en'}};
            out = good; out.rows(1).source = '';
            bad(end + 1, :) = {out, {'rows(1)', 'source'}};
            out = good; out.rows(1).label_tr = 'Tork_değeri';
            bad(end + 1, :) = {out, {'rows(1)', 'underscore'}};
            out = good; out.checks(2).id = out.checks(1).id;
            bad(end + 1, :) = {out, {'checks(2)', 'twice'}};
            out = good; out.figures = {'tau'};
            bad(end + 1, :) = {out, {'figures'}};
            out = rmfield(good, 'figures');
            bad(end + 1, :) = {out, {'figures'}};
            out = good; out.headline = rmfield(out.headline, 'unit');
            bad(end + 1, :) = {out, {'headline', 'unit', 'missing'}};
            out = good; out.rows = rmfield(out.rows, 'method_en');
            bad(end + 1, :) = {out, {'rows', 'method_en', 'missing'}};
            out = good; out.checks = rmfield(out.checks, 'limit');
            bad(end + 1, :) = {out, {'checks', 'limit', 'missing'}};
            out = good; out.warnings = rmfield(out.warnings, 'action_tr');
            bad(end + 1, :) = {out, {'warnings', 'action_tr', 'missing'}};
            out = good; out.headline.value = '119,65';
            bad(end + 1, :) = {out, {'headline.value', 'real number'}};
            out = good; out.headline.value = [119.65 120];
            bad(end + 1, :) = {out, {'headline.value', 'real number'}};
            out = good; out.headline.unit = 1;
            bad(end + 1, :) = {out, {'headline.unit'}};
            out = good; out.rows(1).symbol = '';
            bad(end + 1, :) = {out, {'rows(1)', 'symbol'}};
            out = good; out.rows(1).label_en = '';
            bad(end + 1, :) = {out, {'rows(1)', 'label_en', 'filled'}};
            out = good; out.checks(1).label_en = 'Torsional_stress';
            bad(end + 1, :) = {out, {'checks(1)', 'without underscore'}};
            out = good; out.checks(1).label_tr = '';
            bad(end + 1, :) = {out, {'checks(1)', 'label_tr'}};
            out = good; out.headline.label_en = 'Equivalent_stress';
            bad(end + 1, :) = {out, {'headline.label_tr', 'without underscore'}};
            out = good; out.headline.label_tr = '';
            bad(end + 1, :) = {out, {'headline.label_tr', 'filled'}};
            out = good; out.warnings(1).field = 5;
            bad(end + 1, :) = {out, {'warnings(1)', 'input id'}};
            % a headline that passes: no check with a finding, no warning of severity error
            out = good; out.checks(2).state = 'finding';
            bad(end + 1, :) = {out, {'headline.state', 'passes'}};
            out = good; out.warnings(1).severity = 'error';
            bad(end + 1, :) = {out, {'headline.state', 'passes'}};
            for j = 1:size(bad, 1)
                err = verifyThrows(tc, @() gbd.calc.validateOut(bad{j, 1}, S), 'gbd:calc:out');
                for word = bad{j, 2}
                    tc.verifySubstring(err, word{1}, sprintf('case %d: %s', j, strjoin(bad{j, 2}, ' ')));
                end
            end
            % a check that is not evaluated states its own reason: the headline may pass
            out = good;
            out.checks(2).state = 'not_evaluated';
            out.checks(2).reason_tr = 'Neden.';
            out.checks(2).reason_en = 'Why.';
            tc.verifyWarningFree(@() gbd.calc.validateOut(out, S));
            % a finding or an error is allowed when the headline does not pass
            out = good;
            out.headline.state = 'finding';
            out.checks(2).state = 'finding';
            out.warnings(1).severity = 'error';
            tc.verifyWarningFree(@() gbd.calc.validateOut(out, S));
            % a field that is no input of the page fails only when the page is given
            out = good;
            out.warnings = gbd.calc.warn('w', 'diameter', 'warning', {'a', 'b'}, {'c', 'd'});
            err = verifyThrows(tc, @() gbd.calc.validateOut(out, S), 'gbd:calc:out');
            tc.verifySubstring(err, 'diameter');
            tc.verifyWarningFree(@() gbd.calc.validateOut(out));
            out.warnings.field = '';
            tc.verifyWarningFree(@() gbd.calc.validateOut(out, S));
            % a headline that is not evaluated, or a finding, may have no value
            for state = {'finding', 'not_evaluated'}
                out = good;
                out.headline.value = NaN;
                out.headline.state = state{1};
                tc.verifyWarningFree(@() gbd.calc.validateOut(out, S), state{1});
            end
        end

        function testComputeNeverThrowsOnUserInput(tc)
            S = stubcalc.spec();
            for id = {'P_kW', 'n_rpm', 'd_mm'}
                for bad = {[], NaN, -1, 1e9}
                    in = gbd.calc.defaults(S); in.(id{1}) = bad{1};
                    out = stubcalc.compute(in);                                    % never throws
                    gbd.calc.validateOut(out, S);
                    w = out.warnings(strcmp({out.warnings.field}, id{1}));
                    tc.verifyNotEmpty(w, id{1});
                    tc.verifyTrue(all(~cellfun(@isempty, {w.action_tr})), id{1});
                    tc.verifyTrue(any(strcmp({out.checks.state}, 'not_evaluated')), id{1});
                    tc.verifyNotEqual(out.headline.state, 'pass', id{1});
                end
            end
            % the action gives the direction and the range; a speed of zero or less is an error
            in = gbd.calc.defaults(S);
            in.d_mm = 2;
            w = stubcalc.compute(in).warnings;
            w = w(strcmp({w.field}, 'd_mm'));
            tc.assertNumElements(w, 1);
            tc.verifySubstring(w(1).action_tr, 'Artırın');
            tc.verifySubstring(w(1).action_tr, '5 – 500 mm');
            tc.verifySubstring(w(1).action_en, 'Increase');
            in = gbd.calc.defaults(S);
            in.n_rpm = 0;
            w = stubcalc.compute(in).warnings;
            w = w(strcmp({w.field}, 'n_rpm'));
            tc.assertNumElements(w, 1);
            tc.verifyEqual(w(1).severity, 'error');
            tc.verifySubstring(w(1).action_en, '1 – 30,000 rpm');
        end

        function testDefaultsOfTheSpec(tc)
            S = stubcalc.spec();
            in = gbd.calc.defaults(S);
            tc.verifyEqual(fieldnames(in)', {S.inputs.id});
            for d = S.inputs
                tc.verifyEqual(in.(d.id), d.default, d.id);
            end
            tc.verifyClass(in.spectrum, 'table');
            tc.verifyEqual(in.spectrum.Properties.VariableUnits, {'%', '%'});
            tc.verifyEqual(in.gear_steel, 'carb_1500');
            tc.verifyEqual(in.P_kW, 1000);
        end
    end
end

function msg = verifyThrows(tc, f, id)
% The message of the error f raises, verified to have the identifier id; '' when none.
msg = '';
try
    f();
    tc.verifyFail(sprintf('no error %s', id));
catch err
    tc.verifyEqual(err.identifier, id);
    msg = err.message;
end
end

function t = shares(t, s)
% The spectrum t with the time shares s.
t.share_pct = s;
end
