function varargout = GearboxDesignerMain(varargin)
%GEARBOXDESIGNERMAIN Entry point of the trial executable GearboxDesigner.exe (build_exe).
%   GearboxDesignerMain() opens the app window (GearboxDesigner) and returns when it is
%   closed; the executable then ends, as no visible window is left.
%
%   J = GearboxDesignerMain('--selftest', jsonFile) tries, in a hidden window, what
%   can break only in the compiled app, one step after the other:
%     window   the window opens: uifigure, uihtml, the dictionary (data/strings.csv
%              and the files of data/strings), engines.csv and propellers.csv
%     study    the library entries study_t700 and study_pc12, then every other input
%              of the study (gbd.lib.studyCase) in definition order, as enterStudy
%              does: no conflict, and Compute is on
%     compute  Compute gives a result, and it passed
%     formula  the formula of the first stage drawn as a PNG by gbd.report.texImage
%              (the LaTeX interpreter, exportgraphics), which imfinfo reads
%     fea      the FEA set data/fea_t700 read (gbd.fea.load: the app shows that error
%              on its FEA page, so it is tried apart) and FE-06 drawn as a PNG
%              (gbd.fea.drawFigure)
%     report   the HTML report written (exportReport): report/index.html and at
%              least 12 images in report/img
%     shell    the menu shows the groups of the tool catalog (gbd.tools.catalog) in
%              its order, each with its tools, and the 3-D view (design.view) opens
%              with no error kept in the window (LastError), drawing the computed
%              design when there is one
%     tool     the first calculator of the menu (a calc.* tool) opens on its standard
%              page, Compute with its default inputs gives a result, and that result
%              follows the contract of a calculator (gbd.calc.validateOut)
%   Each step runs in its own try, and only when the step it needs passed (study
%   needs window, compute needs study, formula and report need compute, shell and tool
%   need window; fea none); a step that does not run fails. jsonFile is then written
%   (jsonencode, UTF-8) with, in this order:
%     ok            every check passed
%     best_mass_kg  mass of the selected design (app.Result.R.best.mass.total), NaN
%                   (null) without a result that passed
%     n_designs     valid designs per planet count (app.Result.R.n_designs), [] then
%     fea_items, fea_excluded   items and results not shown of the FEA set, NaN
%                   (null) when it cannot be read
%     tools         the ids of the tools the menu lists, in menu order ([] without a
%                   window)
%     checks        the eight steps above, each true or false
%     matlabroot    in the executable, the root of the runtime that runs it
%     message       '' or the first step that failed and why: the error, for
%                   compute the run's message_en (the status line without a result),
%                   else the condition that did not hold
%   jsonencode writes every digit a double needs, with a decimal point in any locale
%   (%.10g would round 78.71 kg to 8 decimals, by up to 5e-9). The window and the
%   temporary folder are removed, no figure is left open; J is the struct written. In
%   the executable the process then ends: exit code 0 when ok, else the message on the
%   standard output and exit code 1. In MATLAB it never exits and does not raise for a
%   step that failed: it returns J.
%
%   Any other call (an unknown argument, --selftest without a file, more arguments)
%   raises gbd:main:usage with the usage text, and a jsonFile that cannot be written
%   gbd:main:write; the executable writes the text on the standard output and exits
%   with code 1. Arguments may be char or string; the executable gives them as char.
%   The function does not change the path (gbd_setup, addpath): in the executable it
%   is fixed when the executable is built, in MATLAB the caller sets it (gbd_setup), or
%   the app window does when the legacy sizing is not on it.

if nargin == 0
    app = GearboxDesigner();
    waitfor(app.UIFigure);
    return
end
try
    J = selfTest(selftestFile(varargin));
catch err
    if ~isdeployed
        rethrow(err);
    end
    fprintf('%s\n', err.message);
    exit(1);
end
if isdeployed
    if ~J.ok
        fprintf('%s\n', J.message);
        exit(1);
    end
    exit(0);
