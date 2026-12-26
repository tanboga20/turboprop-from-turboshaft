function b = check(c, opts)
%CHECK A check of a report document: its state, its numbers and what they mean.
%   b = gbd.report.doc.check(c)
%   b = gbd.report.doc.check(c, 'Meaning', {tr, en}, 'Next', {tr, en}, 'Cause', cause)
%     c        a check of a calculator (gbd.calc.check): label, state, value, limit, unit
%              and reason
%     Meaning  what this state means for the part
%     Next     what to do now
%     Cause    why an infinite value is infinite: 'unbounded' or 'zero_load'
%              (gbd.ui.valueText)

arguments
    c (1, 1) struct
    opts.Meaning (1, 2) cell = {'', ''}
    opts.Next (1, 2) cell = {'', ''}
    opts.Cause = 'unbounded'
end
b = struct('kind', 'check', 'check', c, 'meaning_tr', opts.Meaning{1}, 'meaning_en', opts.Meaning{2}, ...
    'next_tr', opts.Next{1}, 'next_en', opts.Next{2}, 'cause', opts.Cause);
end
