function g = grade(id)
%GRADE A grade the parts are made of, with the values an analysis needs.
%   g = gbd.cad.grade(id): id a grade of the material library (gbd.mat.data('grades')). Fields:
%     id, name     name in ASCII: CATIA and ANSYS know the material by it
%     E_MPa, nu    Young's modulus and Poisson's ratio
%     alpha_1_K    mean coefficient of thermal expansion between alpha_lo_C and alpha_hi_C [°C]
%     Rp02_MPa, Rm_MPa   yield and tensile strength, of the core for a case-hardened grade
%     state_tr/en  the condition these strengths belong to
%     source_tr/en, source_url, read_date
%   A value nobody gives is NaN. The density is not here: a part has that of the mass model
%   (gbd.cad.material), see gbd.cad.partMaterial. The grade of a kind of part: gbd.mat.today.
%   Error gbd:cad:grade for an unknown id.

G = gbd.mat.data('grades');
k = find(G.id == string(id) & G.family ~= "class");
if ~isscalar(k)
    error('gbd:cad:grade', 'Unknown grade: %s.', char(id));
end
[x, s] = gbd.mat.takes(id, 'cad');
state = {char(G.condition_tr(k)), char(G.condition_en(k))};
note = {'', ''};
if ismember(G.treatment(k), ["carburize", "nitride"])
    note = gbd.calc.shared.say('materials_strength_core');
elseif G.treatment(k) == "through"
    note = gbd.calc.shared.say('materials_strength_even');
end
for j = 1:2
    if ~isempty(state{j})
        state{j} = [state{j} '.'];
    end
    state{j} = strtrim([state{j} ' ' note{j}]);
end
g = struct('id', char(id), 'name', char(G.name_en(k)), 'E_MPa', x.E, 'nu', x.nu, 'alpha_1_K', x.alpha, ...
    'alpha_lo_C', x.alpha_lo, 'alpha_hi_C', x.alpha_hi, 'Rp02_MPa', x.Rp02, 'Rm_MPa', x.Rm, ...
    'state_tr', state{1}, 'state_en', state{2}, 'source_tr', s.source_tr, 'source_en', s.source_en, ...
    'source_url', s.source_url, 'read_date', s.read_date);
end
