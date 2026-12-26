function [x, inside] = value(id, property, T)
%VALUE A property of a material at a temperature, as the app takes it.
%   [x, inside] = gbd.mat.value(id, property, T) for a grade of gbd.mat.data('grades'), a
%   property of gbd.mat.data('properties') and a temperature T [°C]. Of a mean thermal
%   expansion T is the upper temperature. x is interpolated between the temperatures the
%   sources give. Outside them x is the value of the nearest one and inside is false: the
%   app does not extrapolate. A value without a temperature holds for room temperature;
%   when it is the only one it is given for every T, and inside is false above 50 °C.
%   x is NaN when no source gives the property.

persistent kept of
[V, stamp] = gbd.mat.data('values');
if ~strcmp(of, stamp)                                 % the first call, or the file has changed
    kept = containers.Map();
    of = stamp;
end
key = [char(id) '/' char(property)];
if ~isKey(kept, key)
    V = V(V.grade == string(id) & V.property == string(property) & V.role == "app", :);
    t = V.T_C;
    t(isnan(t)) = 20;
    [t, k] = sort(t);
    kept(key) = {t, V.value(k)};
end
c = kept(key);
[t, y] = c{:};
if isempty(t)
    [x, inside] = deal(NaN, false);
    return
end
at = min(max(T, t(1)), t(end));
if isscalar(t)
    x = y;
else
    x = interp1(t, y, at);
end
inside = T >= min(t(1), 20) && T <= max(t(end), 50);
end
