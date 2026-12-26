function c = checkOf(out, id)
%CHECKOF A check of a calculator output.
%   c = checkOf(out, id) is the one check of out.checks whose id is id; an error when
%   there is no single such check.
%
%   Shared helper of the tests (not a test itself).

c = out.checks(strcmp({out.checks.id}, id));
assert(isscalar(c), 'checkOf: no single check %s', id);
end
