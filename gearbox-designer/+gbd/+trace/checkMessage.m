function [tr, en] = checkMessage(e)
%CHECKMESSAGE The message of the first failed check of a trace entry, in both languages.
%   [tr, en] = gbd.trace.checkMessage(e) names the step by the head of its title (the
%   text before its first ':', '(' or ',', as the tree of the Calculation steps page
%   names it) and its first failed check with the value and the limit in words, each
%   number in the format of its language (gbd.ui.fmt), an infinite one as ∞ with its
%   reason (gbd.ui.valueText): "“Pervane ucunun Mach sayısı” adımında bir kontrol geçmedi.
%   M_tip = 0,9 çıktı, en çok 0,85 olmalı." and "A check did not pass in the step “Mach
%   number of the propeller tip”. M_tip is 0.9 and must be at most 0.85." The quantity
%   keeps its source form, as every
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
limits = {                                  % the limit in words, for each operator
    '>=', 'en az %s olmalı',                'at least %s'
    '<=', 'en çok %s olmalı',               'at most %s'
    '==', '%s olmalı',                      '%s'
    '<',  '%s değerinden küçük olmalı',     'below %s'
    '>',  '%s değerinden büyük olmalı',     'above %s'};
limit = limits(strcmp(limits(:, 1), c.op), 2:3);
step = @(lang) regexprep(e.(['title_' lang]), '\s*[:(,].*$', '');
q = @(lang) gbd.report.quantityText(c.quantity, lang);      % its remark a source
tr = sprintf('“%s” adımında bir kontrol geçmedi. %s = %s çıktı, %s.', step('tr'), q('tr'), ...
    number(c.value, 'tr'), sprintf(limit{1}, number(c.limit, 'tr')));
en = sprintf('A check did not pass in the step “%s”. %s is %s and must be %s.', step('en'), q('en'), ...
    number(c.value, 'en'), sprintf(limit{2}, number(c.limit, 'en')));
end

function s = number(x, lang)
% A number of the message: in the format of lang, an infinite one with its reason.
if isinf(x)
    s = gbd.ui.valueText(x, lang);
else
    s = gbd.ui.fmt(x, lang);
end
end
