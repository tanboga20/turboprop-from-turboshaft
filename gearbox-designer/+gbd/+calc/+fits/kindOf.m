function kind = kindOf(Pmax, Pmin)
%KINDOF The kind of a fit from its largest and smallest clearance.
%   kind = gbd.calc.fits.kindOf(Pmax, Pmin) is 'clearance' (Pmin >= 0), 'interference'
%   (Pmax <= 0) or 'transition' (ISO 286-1:2010; a limit of zero belongs to the clearance
%   or the interference fit).

if Pmin >= 0
    kind = 'clearance';
elseif Pmax <= 0
    kind = 'interference';
else
    kind = 'transition';
end
end
