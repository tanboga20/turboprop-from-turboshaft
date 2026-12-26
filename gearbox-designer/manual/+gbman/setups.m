function U = setups(name, lang, chapter, root)
%SETUPS The states of the app a screenshot of the manual is taken in.
%   names = gbman.setups() lists them:
%     'empty'             a fresh window
%     'study'             the inputs of the T700 example, not computed
%     'study_done'        the example computed: the result of gbman.design('study')
%     'study_checked'     'study_done' with the quick check, which a window on the screen makes
%                         by itself after the calculation and a hidden one does not
%     'study_twice'       the example, then the same with the margin of gbman.design('safer'):
%                         two calculations in the history, the second one shown
%     'study_goal'        the example searched for the goal of gbman.design('efficient')
%     'study_agb'         'study_done' in a window of its own, for the accessory gearbox: it
%                         stays with the design, where the torsion calculation finds it
%     'ct7_done'          the example ct7_9 with every architecture free: gbman.design('ct7')
%     'pt6a_free'         the example pt6a_1971 so: gbman.design('pt6a')
%     'calc_default'      a calculator computed with its default inputs
%     'calc_from_design'  a calculator that took input set 1 of the T700 example, computed
%     'search'            a fresh window, its search open with a word typed
%     'about'             the About window
%   and, after any of them, a colon and a tab of the page by the key of its title in the
%   dictionary: 'ct7_done:cadpages_tab_build'
%   window = gbman.setups(name) is the state the window of a setup is opened in, one of the
%   first nine names; nothing is calculated.
%   U = gbman.setups(name, lang, chapter, root) is one of them in lang, 'tr' or 'en', or,
%   under any other name, the worked example of that name of the chapter of a calculator
%   (gbman.example), its inputs entered and computed; root the folder of the sources.
%   U is a struct:
%     window  the state the window itself is opened in, one of the first nine names; the
%             screenshots of one window state can share a window
%     prepare U.prepare(tool) calculates what the state shows, before its window opens: the
%             designs, and the sweep of the sensitivity (many minutes). Both are kept for the
%             session, so that only the window itself is left to open and page
%     open    app = U.open() opens that window, hidden, SIZE pixels large
%     page    fig = U.page(app, tool) opens the tool and brings its page to the state,
%             whatever was shown in the window before; fig the figure to take
%   No page shows anything of this computer: the output folder is an example, the time of
%   the last result always 10:30, the runs of the history of 15 January 2026.
%   What a page needs beyond its opening: the trace shows its first stage, the FEA page
%   FE-06, the sensitivity the sweep of its default inputs, the comparison the last two
%   calculations, the accessory gearbox its calculation; every calculator starts from its
%   defaults, without a result.
%   Errors: gbman:setups for an unknown name, a calculator's setup with another tool, and
%   an error the window shows.

names = {'empty', 'study', 'study_done', 'study_checked', 'study_twice', ...
    'study_goal', 'study_agb', 'ct7_done', 'pt6a_free', 'calc_default', 'calc_from_design', 'search', 'about'};
if nargin == 0
    U = names;
    return
end
parts = strsplit(name, ':');
name = parts{1};
U = struct('window', 'empty', 'prepare', [], 'open', [], 'page', @openPage);
if any(strcmp(name, names(1:9)))
    U.window = name;
elseif strcmp(name, 'calc_from_design')
    U.window = 'study_done';
end
if nargin == 1
    U = U.window;
    return
end
switch name
    case names(1:9)                                 % the page as the window opens it
    case 'calc_default'
        U.page = @(app, tool) computed(app, tool, []);
    case 'calc_from_design'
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
if numel(parts) == 2
    page = U.page;
    U.page = @(app, tool) atTab(app, page(app, tool), parts{2}, lang);
end
U.prepare = @(tool) prepare(U.window, tool);
U.open = @() openWindow(U.window, lang);
end

function prepare(window, tool)
% The calculations of the state window for the page of tool.
runs = cellfun(@gbman.design, runsOf(window), 'UniformOutput', false);
if strcmp(tool, 'design.sensitivity') && ~isempty(runs)
    sweep(runs{end}, gbd.tools.design.SensitivityPage.DEFAULTS);
