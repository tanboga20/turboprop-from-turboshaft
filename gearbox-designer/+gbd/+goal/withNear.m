function res = withNear(res, progress)
%WITHNEAR A finished result with the table of the designs that are practically as light.
%   res = gbd.goal.withNear(res, progress) works out what gbd.goal.nearEqual shows for the result res of
%   gbd.run and gbd.size.settle, and keeps it in res.near.table. The page Arrangements, the reports and a
%   stored result then read it. Nothing is calculated when it is there (gbd.goal.hasNear). progress is told
%   of each design, as gbd.goal.nearEqual says; [] for none. It may raise an error to stop.

if nargin < 2
    progress = [];
end
if ~gbd.goal.hasNear(res)
    [~, res.near.table] = gbd.goal.nearEqual(res, progress);
end
end
