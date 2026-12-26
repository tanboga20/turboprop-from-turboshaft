function k = key(reg, limits)
%KEY What a finished design is stored under: its inputs and the version of the calculation.
%   k = gbd.results.key(reg, limits) is 32 hexadecimal digits from every input of the parameter model
%   reg (gbd.arch.inputTexts, numbers with all their digits), where each comes from, and
%   gbd.results.version. limits are the user's own limits of the full check (gbd.audit.limits). They
%   count when the search for a goal reads them ([] or left out: it does not).
%   '' when the version is not known. Two runs with the same key give the same result.

k = '';
v = gbd.results.version();
if isempty(v)
    return
end
if nargin < 2 || isempty(limits)
    limits = struct();
end
values = gbd.arch.inputTexts(reg.toStruct());
from = struct();
for id = fieldnames(values).'
    from.(id{1}) = char(reg.source(id{1}));
end
k = gbd.fea.sha256(jsonencode({values, from, orderfields(limits), v}));
k = k(1:32);
end
