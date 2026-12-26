function t = minutes(x)
%MINUTES Minutes in both languages, never more than there are.
%   t = gbd.calc.special.minutes(x) for a time x in min: whole minutes, below three with a tenth.

step = 1;
if x < 3
    step = 0.1;
end
x = round(floor(x / step + 1e-9) * step, 1);
t = {gbd.ui.fmt(x, 'tr'), gbd.ui.fmt(x, 'en')};
end
