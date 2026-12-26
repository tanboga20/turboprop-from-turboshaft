function w = warn(code, field, severity, msg, action)
%WARN One warning of a calculator (the warnings of its compute output).
%   w = gbd.calc.warn(code, field, severity, msg, action)
%   w = gbd.calc.warn()         the empty warning list (0x0, with the fields), to start one
%
%   code      name of the warning (a short MATLAB name)
%   field     the input id it belongs to (a click on it goes to that field), '' for none
%   severity  'info', 'warning' or 'error'
%   msg       {tr, en}: what is wrong
%   action    {tr, en}: what to do, with the direction (increase / decrease) and the
%             allowed range
%
%   w has the fields code, field, severity, msg_tr, msg_en, action_tr, action_en, in this
%   order. The name keeps clear of MATLAB's own warning; gbd.calc.validateOut checks a
%   list of them.

if nargin == 0
    w = struct('code', {}, 'field', {}, 'severity', {}, 'msg_tr', {}, 'msg_en', {}, ...
        'action_tr', {}, 'action_en', {});
    return
end
w = struct('code', code, 'field', field, 'severity', severity, 'msg_tr', msg{1}, ...
    'msg_en', msg{2}, 'action_tr', action{1}, 'action_en', action{2});
end
