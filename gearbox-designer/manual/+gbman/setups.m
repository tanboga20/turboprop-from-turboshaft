function U = setups(name, lang, chapter, root)
%SETUPS The states of the app a screenshot of the manual is taken in.
%   names = gbman.setups() lists them:
%     'empty'             a fresh window
%     'study'             the inputs of the T700 study (gbd.lib.studyCase), not computed
%     'study_done'        the study computed: the result of gbman.design('study')
%     'ct7_done'          the example ct7_9 with every architecture free: gbman.design('ct7')
%     'pt6a_free'         the example pt6a_1971 so: gbman.design('pt6a')
%     'calc_default'      a calculator computed with its default inputs
%     'calc_from_design'  a calculator that took input set 1 of the T700 study, computed
%     'search'            a fresh window, its search open with a word typed
%     'about'             the About window
%   U = gbman.setups(name, lang, chapter, root) is one of them in lang, 'tr' or 'en', or,
%   under any other name, the worked example of that name of the chapter of a calculator
%   (gbman.example), its inputs entered and computed; root the folder of the sources.
%   U is a struct:
%     window  the state the window itself is opened in, one of the first five names; the
%             screenshots of one window state can share a window
%     open    app = U.open() opens that window, hidden, SIZE pixels large
%     page    fig = U.page(app, tool) opens the tool and brings its page to the state,
%             whatever was shown in the window before; fig the figure to take
%   No page shows anything of this computer: the output folder is an example, the time of
%   the last result always 10:30, the runs of the history of 15 January 2026.
%   What a page needs beyond its opening: the trace shows its first stage, the FEA page
%   FE-06, the sensitivity the sweep of its default inputs; every calculator starts from
%   its defaults, without a result.
%   Errors: gbman:setups for an unknown name, a calculator's setup with another tool, and
%   an error the window shows.

names = {'empty', 'study', 'study_done', 'ct7_done', 'pt6a_free', 'calc_default', ...
    'calc_from_design', 'search', 'about'};
if nargin == 0
    U = names;
    return
end
U = struct('window', 'empty', 'open', [], 'page', @openPage);
switch name
    case names(1:5)
        U.window = name;
    case 'calc_default'
        U.page = @(app, tool) computed(app, tool, []);
    case 'calc_from_design'
        U.window = 'study_done';
        U.page = @fromDesign;
    case 'search'
        U.page = @(app, tool) searching(app, tool, lang);
    case 'about'
        U.page = @about;
    otherwise
        T = gbd.tools.catalog();
        e = T(strcmp(strrep({T.id}, '.', '_'), chapter));
        if isempty(e) || isempty(e.calc)
            error('gbman:setups', 'There is no setup %s (%s).', name, strjoin(names, ', '));
        end
        E = gbman.example(chapter, name, root);
        U.page = @(app, tool) computed(app, tool, E.in);
end
U.open = @() openWindow(U.window, lang);
end

% ---------------------------------------------------------------- the window

