function [list, text] = exportScripts(P)
%EXPORTSCRIPTS The scripts that write the parts and the assembly of a plan in other formats.
%   [list, text] = exportScripts(P), P a numbered part plan. list is a struct array, one
%   element per part and one for the assembly (when the plan gives one):
%     file      'aktar-RGB-01-001.vbs'
%     partId    id of the part, or 'assembly'
%     name      'RGB-01-001', the name of its files in Aktarim
%     document  'RGB-01-001.CATPart', in CAD
%     formats   {'stp', 'igs', 'stl'}; {'stp', 'igs'} for the assembly, of which CATIA writes
%               no STL
%   text has the text of each, a cell (gbd.cad.vbs.exportScript).

list = struct('file', {}, 'partId', {}, 'name', {}, 'document', {}, 'formats', {});
for p = listOf(P.parts)
    add(p{1}.id, p{1}.file, '.CATPart', {'stp', 'igs', 'stl'});
end
A = gbd.cad.assemblyPlan(P);
if ~isempty(A)
    add('assembly', A.normal.file, '.CATProduct', {'stp', 'igs'});
end
text = arrayfun(@(s) gbd.cad.vbs.exportScript(s.name, s.document, s.formats), list, 'UniformOutput', false);

    function add(id, name, ext, formats)
        list(end + 1) = struct('file', ['aktar-' name '.vbs'], 'partId', id, 'name', name, ...
            'document', [name ext], 'formats', {formats});
    end
end
