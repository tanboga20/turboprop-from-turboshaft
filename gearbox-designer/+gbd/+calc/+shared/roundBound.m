function y = roundBound(x, direction)
%ROUNDBOUND A bound that a remedy gives, as a round number on the safe side.
%   y = gbd.calc.shared.roundBound(x, 'up')     a least value ('en az 136 mm' for 135.93)
%   y = gbd.calc.shared.roundBound(x, 'down')   a largest value ('en çok 24.000 N' for 24049)
%   Two digits below 100, three from there on: 3.1855 is 3.2, 41.2 is 42, 135.93 is 136 and
%   24049 is 24000 (down) or 24100 (up). A value that is round already stays, so an advice followed and
%   calculated again is met. The tables keep the exact value.

y = x;
if ~isfinite(x) || x == 0
    return
end
digits = 2 + (abs(x) >= 100);
places = digits - 1 - floor(log10(abs(x)));         % decimals kept, below zero for tens, hundreds
z = x * 10^places;
if abs(z - round(z)) <= 1e-9 * max(1, abs(z))       % round but for the binary error
    z = round(z);
end
if strcmp(direction, 'up')
    z = ceil(z);
else
    z = floor(z);
end
if places >= 0
    y = z / 10^places;
else
    y = z * 10^-places;
end
end
