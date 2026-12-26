function s = steelOf(T_C, least)
%STEELOF The steel of a rolling bearing for its highest temperature.
%   s = gbd.size.steelOf(T_C, least) is the first of 'normal', 'S1' and 'M50' from least on that is made
%   for the temperature T_C [°C] (gbd.calc.bearing.steelLimit), 'M50' when none is.

all = {'normal', 'S1', 'M50'};
from = find(strcmp(all, least));
to = find(cellfun(@gbd.calc.bearing.steelLimit, all) >= T_C, 1);
if isempty(to)
    to = numel(all);
end
s = all{max(from, to)};
end
