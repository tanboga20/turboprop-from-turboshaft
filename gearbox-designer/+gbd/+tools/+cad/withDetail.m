function res = withDetail(res, saved, chosen)
%WITHDETAIL A design with the housing and the parts that their page found for it.
%   res = gbd.tools.cad.withDetail(res, saved, chosen): res a gbd.run result or [], saved the inputs of the tool
%   'cad.mounts' ([] before any). When they belong to this design (gbd.tools.cad.designMark), res.detail
%   gets walls, ribs and helix of the housing (gbd.calc.housingfea.sizeHousing), wider where its diameter grew
%   for the oil (gbd.cad.oil.sumpWider), with planetary stages carriers
%   (gbd.calc.carrierfea.sizeCarriers) and, with planets that drive the propeller, coupling, mount and
%   crown_um; everything that reads the design then has the same parts, and its mass is that of these parts
%   (gbd.arch.massOf). chosen are the inputs of the tool 'cad.parts': the catalogue bearings chosen for the loads of
%   this design (gbd.tools.cad.chosenBearings) become res.detail.bearings, so that the housing drawn and the housing
%   sized and checked have the same nose and the same seats.

if ~isstruct(res) || ~isfield(res, 'ok') || ~isequal(res.ok, true)
    return
end
if nargin > 2
    B = gbd.tools.cad.chosenBearings(res, chosen);
    if ~isempty(B)
        res = withPlace(res);
        res.detail.bearings = B;
    end
end
if ~isstruct(saved) || ~isfield(saved, 'of') || ~strcmp(saved.of, gbd.tools.cad.designMark(res))
    return
end
has = @(f) isfield(saved, f) && istable(saved.(f));
if ~has('steps') && ~has('walls')
    return
end
res = withPlace(res);
if has('steps') && isfield(saved, 'took') && saved.took > 0
    row = saved.steps(saved.took, :);
    [res.detail.coupling, res.detail.mount, res.detail.crown_um] = deal(char(row.coupling), char(row.mount), row.crown_um);
    if isnan(row.crown_um)
        res.detail.crown_um = [];
    end
end
if has('walls')
    res = gbd.calc.housingfea.withWalls(res, saved.walls.after.');
    if isfield(saved, 'ribs') && numel(saved.ribs) == 2 && saved.ribs(2) > 0
        res.detail.ribs.n = saved.ribs(2);
    end
    if isfield(saved, 'wider') && isequal(saved.wider > 0, true)
        res.detail.wider = saved.wider;
    end
    res.detail.helix = rows(saved, 'helix', struct('a', {}, 'b', {}, 'um', {}, 'crown', {}));
end
if has('carriers')
    res.detail.carriers = rows(saved, 'carriers', []);
end
[m, drawn] = gbd.arch.massOf(res.R.best);
if drawn && isfield(saved, 'mass') && numel(saved.mass) == 2 && all(isfinite(saved.mass))
    res.R.best.mass.drawn = m + saved.mass(2) - saved.mass(1);
end
end

function res = withPlace(res)
if ~isfield(res, 'detail') || ~isstruct(res.detail) || ~isscalar(res.detail)
    res.detail = struct();
end
end

function s = rows(saved, field, s)
if isfield(saved, field) && istable(saved.(field)) && height(saved.(field)) > 0
    s = reshape(table2struct(saved.(field)), 1, []);
end
end
