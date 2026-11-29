function [tr, en] = checkMessage(e)
%CHECKMESSAGE The message of the first failed check of a trace entry, in both languages.
%   [tr, en] = gbd.trace.checkMessage(e) names the step and its first failed check with
%   the value, the operator and the limit, each number in the format of its language
%   (gbd.ui.fmt): "derived.tip adımında kontrol geçmedi: M_tip = 0,9, sınır <= 0,85." and
%   "A check failed in step derived.tip: M_tip = 0.9, limit <= 0.85." A run that stops
%   at an entry whose failure has no message of its own says this (gbd.run,
%   gbd.arch.m1.run). e must hold a failed check.

c = e.checks(find(~[e.checks.pass], 1));
tr = sprintf('%s adımında kontrol geçmedi: %s = %s, sınır %s %s.', e.id, c.quantity, ...
    gbd.ui.fmt(c.value, 'tr'), c.op, gbd.ui.fmt(c.limit, 'tr'));
en = sprintf('A check failed in step %s: %s = %s, limit %s %s.', e.id, c.quantity, ...
    gbd.ui.fmt(c.value, 'en'), c.op, gbd.ui.fmt(c.limit, 'en'));
end
