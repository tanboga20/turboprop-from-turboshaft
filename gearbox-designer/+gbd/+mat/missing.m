function names = missing(part, id)
%MISSING What the calculation of a part needs of a material and no source gives.
%   names = gbd.mat.missing(part, id) for a component of gbd.mat.data('components') and a grade
%   is a cellstr with the properties (gbd.mat.data('properties')) that are not known, {} when the
%   app can calculate the part with this grade. 'class' stands for the strength class of the
%   teeth (gbd.mat.gearClass): the app has them for carburized and nitrided gears only. 'all' stands
%   for a grade of which the library has no value, or only its hardness: it has no public data sheet.
%   A steel without a density or a modulus of its own takes those of the mass model and of the
%   shafts (7.85 g/cm³, 205 GPa; gbd.mat.put): they hardly differ from steel to steel. A steel
%   without a fatigue strength takes half of its tensile strength, as the shaft check does. Any
%   other metal needs its own values.

G = gbd.mat.data('grades');
steel = G.family(G.id == string(id)) == "steel";
switch part
    case {'gear', 'ring'}
        need = {};
    case 'shaft'
        need = {'Rm', 'Rp02'};
        if ~steel
            need = [need, {'E', 'fatigue'}];
        end
    case 'carrier'
        need = {'Rp02'};
        if ~steel
            need = [need, {'E'}];
        end
    case 'housing'
        need = {'E', 'Rm', 'Rp02'};
    otherwise
        need = {};
end
if ~steel
    need = [{'rho'}, need];
end
V = gbd.mat.data('values');
if ~any(V.grade == string(id) & ~contains(V.property, '_HRC_'))
    names = {'all'};
    return
end
names = need(cellfun(@(p) isnan(gbd.mat.value(id, p, 20)), need));
if any(strcmp(part, {'gear', 'ring'})) && isnan(gbd.mat.gearClass(id, 'MQ'))
    names{end + 1} = 'class';
end
end
