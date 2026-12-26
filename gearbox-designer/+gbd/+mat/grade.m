function g = grade(id)
%GRADE A material of the library with the values the app takes.
%   g = gbd.mat.grade(id) is a struct with the columns of data/materials/grades.csv (texts as
%   char) and one field for each property of properties.csv: its value near room temperature
%   (gbd.mat.value at 20 °C), NaN when no source gives it. Units are those of
%   properties.csv: rho kg/mm³, E, Rm and Rp02 MPa, alpha 1/K, k W/(m·K), K1c MPa√m.
%   Error gbd:mat:grade for an id the library does not have.

persistent kept of
[T, s1] = gbd.mat.data('grades');
[~, s2] = gbd.mat.data('values');
[D, s3] = gbd.mat.data('properties');
stamp = [s1 '|' s2 '|' s3];
if ~strcmp(of, stamp)                                 % the first call, or a file has changed
    kept = containers.Map();
    of = stamp;
end
if isKey(kept, char(id))
    g = kept(char(id));
    return
end
k = find(T.id == string(id));
if ~isscalar(k)
    error('gbd:mat:grade', 'The material library has no grade ''%s''.', char(id));
end
g = table2struct(T(k, :));
for f = fieldnames(g).'
    if isstring(g.(f{1}))
        g.(f{1}) = char(g.(f{1}));
    end
end
for p = reshape(cellstr(D.id), 1, [])
    g.(p{1}) = gbd.mat.value(id, p{1}, 20);
end
kept(char(id)) = g;
end
