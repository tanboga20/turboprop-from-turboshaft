function x = numberOf(S, id)
%NUMBEROF The value of a parameter as a number, NaN when it is not given.
%   x = gbd.params.numberOf(S, id) with S the parameter values by id
%   (gbd.params.Registry toStruct, or res.params of gbd.run) is S.(id) as a double when
%   it is a numeric scalar; NaN when S has no field id, or its value is [], a choice or
%   a row of numbers. An optional input not given is NaN either way.

x = NaN;
if isfield(S, id) && isnumeric(S.(id)) && isscalar(S.(id))
    x = double(S.(id));
end
end
