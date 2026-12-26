function x = valueOf(T, name)
%VALUEOF The value of the row with the given name in an inputs or outputs table.
%   x = valueOf(T, name) reads the value column (a cell column) of the one row of the
%   trace table T (inputs or outputs of a trace entry) whose name is name; an error when T
%   holds none or more than one.
%
%   Shared helper of the tests (not a test itself).

k = find(strcmp(T.name, name));
assert(isscalar(k), 'valueOf: no single row %s', name);
x = T.value{k};
end
