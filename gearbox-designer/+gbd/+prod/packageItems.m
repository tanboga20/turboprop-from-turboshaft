function L = packageItems(C, lang)
%PACKAGEITEMS What the production package of a design holds, file by file.
%   L = gbd.prod.packageItems(C, lang): lang 'tr' or 'en', C a struct of what there is, every
%   field optional ([] for nothing):
%     res          the gbd.run result
%     plan         the numbered part plan of the CAD pages (gbd.cad.partPlan)
%     production   the production plan (gbd.prod.plan)
%     job          the last CATIA job (gbd.cad.writeJob or what its job.json holds)
%     jobIsCurrent whether that job builds the parts of plan
%     compare      gbd.cad.compare of the job
%     project      the project for its file (gbd.project.encode)
%     calcs        the calculators with a result: struct array entry, spec, in, out
%     sensitivity  the result of gbd.sens.run
%     status       T = f(), the state of its steps (gbd.status.now) for the report and the workbook
%     failures     F = f(), the failure analysis (gbd.failure.analysis) for the same two
%     handbook     M = f(), the maintenance plan (gbd.maint.plan) its handbook is written from
%     print        [ok, why] = f(html, pdf), the PDF printer
%     staging      a folder for the CATIA scripts while they are written (gbd.cad.writeJob)
%   L is a struct array in the order the files are written:
%     group     what it belongs to, one of gbd.prod.packageItems()
%     folder    its folder in the package, '/' between two levels
%     file      its name; '' for a tree, whose files get their names when they are written
%     tool      the id of the page it comes from
%     source    a file (or, for a tree, a folder) to copy, '' for none
%     write     f(target) that writes the file (or the tree below the folder target), []
%               for a copy
%     skip_tr, skip_en   why it is not in the package, '' for one that is
%   Nothing is written here and CATIA is not asked: files of CATIA are those of a job that has
%   run, and only when it was made for these parts. A job of another design is left out, which
%   its row says; the scripts are then written anew.
%
%   G = gbd.prod.packageItems() lists the groups: a struct array id, folder.

G = {
    'cad', 'CAD'; 'scripts', 'CAD'; 'drawings', 'Resimler'; 'exchange', 'Aktarım'; 'teeth', 'Aktarım'
    'workbook', 'Excel'; 'bom', 'Excel'; 'cutplan', 'Excel'; 'report', 'Raporlar'; 'handbook', 'Raporlar'
    'calcs', 'Raporlar'; 'script', 'Raporlar'; 'project', 'Raporlar'; 'sheets', 'Üretim'; 'prodbook', 'Üretim'; 'prices', 'Üretim'};
if nargin == 0
    L = struct('id', G(:, 1), 'folder', G(:, 2));
    L = reshape(L, 1, []);
    return
end
D = struct('res', [], 'plan', [], 'production', [], 'job', [], 'jobIsCurrent', false, 'compare', [], ...
    'project', [], 'calcs', [], 'sensitivity', [], 'status', [], 'failures', [], ...
    'handbook', [], 'print', [], 'staging', '');
for f = reshape(fieldnames(D), 1, [])
    if ~isfield(C, f{1})
        C.(f{1}) = D.(f{1});
    end
end
L = struct('group', {}, 'folder', {}, 'file', {}, 'tool', {}, 'source', {}, 'write', {}, 'skip_tr', {}, 'skip_en', {});
word = @(key) gbd.ui.str(['package_file_' key], lang);
base = 'RGB';
if ~isempty(C.plan)
    base = gbd.cad.asciiName(C.plan.project);
elseif ~isempty(C.production) && ~isempty(C.production.project)
    base = gbd.cad.asciiName(C.production.project);
end

% ---------------------------------------------------------------- CATIA
built = {};
current = ~isempty(C.job) && C.jobIsCurrent;
if current
    built = filesOf(fullfile(C.job.user, 'CAD'), {'.CATPart', '.CATProduct'});
end
for f = built
    copy('cad', 'CAD', f{1}, 'cad.parts');
end
if isempty(C.plan)
    skip('cad', 'cad.parts', 'package_no_design');
elseif ~isempty(C.job) && ~C.jobIsCurrent
    skip('cad', 'cad.parts', 'package_job_other', C.job.name);
elseif isempty(built)
    skip('cad', 'cad.parts', 'package_no_catia');
end
if isempty(C.plan)
    skip('scripts', 'cad.parts', 'package_no_design');
elseif ~isempty(built)
    skip('scripts', 'cad.parts', 'package_scripts_done');
elseif current
    tree('scripts', ['CAD/' word('scripts')], 'cad.parts', C.job.user, []);
else
    tree('scripts', ['CAD/' word('scripts')], 'cad.parts', '', @(to) writeScripts(C, to, lang));
