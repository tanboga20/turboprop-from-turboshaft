function oil = oilOf(res)
%OILOF The oil the teeth of a design ask for, over that of the pages.
%   oil = gbd.size.oilOf(res) has the fields
%     flow       oil at the tooth meshes, as a multiple of what their heat asks for [-]
%     colder_K   how much colder the oil enters than on the page [K]
%     Ra_um      the roughness of the flanks [µm], NaN: that of the page
%     oil        the id of the oil, '' that of the page. The app never sets it by itself: a
%                gearbox often shares its oil with the engine
%     bearings   the bearings that need more than that, a struct: by the loss of the bearing
%                (gbd.calc.efficiency.designLosses) its oil over what its heat asks for [-]
%   from res.R.sized.oil and .brg_oil (gbd.size.withRunning); 1, 0, NaN, '' and no field without
%   them.

oil = struct('flow', 1, 'colder_K', 0, 'Ra_um', NaN, 'oil', '');
if isfield(res, 'R') && isfield(res.R, 'sized') && isfield(res.R.sized, 'oil') && ~isempty(res.R.sized.oil)
    oil = res.R.sized.oil;
end
oil.bearings = struct();
if isfield(res, 'R') && isfield(res.R, 'sized') && isfield(res.R.sized, 'brg_oil') && ~isempty(res.R.sized.brg_oil)
    oil.bearings = res.R.sized.brg_oil;
end
end
