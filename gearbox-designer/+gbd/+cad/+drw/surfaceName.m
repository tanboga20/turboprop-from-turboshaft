function t = surfaceName(part, s)
%SURFACENAME A surface of a part in words, {tr, en}.
%   t = gbd.cad.drw.surfaceName(part, s): s is one of part.surfaces (gbd.cad.newPart). The
%   word for its type (dictionary: drwtol_surface_<type>), with the number its id ends in
%   ('pin_bore_3': pim deliği 3) or, where the part has more surfaces of the type and they
%   have no number, with its place along the axis (dişli alnı, z = 40 mm).

say = @gbd.calc.shared.say;
t = say(['drwtol_surface_' s.type]);
number = regexp(s.id, '(?<=_)\d+$', 'match', 'once');
if ~isempty(number)
    t = strcat(t, {' '}, number);
elseif nnz(strcmp({part.surfaces.type}, s.type)) > 1
    if s.z1 - s.z0 < 1e-6
        t = say('drwtol_name_plane', t, round(s.z0, 2));
    else
        t = say('drwtol_name_span', t, round(s.z0, 2), round(s.z1, 2));
    end
end
end
