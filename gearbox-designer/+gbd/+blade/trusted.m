function ok = trusted(share)
%TRUSTED Whether a point of the blade calculation stands on measured section data.
%   ok = gbd.blade.trusted(share) for .outShare of gbd.blade.analyse: the share of the thrust that
%   comes from stations past the greatest lift of their section or outside its data. Up to 0.1
%   the point is trusted (an assumption of the app). Beyond it the page warns, and the comparison
%   with NACA's propellers counts the point apart (gbd.blade.compare, gbd.blade.accuracy).

ok = share <= 0.1;
end
