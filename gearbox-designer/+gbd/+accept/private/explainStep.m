function r = explainStep(C, changed)
%EXPLAINSTEP Why the design with changed inputs differs from the first one.
%   changed is the field of C.got with the second result. An entry per cause of the chain
%   (gbd.diff.chain). A chain without causes, also for results that are the same, is an
%   error: the page would leave the question unanswered.

a = C.got.design;
b = C.got.(changed);
D = gbd.diff.compare(gbd.diff.digest(a), gbd.diff.digest(b));
K = gbd.diff.chain(D, [gbd.diff.links(a), gbd.diff.links(b)], gbd.diff.counterTrial(a, b));
if isempty(K)
    r = gbd.accept.outcome('error', gbd.calc.shared.say('accept_explain_none'), D);
    return
end
items = gbd.accept.item();
for k = 1:numel(K)
    items(end + 1) = gbd.accept.item(gbd.calc.shared.say('accept_explain_cause', k), 'ok', ...
        {K(k).text_tr, K(k).text_en}); %#ok<AGROW>
end
r = gbd.accept.outcome(items, {K(1).text_tr, K(1).text_en}, D);
end
