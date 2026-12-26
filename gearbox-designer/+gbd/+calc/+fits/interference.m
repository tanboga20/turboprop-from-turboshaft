function I = interference(d, side, class, accuracy)
%INTERFERENCE The least and the most interference of a bearing ring in its seat.
%   I = gbd.calc.fits.interference(d, side, class, accuracy) is [least most] in µm at 20 °C for
%   a ring with the seat diameter d [mm] and the accuracy class accuracy, as 'P5'. side is 'bore'
%   for the inner ring on a shaft and 'outside' for the outer ring in a housing, class the
%   tolerance class of the seat. Negative is clearance. NaN where a table has no value.
%   The choice of a liner asks for the same few rings thousands of times: what was found is kept.

I = gbd.calc.shared.known('interference', {d, side, class, accuracy}, @() between(d, side, class, accuracy));
end

function I = between(d, side, class, accuracy)
I = [NaN NaN];
R = gbd.calc.fits.ring(d, side, accuracy);
if isempty(class) || isnan(R.upper)
    return
end
parts = {[R.upper, R.lower], class};         % the hole and the shaft of the fit
if strcmp(side, 'outside')
    parts = fliplr(parts);
end
try
    F = gbd.calc.fits.fit(d, parts{:}, []);
    I = -[F.P20max, F.P20min];
catch                                       % ISO 286 has no such class at this diameter
end
end
