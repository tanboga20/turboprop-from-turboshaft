function w = warnOf(code, field, severity, msgArgs, actionArgs, variant)
%WARNOF The warning code on field: its message, the row <code>_msg, and its action, the row
%   <code>_action, each with its arguments (gbd.calc.shared.say); variant, when given,
%   follows both keys.
if nargin < 6
    variant = '';
end
w = gbd.calc.warn(code, field, severity, say([code '_msg' variant], msgArgs{:}), ...
    say([code '_action' variant], actionArgs{:}));
end