end

% ---------------------------------------------------------------- drawings and exchange files
sheets = {};
exported = {};
if current
    sheets = [filesOf(fullfile(C.job.user, 'Resimler'), {'.CATDrawing', '.pdf'})];
    exported = filesOf(fullfile(C.job.user, 'Aktarım'), {'.stp', '.step', '.igs', '.iges', '.stl', '.dxf', '.pdf'});
end
for f = sheets
    copy('drawings', 'Resimler', f{1}, 'cad.drawings');
end
if isempty(sheets)
    skip('drawings', 'cad.drawings', 'package_no_drawings');
end
for f = exported
    copy('exchange', 'Aktarım', f{1}, 'cad.export');
end
if isempty(exported)
    skip('exchange', 'cad.export', 'package_no_exchange');
end
geared = [];
if ~isempty(C.plan)
    parts = reshape(C.plan.parts, 1, []);
    geared = parts(~cellfun(@isempty, {parts.gear}));
end
for p = geared
    write('teeth', 'Aktarım', [p.file '-' word('teeth') '.dxf'], 'cad.parts', @(to) gbd.cad.toothDxf(to, p, lang));
end
if isempty(geared)
    skip('teeth', 'cad.parts', 'package_no_design');
end

% ---------------------------------------------------------------- Excel
if isempty(C.res) && isempty(C.calcs)
    skip('workbook', 'reports.excel', 'package_no_design');
else
    write('workbook', 'Excel', 'gearbox_workbook.xlsx', 'reports.excel', ...
        @(to) gbd.report.writeWorkbook(to, C.res, C.calcs, lang, C.sensitivity, C.production, ...
        asked(C.status), asked(C.failures)));
end
if isempty(C.plan)
    skip('bom', 'cad.bom', 'package_no_design');
    skip('cutplan', 'production.cutplan', 'package_no_design');
else
    measured = [];
    if current
        measured = C.compare;
    end
    for ext = {'xlsx', 'csv'}
        write('bom', 'Excel', [base '-' gbd.ui.str('cadpages_bom_file', lang) '.' ext{1}], 'cad.bom', ...
            @(to) writeList(C.plan, measured, to, ext{1}, lang));
    end
    [in, out, entry] = cutPlan(C);
    if isempty(out)
        skip('cutplan', 'production.cutplan', 'package_no_bars');
    else
        write('cutplan', 'Excel', [word('cutplan') '.xlsx'], 'production.cutplan', ...
            @(to) sheetFile(to, entry, in, out, lang));
    end
end

% ---------------------------------------------------------------- reports
if isempty(C.res)
    skip('report', 'reports.report', 'package_no_design');
    skip('script', 'reports.script', 'package_no_design');
else
    tree('report', ['Raporlar/' word('report')], 'reports.report', '', @(to) writeReport(C, to, lang));
    write('script', 'Raporlar', 'gearbox_design.m', 'reports.script', @(to) gbd.report.writeScript(C.res, to));
end
if isempty(C.handbook)
    skip('handbook', 'production.maintenance', 'package_no_design');
else
    tree('handbook', 'Raporlar', 'production.maintenance', '', @(to) writeHandbook(C, to, lang));
end
if isempty(C.project)
    skip('project', 'reports.project', 'package_no_design');
else
    write('project', 'Raporlar', [base '.rgbproj.json'], 'reports.project', @(to) gbd.project.write(to, C.project));
end
for c = reshape(C.calcs, 1, [])
    title = c.entry.(['title_' lang]);
    name = regexprep(title, '[<>:"/\\|?*]', '-');
    tree('calcs', ['Raporlar/' word('calcs')], c.entry.id, '', @(to) printed(C, to, name, ...
        gbd.report.calcHtml(c.entry, c.spec, c.in, c.out, lang)));
end
if isempty(C.calcs)
    skip('calcs', 'reports.excel', 'package_no_calcs');
end

% ---------------------------------------------------------------- production
Q = C.production;
if isempty(Q) || isempty(Q.items)
    for g = {'sheets', 'prodbook', 'prices'}
        skip(g{1}, 'production.sheet', 'package_no_design');
    end
    return
end
for k = 1:numel(Q.items)
    name = gbd.tools.production.PartPage.sheetName(Q.items(k).part, lang);
    tree('sheets', 'Üretim', 'production.sheet', '', @(to) printed(C, to, name, gbd.report.prodSheetHtml(Q, k, lang)));
end
write('prodbook', 'Üretim', [base '-' gbd.ui.str('prodpage_file_workbook', lang) '.xlsx'], 'production.sheet', ...
    @(to) gbd.report.prodWorkbook(to, Q, lang));
