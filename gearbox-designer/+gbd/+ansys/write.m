function files = write(A, folder, lang, step, parts)
%WRITE A folder that solves the housing of a design in ANSYS, with everything ANSYS needs.
%   files = gbd.ansys.write(A, folder, lang): A of gbd.ansys.model, folder where it goes (made when it is missing; one
%   that holds other things than an earlier package is refused), lang 'tr' or 'en' for its texts. The names of the
%   files are returned as a cellstr, below folder:
%     BENI_OKU.txt        what to do, on one page, in both languages
%     1_MAPDL.bat         solves the housing in ANSYS Mechanical APDL without a window and writes the comparison
%     2_WORKBENCH.bat     makes a project of ANSYS Workbench, solves it and writes the comparison
%     malzemeler.xml      the casting alloy for the Engineering Data of ANSYS (gbd.cad.writeMatml)
%     yukler.csv          the loads of every load set, seat by seat, for a spreadsheet
%     betik\...           the scripts the two .bat files start (cad_templates/ansys): the same in every package
%     veri\...            what belongs to this design:
%       ag.cdb              nodes, elements and material in the format of ANSYS, with the held nodes (HELD), those of
%                           each seat (SEAT_n) and those where the stress of a zone is read (ZONE_n) as components
%       yuk_k.mac           the forces on the nodes in load set k
%       yuva_n.txt          the weights that give the motion of seat n (A.seats(n).G)
%       sayilar.inp         how many load sets, seats and zones there are
%       uygulama.csv        the results of the app with the names of the seats and zones, for the comparison
%       dil.txt             the language of the messages
%       kenar.txt           for the STEP file: the inner (1) and the outer line (2) round the rim that is held
%       nokta.txt           and where the stress of each zone is read in it
%       parca.txt           and the names of the parts that make the housing
%   gbd.ansys.write(A, folder, lang, step, parts) puts the STEP file step of the gearbox beside them as
%   geometri\govde.stp: 2_WORKBENCH.bat then takes the housing from it instead of the mesh of the app. parts are the
%   names of the parts of the housing in it ('RGB-04-013').
%   The results of an earlier package in the folder are deleted, as they belong to another housing. ANSYS writes into
%   sonuc and calisma. No file holds a path or a name of this computer.
%   Errors: gbd:io:write, gbd:ansys:folder when folder holds other things.

if nargin < 4
    [step, parts] = deal('', {});
end
folder = char(folder);
if isfolder(folder) && ~isfile(fullfile(folder, 'veri', 'uygulama.csv')) && numel(dir(folder)) > 2
    error('gbd:ansys:folder', 'The folder %s holds other things.', folder);
end
from = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'cad_templates', 'ansys');
for d = {'', 'betik', fullfile('betik', 'mesaj'), 'veri', 'sonuc', 'geometri'}
    [ok, why] = mkdir(fullfile(folder, d{1}));
    if ~ok
        error('gbd:io:write', 'Cannot make the folder %s: %s', fullfile(folder, d{1}), why);
    end
end
for old = [dir(fullfile(folder, 'veri', 'yu*_*.*')); dir(fullfile(folder, 'sonuc', '*.csv')); ...
        dir(fullfile(folder, 'sonuc', '*.txt')); dir(fullfile(folder, 'geometri', 'govde.stp'))].'
    delete(fullfile(old.folder, old.name));
end

files = cell(1, 0);
for d = {'', 'betik', fullfile('betik', 'mesaj')}
    for f = dir(fullfile(from, d{1})).'
        if ~f.isdir
            files{end + 1} = fullfile(d{1}, f.name); %#ok<AGROW>
            gbd.io.writeAtomic(fullfile(folder, files{end}), @(tmp) copyOver(fullfile(f.folder, f.name), tmp));
        end
    end
end
M = gbd.cad.partMaterial(struct('kind', 'housing', 'material', 'a357', 'grade', A.alloy, 'fill', 1, 'file', ''));
gbd.cad.writeMatml(M, fullfile(folder, 'malzemeler.xml'), lang);
gbd.io.writeCsv(fullfile(folder, 'yukler.csv'), loadTable(A, lang), lang);
files = [files, {'malzemeler.xml', 'yukler.csv'}];

