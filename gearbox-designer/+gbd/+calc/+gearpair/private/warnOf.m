function w = warnOf(code, field, severity, msgArgs, actionArgs, actionKey)
%WARNOF The warning code on field: its message, the row <code>_msg, and its action, the
%   row actionKey (<code>_action when not given), each with its arguments
%   (gbd.calc.shared.say).
if nargin < 6
    actionKey = [code '_action'];
end
w = gbd.calc.warn(code, field, severity, say([code '_msg'], msgArgs{:}), ...
    say(actionKey, actionArgs{:}));
end
