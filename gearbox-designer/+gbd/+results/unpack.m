function [res, goal] = unpack(e)
%UNPACK The result of a stored design as a run gives it.
%   [res, goal] = gbd.results.unpack(e) for e of gbd.results.Store: res is the result as
%   gbd.diff.keep leaves that of a run, with the catalog of the layouts, and goal the designs found
%   with it. A fresh run of the same inputs gives the same struct.

[res, goal] = deal(e.res, e.goal);
if isfield(res, 'catalog')
    res.catalog = gbd.arch.catalog();
end
if e.same
    res.goal = goal;
end
end
