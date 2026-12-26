function v = numberOf(a, name, default)
% The number a.(name) of the arguments, the default when the field is missing or empty, NaN
% when it holds no finite number.
v = default;
if isfield(a, name) && ~isempty(a.(name))
    v = a.(name);
    if (isnumeric(v) || islogical(v)) && isscalar(v) && isreal(v) && isfinite(v)
        v = double(v);
    else
        v = NaN;
    end
end
end