end
if nargout > 0
    varargout{1} = J;
end
end

function file = selftestFile(args)
% The JSON file of a self-test call: '--selftest' and the file, each char or string;
% gbd:main:usage for any other arguments.
args = cellfun(@textOf, args, 'UniformOutput', false);
if numel(args) ~= 2 || ~isequal(args{1}, '--selftest') || ~(ischar(args{2}) && isrow(args{2})) ...
        || isempty(strtrim(args{2}))
    error('gbd:main:usage', '%s', sprintf(['Usage:\n' ...
        '  GearboxDesigner                         opens the app\n' ...
        '  GearboxDesigner --selftest <file.json>  runs the self-test, writes its result to <file.json>\n' ...
        'In MATLAB: GearboxDesignerMain() or GearboxDesignerMain(''--selftest'', file).']));
end
file = args{2};
end

function x = textOf(x)
if isstring(x) && isscalar(x)
    x = char(x);
end
end

function J = selfTest(jsonFile)
% The eight checks in order, each in its own try, then the JSON file.
names = {'window', 'study', 'compute', 'formula', 'fea', 'report', 'shell', 'tool'};
pass = cell2struct(repmat({false}, numel(names), 1), names);
why = cell2struct(repmat({''}, numel(names), 1), names);
tmp = tempname;
mkdir(tmp);
removeTmp = onCleanup(@() rmdir(tmp, 's'));    % removes the folder on return

% window: uifigure, uihtml and the dictionary and library files
app = [];
try
    app = GearboxDesigner('Visible', 'off');
    pass.window = true;
catch err
    why.window = err.message;
end
closeApp = onCleanup(@() deleteWindow(app));   % closes the window on return

% study: the library entries, then the other inputs in definition order (enterStudy)
if pass.window
    try
        S = gbd.lib.studyCase();
        applyLibrary(app, 'study_t700', 'study_pc12');
        fromLibrary = {'engine_id', 'P_TO_kW', 'P_MC_kW', 'n_out_rpm', 'K_transient', 'n_cruise_pct', ...
            'D_prop_m', 'prop_mass_kg', 'prop_Ip_kgm2', 'prop_blades'};
        defs = gbd.params.definitions();
        for d = defs(~strcmp({defs.kind}, 'derived'))
            if ~any(strcmp(d.id, fromLibrary))
                setValue(app, d.id, S.(d.id));
            end
        end
        C = getConflicts(app);
        if ~isempty(C)
            why.study = ['inputs in conflict: ' strjoin({C.id}, ', ')];
        elseif ~isComputeEnabled(app)
            why.study = 'Compute is off';
        else
            pass.study = true;
        end
    catch err
        why.study = err.message;
    end
end

% compute: a result that passed
if pass.study
    try
        compute(app);
        if isempty(app.Result)
            why.compute = app.StatusLabel.Text;
        elseif ~app.Result.ok
            why.compute = app.Result.message_en;
        else
            pass.compute = true;
        end
    catch err
        why.compute = err.message;
    end
end

% formula: the first stage's formula through the LaTeX interpreter and exportgraphics
if pass.compute
    try
        e = app.Result.trace(strcmp({app.Result.trace.id}, 'stage1'));
        if isempty(e)
            why.formula = 'the trace has no stage1 entry';
        else
            file = fullfile(tmp, 'stage1.png');
            gbd.report.texImage(e(1).formula_tex, file);
            imfinfo(file);
            pass.formula = true;
        end
    catch err
        why.formula = err.message;
    end
end

% fea: the packaged FEA set and its drawn figure FE-06
D = [];
try
    D = gbd.fea.load();
    file = fullfile(tmp, 'FE-06.png');
    gbd.fea.drawFigure('FE-06', D, 'tr', file);
    if isfile(file)
        pass.fea = true;
    else
        why.fea = 'FE-06 was not written';
    end
catch err
    why.fea = err.message;
end

