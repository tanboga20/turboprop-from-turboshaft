function txt = exportScript(name, document, formats)
%EXPORTSCRIPT The CATIA script that writes a saved part or product in exchange formats.
%   txt = gbd.cad.vbs.exportScript(name, document, formats)
%     name       the exported files are Aktarim\<name>.<format>
%     document   file in the folder CAD, 'RGB-01-001.CATPart' or 'RGB-montaj.CATProduct'
%     formats    cellstr of 'stp', 'igs' and 'stl', in the order they are written
%   txt is the text of aktar-<name>.wsf (gbd.cad.vbs.scriptFile).
%
%   Started with formats as arguments the script writes only these, else all of them. A file
%   that is there is left as it is. The document is opened, only read, and closed again. While
%   the script runs CATIA is set to AP214 for STEP, to one whole file for an assembly and to
%   triangles within rule('stl_sag') of the surface; the settings of the user are put back at
%   its end. The headers name neither the user nor the computer (see catlib.vbs). For a part
%   its area is measured too, which the surfaces of its IGES file are compared with.
%   The report is GeriOkuma\aktar-<name>.csv, with a row export per file.

lit = @gbd.cad.vbs.lit;
word = {'stp', 'STEP'; 'igs', 'IGES'; 'stl', 'STL, a net of triangles'};
line = {''; ''' The report of this run.'
    sprintf('OpenReport %s', lit(['aktar-' name]))
    'Connect'
    'On Error Resume Next'};
add('The settings of CATIA for these files; the largest gap [mm] between a triangle and its surface', 'Settings', ...
    sprintf('UseExportSettings %s', gbd.cad.vbs.num(gbd.cad.rule('stl_sag'))));
add('The saved document, only read', 'OpenSaved', sprintf('OpenSaved %s', lit(document)));
if endsWith(document, '.CATPart')
    add('The area of the part, to compare the surfaces of the IGES file with', 'Area', 'MeasureArea');
end
for f = reshape(cellstr(formats), 1, [])
    add(['The document as ' word{strcmp(word(:, 1), f{1}), 2}], f{1}, ...
        sprintf('If Wants(%s) Then ExportAs %s, %s', lit(f{1}), lit(name), lit(f{1})));
end
add('The document closed', 'CloseSaved', 'CloseSaved');
txt = gbd.cad.vbs.scriptFile(['aktar-' name '.wsf'], sprintf(['writes %s in other formats into the folder Aktarim. ' ...
    'With one or more of the words %s behind its name it writes only these'], document, strjoin(cellstr(formats), ', ')), ...
    [line; {''; 'EndReport'}]);

    function add(about, step, call)
        line = [line; gbd.cad.vbs.step(about, step, call)];
    end
end
