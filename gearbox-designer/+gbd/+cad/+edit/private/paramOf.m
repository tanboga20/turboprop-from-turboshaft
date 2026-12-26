function v = paramOf(part, name)
%PARAMOF The value of a parameter of a part, NaN for one it does not have.
k = find(strcmp({part.params.name}, name), 1);
v = NaN;
if ~isempty(k)
    v = part.params(k).value;
end
end
