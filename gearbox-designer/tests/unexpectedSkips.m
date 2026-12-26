function bad = unexpectedSkips(names, needs, installed)
%UNEXPECTEDSKIPS The tests that did not run although nothing they need is missing.
%   bad = unexpectedSkips(names, needs, installed) returns those of names (the
%   matlab.unittest names of the tests filtered by an assumption, a cell array) that the
%   table needs does not excuse. needs is tests/needs.csv: test, a class or a
%   'Class/method' (this line then goes before the one of its class); product, the MATLAB
%   product the test needs, as ver names it, or empty when it needs something else of a
%   computer; reason, what this is. A test whose product is among installed (cell array
%   of names) is not excused.
%
%   Shared helper of the tests (not a test itself).

bad = {};
for name = reshape(cellstr(names), 1, [])
    method = regexp(name{1}, '^\w+/\w+', 'match', 'once');
    k = find(needs.test == method, 1);
    if isempty(k)
        k = find(needs.test == regexp(name{1}, '^\w+', 'match', 'once'), 1);
    end
    if isempty(k) || any(strcmp(needs.product(k), installed))
        bad{end + 1} = name{1}; %#ok<AGROW>
    end
end
end
