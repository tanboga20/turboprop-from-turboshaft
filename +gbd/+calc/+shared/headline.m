function h = headline(label, value, unit, checks)
%HEADLINE The headline of a calculator output: its main result and the overall state.
%   h = gbd.calc.shared.headline(label, value, unit, checks) has the fields label_tr,
%   label_en (from label, {tr, en}), value (NaN when value is empty), unit and state,
%   gbd.calc.shared.overallState(checks). An infinite value (a safety or a life without
%   load) has no bound: the value is NaN and a state that would pass is not evaluated.

state = gbd.calc.shared.overallState(checks);
if isempty(value)
    value = NaN;
elseif isinf(value)
    % no bound (a zero load): no value is shown, never Inf, and nothing is judged
    value = NaN;
    if strcmp(state, 'pass')
        state = 'not_evaluated';
    end
end
h = struct('label_tr', label{1}, 'label_en', label{2}, 'value', value, 'unit', unit, ...
    'state', state);
end
