function txt = materialList(M)
%MATERIALLIST The list from which catlib.vbs makes the material library of a job.
%   txt = gbd.cad.vbs.materialList(M): M the materials of gbd.cad.planMaterials, txt the text
%   of malzemeler.vbs, ASCII with CR LF line ends. Each row holds the name and, as texts with
%   their units, which CATIA wants, density, Young's modulus, Poisson's ratio, thermal
%   expansion and yield strength; "" for an unknown value.

row = cell(1, numel(M));
for k = 1:numel(M)
    m = M(k);
    value = {quantity(m.rho, 'kg_m3'), quantity(m.E, 'MPa'), quantity(m.nu, ''), ...
        quantity(m.alpha, '_Kdeg'), quantity(m.Rp02, 'MPa')};
    row{k} = sprintf('    Array(%s, %s)', gbd.cad.vbs.lit(m.name), strjoin(value, ', '));
end
txt = strjoin({'SetLocale 1033'
    ''' malzemeler.vbs - the materials of the job: name, density, Young''s modulus, Poisson''s'
    ''' ratio, thermal expansion, yield strength. catlib.vbs makes malzemeler.CATMaterial of it.'
    'Dim MaterialList'
    ['MaterialList = Array( _' newline strjoin(row, [', _' newline]) ')']
    ''}, newline);
txt = strrep(txt, newline, sprintf('\r\n'));
end

function s = quantity(x, unit)
s = '""';
if ~isnan(x)
    s = ['"' gbd.cad.vbs.num(x) unit '"'];
end
end
