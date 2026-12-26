function [T, key] = highest(id)
%HIGHEST The highest temperature a grade may work at [°C], and where it comes from.
%   [T, key] = gbd.mat.highest(id): key 'hot', the highest service temperature a source gives (Tmax);
%   'temper', the tempering temperature where none does; 'like', the lowest Tmax of the grades of the same
%   kind and treatment where neither is known. T is NaN when that is not known either.

G = gbd.mat.data('grades');
g = G(G.id == string(id), :);
key = 'hot';
T = gbd.mat.value(id, 'Tmax', 20);
if ~isnan(T)
    return
end
key = 'temper';
T = gbd.mat.value(id, 'T_temper', 20);
if ~isnan(T)
    return
end
key = 'like';
same = G.id(G.family == g.family & G.treatment == g.treatment & G.id ~= g.id);
T = min([arrayfun(@(s) gbd.mat.value(s, 'Tmax', 20), same); NaN], [], 'omitnan');
end
