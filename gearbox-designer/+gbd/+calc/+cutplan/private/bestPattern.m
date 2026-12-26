function [best, worth, sure, used] = bestPattern(v, d, C, y, limit, gain)
%BESTPATTERN The pieces of the largest worth that one bar can hold.
%   [best, worth, sure, used] = bestPattern(v, d, C, y, limit, gain): the pattern best (at
%   most d(j) pieces of weight v(j), together at most C) with the largest worth
%   sum(y .* best); y holds the worth of a piece of each weight, 0 or more. No pattern is
%   worth more than worth + gain when sure is true; it is false when limit steps did not
%   suffice. With whole numbers y and a gain below 1 nothing is rounded: worth is the exact
%   maximum. used counts the steps.
%
%   The weights in the order of their worth per length, each taken as often as it fits, then
%   taken back one by one while the room they leave could still bring more than gain.

best = zeros(1, numel(v));
[~, order] = sort(-y ./ v);
order = order(y(order) > 1e-12);
[v, d, y] = deal(v(order), d(order), y(order));
m = numel(v);
a = zeros(1, m);
top = a;
[worth, value, used] = deal(0);
rest = C;
from = 1;
sure = true;
while from <= m
    for j = from:m
        a(j) = min(d(j), floor(rest / v(j)));
        rest = rest - a(j) * v(j);
        value = value + a(j) * y(j);
    end
    if value > worth + 1e-12
        worth = value;
        top = a;
    end
    used = used + 1;
    if used > limit
        sure = false;
        break
    end
    from = m + 1;
    for j = m:-1:1
        if a(j) > 0
            a(j) = a(j) - 1;
            rest = rest + v(j);
            value = value - y(j);
            if j < m && value + rest * y(j + 1) / v(j + 1) > worth + gain
                from = j + 1;
                break
            end
            rest = rest + a(j) * v(j);
            value = value - a(j) * y(j);
            a(j) = 0;
        end
    end
end
best(order) = top;
end
