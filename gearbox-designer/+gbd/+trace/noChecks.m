function c = noChecks()
%NOCHECKS The checks of a trace entry that has none.
%   c = gbd.trace.noChecks() is a 0x1 struct array with the fields of gbd.trace.check, so
%   checks can be appended to it ([c; gbd.trace.check(...)]).

c = repmat(gbd.trace.check('x', 0, '>=', 0), 0, 1);
end
