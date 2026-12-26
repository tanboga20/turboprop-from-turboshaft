function files = writeMaterials(P, folder, lang)
%WRITEMATERIALS The materials of a CATIA job for CATIA and for ANSYS.
%   files = gbd.cad.writeMaterials(P, folder, lang): P a numbered part plan, folder the job
%   folder of the user, lang the language of the texts. The files, whose names (below folder)
%   are returned as a cellstr:
%     Betikler\malzemeler.vbs      the list catlib.vbs makes the CATIA library of
%     ANSYS\malzemeler.xml         the same materials for the Engineering Data of ANSYS
%                                  (gbd.cad.writeMatml)
%     ANSYS\malzeme-ata.py         a script for ANSYS Mechanical that gives every body the
%                                  material of its part, as a STEP file carries none
%                                  (cad_templates/malzeme-ata.py), ASCII
%     ANSYS\parca-malzeme.csv      part by part: number, name, quantity, material, its values,
%                                  volume, mass and what to know about it
%     ANSYS\ANSYS_NASIL_ACILIR.txt how to open the design in ANSYS, in both languages
%   Errors: gbd:io:write, those of gbd.cad.partMaterial.

[M, of] = gbd.cad.planMaterials(P);
parts = listOf(P.parts);
bought = parts(of == 0);                   % a bought part of the oil system has no material
parts = parts(of > 0);
of = of(of > 0);
files = {'Betikler\malzemeler.vbs', 'ANSYS\malzemeler.xml', 'ANSYS\malzeme-ata.py', ...
    'ANSYS\parca-malzeme.csv', 'ANSYS\ANSYS_NASIL_ACILIR.txt'};
for d = {'Betikler', 'ANSYS'}
    [ok, why] = mkdir(fullfile(folder, d{1}));
    if ~ok
        error('gbd:io:write', 'Cannot make the folder %s: %s', fullfile(folder, d{1}), why);
    end
end
at = fullfile(folder, files);
gbd.io.writeAtomic(at{1}, gbd.cad.vbs.materialList(M));
gbd.cad.writeMatml(M, at{2}, lang);
gbd.io.writeAtomic(at{3}, script(parts, M(of), bought, lang));
gbd.io.writeCsv(at{4}, list(parts, M(of), lang), lang);
gbd.io.writeAtomic(at{5}, howTo());
end

function txt = script(parts, M, bought, lang)
% The template with the parts and the messages in it. Letters outside ASCII are written as
% \uXXXX, as Python 2.7 reads a file without a declared encoding as ASCII.
row = cell(1, numel(parts));
for k = 1:numel(parts)
    p = parts{k};
    row{k} = sprintf('    (%s, %s, %s, %.10g),', python(p.partNo), python(p.file), python(M(k).name), p.volume_mm3);
end
own = cellfun(@(p) sprintf('    (%s, %s),', python(p.partNo), python(p.file)), bought, 'UniformOutput', false);
key = {'done', 'volume', 'bought', 'unknown', 'refused'};
text = cellfun(@(k) sprintf('    "%s": %s,', k, python(gbd.ui.str(['cadmaterial_ansys_' k], lang))), key, ...
    'UniformOutput', false);
file = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'cad_templates', 'malzeme-ata.py');
txt = strrep(fileread(file), sprintf('\r\n'), newline);
txt = strrep(strrep(txt, '@PARTS@', strjoin(row, newline)), '@TEXT@', strjoin(text, newline));
txt = strrep(txt, '@BOUGHT@', strjoin(own, newline));
txt = strrep(txt, newline, sprintf('\r\n'));
end

function s = python(text)
% A text as a Python literal of ASCII characters.
s = '';
for c = char(text)
    if any(c == '"\')
        s = [s '\' c]; %#ok<AGROW>
    elseif c < ' ' || c > '~'
        s = [s sprintf('\\u%04x', double(c))]; %#ok<AGROW>
    else
        s = [s c]; %#ok<AGROW>
    end
end
s = ['u"' s '"'];
end

function C = list(parts, M, lang)
% The cells of parca-malzeme.csv, its headings first.
heads = {'part_no', 'name', 'qty', 'material', 'rho', 'e', 'nu', 'alpha', 'rp02', 'rm', 'volume', 'mass', 'note'};
C = cell(numel(parts) + 1, numel(heads));
C(1, :) = cellfun(@(h) gbd.ui.str(['cadmaterial_col_' h], lang), heads, 'UniformOutput', false);
for k = 1:numel(parts)
    [p, m] = deal(parts{k}, M(k));
    C(k + 1, :) = {p.partNo, p.(['name_' lang]), p.qty, m.name, m.rho, m.E, m.nu, m.alpha, m.Rp02, m.Rm, ...
        p.volume_mm3, p.mass_kg, m.(['text_' lang])};
end
empty = cellfun(@(c) isnumeric(c) && isscalar(c) && isnan(c), C);
C(empty) = {[]};
end

function txt = howTo()
% ANSYS_NASIL_ACILIR.txt in both languages, with a byte order mark for the Windows editor.
key = {'title', '', 'files', 'file_xml', 'file_py', 'file_csv', '', 'project', 'import', 'geometry', ...
    'assign', 'check', '', 'direct', 'direct_use', '', 'bearings', '', 'tried'};
part = cell(1, 2);
lang = {'tr', 'en'};
for j = 1:2
    line = cell(size(key));
    for k = 1:numel(key)
        line{k} = '';
        if ~isempty(key{k})
            line{k} = gbd.ui.str(['cadmaterial_howto_' key{k}], lang{j});
        end
    end
    part{j} = strjoin(line, newline);
end
txt = [char(65279) strrep(strjoin(part, sprintf('\n\n%s\n\n', repmat('-', 1, 60))), newline, sprintf('\r\n')) ...
    sprintf('\r\n')];
end
