function T = now(ctx)
%NOW The table of the steps of the design shown, for a report.
%   T = gbd.status.now(ctx) is gbd.status.table for the shell ctx as it is now, [] without a design.
%   The finite element analyses are looked up too, which takes a few seconds once per design.

L = statusLog(ctx);
F = gbd.status.facts(ctx, L);
T = [];
if ~isempty(F.res)
    catchUp(L);
    T = gbd.status.table(F, L);
end
end
