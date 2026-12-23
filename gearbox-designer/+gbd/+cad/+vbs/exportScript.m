function txt = exportScript(name, document, formats)
%EXPORTSCRIPT The CATIA script that writes a saved part or product in exchange formats.
%   txt = gbd.cad.vbs.exportScript(name, document, formats)
%     name       the exported files are Aktarim\<name>.<format>
%     document   file in the folder CAD, 'RGB-01-001.CATPart' or 'RGB-montaj.CATProduct'
%     formats    cellstr of 'stp', 'igs' and 'stl', in the order they are written
%   txt is the text of aktar-<name>.vbs, ASCII with CR LF line ends.
%
%   Started with formats as arguments the script writes only these, else all of them. A file
%   that is there is left as it is. The document is opened, only read, and closed again. While
%   the script runs CATIA is set to AP214 for STEP, to one whole file for an assembly and to
%   triangles within rule('stl_sag') of the surface; the settings of the user are put back at
%   its end. The headers name neither the user nor the computer (see catlib.vbs). For a part
%   its area is measured too, which the surfaces of its IGES file are compared with.
%   The report is GeriOkuma\aktar-<name>.csv, with a row export per file.

lit = @gbd.cad.vbs.lit;
step = {'OpenSaved', sprintf('OpenSaved %s', lit(document))};
if endsWith(document, '.CATPart')
    step(end + 1, :) = {'Area', 'MeasureArea'};
end
for f = reshape(cellstr(formats), 1, [])
    step(end + 1, :) = {f{1}, sprintf('If Wants(%s) Then ExportAs %s, %s', lit(f{1}), lit(name), lit(f{1}))}; %#ok<AGROW>
end
step(end + 1, :) = {'CloseSaved', 'CloseSaved'};
line = {gbd.cad.vbs.loadLibrary(sprintf('aktar-%s.vbs - %s in other formats', name, name))
    sprintf('OpenReport %s', lit(['aktar-' name]))
    'Connect'
    'On Error Resume Next'
    ''
    'BeginStep "Settings"'
    sprintf('UseExportSettings %s', gbd.cad.vbs.num(gbd.cad.rule('stl_sag')))
    'Check'};
for k = 1:size(step, 1)
    line = [line; {''; ['BeginStep ' lit(step{k, 1})]; step{k, 2}; 'Check'}]; %#ok<AGROW>
end
txt = strrep(strjoin([line; {''; 'EndReport'; ''}], newline), newline, sprintf('\r\n'));
end
