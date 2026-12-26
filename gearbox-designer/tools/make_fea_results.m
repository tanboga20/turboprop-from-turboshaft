function T = make_fea_results(engines, folder)
%MAKE_FEA_RESULTS Makes the finite element results that come with the app.
%   make_fea_results()                  for every engine of the library, into data/fea
%   make_fea_results(engines)           for these engines only, a name or a cell of names
%   make_fea_results(engines, folder)   into another folder
%   T = make_fea_results(...)           the results as a table (gbd.fea.library)
%
%   For each engine of the example list (gbd.lib.examples) it calculates the design of the
%   example in every gear layout that gives one (gbd.fea.libraryRuns) and, for each design,
%   the analyses of the FEA page (gbd.fea.analyses): the roots of the gears, the planet
%   carriers, the housing under load, the warm housing and the torsion of the drive train. It
%   writes
%     code.csv        the program and data files each analysis needs, with their hashes: the
%                     version of the calculation (gbd.fea.versions)
%     <engine>.mat    layouts, the layouts with their masses or the reason why there is no
%                     design; and records, the results with one drawing each
%     <engine>.csv    the same results as a table one can read
%   Run it from the root folder after gbd_setup. It needs the PDE Toolbox and stops without it.
%   An engine takes seven to eleven minutes on one computer (two of them for its designs, the rest for
%   the analyses). The engines do not depend on each other, so several computers can share them:
%   each makes its engines into a folder of its own, and the files of all are then put together in
%   data/fea. code.csv is the same from every computer with the same program.
%
%   Run it again before a release and whenever FeaResultsTest says that the results are out of
%   date: after a change of a design, of an analysis or of its texts.

arguments
    engines = {}
    folder {mustBeTextScalar} = ''
end
root = fileparts(fileparts(mfilename('fullpath')));
own = fullfile(root, 'data', 'fea');
folder = char(folder);
if isempty(folder)
    folder = own;
end
t = gbd.calc.shared.toolbox('pde');
if ~t.ok
    error('gbd:fea:toolbox', '%s', t.reason_en);
end
for d = {own, folder}
    if ~isfolder(d{1})
        mkdir(d{1});
    end
end
E = gbd.lib.examples();
every = cellstr(unique(E.example(E.param == "name_tr"), 'stable'));
if isempty(engines)
    engines = every;
end
engines = cellstr(engines);
if ~all(ismember(engines, every))
    error('gbd:fea:engine', 'Not an engine of the library: %s.', strjoin(setdiff(engines, every), ', '));
end
gbd.fea.writeVersions(own);
if ~strcmp(folder, own)
    copyfile(fullfile(own, 'code.csv'), folder);
end
for e = reshape(engines, 1, [])
    oneEngine(e{1}, folder);
end
T = gbd.fea.library('results', folder);
end

function oneEngine(engine, folder)
start = tic;
[res, layouts] = gbd.fea.libraryRuns(engine);
fprintf('%s: the designs after %.0f s\n', engine, toc(start));
records = [];
for L = layouts([layouts.ok])
    own = gbd.fea.designOf(res, L.arch);
    for A = gbd.fea.analyses()
        for c = gbd.fea.casesOf(own, A.id)
            r = gbd.fea.compute(c);
            fprintf('  %s %-12s %d  %6.1f s  %-13s %s\n', L.arch, A.id, c.part, r.seconds, ...
                gbd.fea.verdict(r).state, c.label_en);
            r.arch = L.arch;
            records = [records, r]; %#ok<AGROW>
        end
    end
end
file = fullfile(folder, [engine '.mat']);
save(file, 'layouts', 'records', '-v7');
gbd.io.writeAtomic(fullfile(folder, [engine '.csv']), listed(engine, records));
info = dir(file);
fprintf('%s: %d results, %.0f kB, %.0f s\n', engine, numel(records), info.bytes / 1024, toc(start));
end

function text = listed(engine, records)
% The results as lines: what decides, against its limit.
columns = {'engine', 'arch', 'analysis', 'part', 'label_tr', 'label_en', 'key', 'state', 'check', 'value', 'limit', ...
    'unit', 'seconds'};
lines = {strjoin(columns, ';')};
number = @(x) strrep(sprintf('%.6g', [x, NaN(1, isempty(x))]), 'NaN', '');
quoted = @(s) ['"' strrep(s, '"', '""') '"'];
for r = records
    V = gbd.fea.verdict(r);
    c = V.check;
    if isempty(c)
        c = struct('id', '', 'value', [], 'limit', [], 'unit', '');
    end
    lines{end + 1} = strjoin({engine, r.arch, r.analysis, number(r.part), quoted(r.label_tr), quoted(r.label_en), r.key, ...
        V.state, c.id, number(c.value), number(c.limit), c.unit, sprintf('%.0f', r.seconds)}, ';'); %#ok<AGROW>
end
text = [strjoin(lines, newline) newline];
end
