function [tr, en] = checkMessage(e)
%CHECKMESSAGE The message of the first failed check of a trace entry, in both languages.
%   [tr, en] = gbd.trace.checkMessage(e) names the step by the head of its title (the
%   text before its first ':', '(' or ',', as the tree of the Calculation trace page
%   names it) and its first failed check with the value, the operator as a sign and the
%   limit, each number in the format of its language (gbd.ui.fmt), an infinite one as ∞
%   with its reason (gbd.ui.valueText): "Pervane uç Mach sayısı adımında kontrol
%   geçmedi: M_tip = 0,9, sınır ≤ 0,85." and "A check failed in step Propeller tip Mach
%   number: M_tip = 0.9, limit ≤ 0.85." The quantity keeps its source form, as every
%   message of a run does: the places that show it typeset it (gbd.ui.prose). A check
%   not evaluated (gbd.trace.checkStates) is passed over for one that failed. A run that
%   stops at an entry whose failure has no message of its own says this (gbd.run,
%   gbd.arch.m1.run). e must hold a failed check.

states = gbd.trace.checkStates(e.checks);
k = find(strcmp(states, 'fail'), 1);
if isempty(k)
    k = find(~[e.checks.pass], 1);
end
c = e.checks(k);
signs = struct('ge', '≥', 'le', '≤', 'eq', '=', 'lt', '<', 'gt', '>');
keys = {'>=', 'ge'; '<=', 'le'; '==', 'eq'; '<', 'lt'; '>', 'gt'};
op = signs.(keys{strcmp(keys(:, 1), c.op), 2});
step = @(lang) regexprep(e.(['title_' lang]), '\s*[:(,].*$', '');
q = @(lang) gbd.report.quantityText(c.quantity, lang);      % its remark a source
tr = sprintf('%s adımında kontrol geçmedi: %s = %s, sınır %s %s.', step('tr'), q('tr'), ...
    number(c.value, 'tr'), op, number(c.limit, 'tr'));
en = sprintf('A check failed in step %s: %s = %s, limit %s %s.', step('en'), q('en'), ...
    number(c.value, 'en'), op, number(c.limit, 'en'));
end

function s = number(x, lang)
% A number of the message: in the format of lang, an infinite one with its reason.
if isinf(x)
    s = gbd.ui.valueText(x, lang);
else
    s = gbd.ui.fmt(x, lang);
end
end
