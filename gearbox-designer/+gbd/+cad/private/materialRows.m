function rows = materialRows(RB, part)
%MATERIALROWS The material CATIA has on a part against the one of the plan, as check rows.
%   rows = materialRows(RB, part): RB of gbd.cad.readback, part of the plan. Two rows of
%   gbd.calc.check:
%     material     name and values are those of gbd.cad.partMaterial; the values may differ by
%                  one part in a million, the round-off of the texts on the way
%     catia_mass   [kg] the mass CATIA has with that material, within the volume tolerance

SI = [1, 1e6, 1, 1, 1e6];                  % kg/m³, MPa, -, 1/K, MPa
NAMES = {'rho', 'E', 'nu', 'alpha', 'Rp02'};
try
    M = gbd.cad.partMaterial(part);
catch
    M = [];
end
[state, why] = deal('pass', {'', ''});
if isempty(M)
    [state, why] = deal('not_evaluated', say('cadcompare_no_material'));
elseif isempty(RB.material)
    [state, why] = deal('not_evaluated', say('cadmaterial_no_row'));
elseif ~strcmp(RB.material(end).name, M.name)
    [state, why] = deal('finding', say('cadmaterial_other', RB.material(end).name, M.name));
else
    got = RB.material(end).values ./ SI;
    want = cellfun(@(f) M.(f), NAMES);
    want(isnan(want)) = 0;                 % a value that is not known is not put in
    off = ~(abs(got - want) <= 1e-6 * abs(want));
    if any(off)
        name = {cell(1, nnz(off)), cell(1, nnz(off))};
        for j = 1:2
            lang = {'tr', 'en'};
            name{j} = strjoin(cellfun(@(f) gbd.ui.str(['cadmaterial_value_' lower(f)], lang{j}), ...
                NAMES(off), 'UniformOutput', false), ', ');
        end
        [state, why] = deal('finding', say('cadmaterial_values', name));
    end
end
rows = gbd.calc.check('material', say('cadmaterial_check'), state, NaN, NaN, '', why);

tolerance = gbd.cad.rule('volume_tol_plain');
if ~isempty(part.gear)
    tolerance = gbd.cad.rule('volume_tol_teeth');
end
[m, plan] = deal(RB.catia_mass_kg, part.mass_kg);
if isempty(plan) || ~(plan > 0)
    [state, plan, why] = deal('not_evaluated', NaN, say('cadcompare_no_plan'));
elseif isnan(m)
    [state, why] = deal('not_evaluated', say('cadcompare_no_row'));
else
    d = abs(m / plan - 1);
    [state, why] = deal('finding', say('cadcompare_tolerance', round(100 * d, 5), 100 * tolerance));
    if d <= tolerance
        state = 'pass';
    end
end
rows(2) = gbd.calc.check('catia_mass', say('cadmaterial_mass'), state, m, plan, 'kg', why);
end

function t = say(key, varargin)
t = gbd.calc.shared.say(key, varargin{:});
end
