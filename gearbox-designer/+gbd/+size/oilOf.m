function oil = oilOf(res)
%OILOF The oil the teeth of a design ask for, over that of the pages.
%   oil = gbd.size.oilOf(res) has the fields
%     flow       oil at the tooth meshes, as a multiple of what their heat asks for [-]
%     colder_K   how much colder the oil enters than on the page [K]
%     Ra_um      the roughness of the flanks [µm], NaN: that of the page
%     oil        the id of the oil, '' that of the page. The app never sets it by itself: a
%                gearbox often shares its oil with the engine
%   from res.R.sized.oil (gbd.size.withRunning); 1, 0, NaN and '' without it.

oil = struct('flow', 1, 'colder_K', 0, 'Ra_um', NaN, 'oil', '');
if isfield(res, 'R') && isfield(res.R, 'sized') && isfield(res.R.sized, 'oil') && ~isempty(res.R.sized.oil)
    oil = res.R.sized.oil;
end
end