put('ag.cdb', @(fid) mesh(fid, A));
put('sayilar.inp', @(fid) counts(fid, A));
put('uygulama.csv', @(fid) results(fid, A, lang, M.name));
put('dil.txt', @(fid) fprintf(fid, '%s\r\n', lang));
put('kenar.txt', @(fid) fprintf(fid, '%d %.6f %.6f\r\n', [ones(1, size(A.rim{1}, 2)), 2 * ones(1, size(A.rim{2}, 2)); A.rim{:}]));
put('nokta.txt', @(fid) arrayfun(@(z) fprintf(fid, '%4d%14.5f%14.5f%14.5f\r\n', [repmat(z.number, 1, size(z.points, 2)); z.points]), A.zones));
put('parca.txt', @(fid) fprintf(fid, '%s\r\n', parts{:}));
for k = 1:numel(A.sets)
    put(sprintf('yuk_%d.mac', k), @(fid) forces(fid, A.sets(k).F));
end
for i = 1:numel(A.seats)
    put(sprintf('yuva_%d.txt', i), @(fid) fprintf(fid, ['%10d' repmat('%16.8E', 1, 18) '\r\n'], ...
        [A.seats(i).nodes; A.seats(i).G]));
end
if ~isempty(step)
    files{end + 1} = fullfile('geometri', 'govde.stp');
    gbd.io.writeAtomic(fullfile(folder, files{end}), @(tmp) copyOver(char(step), tmp));
end

    function put(name, writer)
        files{end + 1} = fullfile('veri', name);
        gbd.io.writeAtomic(fullfile(folder, files{end}), @(tmp) openFor(tmp, writer));
    end
end

function copyOver(from, to)
[ok, why] = copyfile(from, to, 'f');
if ~ok
    error('gbd:io:write', '%s', why);
end
fileattrib(to, '+w');
end

function openFor(file, writer)
fid = fopen(file, 'w', 'n', 'UTF-8');
closes = onCleanup(@() fclose(fid));
writer(fid);
end

% ================================================================ the files of ANSYS

function mesh(fid, A)
% Nodes, elements, material and components, as the command CDWRITE of ANSYS writes them.
[N, M] = deal(size(A.X, 2), size(A.T, 2));
fprintf(fid, '! the mesh of the app: mm, N, MPa, t/mm3\r\n/PREP7\r\nET,1,SOLID187\r\n');
fprintf(fid, 'MP,EX,1,%.10g\r\nMP,PRXY,1,%.10g\r\nMP,DENS,1,%.10g\r\n', A.E, A.nu, A.rho);
fprintf(fid, 'NBLOCK,6,SOLID,%9d,%9d\r\n(3i9,6e21.13e3)\r\n', N, N);
fprintf(fid, '%9d%9d%9d%21.12E%21.12E%21.12E\r\n', [1:N; zeros(2, N); A.X]);
fprintf(fid, 'N,R5.3,LOC,       -1,\r\nEBLOCK,19,SOLID,%9d,%9d\r\n(19i9)\r\n', M, M);
fprintf(fid, [repmat('%9d', 1, 19) '\r\n%9d%9d\r\n'], ...
    [repmat([1; 1; 1; 1; 0; 0; 0; 0; 10; 0], 1, M); 1:M; A.T]);
fprintf(fid, '%9d\r\n', -1);
component(fid, 'HELD', A.held);
for i = 1:numel(A.seats)
    component(fid, sprintf('SEAT_%d', i), A.seats(i).nodes);
end
for z = A.zones
    component(fid, sprintf('ZONE_%d', z.number), z.nodes);
end
end

function component(fid, name, nodes)
fprintf(fid, 'CMBLOCK,%-8s,NODE,%8d\r\n(8i10)\r\n', name, numel(nodes));
fprintf(fid, [repmat('%10d', 1, 8) '\r\n'], nodes(1:end - mod(end, 8)));
rest = nodes(end - mod(end, 8) + 1:end);
if ~isempty(rest)
    fprintf(fid, '%s\r\n', sprintf('%10d', rest));
