function tf = hasNear(res)
%HASNEAR Whether the designs that are practically as light need no more calculation.
%   tf = gbd.goal.hasNear(res) is true when gbd.goal.nearEqual(res) reads what the result res of gbd.run
%   keeps (gbd.goal.withNear), and when it only has a reason to give, as for a result without a design. It
%   is false when the table is still to be worked out, which takes some seconds: for a result of an older
%   version of the app and for one that no gbd.goal.withNear has completed.

tf = isempty(res) || ~res.ok || isempty(res.R) || isempty(res.R.best) || ~isfield(res, 'near') || isempty(res.near) ...
    || isempty(res.near.designs);
if ~tf && isfield(res.near, 'table') && ~isempty(res.near.table)
    tf = isequaln(res.near.table.of, nearKey(res));
end
end
