function in = defaults(S)
%DEFAULTS The default inputs of a calculator page definition.
%   in = gbd.calc.defaults(S) is a struct with one field per input of S.inputs, in their
%   order, holding its default: a number ([] when it has none), the value of a choice, a
%   table for a table input. The page starts from it, and its reset gives it back.

in = struct();
for d = reshape(S.inputs, 1, [])
    in.(d.id) = d.default;
end
end
