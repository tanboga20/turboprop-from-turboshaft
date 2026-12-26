function [t, y] = advised(x, way)
%ADVISED A number of an advice, rounded to the safe side, in both languages.
%   t = gbd.calc.shared.advised(x, 'up')     {tr, en}: x with three significant digits,
%                                            rounded up, for a value to reach at least:
%                                            135.93 is 136, 63157 is 63.200 / 63,200
%   t = gbd.calc.shared.advised(x, 'down')   rounded down, for a value to stay below
%   [t, y] = ...                             y the number shown, so that the caller can
%                                            compare it with the range of the field
%
%   A user who enters the number shown meets the limit it was found from. The digits before
%   the decimal mark are rounded too, unlike in gbd.ui.fmt; the tables keep the exact value.
%   Zero, NaN and infinite numbers stay as they are.

y = x;
if isfinite(x) && x ~= 0
    step = 10^(floor(log10(abs(x))) - 2);
    z = x / step;
    if abs(z - round(z)) <= 1e-9 * abs(z)       % already round but for binary error
        z = round(z);
    elseif strcmp(way, 'up')
        z = ceil(z);
    else
        z = floor(z);
    end
    y = z * step;
end
t = {gbd.ui.fmt(y, 'tr'), gbd.ui.fmt(y, 'en')};
end
