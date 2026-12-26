function r = reading(rows, shaft)
%READING The check nearest to its limit, as the value a message gives of a cause.
%   r = gbd.arch.select.reading(rows)
%   r = gbd.arch.select.reading(rows, shaft)
%
%   rows holds one or more checks as an nx5 cell of {name, value, op, limit, unit}, in
%   the names, units and operators of the trace checks ({'L_10,mis', 2915.2, '>=',
%   12000, 'h'}); op is '>=' or '<='. shaft names the shaft of the checks: '' (default)
%   for none, a code ('in', 'mid', 'prop') for every row, or a cellstr with one code per
%   row. r is the row nearest to its limit, the one with the smallest margin (value/limit
%   for '>=', limit/value for '<='; the first of equal ones), as a struct with the fields
%   name, value, op, limit, unit, shaft and margin. Below 1 the check fails; of two
%   readings of a failing check the one with the larger margin comes nearer to passing.
%   gbd.arch.select.countCause keeps the best reading of each cause and
%   gbd.arch.select.causes names it.
%   Error gbd:arch:reading for another operator.

if nargin < 2
    shaft = '';
end
n = size(rows, 1);
if ischar(shaft)
    shaft = repmat({shaft}, n, 1);
end
margin = zeros(n, 1);
for k = 1:n
    [value, op, limit] = rows{k, 2:4};
    switch op
        case '>='
            margin(k) = value / limit;
        case '<='
            margin(k) = limit / value;
        otherwise
            error('gbd:arch:reading', 'A reading takes the operators >= and <=; got "%s".', op);
    end
end
[~, k] = min(margin);
r = struct('name', rows{k, 1}, 'value', rows{k, 2}, 'op', rows{k, 3}, 'limit', rows{k, 4}, ...
    'unit', rows{k, 5}, 'shaft', shaft{k}, 'margin', margin(k));
end