end
end

function runs = runsOf(window)
% The designs of gbman.design a window calculates, in their order.
all_ = struct('study_done', {{'study'}}, 'study_checked', {{'study'}}, 'study_twice', {{'study', 'safer'}}, ...
    'study_goal', {{'efficient'}}, 'study_agb', {{'study'}}, 'ct7_done', {{'ct7'}}, 'pt6a_free', {{'pt6a'}});
runs = {};
if isfield(all_, window)
    runs = all_.(window);
end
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
        case {'study', 'study_done', 'study_checked', 'study_twice', 'study_goal', 'study_agb'}
            loadExample(app, 'study_t700');
            if strcmp(name, 'study_goal')
                setValue(app, 'objective', gbman.design('efficient').params.objective);
            end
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
    runs = runsOf(name);
    if ~isempty(runs)
        app.RunFcn = @(reg) keptRun(runs{1}, reg);
        compute(app);
    end
    if strcmp(name, 'study_checked')
        checkDesign(app, 'fast');
    end
    if strcmp(name, 'study_twice')
        setValue(app, 'SH_min', gbman.design('safer').params.SH_min);
        app.RunFcn = @(reg) keptRun(runs{2}, reg);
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
earlier = getappdata(fig, 'gbmanTab');               % a tab an earlier screenshot opened
if ~isempty(earlier) && isvalid(earlier)
    openTab(earlier);
end
setappdata(fig, 'gbmanTab', []);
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
    case 'design.agb'
        if ~isempty(app.Result)
            P.RunFcn = @keptBox;
            calculate(P);
        end
    case 'design.compare'
        keys = gbd.history.keys(app.History);
        if numel(keys) > 1
            choose(P, keys{2}, keys{1});
            sameDay(P);
        end
    case 'cad.sketch'
        if ~isempty(app.Result)                     % the drawing of a part, else an empty one
            S = gbd.tools.cad.JobState.of(app);
            designChanged(S, app);
            openSheet(P, S.All.parts(1).id);
        end
        awaitView(P, 60);
end
noError(app, tool);
end

function b = keptBox(res, list, opt)
% The accessory gearbox of a design, calculated once per session (about a minute).
persistent kept
key = matlab.lang.makeValidName([res.arch '_' num2str(res.R.best.mass.total, 15)]);
if ~isfield(kept, key)
    kept.(key) = gbd.agb.run(res, list, opt);
end
b = kept.(key);
end

function sameDay(P)
% The calculations in the lists of the comparison are of 15 January 2026, an hour apart, as
% in the history.
for h = [P.OldList P.NewList]
    for k = 1:numel(h.Items)
        t = datetime(2026, 1, 15, 10, 30, 0) - hours(k - 1);
        h.Items{k} = regexprep(regexprep(h.Items{k}, '\d\d\.\d\d\.\d{4} \d\d:\d\d', ...
            char(t, 'dd.MM.yyyy HH:mm')), '\d{4}-\d\d-\d\d \d\d:\d\d', char(t, 'yyyy-MM-dd HH:mm'));
    end
end
end

function fig = atTab(app, fig, key, lang)
% The page with another of its tabs open; openPage goes back to the first one.
words = gbd.ui.str(lang);
T = findall(fig, 'Type', 'uitab');
if isfield(words, key)
    title = regexptranslate('escape', words.(key));
    T = T(~cellfun(@isempty, regexp({T.Title}, ['^' strrep(title, '%s', '.*') '$'], 'once')));
end
if ~isfield(words, key) || ~isscalar(T)
    error('gbman:setups', 'The page has no tab %s.', key);
end
setappdata(app.UIFigure, 'gbmanTab', T.Parent.SelectedTab);
openTab(T);
end

function openTab(t)
% What a click on a tab does.
g = t.Parent;
old = g.SelectedTab;
g.SelectedTab = t;
if ~isempty(g.SelectionChangedFcn)
    g.SelectionChangedFcn(g, struct('OldValue', old, 'NewValue', t));
end
drawnow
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