if height(Q.settings.rates) == 0
    skip('prices', 'production.cost', 'package_no_prices');
else
    write('prices', 'Üretim', [gbd.ui.str('prodoutput_file_shop', lang) '.csv'], 'production.cost', ...
        @(to) gbd.prod.writeShop(to, Q.settings.rates, lang));
end

    function add(group, folder, file, tool, source, fcn, why)
        L(end + 1) = struct('group', group, 'folder', folder, 'file', file, 'tool', tool, 'source', source, ...
            'write', fcn, 'skip_tr', why{1}, 'skip_en', why{2});
    end

    function copy(group, folder, source, tool)
        [~, name, ext] = fileparts(source);
        add(group, folder, [name ext], tool, source, [], {'', ''});
    end

    function write(group, folder, file, tool, fcn)
        add(group, folder, file, tool, '', fcn, {'', ''});
    end

    function tree(group, folder, tool, source, fcn)
        add(group, folder, '', tool, source, fcn, {'', ''});
    end

    function skip(group, tool, key, varargin)
        add(group, G{strcmp(G(:, 1), group), 2}, '', tool, '', [], gbd.calc.shared.say(key, varargin{:}));
    end
end

function list = filesOf(folder, kinds)
% The files of these kinds in a folder, a cell row of paths in the order of their names.
d = dir(folder);
d = d(~[d.isdir]);
[~, ~, ext] = cellfun(@fileparts, {d.name}, 'UniformOutput', false);
d = d(ismember(lower(ext), lower(kinds)));
list = reshape(fullfile(folder, {d.name}), 1, []);
if isempty(d)
    list = cell(1, 0);
end
end

function writeScripts(C, to, lang)
% The scripts of the parts and the assembly with their note, as a job that has not run.
root = tempname;
mkdir(root);
clean = onCleanup(@() rmdir(root, 's'));
opts = struct('lang', lang, 'staging', C.staging);
if isempty(opts.staging)
    opts = rmfield(opts, 'staging');
end
J = gbd.cad.writeJob(C.plan, root, opts);
copyfile(J.user, to, 'f');
rmdir(J.stage, 's');                       % run_all.bat makes it anew where it is run
end

function writeList(P, measured, to, kind, lang)
% The parts list under the very name of the package.
[T, S] = gbd.cad.bom(P, measured, lang);
[folder, name] = fileparts(to);
F = gbd.cad.writeBom(T, S, folder, name, lang, {kind});
if ~strcmpi(F.(kind), to)
    movefile(F.(kind), to, 'f');
end
end

function [in, out, entry] = cutPlan(C)
% The calculation of the bar cutting plan: that of its page when it has one, else the blanks
% of the design on the bars the page starts with.
E = gbd.tools.catalog('All');
entry = E(strcmp({E.id}, 'production.cutplan'));
for c = reshape(C.calcs, 1, [])
    if strcmp(c.entry.id, entry.id)
        [in, out] = deal(c.in, c.out);
        return
    end
end
[in, out] = deal([]);
sets = gbd.calc.cutplan.designSets(C.res);
if ~isempty(sets)
    in = gbd.calc.defaults(gbd.calc.cutplan.spec());
    in.blanks = sets(1).values.blanks;
    out = gbd.calc.cutplan.compute(in);
end
end

function sheetFile(to, entry, in, out, lang)
[X, name] = gbd.report.calcSheet(entry, entry.calc(), in, out, lang);
gbd.io.writeAtomic(to, @(tmp) writecell(X, tmp, 'Sheet', name, 'UseExcel', false));
end

function writeReport(C, to, lang)
% The design report as a web page with its pictures, and as a PDF beside it.
html = gbd.report.writeHtml(C.res, to, lang, C.sensitivity, asked(C.status), asked(C.failures));
if ~isempty(C.print)
    C.print(html, fullfile(to, 'report.pdf'));
end
end

function v = asked(f)
% What f gives, worked out only when its file is written; [] when nobody gives it.
v = [];
if ~isempty(f)
    v = f();
end
end

function writeHandbook(C, to, lang)
% The maintenance handbook and its tables. Planning it takes a while, so it is done here.
if isempty(C.print)
    C.print = @(html, pdf) deal(false, 'no_edge');
end
gbd.maint.write(to, C.handbook(), lang, 'Print', C.print);
end

function printed(C, to, name, html)
% A page as PDF, as a web page when there is no printer or it fails.
page = [tempname '.html'];
gbd.io.writeAtomic(page, html);
clean = onCleanup(@() delete(page));
if isempty(C.print) || ~C.print(page, fullfile(to, [name '.pdf']))
    gbd.io.writeAtomic(fullfile(to, [name '.html']), html);
end
end
