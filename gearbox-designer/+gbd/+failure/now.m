function F = now(ctx)
%NOW The failure analysis of the design shown, for a report.
%   F = gbd.failure.now(ctx) is gbd.failure.analysis for the shell ctx as it is now, [] without a design.

F = [];
res = designResult(ctx);
if ~isempty(res) && isfield(res, 'ok') && res.ok && ~isempty(res.arch)
    F = gbd.failure.analysis(res, designCheck(ctx));
end
end
