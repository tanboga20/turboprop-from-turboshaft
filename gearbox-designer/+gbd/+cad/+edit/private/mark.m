function w = mark(code, id, severity, msg, action)
%MARK One warning of the part editor (gbd.calc.warn).
%   w = mark(code, id, severity, msg, action): the texts cadedit_w_<code>_msg and
%   cadedit_w_<code>_action filled with the cells msg and action, as gbd.calc.shared.say
%   takes them; id the item it belongs to.

w = gbd.calc.warn(code, id, severity, gbd.calc.shared.say(['cadedit_w_' code '_msg'], msg{:}), ...
    gbd.calc.shared.say(['cadedit_w_' code '_action'], action{:}));
end