function app = openWindow(name, lang)
SIZE = [1440 800];                                  % that of the app on a large screen
app = GearboxDesigner('Visible', 'off');
try
    app.UIFigure.Position = [1 1 SIZE];
    app.ClockFcn = @() datetime(2026, 1, 15, 10, 30, 0);
    setLanguage(app, lang);
    folder = struct('tr', 'C:\Tasarımlar\', 'en', 'C:\Designs\');
    switch name
        case 'empty'
            return
        case {'study', 'study_done'}
            loadExample(app, 'study_t700');
            folder = [folder.(lang) 'T700'];
        case 'ct7_done'
            free(app, 'ct7_9');
            folder = [folder.(lang) 'CT7-9'];
        case 'pt6a_free'
            free(app, 'pt6a_1971');
            folder = [folder.(lang) 'PT6A'];
    end
    app.FolderFcn = @(varargin) folder;
    chooseOutputFolder(app);
    runs = struct('study_done', 'study', 'ct7_done', 'ct7', 'pt6a_free', 'pt6a');
    if isfield(runs, name)
        app.RunFcn = @(reg) keptRun(runs.(name), reg);
        compute(app);
    end
    noError(app, name);
catch err
    delete(app);
    rethrow(err);
end
end

function free(app, example)
% An example of the library with every architecture free, as gbman.design runs it.
applyExample(app, example);
setValue(app, 'architecture', 'auto');
setValue(app, 'axis_layout', 'any');
setValue(app, 'prop_rotation', 'any');
setValue(app, 'offset_min_mm', []);
end

function res = keptRun(name, reg)
% The run the numbers of the manual come from, in place of a second one; the inputs of the
% window must be its inputs.
res = gbman.design(name);
S = reg.toStruct();
if ~isequaln(res.params, S)
    ids = fieldnames(S);
    other = ids(cellfun(@(id) ~isequaln(res.params.(id), S.(id)), ids));
    error('gbman:setups', 'The window and the design %s differ in %s.', name, strjoin(other, ', '));
end
res.revision = reg.revision();
end

function noError(app, what)
% The state is no state of the manual when the app met an error on the way to it.
if ~isempty(app.LastError)
    error('gbman:setups', '%s: the app shows the error "%s".', what, app.LastError.message);
end
if ~isempty(app.Result) && ~app.Result.ok
    error('gbman:setups', '%s: the run gave no design: %s', what, app.Result.message_en);
end
end

% ---------------------------------------------------------------- the page

function fig = openPage(app, tool)
fig = app.UIFigure;
for e = gbd.tools.catalog()                         % what an earlier screenshot computed
    setToolInputs(app, e.id, []);
    setToolResult(app, e.id, []);
end
openTool(app, tool);
scroll(app.Menu, app.Menu.SelectedNodes);           % in a menu longer than the window
P = toolPage(app, tool);
if isa(P, 'gbd.tools.CalcPage')
    setInputs(P, []);
end
switch tool
    case 'design.trace'
        if ~isempty(app.Result)
            showTraceStep(app, find(startsWith({app.Result.trace.id}, 'stage'), 1));
        end
    case 'design.fea'
        chooseEngine(P, '');                        % the open design when it has one
        if isempty(P.List)
            chooseEngine(P, P.EngineList.ItemsData{2});
        end
    case 'design.sensitivity'
        if ~isempty(app.Result)
            setToolResult(app, tool, sweep(app.Result, P.DEFAULTS));
        end
        setInputs(P, []);
        shown(P, true);                             % the time it took, too
    case 'design.history'
        H = app.History;
        for k = 1:numel(H)
            H(k).time = convertTo(datetime(2026, 1, 15, 10, 30, 0) - hours(k - 1), 'datenum');
        end
        if ~isempty(H)
            P.HistoryTable.Selection = 1;           % its actions are on
        end
        show(P, H, false, true);
end
noError(app, tool);
end

function R = sweep(res, ids)
% The sweep of the sensitivity of a design, made once per session.
persistent kept
key = matlab.lang.makeValidName([res.arch '_' num2str(res.R.best.mass.total, 15)]);
if ~isfield(kept, key)
    kept.(key) = gbd.sens.run(res, ids, struct('delta', 0.1));
end
R = kept.(key);
end

function P = calculator(app, tool)
% The page of a calculator with its defaults.
openPage(app, tool);
P = toolPage(app, tool);
if ~isa(P, 'gbd.tools.CalcPage')
    error('gbman:setups', '%s is no calculator.', tool);
end
end

function fig = computed(app, tool, in)
% The calculator computed with the inputs in, [] its defaults.
P = calculator(app, tool);
setInputs(P, in);
compute(P);
noError(app, tool);
fig = app.UIFigure;
end

function fig = fromDesign(app, tool)
P = calculator(app, tool);
if strcmp(char(P.Buttons.fromDesign.Visible), 'off')
    error('gbman:setups', '%s takes nothing from a design.', tool);
end
takeFromDesign(P, 1);
compute(P);
noError(app, tool);
fig = app.UIFigure;
end

function fig = searching(app, tool, lang)
fig = openPage(app, tool);
words = struct('tr', 'dişli', 'en', 'gear');
searchTools(app, words.(lang));
end

function fig = about(app, tool)
openPage(app, tool);
D = aboutDialog(app);
fig = D.Figure;
end