end
end

function counts(fid, A)
fprintf(fid, 'N_LOAD=%d\r\nN_SEAT=%d\r\nN_ZONE=%d\r\n', numel(A.sets), numel(A.seats), numel(A.zones));
fprintf(fid, '*DIM,SEAT_N,ARRAY,%d\r\n', numel(A.seats));
for i = 1:numel(A.seats)
    fprintf(fid, 'SEAT_N(%d)=%d\r\n', i, numel(A.seats(i).nodes));
end
fprintf(fid, '*DIM,ZONE_NO,ARRAY,%d\r\n', numel(A.zones));
fprintf(fid, 'ZONE_NO(%d)=%d\r\n', [1:numel(A.zones); A.zones.number]);
end

function forces(fid, F)
name = 'XYZ';
for d = 1:3
    n = find(F(d, :));
    fprintf(fid, ['F,%d,F' name(d) ',%.9E\r\n'], [n; F(d, n)]);
end
end

% ================================================================ what the app found

function results(fid, A, lang, material)
% Rows as in the files of ANSYS: the kind, the load set, the seat or zone, up to six numbers, then a name.
fprintf(fid, 'kind,load,item,1,2,3,4,5,6,name\r\n');
row('design', 0, 0, [], A.(['name_' lang]));
row('material', 0, 0, [A.E, A.nu], material);
for i = 1:numel(A.seats)
    s = A.seats(i);
    row('place', 0, i, [s.x, s.y, s.z, s.D, s.B], seatName(s, lang));
end
for z = A.zones
    word = gbd.ui.str(['housingfea_zone_' z.id], lang);
    row('zone', 0, z.number, z.reach, sprintf(gbd.ui.str('ansyspack_zone', lang), word, short(z.reach, lang)));
end
for k = 1:numel(A.sets)
    t = A.sets(k);
    row('load', k, 0, [], t.(['label_' lang]));
    row('displacement', k, 0, t.u_max, '');
    row('reaction', k, 0, -t.total, '');
    for i = 1:numel(A.seats)
        row('force', k, i, t.load(:, i), '');
        row('seat', k, i, t.seat(:, i), '');
    end
    for z = 1:numel(A.zones)
        row('stress', k, A.zones(z).number, [t.peak(z); t.allowed(z); A.X(:, t.at(z))], '');
    end
end

    function row(kind, load, item, values, name)
        numbers = [arrayfun(@(v) sprintf('%.9g', v), reshape(values, 1, []), 'UniformOutput', false), cell(1, 6)];
        fprintf(fid, '%s,%d,%d,%s,"%s"\r\n', kind, load, item, strjoin(cellfun(@char, numbers(1:6), ...
            'UniformOutput', false), ','), strrep(name, '"', ''''));
    end
end

function C = loadTable(A, lang)
% The loads for a reader, a row for each seat of each load set. Those without a load have zeros.
heads = {'load', 'torque', 'weight', 'moment', 'thrust', 'no', 'seat', 'x', 'y', 'z', 'D', 'B', 'Fx', 'Fy', 'Fz', 'Mz'};
C = cellfun(@(h) gbd.ui.str(['ansyspack_col_' h], lang), heads, 'UniformOutput', false);
for t = A.sets
    for i = 1:numel(A.seats)
        s = A.seats(i);
        C(end + 1, :) = [{t.(['label_' lang])}, num2cell(round(t.given, 6, 'significant')), {i, seatName(s, lang)}, num2cell([s.x, s.y, s.z, s.D, s.B, ...
            round(t.load(:, i).', 6, 'significant') ./ [1 1 1 1000]])]; %#ok<AGROW>
    end
end
end

function t = seatName(s, lang)
word = @(kind, value) gbd.ui.str(['housingfea_' kind '_' value], lang);
t = sprintf('%s, %s, z = %s mm', word('part', s.part), word('role', s.role), short(s.z, lang));
end

function s = short(value, lang)
s = sprintf('%.3g', value);
if strcmp(lang, 'tr')
    s = strrep(s, '.', ',');
end
end
