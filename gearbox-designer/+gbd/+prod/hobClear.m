function tf = hobClear(part, opts)
%HOBCLEAR Whether a hob runs out clear of the shoulders beside the teeth of a part.
%   tf = gbd.prod.hobClear(part)
%   tf = gbd.prod.hobClear(part, opts)   opts of gbd.prod.measure (hob_D_mm)
%
%   This is opts.hob_clear of gbd.prod.route. It is true for a part without teeth or without
%   a shoulder beside them, and where the diameter of the hob is not known: the check
%   hob_run of gbd.prod.dfm then says so.

if nargin < 2
    opts = struct();
end
[a, ~, M] = gbd.prod.measure(part, 'hob_run', opts);
tf = ~(a < M.limit);
end
