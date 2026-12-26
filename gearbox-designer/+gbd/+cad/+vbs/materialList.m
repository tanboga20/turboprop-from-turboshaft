function txt = materialList(M)
%MATERIALLIST The table from which catlib.vbs makes the material library of a job.
%   txt = gbd.cad.vbs.materialList(M): M the materials of gbd.cad.planMaterials, txt the text
%   of malzemeler.csv (gbd.cad.vbs.table). Each row holds the name, the density, Young's modulus,
%   Poisson's ratio, the thermal expansion and the yield strength; an unknown value is empty.

rows = cell(0, 6);
if ~isempty(M)                             % the job of a propeller blade has no material
    value = [[M.rho]', [M.E]', [M.nu]', [M.alpha]', [M.Rp02]'];
    rows = [{M.name}', num2cell(value)];
    rows([false(numel(M), 1), isnan(value)]) = {''};
end
txt = gbd.cad.vbs.table({'material', 'density [kg/m3]', 'Young''s modulus [MPa]', 'Poisson''s ratio [-]', ...
    'thermal expansion [1/K]', 'yield strength [MPa]'}, rows);
end
