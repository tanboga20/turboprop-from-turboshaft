function p = pointsOf(a, name, least)
% The points a.(name) of the arguments, one [x y] to a row, [] when the field is missing or
% holds fewer than least points or something that is no finite number.
p = [];
if ~isfield(a, name)
    return
end
v = a.(name);
if ~isnumeric(v) || ~isreal(v) || ~all(isfinite(v(:))) || any(abs(v(:)) > 1e6)
    return
end
if numel(v) == 2
    v = reshape(v, 1, 2);
end
if size(v, 2) == 2 && ismatrix(v) && size(v, 1) >= least
    p = double(v);
end
end
