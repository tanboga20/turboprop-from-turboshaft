function W = weighed(sel)
%WEIGHED What the search weighed at its end (gbd.arch.select.weigh); n 0 when it weighed nothing.

W = struct('n', 0, 'first', NaN, 'changed', false, 'undrawn', 0, 'passed', 0, ...
    'failed', [], 'holds', true, 'proof', []);
if isfield(sel, 'weighed') && ~isempty(sel.weighed)
    W = sel.weighed;
end
end
