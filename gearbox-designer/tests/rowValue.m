function x = rowValue(out, id)
%ROWVALUE The value of a result row of a calculator output.
%   x = rowValue(out, id) is the value of the one row of out.rows whose id is id; an
%   error when there is no single such row.
%
%   Shared helper of the tests (not a test itself).

r = out.rows(strcmp({out.rows.id}, id));
assert(isscalar(r), 'rowValue: no single row %s', id);
x = r.value;
end
