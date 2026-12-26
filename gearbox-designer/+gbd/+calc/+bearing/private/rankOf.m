function key = rankOf(c, L, t)
%RANKOF The place of a candidate of select among the others: its group and two numbers, the least first.
%   Group 1 a standard bearing, 2 an aircraft bearing made to order, 3 a catalogue size to ask for,
%   4 none of them. t is the row of an aircraft bearing, read again without it.

if c.pass
    key = [1, 0, c.mass];
elseif c.order && c.confirmed
    if nargin < 3
        t = gbd.calc.bearing.rowOf(c.designation);
    end
    key = [2, 0, (t.D^2 - t.d^2) * t.B];
    a = L.a1;
    if isfield(L, 'a_steel')
        a = a * L.a_steel;
    end
    if ~(a * c.L10h >= L.L10req)
        key = [2, 1, -c.L10h];
    end
elseif c.order
    key = [3, 0, c.mass];
else
    key = [4, c.excess, c.mass];
end
end
