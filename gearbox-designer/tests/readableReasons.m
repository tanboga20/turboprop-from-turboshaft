function readableReasons(tc, A)
%READABLEREASONS Every open row of a full check says what is missing, in words a reader understands.
%   readableReasons(tc, A) looks at the rows of A = gbd.audit.run(...) that are not evaluated. Two
%   sentences may not stand there for a design of the app: that a page "did not give this result",
%   which hides why, and that inputs "are not valid", where in truth nobody published them.
vague = [parts('audit_reason_missing_check'), parts('torsion_reason_inputs')];
for r = A.rows(strcmp({A.rows.state}, 'not_evaluated'))
    tc.verifyNotEmpty(strtrim(r.reason_tr), r.id);
    tc.verifyFalse(contains(r.reason_tr, vague(1, :)), [r.id ': ' r.reason_tr]);
    tc.verifyFalse(contains(r.reason_en, vague(2, :)), [r.id ': ' r.reason_en]);
end
end

function t = parts(key)
% The longest piece of the sentence key without its values, in Turkish and in English.
t = cell(2, 1);
lang = {'tr', 'en'};
for k = 1:2
    s = strsplit(gbd.ui.str(lang{k}).(key), '%s');
    [~, j] = max(strlength(s));
    t{k} = s{j};
end
end
