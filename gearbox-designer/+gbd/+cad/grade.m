function g = grade(id)
%GRADE A grade the parts are made of, with the values an analysis needs (data/cad/grades.csv).
%   g = gbd.cad.grade(id) is a struct with the columns of the file as fields:
%     id, name     name in ASCII: CATIA and ANSYS know the material by it
%     kinds        the kinds of gbd.cad.newPart that are made of it, as 'shaft, carrier'
%     E_MPa, nu    Young's modulus and Poisson's ratio
%     alpha_1_K    mean coefficient of thermal expansion between alpha_lo_C and alpha_hi_C [°C]
%     Rp02_MPa, Rm_MPa   yield and tensile strength, of the core for a case-hardened grade
%     state_tr/en  the condition these strengths belong to
%     source_tr/en, source_url, read_date
%   A value nobody gives is NaN. The density is not here: a part has that of the mass model
%   (gbd.cad.material), see gbd.cad.partMaterial.
%   T = gbd.cad.grade() is the whole table.
%   Error gbd:cad:grade for an unknown id.

T = gbd.lib.readLibrary(fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), ...
    'data', 'cad', 'grades.csv'), {'E_MPa', 'nu', 'alpha_1_K', 'alpha_lo_C', 'alpha_hi_C', ...
    'Rp02_MPa', 'Rm_MPa'});
if nargin == 0
    g = T;
    return
end
k = find(T.id == string(id));
if ~isscalar(k)
    error('gbd:cad:grade', 'Unknown grade: %s.', char(id));
end
g = table2struct(T(k, :));
for f = fieldnames(g).'
    if isstring(g.(f{1}))
        g.(f{1}) = char(g.(f{1}));
    end
end
end
