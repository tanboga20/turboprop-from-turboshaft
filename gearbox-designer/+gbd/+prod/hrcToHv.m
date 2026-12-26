function hv = hrcToHv(hrc)
%HRCTOHV The Vickers hardness that belongs to a Rockwell C hardness.
%   hv = gbd.prod.hrcToHv(hrc), linear between the points below; NaN stays NaN. From 20 to
%   68 HRC, the hardnesses the app can ask for: the core on the heat treatment page goes down
%   to 20 HRC, the teeth and bearings on the page of the special cases up to 68 HRC. Another
%   hardness is the error gbd:prod:hrc. A conversion is approximate (some 10 HV).
%   Only the points where the slope changes are kept; the lines between them pass through
%   every other whole number of the source.
%   Source: G. England, hardness conversion table,
%   https://www.gordonengland.co.uk/hardness/hardness_conversion_1c.htm (read 2026-12-22).

P = [20 238; 22 248; 26 272; 28 286; 32 318; 38 372; 42 412; 44 434; 46 458; 48 484; 49 498; 51 528; ...
    53 560; 54 577; 56 613; 58 653; 59 674; 61 720; 63 772; 64 800; 65 832; 66 865; 67 900; 68 940];
if any(hrc(:) < P(1, 1) | hrc(:) > P(end, 1))
    error('gbd:prod:hrc', 'The conversion to HV is known from %g to %g HRC only.', P(1, 1), P(end, 1));
end
hv = interp1(P(:, 1), P(:, 2), hrc);
end
