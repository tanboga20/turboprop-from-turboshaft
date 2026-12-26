function M = maintPlanCase(code)
%MAINTPLANCASE The maintenance plan of a design case, made once in a MATLAB session.
%   M = maintPlanCase(code) is gbd.maint.plan of designCase(code) ('M0' to 'M4'), or of
%   plainCase for 'P2', plain planet bearings in M2. Later calls return the kept plan.
%
%   Shared helper of the tests (not a test itself).

persistent kept
if isempty(kept)
    kept = containers.Map();
end
if ~isKey(kept, code)
    if strcmp(code, 'P2')
        kept(code) = gbd.maint.plan(plainCase('M2'));
    else
        kept(code) = gbd.maint.plan(designCase(code));
    end
end
M = kept(code);
end
