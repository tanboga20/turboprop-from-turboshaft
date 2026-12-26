function [t, outside] = stepTimes(it)
%STEPTIMES The time of one piece [min] in each step of the route of a part.
%   [t, outside] = gbd.prod.stepTimes(it): it an item of gbd.prod.plan. t has an element per
%   operation of it.route.ops, NaN where the time is not known; outside is true for a step a
%   supplier does, whose time the shop does not count. The k-th step of an operation takes the
%   k-th cost line of that operation, with the share of the lot in its set-up.

O = gbd.prod.data('operations');
ops = {it.route.ops.op};
outside = ismember(ops, cellstr(O.op(O.time_model == "service")));
t = NaN(1, numel(ops));
L = reshape(it.cost.lines, 1, []);
for k = 1:numel(ops)
    mine = L(strcmp({L.op}, ops{k}) & ~cellfun(@isempty, {L.machine}));   % no line of a test coupon
    n = nnz(strcmp(ops(1:k), ops{k}));
    if n <= numel(mine)
        q = mine(n);
        t(k) = q.main_min + q.aux_min + q.setup_min;
        if strcmp(q.unit, 'h')
            t(k) = 60 * q.amount;
        end
    end
end
end
