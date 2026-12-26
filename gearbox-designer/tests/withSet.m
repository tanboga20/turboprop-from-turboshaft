function in = withSet(S, set)
%WITHSET The inputs of a calculator with an input set taken from a design.
%   in = withSet(S, set) is gbd.calc.defaults(S) with each field of set.values (a set of
%   S.fromDesign) written over it.
%
%   Shared helper of the tests (not a test itself).

in = gbd.calc.defaults(S);
for f = reshape(fieldnames(set.values), 1, [])
    in.(f{1}) = set.values.(f{1});
end
end
