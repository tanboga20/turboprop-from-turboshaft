function w = finding(code, field, severity, args, doArgs)
%FINDING A finding of the accessory gearbox: what is wrong and what to do, in both languages.
%   w = gbd.agb.finding(code, field, severity, args, doArgs) is the gbd.calc.warn with the
%   dictionary text agbtrain_<code> (what is wrong and why it matters), filled with the
%   cell args, and agbtrain_<code>_do (what to do), filled with the cell doArgs. An
%   argument is a number, a text or a pair {tr, en}. Numbers have three significant
%   digits, or five where three would make two different numbers look alike. field is the
%   field of the accessory it belongs to, '' for none; severity 'info', 'warning' or
%   'error'.

msg = filled(['agbtrain_' code], args);
act = filled(['agbtrain_' code '_do'], doArgs);
w = gbd.calc.warn(code, field, severity, msg, act);
end

function t = filled(key, args)
% The dictionary text key in both languages {tr, en}, its numbers as texts.
numeric = cellfun(@isnumeric, args);
x = unique([args{numeric}]);
digits = 3;
if numel(unique(arrayfun(@(v) gbd.ui.fmt(v, 'en', 'Significant', 3), x, 'UniformOutput', false))) < numel(x)
    digits = 5;
end
for k = find(numeric)
    args{k} = {gbd.ui.fmt(args{k}, 'tr', 'Significant', digits), gbd.ui.fmt(args{k}, 'en', 'Significant', digits)};
end
t = gbd.calc.shared.say(key, args{:});
end
