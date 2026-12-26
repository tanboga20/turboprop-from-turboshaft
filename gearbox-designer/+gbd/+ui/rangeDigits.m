function n = rangeDigits(lo, hi, n)
%RANGEDIGITS The significant digits a range is shown with so that it does not invert.
%   n = gbd.ui.rangeDigits(lo, hi, n0) is the smallest number of significant digits, from
%   n0 upward, at which lo rounded up is not above hi rounded down (gbd.ui.fmt 'Round'
%   'up' and 'down'), so that each end shown, typed as shown, lies in [lo, hi]. A narrow
%   range needs more digits: 24.8619 to 24.8659 shows as 24,9 to 24,8 at three and as
%   24,862 to 24,865 at five. n0 when lo or hi is NaN or lo > hi (an empty range, which
%   no rounding mends).

if isnan(lo) || isnan(hi) || lo > hi
    return
end
while n < 15 && shown(lo, 'up', n) > shown(hi, 'down', n)
    n = n + 1;
end
end

function x = shown(x, direction, n)
% x as gbd.ui.fmt shows it with n significant digits, rounded in the direction given.
x = gbd.ui.parseNum(gbd.ui.fmt(x, 'en', 'Significant', n, 'Round', direction), 'en');
end
