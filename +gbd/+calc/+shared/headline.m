function h = headline(label, value, unit, checks)
%HEADLINE The headline of a calculator output: its main result and the overall state.
%   h = gbd.calc.shared.headline(label, value, unit, checks) has the fields label_tr,
%   label_en (from label, {tr, en}), value (NaN when value is empty), unit and state,
%   gbd.calc.shared.overallState(checks).

if isempty(value)
    value = NaN;
end
h = struct('label_tr', label{1}, 'label_en', label{2}, 'value', value, 'unit', unit, ...
    'state', gbd.calc.shared.overallState(checks));
end
