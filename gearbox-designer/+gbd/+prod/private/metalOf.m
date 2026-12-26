function f = metalOf(part)
%METALOF The family of the metal of a part.
%   f = metalOf(part): 'steel', 'stainless', 'aluminium', 'magnesium' or 'titanium' by part.material, a class of
%   gbd.cad.material or a grade of the library; '' for a part whose material only its maker knows.
%   'stainless' stands for the austenitic ones, which no magnet holds (304, 321, 347, A286). A stainless
%   steel that is hardened, as Pyrowear 675, is made and inspected as any other 'steel'.

switch part.material
    case {'carb_steel', 'nitr_steel', 'bearing_steel'}
        f = 'steel';
    case {'a357', 'al6061'}
        f = 'aluminium';
    case {'stainless', 'steel_304'}
        f = 'stainless';
    case ''
        f = '';
    otherwise
        f = char(gbd.mat.grade(part.material).family);
        if strcmp(f, 'stainless') && ~any(strcmp(part.material, {'321', '347', 'A286'}))
            f = 'steel';
        end
end
end