% report: the HTML report with its formula images
if pass.compute
    try
        exportReport(app, tmp);
        n = numel(dir(fullfile(tmp, 'report', 'img', '*.png')));
        if ~isfile(fullfile(tmp, 'report', 'index.html'))
            why.report = 'report/index.html was not written';
        elseif n < 12
            why.report = sprintf('report/img holds %d PNG files, fewer than 12', n);
        else
            pass.report = true;
        end
    catch err
        why.report = err.message;
    end
end

% shell: the menu lists the catalog's groups and tools, and the 3-D view opens
tools = {};
if pass.window
    try
        groups = app.Menu.Children;
        for g = reshape(groups, 1, [])
            tools = [tools, reshape({g.Children.NodeData}, 1, [])]; %#ok<AGROW>
        end
        T = gbd.tools.catalog();
        want = reshape(unique({T.group}, 'stable'), 1, []);   % the catalog is in menu order
        if ~isequal(reshape({groups.NodeData}, 1, []), want)
            why.shell = sprintf('the menu shows the groups %s, not those of the catalog (%s)', ...
                strjoin({groups.NodeData}, ', '), strjoin(want, ', '));
        elseif ~isequal(tools, {T.id})
            why.shell = 'the tools of the menu are not those of the catalog';
        else
            openTool(app, 'design.view');
            if ~strcmp(currentTool(app), 'design.view') ...
                    || ~strcmp(char(pageRoot(app, 'design.view').Visible), 'on')
                why.shell = 'the 3-D view did not open';
            elseif ~isempty(app.LastError)
                why.shell = ['an error in the window: ' app.LastError.message];
            elseif pass.compute && isempty(findobj(app.ViewAxes, 'Type', 'surface', '-or', 'Type', 'patch'))
                why.shell = 'the 3-D view did not draw the computed design';
            else
                pass.shell = true;
            end
        end
    catch err
        why.shell = err.message;
    end
end

% tool: the first calculator of the menu computed with its default inputs
if pass.window
    try
        ids = toolIds(app, 'calc');
        if isempty(ids)
            why.tool = 'the menu lists no calculator';
        else
            T = gbd.tools.catalog();
            e = T(strcmp({T.id}, ids{1}));
            openTool(app, e.id);
            P = toolPage(app, e.id);
            compute(P);
            out = toolResult(app, e.id);
            if isempty(out)
                why.tool = sprintf('%s gave no result', e.id);
                if ~isempty(app.LastError)
                    why.tool = sprintf('%s: %s', why.tool, app.LastError.message);
                end
            else
                gbd.calc.validateOut(out, e.calc());
                pass.tool = true;
            end
        end
    catch err
        why.tool = err.message;
    end
end

passed = cellfun(@(n) pass.(n), names);
J = struct();
J.ok = all(passed);
J.best_mass_kg = NaN;
J.n_designs = [];
if pass.compute
    J.best_mass_kg = app.Result.R.best.mass.total;
    J.n_designs = reshape(app.Result.R.n_designs, 1, []);
end
J.fea_items = NaN;
J.fea_excluded = NaN;
if ~isempty(D)
    J.fea_items = height(D.items);
    J.fea_excluded = height(D.excluded);
end
J.tools = tools;
J.checks = pass;
J.matlabroot = matlabroot;
J.message = '';
failed = find(~passed, 1);
if ~isempty(failed)
    J.message = sprintf('%s: %s', names{failed}, why.(names{failed}));
end
writeJson(jsonFile, J);
end

function deleteWindow(app)
if ~isempty(app) && isvalid(app)
    delete(app);
end
end

function writeJson(file, J)
% J as JSON in file, UTF-8; gbd:main:write when the file cannot be opened.
fid = fopen(file, 'w', 'n', 'UTF-8');
if fid < 0
    error('gbd:main:write', 'Cannot write the self-test result to %s.', file);
end
closer = onCleanup(@() fclose(fid));
fprintf(fid, '%s', jsonencode(J));
end
