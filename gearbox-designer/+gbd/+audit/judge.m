function A = judge(A, own)
%JUDGE The rows of a full check judged again, for other limits of the user.
%   A = gbd.audit.judge(A, own) takes the result A of gbd.audit.run and the limits own of
%   gbd.audit.limits (struct() for none) and sets anew
%     rows, counts, ok, load_margin, load_margin_id
%   from the checks A.checks that were calculated and gbd.audit.criteria(own). Nothing is
%   calculated again, so that it takes no time; the rest of A stays. A limit of the user is
%   compared with the values the calculations gave. It does not change their inputs.

R = A.checks;
k = gbd.audit.criteria(own);
A.rows = gbd.audit.evaluate(k(ismember({k.id}, R.ids)), R);
state = {A.rows.state};
A.counts = struct();
for f = {'pass', 'cured', 'fail', 'not_evaluated', 'info'}
    A.counts.(f{1}) = nnz(strcmp(state, f{1}));
end
A.ok = ~any(strcmp(state, 'fail') & [A.rows.blocking]);
[A.load_margin, A.load_margin_id] = loadMargin(A.rows);
end

function [m, id] = loadMargin(rows)
% The torque the teeth carry over the design torque: the safety factor over the one asked for
% for the root, its square for the flank.
m = NaN;
id = '';
power = struct('root_endless', 1, 'root_static', 1, 'pitting', 2, 'flank_static', 2);
for r = rows(ismember({rows.id}, fieldnames(power)) & ismember({rows.state}, {'pass', 'cured', 'fail'}))
    x = (r.value / r.limit)^power.(r.id);
    if ~(x >= m)
        [m, id] = deal(x, r.id);
    end
end
end
