function [um, crown] = helixOf(res, a, b)
%HELIXOF The helix correction and the crown of the design at a mesh of two shafts.
%   [um, crown] = gbd.calc.housingfea.helixOf(res, a, b) [µm] over the face width, for the mesh of the parts a and b
%   (their names in gbd.calc.housingfea.designHousing); 0 without one. um is positive where the shafts leave
%   each other towards the propeller: metal is then taken off at the engine end of the teeth. crown is
%   what goes off at both ends. They stand in res.detail.helix, a struct array with a, b, um and crown.

[um, crown] = deal(0);
if isfield(res, 'detail') && isstruct(res.detail) && isfield(res.detail, 'helix') && ~isempty(res.detail.helix)
    h = res.detail.helix;
    h = h(strcmp({h.a}, a) & strcmp({h.b}, b));
    um = sum([h.um]);
    if isfield(h, 'crown')
        crown = sum([h.crown]);
    end
end
end
