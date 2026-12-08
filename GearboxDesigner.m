classdef GearboxDesigner < matlab.apps.AppBase
%GEARBOXDESIGNER Preliminary design of turboprop reduction gearboxes: the app window.
%   GearboxDesigner() opens the window; app = GearboxDesigner('Visible', 'off') opens it
%   hidden (tests), GearboxDesigner(..., 'FeaFolder', folder) reads the FEA set from
%   folder (gbd.fea.load; tests), GearboxDesigner(..., 'Tools', T) lists the tools of T in
%   place of gbd.tools.catalog() (tests; T holds the tools of HOSTED, else gbd:shell:tool)
%   and GearboxDesigner(..., 'HistoryFile', file) keeps the
%   run history in file ('' keeps it in memory only). Without it a visible window keeps
%   it in the user's file, <LOCALAPPDATA>/GearboxDesigner/history.mat (under tempdir when
%   that folder is not set), and a hidden one in memory only, so tests and the self-test
%   of the executable never touch it. It starts in Turkish; English is the second language.
%   Opened from the repository folder without gbd_setup (the legacy sizing not on the
%   path), it runs gbd_setup itself; the executable has its path built in.
%
%   The window is a shell of tools. Its title bar holds the menu button (≡, as Ctrl+B),
%   the header, the search button ("Ara (Ctrl+K)", as Ctrl+K) and the language; under it
%   the menu (Menu, a uitree) stands beside the content area, and the status bar runs
%   along the bottom. The menu lists the tools of the catalog (gbd.tools.catalog) under a
%   node per group, in the order of GROUPS (design, calc, cad, production, reports; a
%   group without tools is not shown), the NodeData of a node its id; a click on a tool
%   opens it, a click on a group keeps the open tool. Ctrl+B or the menu button
%   collapses the menu column to nothing and expands it again. Ctrl+K or the search
%   button shows the search in place of the menu (a collapsed menu opens while it
%   shows): the tools whose title, summary or keywords in the language of the interface
%   hold the text typed, the case and the dotted and dotless i of Turkish folded
%   (gbd.tools.search), a line each, the list following every key typed. Only an
%   explicit act opens a tool from it: a click on a line, or Enter on the line chosen in
%   the list with the arrow keys (where the window gets the key). Enter in the field
%   and the field losing the focus open nothing (R2023b tells them apart by no event).
%   Ctrl+K or the search button again, or Esc (where the window gets the key), closes
%   the search and changes nothing else. The content area shows the title and summary
%   of the open tool (PageTitle) over its page; every page stands in a borderless panel
%   in the one cell of the area, only the open tool's visible. Today's pages (HOSTED) are built with the window, as its code
%   reaches their components at any time (their classes call hostPage); any other page
%   at its first opening, a calculator's as gbd.tools.CalcPage, any other by the build
%   of its entry, and kept. Opening a tool tells the page left (shown(P, false)) and
%   the one opened (shown(P, true)); a language switch relabels every page built, and a
%   design result shown, dropped or gone stale is told to each (designChanged). The
%   window opens on the engine and mission (design.engine); a run started there that
%   gives a design opens the design result, one started on another tool leaves that
%   tool open. While a result is stale, the tools that show it (STALE_TOOLS) carry the
%   stale mark in the menu and in the page title. The status bar names the state of the
%   job: "Hazır", during a run "Hesaplanıyor: M2 aranıyor (2/3)…" (the progress of
%   gbd.run), then "Son sonuç: 14:32" (the time of ClockFcn) or, in red, "Son hesap
%   başarısız", and "Hazır" again when "Başlangıç değerleri" or "Hepsini temizle" drops
%   the result; a page's text (setStatus) or error (reportError) stands until the next
%   event of the job. The slots other tools add follow it at the right (addStatusSlot).
%
%   The engine's page (design.engine), a column of ENGINE_WIDTH pixels: the three input
%   steps of the parameter model (gbd.params.Registry): 1 design
%   drivers, 2 secondary data, 3 constraints and objective. Step k+1 opens only when
%   steps 1..k are complete (Registry.stepComplete); as a rule bounds an input only by
%   inputs of its own or an earlier step (gbd.params.definitions), a conflict never
%   closes the step its cause is entered in. Every number field shows its unit
%   and its live allowed range (gbd.params.rangeOf, bounds rounded inward); the derived
%   values under the inputs are read-only, with their formula as the tooltip; conflicts
%   (Registry.conflicts) mark their field and are listed in red under their step
%   (gbd.ui.conflictHtml in a uihtml): each names its input by its label and typeset
%   symbol (gbd.ui.symbolHtml, never a raw id), its value and why it conflicts, then
%   every input that alone resolves it within its own range (Registry.explain) with the
%   direction and the bound or the choices; a click on an input (sendEventToMATLAB, then
%   HTMLEventReceivedFcn) opens its step when it is locked, scrolls to its field, puts
%   the focus in it and highlights it and its allowed range for about three seconds
%   (Highlighted). The status line of a step names its conflicts the same way. A number
%   typed with the group separator of the language and read outside the static range of
%   its field gets a note on how it was read ("1.375" is 1375 in Turkish); the required
%   inputs no sizing of this version reads say so in their tooltips
%   (gbd.arch.unusedInputs), and an input that architectures of the catalog read names
%   them in its tooltip, from their reads ("yalnız M1", "M1, M2, M4"). Entering the
%   value an input already holds changes nothing, so a result stays current.
%   At the start of step 1 the list of examples (gbd.lib.examples: those with a name, by
%   their name in the language of the interface) enters the example chosen as
%   gbd.lib.applyExample does: every input of the three steps with its value and source,
%   the propeller list naming its propeller; a value changed after it takes the user's
%   source. The reset buttons and inputs loaded from the history set the list back to
%   its prompt.
%   Beside Compute, "Başlangıç değerleri" enters the T700 study (gbd.lib.studyCase: the
%   engine study_t700 and the propeller study_pc12 from the library, then the other
%   inputs, as a user would) and "Hepsini temizle", after asking, returns every input
%   to the state of a fresh window; both drop the result shown and keep the history.
%   "Hesapla" runs gbd.run once the three steps are complete and nothing conflicts; it is
%   off during a run, with a progress dialog while the window is visible that names the
%   architecture being searched and how far the run is ("M2 aranıyor (2/3)…"; the
%   progress function of gbd.run, which also notes each code in ProgressLog; a RunFcn of
%   one input gets the registry alone). A failed
%   run or an unexpected error is shown in red under it, without an error dialog; the
%   app stays usable; an unexpected error of a run stays until the inputs change. So is
%   an error while showing a trace step or switching the language, which the callbacks
%   of the tree and the language drop-down catch, until the inputs change or the next
%   of these callbacks goes through. A result the app cannot show (an error while
%   drawing it) is not taken: every result view shows the last result again (none
%   before the first run; none either when even that cannot be shown, the last result
%   then dropped), so no view shows a result the others do not; when the views fail
%   after a run, the result is dropped, and when not even that can be shown the error
%   alone stands in red under Compute. The other pages of the design: the design
%   result (design.result: a card of the selected design, the lines of gbd.report.summaryText
%   before its first heading, and the selected design of each group of the result; the
%   card shows the notice of gbd.lib.studyNotice(res.params, res.arch, lang): the study's
%   fixed load and layout assumptions, not scaled, when the case leaves the T700 study,
%   and the CS 23 sentence when MTOW_kg is above 8,618 kg; its height follows an estimate
%   of its content, its rows, notice and note at the width of the card, and it scrolls
%   when its content is taller), the comparison of the architectures
%   (design.arch, gbd.ui.architectureView: one row per candidate of the run in catalog order, its
%   axis, rotation, state, rank, mass, Δm against the selected design, label and
%   reason, the row of the selected design highlighted, a forced run's architecture
%   alone; the whole state of a row the user selects under the table, the row
%   kept over a language switch), the 3-D view (design.view), the calculation trace
%   (design.trace: a
%   tree of the steps and the selected entry rendered as in the HTML report,
%   gbd.report.entryHtml, with its formula image from gbd.report.texImage) and the
%   outputs (reports.report: HTML report and figures; reports.script: MATLAB script;
%   both show the output folder and the message of the outputs). Every view shows a result of
%   whichever architecture it holds (res.arch) through the describe and the draw of its
%   entry in the catalog of the run (res.catalog, gbd.arch.catalog, found by
%   gbd.arch.byCode): the tooth counts
%   and modules of the card and of the table, the caption of the 3-D view, its drawing
%   with a legend of its parts and the labels of the power flow at the points the
%   drawing gives. The 3-D view has its own mouse control in place of the default
%   interactions of its axes, over the axes and while a drawing is shown: a left drag
%   rotates the camera around the drawing's centre by VIEW_GAIN degrees per pixel of
%   the drag from where it started (azimuth with the horizontal drag, elevation with
%   the vertical one; the near side follows the pointer; at ±VIEW_ELEVATION the
%   elevation stops and the drag goes on from there), a right drag (shift + left and
%   the middle button too) pans so that the drawing follows the pointer, the wheel
%   zooms toward the cursor (away from the user in) and a double-click or "Görünümü
%   sıfırla" gives the default view again, as a new design does: the drawing's own view
%   (35, 18 for M1 and M4), the smallest sphere around everything drawn filling the
%   smaller side of the axes, so no part leaves the view at any orientation. R2023b
%   sends ±1 for every browser wheel event, so a wheel event zooms by VIEW_ZOOM on the
%   view angle when it comes VIEW_ZOOM_TIME or more after the last one, by a part of it
%   when sooner, between VIEW_ZOOM_RANGE times the fitted angle. A double-click is
%   also a second left press within VIEW_DOUBLE_CLICK seconds and pixels of a first one
%   that did not drag. Rotating and panning keep the view angle and the camera's
%   distance, so the drawing keeps its size; the lights keep their place to the camera.
%   A motion event that arrives while a frame is drawn is dropped, the release drawing
%   the last position; the line under the caption names these actions while a drawing
%   is shown. The badge of the title bar names the architecture
%   input ("Mimari: otomatik") until a result with a design is shown, then the short
%   name of its architecture and the word of its label (gbd.arch.labelWord). After a
%   run, any change of the inputs (Registry.revision) marks the results stale until the
%   next run. The history (design.history) lists every finished run, newest first, the
%   last 50 (History): its time, inputs (values and sources) and summary (architecture
%   and mode, teeth, N, mass, or the message of a run without a design), and for the
%   runs of this session the result without the valid designs of its search. Its
%   actions on the selected row: load the inputs (the result shown then stale), show
%   the result (in every view at once, its inputs loaded; a run of an earlier session is
%   computed again; the Design result tool then opens), delete, and clear the history
%   after asking. Its file holds inputs and summaries only; a missing or unreadable one starts an empty history, and an
%   entry of another form is left out. A summary that cannot be made (the description
%   of the result fails) keeps the row with the mass and the messages, and its error is
%   shown in red under Compute. Two windows may share one file: before each
%   write a window reads the file again and merges it with its own list by entry (its
%   time and a random id written with it), so the runs of the other window stay, and a
%   run deleted or cleared in one window does not come back from the other. The FEA
%   (T700) page (design.fea) needs no run and is never stale: for the engine study_t700 it shows the audited finite-element
%   results of the earlier project's T700
%   example (gbd.fea; its detailed design, not the app's preliminary design, as the
%   sentences above the tree say) and the results not shown with their reasons, for any
%   other engine a note; a set that cannot be read or a figure that cannot be drawn is a
%   red message on the page. Every text comes from the dictionary (data/strings.csv and
%   the files of data/strings, gbd.ui.str) and every number is written in the format of the language (gbd.ui.fmt;
%   typed numbers are read with gbd.ui.parseNum).
%
%   Public methods (test hooks):
%     setValue(app, id, v)          enters a value as the user would: a number, a row of
%                                   numbers or a choice; [] clears it. Errors of the
%                                   registry (gbd:params:derived, gbd:params:value) and
%                                   gbd:app:locked while the step of id is closed
%     applyLibrary(app, engineId, propId)  sets engine_id and enters the library data
%                                   of the engine (gbd.lib.applyEngine; none for
%                                   'custom') and, when given, of the propeller
%                                   (gbd.lib.applyPropeller)
%     applyExample(app, id)         enters the example id as the list of examples does
%                                   (gbd.lib.applyExample) and names it and its
%                                   propeller in the two lists
%     compute(app)                  runs gbd.run; returns at once while a run is going
%                                   on or when Compute is off
%     C = getConflicts(app)         Registry.conflicts
%     tf = isComputeEnabled(app)
%     tf = resultsStale(app)        a result whose inputs changed after its run
%     setLanguage(app, lang)        'tr' or 'en' (gbd:ui:lang otherwise)
%     exportScreenshot(app, file)   PNG of the window (exportapp)
%     t = summaryTable(app)         the data of the summary table, one row per group of
%                                   the result (columns group, teeth, modules, i, mass,
%                                   state; text in the format of the language)
%     t = architectureTable(app)    the data of the table of the architectures, one row
%                                   per candidate of the result (gbd.ui.architectureRows)
%     resetView(app)                "Görünümü sıfırla": the default view of the drawing
%                                   shown (nothing without one)
%     viewPress(app, pos, kind)     hidden: the mouse handlers of the 3-D view, as the
%     viewMove(app, pos)            figure calls them; pos the pointer [x y] in figure
%     viewRelease(app, pos)         pixels, kind its SelectionType ('normal' rotates,
%     viewScroll(app, pos, count)   'alt' and 'extend' pan, 'open' resets), count the
%                                   wheel's VerticalScrollCount (±1 in R2023b)
%     n = traceNodeCount(app)       nodes of the trace tree (one per trace entry)
%     showTraceStep(app, k)         shows trace entry k
%     n = feaNodeCount(app)         nodes of the FEA tree: N items and the results not
%                                   shown for study_t700 with its set read, else 0
%     showFeaItem(app, k)           shows FEA item k (1..N) or, for 0, the results not
%                                   shown; nothing when no node stands for k
%     html = feaDetailHtml(app)     the page of the FEA detail
%     S = inputState(app)           values (Registry.toStruct) and sources of every
%                                   parameter: S.values, S.sources
%     loadInitialValues(app)        "Başlangıç değerleri"
%     clearAll(app)                 "Hepsini temizle", after asking (ConfirmFcn)
%     t = historyTable(app)         the history table, one row per run, newest first
%                                   (columns no, time, inputs, arch, teeth, N, mass,
%                                   state; text in the format of the language)
%     loadHistoryInputs(app, r)     the actions of the history on its row r (History(r)):
%     showHistoryResult(app, r)     load the inputs, show the result, delete; clear the
%     deleteHistoryEntry(app, r)    history after asking (ConfirmFcn); nothing during
%     clearHistory(app)             a run
%     file = exportScript(app, folder)    the outputs of the current result into
%     file = exportReport(app, folder)    folder: gearbox_design.m (in Turkish),
%     files = exportFigures(app, folder)  report/index.html and figures/*.png (in the
%                                   language of the interface). Without folder the
%                                   folder chosen on the output pages is used, else
%                                   FolderFcn asks (nothing is written when it is
%                                   cancelled). gbd:app:outputs when there is no
%                                   result, it is stale, or (figures) it has nothing
%                                   to draw (gbd.report.figures). A new run clears
%                                   the status line of the outputs
%   The shell (test hooks):
%     openTool(app, id)             opens tool id (gbd:shell:tool for an id of no tool)
%     id = currentTool(app)         the open tool
%     s = toolTitle(app, id)        the text of its menu node, with the stale mark
%     P = toolPage(app, id)         its page, and the panel of the page; both build the
%     h = pageRoot(app, id)         page when it is not yet built
%     ids = toolIds(app, group)     the tools of group in menu order
%     ids = builtTools(app)         the tools whose page is built, in menu order
%     shortcut(app, keys)           'ctrl+k', 'ctrl+b', 'escape' or 'return'; others
%                                   do nothing
%     ids = searchTools(app, text)  opens the search with text: the tools it lists
%     openSearchResult(app, k)      opens the k-th tool the search lists (a click on
%                                   its line)
%     tf = isMenuCollapsed(app)
%     addStatusSlot(app, key, 'Action', fcn)    a slot of the status bar: a button
%     setStatusSlot(app, key, text, tone, tip)  calling fcn() (a label without
%     removeStatusSlot(app, key)    Action), its text in tone ('info', 'ok' or 'error')
%                                   with its tooltip; gbd:shell:slot for a key added
%                                   twice, unknown or no valid name (isvarname);
%                                   StatusSlots holds them by key
%   The context API, what a page reaches the window by (as StubContext.API lists it):
%   language, designResult, designStale, toolInputs and setToolInputs, toolResult and
%   setToolResult (by tool id, [] before any), setStatus(app, text, tone),
%   reportError(app, err), copyText(app, text), askSaveFile(app, ext, name) and
%   askOpenFile(app, ext) ('' when the user gives up), confirmAction(app, text, yes),
%   openTool, currentTool, goToInput(app, id) (the engine's page opened, the field of
%   input id shown as a conflict's link shows it), [ok, why] = printPdf(app, htmlFile,
%   pdfFile), outputFolder, chooseOutputFolder and showOutputMessage(app, text, tone).
%   The hidden hostPage(app, P) builds a page of today's window in its panel.
%   The components are read-only properties (FeaIntro, FeaTree and FeaDetail of the FEA
%   page too, ArchitectureTable and ArchitectureDetail of the comparison, and the
%   shell's MenuButton, SearchButton, Menu, SearchField, SearchList, PageTitle,
%   StatusBar and StatusSlots), as are Lang, LastError (the last unexpected error, of a
%   page, a run or a callback), Result (the last gbd.run result that was shown, []
%   before the first run or after a result was dropped), RunCount (gbd.run calls),
%   ProgressDialog (the progress dialog while a run is going on in a visible window),
%   the hidden ProgressLog (the codes the progress of the last run named, in order),
%   History (the entries of the history, newest first: no, time as a datenum, a random
%   id, inputs with values and sources, summary, result) and Highlighted (the id of the field
%   highlighted from a conflict, '' when none).
%   The hidden RunFcn (default @gbd.run) is what compute runs with the registry,
%   FolderFcn (default @uigetdir) what "Seç…" asks the output folder with, and
%   ConfirmFcn (default @uiconfirm) what a clearing asks with, ViewFrameFcn (default
%   drawnow limitrate) what the mouse handlers of the 3-D view draw a frame with, and
%   ViewClockFcn (default the time in seconds) what they read the time of a wheel event
%   or a press from, ClockFcn (default the time now) what the status bar reads the time
%   of a result from, and ClipboardFcn (clipboard), SaveFileFcn (uiputfile), OpenFileFcn
%   (uigetfile) and PdfFcn (gbd.report.printPdf) what copyText, askSaveFile, askOpenFile
%   and printPdf act through: tests replace them.
%   FORMULA_WIDTH is the widest formula line of the trace view, HIGHLIGHT_COLOR the
%   color of a highlighted field; VIEW_GAIN, VIEW_ZOOM, VIEW_ZOOM_TIME, VIEW_ZOOM_RANGE,
%   VIEW_ELEVATION and VIEW_DOUBLE_CLICK the mouse control of the 3-D view.

    properties (SetAccess = private)
        UIFigure
        Header                  % uihtml: the title bar
        LanguageDropDown
        MenuButton              % the title bar's button that collapses the menu (Ctrl+B)
        SearchButton            % the title bar's button that opens or closes the search (Ctrl+K)
        Menu                    % uitree: a node per group, under it a node per tool
        SearchField             % the text of the search, over the list of its tools
        SearchList              % the tools found, in place of the menu while searching
        PageTitle               % the title and summary of the open tool (HTML)
        StatusBar               % the state of the job, at the left of the status bar
        StatusSlots = struct()  % key -> the component of each slot of the status bar
        LastError = []          % the last unexpected error (reportError, a run, a callback)
        StepPanels              % 1x3 uipanel, one per input step
        StepStatus              % 1x3 uilabel (HTML): complete, missing inputs, conflict or locked
        MessageLabels           % 1x3 uilabel: notes on what a field could not take (red)
        ConflictViews           % 1x3 uihtml: the conflicts of the step's inputs, as links
        Fields = struct()       % id -> edit field or drop-down of each parameter
        Units = struct()        % id -> unit label of each number parameter
        Ranges = struct()       % id -> live range label of each number input
        PropellerDropDown       % propeller library (not a parameter)
        ExampleDropDown         % example library (not a parameter)
        StatusLabel             % state of the run, under the Compute button
        ComputeButton
        InitialValuesButton     % "Başlangıç değerleri": the T700 study
        ClearAllButton          % "Hepsini temizle": a fresh window, after asking
        HistoryTable            % one row per run, newest first
        HistoryLoadButton
        HistoryShowButton
        HistoryDeleteButton
        HistoryClearButton
        ResultCard              % uihtml card of the selected design
        SummaryTable            % the selected design of each group (planet count)
        ArchitectureTable       % one row per candidate of the run (gbd.ui.architectureRows)
        ArchitectureDetail      % the whole state of the row selected in it
        ViewAxes
        ViewCaption
        ViewHint                % the mouse actions of the 3-D view, under its caption
        ViewResetButton         % "Görünümü sıfırla": the default view of the drawing
        TraceTree
        TraceDetail             % uihtml: the selected trace entry
        OutputFolderField
        OutputFolderButton
        ScriptButton
        ReportButton
        FiguresButton
        OutputStatus            % the message of the outputs on the report's page
        ScriptFolderField       % the output folder and the message on the script's page
        ScriptFolderButton
        ScriptStatus
        FeaIntro               % the sentences above the FEA tree: frame, source, reproduction
        FeaTree
        FeaDetail               % uihtml: the selected FEA item or the results not shown
        Lang = 'tr'             % language of the interface
        Result = []             % last gbd.run result that was shown
        RunCount = 0            % gbd.run calls
        ProgressDialog = []     % the progress dialog while a run is going on, else []
        History = []            % the run history, newest first (struct array)
        Highlighted = ''        % id of the field highlighted from a conflict, '' for none
    end

    properties (SetAccess = private, Hidden)
        ProgressLog = {}        % the codes the progress of the last run named, in order
    end

    properties (Hidden)
        RunFcn = @gbd.run       % what compute runs with the registry (tests replace it)
        FolderFcn = @uigetdir   % what "Seç…" asks the output folder with (tests replace it)
        ConfirmFcn = @uiconfirm % what a clearing asks with (tests replace it)
        ViewFrameFcn = @() drawnow('limitrate')  % what the mouse handlers of the 3-D
                                % view draw a frame with (tests replace it)
        ViewClockFcn = @() posixtime(datetime('now'))  % the time in seconds the 3-D
                                % view reads for a wheel event or a press (tests replace it)
        ClockFcn = @() datetime('now')          % the time of the last result (status bar)
        ClipboardFcn = @(text) clipboard('copy', text)  % copyText
        SaveFileFcn = @uiputfile                % askSaveFile: (filter, title, name)
        OpenFileFcn = @uigetfile                % askOpenFile: (filter, title)
        PdfFcn = @gbd.report.printPdf           % printPdf: (htmlFile, pdfFile)
    end

    properties (Constant)
        FORMULA_WIDTH = 480     % widest formula line of the trace view, pixels (texImage)
        HIGHLIGHT_COLOR = [1 0.925 0.608]   % a field shown from a conflict (#ffec9b)
        HISTORY_SIZE = 50       % runs the history keeps
        VIEW_GAIN = 0.4         % rotation of the 3-D view, degrees per pixel of drag
        VIEW_ZOOM = 1.15        % zoom of the 3-D view per wheel step, on the view angle
        VIEW_ZOOM_TIME = 0.1    % a wheel event this long after the last one, seconds,
                                % makes a whole step; a sooner one the part dt/0.1
        VIEW_ZOOM_RANGE = [0.1 3]   % view angle of the 3-D view, times the fitted one
        VIEW_ELEVATION = 89     % largest elevation of the 3-D view either way, degrees
        VIEW_DOUBLE_CLICK = [0.5 4] % a second left press within these seconds and pixels
                                % of a first one that dragged no farther: a double-click
    end

    properties (Access = private)
        Reg                     % gbd.params.Registry of the inputs
        Defs                    % gbd.params.definitions
        Engines                 % gbd.lib.engines
        Propellers              % gbd.lib.propellers
        Examples                % gbd.lib.examples
        StepGrids               % 1x3 grid of each step panel
        MessageRows = [0 0 0]   % row of the message label in each step grid
        Notes = {[], [], []}    % per step, a note on an entry its field cannot take:
                                % @(lang) text, written again when the language
                                % changes, or text of one language (char), which goes
        OutputMessage = []      % status line of the outputs: text (as a note) and color
        Busy = false            % a run is going on
        RunError = ''           % unexpected error of the last compute or of a callback,
        RunErrorRevision = NaN  % shown while the inputs are those it came with
        RunErrorKind = ''       % 'compute' or 'callback'; a callback's error also goes
                                % when the next callback goes through
        Bindings = struct('h', {}, 'prop', {}, 'text', {})  % texts set by language
        Formulas = struct('tr', {{}}, 'en', {{}})  % formula images per language (data
                                % URI, width) of each trace entry, until the next run
        OutputFolder = ''
        ViewLegend = []         % legend and labels of the 3-D view
        ViewLabels = gobjects(1, 0)
        ViewParts = []          % the parts and counts of the drawing in the 3-D view
        ViewOverlay             % transparent 2-D axes over the 3-D view holding its legend
        ViewCam = []            % the camera of the drawing shown (fittedCamera), [] for none
        ViewDrag = []           % the drag going on: mode, start pixel, camera at its
                                % start, world units per pixel; [] for none
        ViewBusy = false        % a frame of a drag is being drawn
        ViewWheelTime = -Inf    % time of the last wheel event over the 3-D view
        ViewLastPress = []      % the last left press on the 3-D view: time, pixel and
                                % how far its drag went; [] after any other press
        Fea                     % the FEA set (gbd.fea.load), or the MException of reading it
        FeaShown = {}           % the {engine_id, Lang} the FEA page was built for
        FeaFigures = struct('tr', {{}}, 'en', {{}})  % figures per language of each FEA
                                % item (gbd.fea.figureImage), kept for the session
        StepsGrid               % the scrollable grid of the three steps
        HistoryFile = ''        % the file of the history, '' for none
        HistorySynced = {}      % keys of the entries of the file when this window last
                                % read or wrote it (historyKeys)
        HighlightTimer = []     % ends the highlight of a field
        ArchView                % gbd.ui.architectureView on the comparison's page
        ReadBy = struct()       % input id -> the codes of the architectures that read it
        UnlockedStep = 0        % a locked step opened from a conflict, while the
        UnlockedRevision = NaN  % inputs are those it was opened with
        Explained = struct()    % Registry.explain of each conflict, per id, while the
        ExplainedRevision = NaN % inputs are those of this revision
        Tools                   % the catalog of the window's tools, in menu order
        Pages                   % tool id -> its page (gbd.tools.Page), once built
        MenuNodes               % tool or group id -> its node of the menu
        ToolInputs              % tool id -> its inputs (toolInputs)
        ToolResults             % tool id -> its last result (toolResult)
        Current = ''            % the id of the open tool
        MenuOpen = true         % the menu as the user left it (Ctrl+B)
        SearchOpen = false      % the search shows in place of the menu
        Body                    % the grid of the menu column and the content area
        SideGrid                % the grid of the menu column: the search field, the menu
        PageArea                % the one cell every page's panel stands in
        StatusMessage           % the text of the status bar: @(lang) or text of one
                                % language, and its tone
        ResultVersion = 0       % counts the results shown and dropped
        DesignSeen = [0 0]      % ResultVersion and staleness the pages were last told of
    end

    properties (Constant, Access = private)
        BG = [0.957 0.965 0.976]            % window background (#f4f6f9)
        WHITE = [1 1 1]
        INK = [0.114 0.153 0.200]           % text (#1d2733)
        MUTED = [0.357 0.400 0.459]         % secondary text (#5b6675)
        FAINT = [0.478 0.525 0.588]         % ranges and captions
        RED = [0.706 0.137 0.094]           % conflicts, failures (#b42318)
        GREEN = [0.086 0.475 0.290]         % complete, passed (#16794a)
        AMBER = [0.604 0.404 0]             % missing, stale (#9a6700)
        BLUE = [0.106 0.361 0.659]          % the Compute button
        HEAD = [0.106 0.231 0.388]          % right end of the title bar (#1b3b63)
        CONFLICT_BG = [0.992 0.925 0.918]   % field in conflict (#fdecea)
        READONLY_BG = [0.945 0.953 0.965]   % derived value (#f1f3f6)
        FEA_TREE_WIDTH = 320                % tree column of the FEA page, pixels
        VIEW_MARGIN = 1.04                  % room around the sphere of a fitted 3-D view
        VIEW_DISTANCE = 20                  % camera of the 3-D view, sphere radii away
        STATUS_BG = [0.910 0.925 0.945]     % the status bar
        MENU_WIDTH = 260                    % the menu column, pixels (0 collapsed)
        ENGINE_WIDTH = 560                  % the column of the input steps, pixels
        GROUPS = {'design', 'calc', 'cad', 'production', 'reports'}  % the menu's order
        HOSTED = {'design.engine', 'design.arch', 'design.result', 'design.view', ...
            'design.trace', 'design.history', 'design.fea', 'reports.report', ...
            'reports.script'}               % the pages built with the window (hostPage)
        STALE_TOOLS = {'design.arch', 'design.result', 'design.view', 'design.trace', ...
            'reports.report', 'reports.excel', 'reports.script'}  % marked when stale
        START_TOOL = 'design.engine'
    end

    % ================================================================ public
    methods (Access = public)
        function app = GearboxDesigner(varargin)
            p = inputParser;
            p.addParameter('Visible', 'on', @(v) any(strcmp(char(v), {'on', 'off'})));
            p.addParameter('FeaFolder', '');        % '' for the app's own FEA set
            p.addParameter('HistoryFile', '');      % '' keeps the history in memory only
            p.addParameter('Tools', []);            % [] for gbd.tools.catalog()
            p.parse(varargin{:});
            if ~isdeployed && exist('rgb_search', 'file') ~= 2
                gbd_setup();                        % opened without it: the legacy sizing
            end
            T = p.Results.Tools;
            if isempty(T)
                T = gbd.tools.catalog();
            end
            missing = setdiff(app.HOSTED, {T.id}, 'stable');
            if ~isempty(missing)
                error('gbd:shell:tool', 'Tools lacks %s, whose pages the window hosts.', ...
                    strjoin(missing, ', '));
            end
            app.Tools = menuOrder(T, app.GROUPS);
            app.Pages = containers.Map('KeyType', 'char', 'ValueType', 'any');
            app.ToolInputs = containers.Map('KeyType', 'char', 'ValueType', 'any');
            app.ToolResults = containers.Map('KeyType', 'char', 'ValueType', 'any');
            app.StatusMessage = struct('text', @(lang) gbd.ui.str('shell_status_ready', lang), ...
                'tone', 'info');
            app.HistoryFile = char(p.Results.HistoryFile);
            if any(strcmp(p.UsingDefaults, 'HistoryFile')) && strcmp(char(p.Results.Visible), 'on')
                app.HistoryFile = defaultHistoryFile();     % the user's, for a visible window
            end
            app.History = readHistory(app.HistoryFile, app.HISTORY_SIZE);
            app.HistorySynced = historyKeys(app.History);
            app.Defs = gbd.params.definitions();
            app.Reg = gbd.params.Registry();
            app.Engines = gbd.lib.engines();
            try                                     % a set it cannot read: its page says why
                app.Fea = gbd.fea.load(p.Results.FeaFolder);
            catch err
                app.Fea = err;
            end
            app.Propellers = gbd.lib.propellers();
            app.ReadBy = readBy(gbd.arch.catalog());
            app.Examples = gbd.lib.examples();
            createComponents(app);
            registerApp(app, app.UIFigure);
            refresh(app);
            renderResults(app, []);
            openTool(app, app.START_TOOL);
            app.UIFigure.Visible = char(p.Results.Visible);
            if nargout == 0
                clear app
            end
        end

        function delete(app)
            stopTimer(app.HighlightTimer);
            if ~isempty(app.UIFigure) && isvalid(app.UIFigure)
                delete(app.UIFigure);
            end
        end

        function setValue(app, id, v)
            if app.Reg.isDerived(id)                % gbd:params:unknown for an unknown id
                app.Reg.set(id, v);                 % gbd:params:derived names the inputs
            end
            k = app.stepOf(id);
            if ~app.isStepOpen(k)
                error('gbd:app:locked', 'Step %d is closed until step %d is complete (%s).', ...
                    k, k - 1, id);
            end
            enter(app, id, v);
            app.Notes = {[], [], []};
            refresh(app);
        end

        function applyLibrary(app, engineId, propId)
            app.Reg.set('engine_id', engineId);     % a choice of the definitions
            if ~strcmp(engineId, 'custom')
                gbd.lib.applyEngine(app.Reg, engineId);
            end
            if nargin > 2 && ~isempty(propId)
                gbd.lib.applyPropeller(app.Reg, propId);
                app.PropellerDropDown.Value = char(propId);
            end
            app.Notes = {[], [], []};
            refresh(app);
        end

        function applyExample(app, id)
            gbd.lib.applyExample(app.Reg, id, app.Examples);
            X = app.Examples(app.Examples.example == string(id), :);
            app.ExampleDropDown.Value = char(id);
            app.PropellerDropDown.Value = X.typed{X.param == "propeller_id"};
            app.Notes = {[], [], []};
            refresh(app);
        end

        function compute(app)
            if app.Busy || ~isComputeEnabled(app)
                return
            end
            from = app.Current;
            app.Busy = true;
            app.OutputMessage = [];                 % it named the files of the last run
            refreshOutputMessage(app);
            setJobStatus(app, @(lang) gbd.ui.str('ui_computing', lang), 'info');
            failed = false;
            try
                app.RunError = '';
                app.RunErrorKind = '';
                refreshRun(app);                    % Compute off, "computing"
                app.ProgressDialog = progressDialog(app);
                drawnow;
                app.RunCount = app.RunCount + 1;
                app.ProgressLog = {};
                if nargin(app.RunFcn) == 1          % a stand-in of one input (tests)
                    res = app.RunFcn(app.Reg);
                else
                    res = app.RunFcn(app.Reg, 'Progress', @(code, k, K) onProgress(app, code, k, K));
                end
                addHistory(app, res);               % whether it gave a design or not
                showResult(app, res);
            catch err
                if ~isvalid(app)                    % the window was closed during the run
                    return
                end
                noteRunError(app, err, 'compute');
                failed = true;
            end
            if ~isempty(app.ProgressDialog) && isvalid(app.ProgressDialog)
                close(app.ProgressDialog);
            end
            app.ProgressDialog = [];
            app.Busy = false;
            try
                refresh(app);
            catch err                               % the views of the result failed after
                noteRunError(app, err, 'compute');  % all: none is shown, the error in red
                failed = true;
                try
                    dropResult(app);
                    refresh(app);
                catch                               % not even the views without a result:
                    showErrorStatus(app, true);     % the error alone, Compute on again
                end
            end
            % the status bar: the time of the result, or the failure; a run started on
            % the engine's page that gave a design opens its result
            if ~failed && ~isempty(app.Result) && app.Result.ok
                time = char(app.ClockFcn(), 'HH:mm');
                setJobStatus(app, @(lang) sprintf(gbd.ui.str('shell_status_last', lang), time), 'info');
                if strcmp(from, 'design.engine')
                    openTool(app, 'design.result');
                end
            else
                setJobStatus(app, @(lang) gbd.ui.str('shell_status_failed', lang), 'error');
            end
        end

        function C = getConflicts(app)
            C = app.Reg.conflicts();
        end

        function S = inputState(app)
            S.values = app.Reg.toStruct();
            S.sources = struct();
            for d = app.Defs
                S.sources.(d.id) = app.Reg.source(d.id);
            end
        end

        function loadInitialValues(app)
            % The T700 study as a user enters it: a fresh window, the library entries of
            % the engine and the propeller, then every other input of gbd.lib.studyCase
            % (those the library already gave unchanged), so each value has the source
            % the study gives it; the result shown goes, the history stays.
            if app.Busy
                return
            end
            resetInputs(app);
            applyLibrary(app, 'study_t700', 'study_pc12');
            S = gbd.lib.studyCase();
            for d = app.Defs(~strcmp({app.Defs.kind}, 'derived'))
                enter(app, d.id, S.(d.id));
            end
            refresh(app);
        end

        function clearAll(app)
            % After asking: every input as in a fresh window, steps 2 and 3 locked; the
            % result shown goes, the history stays.
            if app.Busy || ~confirmed(app, 'ui_confirm_clear_all', 'ui_reset_blank')
                return
            end
            resetInputs(app);
            refresh(app);
        end

        function t = historyTable(app)
            t = app.HistoryTable.Data;
        end

        function loadHistoryInputs(app, r)
            % The inputs of run r of the history in the registry and the fields; a result
            % shown is then stale.
            if app.Busy
                return
            end
            e = app.History(r);
            restoreInputs(app, e.inputs.values, e.inputs.sources);
            setIf(app.PropellerDropDown, 'Value', '');
            setIf(app.ExampleDropDown, 'Value', '');
            app.Notes = {[], [], []};
            refresh(app);
        end

        function showHistoryResult(app, r)
            % Run r of the history in every result view at once, its inputs loaded: the
            % result it keeps (a run of this session), current as its inputs are again;
            % a run of an earlier session is computed again. Either way the Design result
            % tool opens when there is a design to show.
            if app.Busy
                return
            end
            e = app.History(r);
            loadHistoryInputs(app, r);
            if isempty(e.result)                    % computed again: its design shown
                compute(app);
                if ~isempty(app.Result) && app.Result.ok && ~resultsStale(app)
                    openTool(app, 'design.result');
                end
                return
            end
            res = e.result;
            res.revision = app.Reg.revision();
            app.RunError = '';
            app.RunErrorKind = '';
            app.OutputMessage = [];
            refreshOutputMessage(app);
            showResult(app, res);
            refresh(app);
            openTool(app, 'design.result');
        end

        function deleteHistoryEntry(app, r)
            if app.Busy
                return
            end
            app.History(r) = [];
            saveHistory(app);
            refreshHistory(app, false);
        end

        function clearHistory(app)
            if app.Busy || isempty(app.History) ...
                    || ~confirmed(app, 'ui_confirm_clear_history', 'ui_hist_clear')
                return
            end
            syncHistory(app);                       % every run of the file goes too
            app.History = emptyHistory();
            saveHistory(app);
            refreshHistory(app, false);
        end

        function tf = isComputeEnabled(app)
            tf = strcmp(char(app.ComputeButton.Enable), 'on');
        end

        function tf = resultsStale(app)
            tf = ~isempty(app.Result) && app.Result.revision ~= app.Reg.revision();
        end

        function setLanguage(app, lang)
            if ~((ischar(lang) && isrow(lang)) || (isstring(lang) && isscalar(lang))) ...
                    || ~any(strcmp(char(lang), {'tr', 'en'}))
                error('gbd:ui:lang', 'lang must be ''tr'' or ''en''.');
            end
            if ~strcmp(app.Lang, char(lang))        % a message of one language goes
                app.Notes(cellfun(@ischar, app.Notes)) = {[]};
                if ~isempty(app.OutputMessage) && ischar(app.OutputMessage.text)
                    app.OutputMessage = [];
                end
            end
            app.Lang = char(lang);
            app.LanguageDropDown.Value = app.Lang;
            applyTexts(app);
            refreshHistory(app, true);
            refresh(app);                           % the notes under the steps too
            relabelResults(app);
            refreshOutputMessage(app);
            refreshStatus(app);
            for P = values(app.Pages)               % the pages of their own: their texts
                try
                    relabel(P{1});
                catch err
                    reportError(app, err);
                end
            end
            if app.SearchOpen
                fillSearch(app, app.SearchField.Value);
            end
        end

        function exportScreenshot(app, file)
            drawnow;
            pause(1);                               % let the embedded HTML finish drawing
            exportapp(app.UIFigure, file);
        end

        function t = summaryTable(app)
            t = app.SummaryTable.Data;
        end

        function t = architectureTable(app)
            t = app.ArchitectureTable.Data;
        end

        function n = traceNodeCount(app)
            n = numel(findall(app.TraceTree, 'Type', 'uitreenode'));
        end

        function showTraceStep(app, k)
            if ~isempty(app.Result)
                showEntry(app, app.Result, k);
            end
        end

        function n = feaNodeCount(app)
            n = numel(findall(app.FeaTree, 'Type', 'uitreenode'));
        end

        function showFeaItem(app, k)
            % FEA item k (1..N) or the results not shown (0) in the detail, its node
            % selected; nothing when no node stands for k. A figure is read or drawn once
            % per language and item; one that fails is a red message, as is any error.
            % Another item chosen while a figure is drawn (a click handled meanwhile) keeps
            % the detail: this call then writes nothing, its figure kept for later.
            nodes = app.FeaTree.Children;
            if isempty(nodes) || ~any([nodes.NodeData] == k)
                return
            end
            node = nodes([nodes.NodeData] == k);
            app.FeaTree.SelectedNodes = node;
            lang = app.Lang;
            try
                if k == 0
                    section = gbd.fea.excludedHtml(app.Fea, lang);
                else
                    if numel(app.FeaFigures.(lang)) < k || isempty(app.FeaFigures.(lang){k})
                        app.FeaFigures.(lang){k} = gbd.fea.figureImage(app.Fea, k, lang);
                    end
                    section = gbd.fea.itemHtml(app.Fea.items(k, :), lang, app.FeaFigures.(lang){k});
                end
                if isequal(app.FeaTree.SelectedNodes, node)
                    app.FeaDetail.HTMLSource = tracePage(section);
                end
            catch err
                if isequal(app.FeaTree.SelectedNodes, node)
                    app.FeaDetail.HTMLSource = feaErrorPage(err.message, lang, app.RED);
                end
            end
        end

        function html = feaDetailHtml(app)
            html = app.FeaDetail.HTMLSource;
        end

        function file = exportScript(app, folder)
            if nargin < 2
                folder = '';
            end
            file = writeOutput(app, 'script', folder);
        end

        function file = exportReport(app, folder)
            if nargin < 2
                folder = '';
            end
            file = writeOutput(app, 'report', folder);
        end

        function files = exportFigures(app, folder)
            if nargin < 2
                folder = '';
            end
            files = writeOutput(app, 'figures', folder);
        end

        function resetView(app)
            % "Görünümü sıfırla": the drawing shown from its default view, as fitted when
            % it was drawn (fittedCamera); nothing without a drawing.
            if isempty(app.ViewCam)
                return
            end
            endViewDrag(app);
            app.ViewLastPress = [];
            c = app.ViewCam;
            c.az = c.home(1);
            c.el = c.home(2);
            c.angle = c.fit;
            c.pan = [0 0];
            app.ViewCam = c;
            applyViewCamera(app);
        end
    end

    % ================================================================ the shell (test hooks)
    methods (Access = public)
        function ids = toolIds(app, group)
            % The tools of group in menu order.
            ids = reshape({app.Tools(strcmp({app.Tools.group}, group)).id}, 1, []);
        end

        function ids = builtTools(app)
            % The tools whose page is built, in menu order.
            ids = reshape({app.Tools.id}, 1, []);
            ids = ids(isKey(app.Pages, ids));
        end

        function P = toolPage(app, id)
            % The page of tool id, built at its first call in a borderless panel, hidden,
            % in the one cell of the content area: a calculator's as the standard page
            % (gbd.tools.CalcPage), any other by the build of its entry. A page that
            % cannot be built leaves no panel.
            e = toolEntry(app, id);
            if isKey(app.Pages, e.id)
                P = app.Pages(e.id);
                return
            end
            panel = uipanel(app.PageArea, 'BorderType', 'none', 'Visible', 'off', ...
                'BackgroundColor', app.BG);
            place(panel, 1, 1);
            app.PageArea.RowHeight = {'1x'};    % the grid grew a row for the new panel
            app.PageArea.ColumnWidth = {'1x'};
            try
                if isempty(e.build)
                    P = gbd.tools.CalcPage(panel, app, e);
                else
                    P = e.build(panel, app);
                end
            catch err
                delete(panel);
                rethrow(err);
            end
            app.Pages(e.id) = P;
        end

        function h = pageRoot(app, id)
            % The panel of tool id's page (built when it is not yet).
            h = toolPage(app, id).Root;
        end

        function s = toolTitle(app, id)
            % The text of tool id in the menu: its title, with the stale mark on a tool
            % that shows the design result while that result is stale.
            e = toolEntry(app, id);
            s = app.MenuNodes(e.id).Text;
        end

        function shortcut(app, keys)
            % The keys of a shortcut: 'ctrl+k' opens the search, empty, and closes it
            % when it shows, changing nothing else (the search button is the same);
            % 'ctrl+b' collapses or expands the menu (closing the search); 'escape'
            % closes the search and changes nothing else; 'return', while the search
            % shows, opens the line chosen in its list (none chosen: nothing). Other
            % keys do nothing.
            switch lower(char(keys))
                case 'ctrl+k'
                    if app.SearchOpen
                        closeSearch(app);
                    else
                        searchTools(app, '');
                    end
                case 'ctrl+b'
                    app.MenuOpen = ~app.MenuOpen;
                    closeSearch(app);
                case 'escape'
                    closeSearch(app);
                case 'return'
                    openChosenResult(app);
            end
        end

        function ids = searchTools(app, text)
            % The search opened in place of the menu with text in its field: the tools
            % found, as gbd.tools.search ranks them in the language of the interface.
            openSearch(app);
            app.SearchField.Value = char(text);
            ids = fillSearch(app, text);
        end

        function openSearchResult(app, k)
            % The k-th tool the search lists opened; nothing when there is no such tool.
            ids = app.SearchList.ItemsData;
            if app.SearchOpen && k >= 1 && k <= numel(ids) && ~isempty(ids{k})
                openTool(app, ids{k});
            end
        end

        function tf = isMenuCollapsed(app)
            % The menu column has no width (the search opens it while it shows).
            tf = isequal(app.Body.ColumnWidth{1}, 0);
        end

        function addStatusSlot(app, key, varargin)
            % A slot of the status bar after the others: a button calling fcn() with
            % ('Action', fcn), else a label; empty until setStatusSlot.
            p = inputParser;
            p.addParameter('Action', [], @(f) isempty(f) || isa(f, 'function_handle'));
            p.parse(varargin{:});
            key = char(key);
            if ~isvarname(key) || isfield(app.StatusSlots, key)
                error('gbd:shell:slot', 'The status bar has a slot %s already, or that is no key.', key);
            end
            grid = app.StatusBar.Parent;
            n = numel(grid.ColumnWidth) + 1;
            grid.ColumnWidth{n} = 'fit';
            action = p.Results.Action;
            if isempty(action)
                h = uilabel(grid, 'Text', '', 'FontSize', 12, 'FontColor', app.MUTED);
            else
                h = uibutton(grid, 'Text', '', 'FontSize', 12, 'FontColor', app.MUTED, ...
                    'ButtonPushedFcn', @(~, ~) onSlotPressed(app, action));
            end
            place(h, 1, n);
            grid.RowHeight = {'1x'};
            app.StatusSlots.(key) = h;
        end

        function setStatusSlot(app, key, text, tone, tip)
            % The text, its tone ('info', 'ok' or 'error') and the tooltip of slot key.
            h = statusSlot(app, key);
            h.Text = text;
            h.FontColor = toneColor(app, tone);
            h.Tooltip = tip;
        end

        function removeStatusSlot(app, key)
            % Slot key gone, the slots after it moved left.
            h = statusSlot(app, key);
            grid = h.Parent;
            column = h.Layout.Column;
            delete(h);
            app.StatusSlots = rmfield(app.StatusSlots, char(key));
            for f = reshape(fieldnames(app.StatusSlots), 1, [])
                s = app.StatusSlots.(f{1});
                if s.Layout.Column > column
                    s.Layout.Column = s.Layout.Column - 1;
                end
            end
            grid.ColumnWidth(end) = [];             % the slots' columns are all 'fit'
        end
    end

    % ================================================================ the context API
    % What a page reaches the window by (StubContext stands in for it in the tests).
    methods (Access = public)
        function lang = language(app)
            lang = app.Lang;
        end

        function res = designResult(app)
            res = app.Result;
        end

        function tf = designStale(app)
            tf = resultsStale(app);
        end

        function S = toolInputs(app, id)
            % The inputs of tool id; [] before any.
            S = [];
            if isKey(app.ToolInputs, id)
                S = app.ToolInputs(id);
            end
        end

        function setToolInputs(app, id, S)
            app.ToolInputs(id) = S;
        end

        function out = toolResult(app, id)
            % The last result of tool id in this session; [] before any.
            out = [];
            if isKey(app.ToolResults, id)
                out = app.ToolResults(id);
            end
        end

        function setToolResult(app, id, out)
            app.ToolResults(id) = out;
        end

        function setStatus(app, text, tone)
            % The text of the status bar in tone ('info', 'ok' or 'error'), until the
            % next event of the job.
            setJobStatus(app, char(text), tone);
        end

        function reportError(app, err)
            % An unexpected error of a page: kept as LastError, its message red in the
            % status bar.
            app.LastError = err;
            message = err.message;
            setJobStatus(app, @(lang) sprintf(gbd.ui.str('ui_status_error', lang), message), 'error');
        end

        function copyText(app, text)
            app.ClipboardFcn(text);
        end

        function file = askSaveFile(app, ext, name)
            % The file to write, asked with SaveFileFcn: the filter of the extension ext
            % ('.csv'), name the name it suggests; '' when the user gives up.
            [f, folder] = app.SaveFileFcn({['*' char(ext)]}, gbd.ui.str('shell_save_title', app.Lang), ...
                char(name));
            file = pickedFile(app, f, folder);
        end

        function file = askOpenFile(app, ext)
            % The file to read, asked with OpenFileFcn for the extension ext; '' when the
            % user gives up.
            [f, folder] = app.OpenFileFcn({['*' char(ext)]}, gbd.ui.str('shell_open_title', app.Lang));
            file = pickedFile(app, f, folder);
        end

        function tf = confirmAction(app, text, yes)
            % The user agrees (ConfirmFcn, uiconfirm by default) to the action text, whose
            % button reads yes.
            options = {char(yes), gbd.ui.str('ui_cancel', app.Lang)};
            answer = app.ConfirmFcn(app.UIFigure, char(text), gbd.ui.str('ui_confirm_title', app.Lang), ...
                'Options', options, 'DefaultOption', 2, 'CancelOption', 2, 'Icon', 'warning');
            tf = strcmp(answer, options{1});
        end

        function openTool(app, id)
            % Tool id opened: its page built when it is not yet, the page left hidden
            % (shown(P, false)), this one shown (shown(P, true)), its menu node selected,
            % the page title its own; the search closes. gbd:shell:tool for an unknown id.
            e = toolEntry(app, id);
            closeSearch(app);
            if ~strcmp(e.id, app.Current)
                P = toolPage(app, e.id);
                if ~isempty(app.Current)
                    if strcmp(app.Current, 'design.view')
                        endViewDrag(app);
                    end
                    Q = app.Pages(app.Current);
                    Q.Root.Visible = 'off';
                    shown(Q, false);
                end
                P.Root.Visible = 'on';
                app.Current = e.id;
                shown(P, true);
            end
            selectMenuNode(app);
            refreshPageTitle(app);
        end

        function id = currentTool(app)
            id = app.Current;
        end

        function goToInput(app, id)
            % The field of input id shown on the engine's page, opened first: its step
            % opened when it is locked, scrolled into view, the focus in it (in a visible
            % window) and the field and its allowed range highlighted for about three
            % seconds; nothing for an id that is no input.
            d = app.Defs(strcmp({app.Defs.id}, id));
            if isempty(d) || strcmp(d.kind, 'derived')
                return
            end
            openTool(app, 'design.engine');
            k = d.step;
            if ~app.isStepOpen(k)
                app.UnlockedStep = k;
                app.UnlockedRevision = app.Reg.revision();
                setIf(app.StepPanels(k), 'Enable', 'on');
            end
            h = app.Fields.(id);
            try
                scroll(app.StepsGrid, h);
            catch                                   % a component it cannot scroll to:
                try                                 % its step
                    scroll(app.StepsGrid, app.StepPanels(k));
                catch
                end
            end
            if strcmp(app.UIFigure.Visible, 'on')
                try
                    focus(h);
                catch                               % a component that takes no focus
                end
            end
            endHighlight(app);
            app.Highlighted = id;
            h.BackgroundColor = app.HIGHLIGHT_COLOR;
            if isfield(app.Ranges, id)
                app.Ranges.(id).BackgroundColor = app.HIGHLIGHT_COLOR;
            end
            app.HighlightTimer = timer('StartDelay', 3, 'ExecutionMode', 'singleShot', ...
                'TimerFcn', @(~, ~) endHighlightIfOpen(app), 'StopFcn', @(t, ~) delete(t));
            start(app.HighlightTimer);
        end

        function [ok, why] = printPdf(app, htmlFile, pdfFile)
            % htmlFile printed to pdfFile with PdfFcn; why '' or why it was not.
            [ok, why] = app.PdfFcn(htmlFile, pdfFile);
        end

        function folder = outputFolder(app)
            % The output folder the report's and the script's pages share; '' for none.
            folder = app.OutputFolder;
        end

        function folder = chooseOutputFolder(app)
            % The output folder asked with FolderFcn; '' when the user gives up, the
            % folder then as it was.
            folder = chooseFolder(app);
        end

        function showOutputMessage(app, text, tone)
            % The message of the output pages: text in tone ('info', 'ok' or 'error').
            setOutputMessage(app, char(text), toneColor(app, tone));
        end
    end

    % ================================================================ hosting today's pages
    methods (Hidden)
        function hostPage(app, P)
            % The components of a page of today's window built in its panel P.Root (the
            % thin classes of gbd.tools.design and gbd.tools.reports call this).
            root = P.Root;
            switch P.Id
                case 'design.engine'
                    buildEnginePage(app, root);
                case 'design.arch'
                    buildArchPage(app, root);
                case 'design.result'
                    buildResultPage(app, root);
                case 'design.view'
                    buildViewPage(app, root);
                case 'design.trace'
                    buildTracePage(app, root);
                case 'design.history'
                    buildHistoryPage(app, root);
                case 'design.fea'
                    buildFeaPage(app, root);
                case 'reports.report'
                    buildReportPage(app, root);
                case 'reports.script'
                    buildScriptPage(app, root);
                otherwise
                    error('gbd:shell:tool', 'The window hosts no page of the tool %s.', P.Id);
            end
        end
    end

    % ================================================================ mouse of the 3-D view
    methods (Hidden)
        function viewPress(app, pos, kind)
            % A button pressed at pos (figure pixels) with the SelectionType kind. Over
            % the 3-D view, its tool open and a drawing shown: 'normal' (left button)
            % starts a rotation, 'alt' (right button) and 'extend' (shift + left, middle
            % button) a pan, a double-click resets the view. R2023b gives 'open' only to
            % a second press on the very same pixel within 400 ms, so a second left
            % press within VIEW_DOUBLE_CLICK seconds and pixels of a first one whose
            % drag went no farther is a double-click too. Elsewhere nothing, so the
            % other pages and controls keep their mouse. A press ends a drag whose
            % release never came.
            endViewDrag(app);
            last = app.ViewLastPress;
            app.ViewLastPress = [];
            if ~overView(app, pos)
                return
            end
            kind = char(kind);
            if strcmp(kind, 'normal')
                t = app.ViewClockFcn();
                near = app.VIEW_DOUBLE_CLICK;
                if ~isempty(last) && t - last.time <= near(1) && norm(pos(1:2) - last.pos) <= near(2) ...
                        && last.travel <= near(2)
                    resetView(app);
                    return
                end
                app.ViewLastPress = struct('time', t, 'pos', pos(1:2), 'travel', 0);
            elseif strcmp(kind, 'open')
                resetView(app);
                return
            end
            mode = 'pan';
            if strcmp(kind, 'normal')
                mode = 'rotate';
            end
            [~, scale] = viewPixel(app, pos);
            app.ViewDrag = struct('mode', mode, 'start', pos(1:2), 'cam', app.ViewCam, 'scale', scale);
            app.UIFigure.WindowButtonMotionFcn = @(f, ~) viewMove(app, f.CurrentPoint);
        end

        function viewMove(app, pos)
            % The pointer at pos during a drag (the figure passes its latest position):
            % the camera of the whole drag from its start to pos, then a frame. An event
            % that arrives while a frame is drawn is dropped, not queued: the next one,
            % or the release, carries the whole drag again. The frame may close the
            % window: then nothing is left to do.
            if isempty(app.ViewDrag) || app.ViewBusy
                return
            end
            app.ViewBusy = true;
            try
                dragTo(app, pos);
                app.ViewFrameFcn();
            catch err
                if isvalid(app)
                    app.ViewBusy = false;
                end
                rethrow(err);
            end
            if isvalid(app)
                app.ViewBusy = false;
            end
        end

        function viewRelease(app, pos)
            % The button released at pos: the drag ends there, drawn even when its last
            % motion event was dropped.
            if isempty(app.ViewDrag)
                return
            end
            dragTo(app, pos);
            endViewDrag(app);
            app.ViewFrameFcn();
        end

        function viewScroll(app, pos, count)
            % A wheel event at pos over the 3-D view. R2023b sends count = ±1 for every
            % browser wheel event, whatever its size, and merges the events that wait,
            % so the step follows the time since the last event, not a count of notches:
            % an event VIEW_ZOOM_TIME or more after the last one (a notch of a wheel
            % turned notch by notch) multiplies the view angle by VIEW_ZOOM^count, a
            % sooner one by the part dt/VIEW_ZOOM_TIME of that step, so a fast spin or a
            % touchpad zooms smoothly, at most about VIEW_ZOOM^10 a second. count < 0,
            % the wheel turned away from the user, zooms in; the angle stays within
            % VIEW_ZOOM_RANGE times the fitted one. It zooms toward the cursor: the
            % point under it keeps its pixel, the pan taking the shift. No event is
            % dropped; a drag going on goes on from here.
            if ~overView(app, pos) || count == 0
                return
            end
            t = app.ViewClockFcn();
            share = min(max((t - app.ViewWheelTime) / app.VIEW_ZOOM_TIME, 0), 1);
            app.ViewWheelTime = t;
            c = app.ViewCam;
            angle = min(max(c.angle * app.VIEW_ZOOM ^ (count * share), app.VIEW_ZOOM_RANGE(1) * c.fit), ...
                app.VIEW_ZOOM_RANGE(2) * c.fit);
            ratio = tand(angle / 2) / tand(c.angle / 2);
            [offset, scale] = viewPixel(app, pos);
            c.pan = c.pan + offset * scale * (1 - ratio);
            c.angle = angle;
            app.ViewCam = c;
            if ~isempty(app.ViewDrag)
                app.ViewDrag.start = pos(1:2);
                app.ViewDrag.cam = c;
                app.ViewDrag.scale = scale * ratio;
            end
            applyViewCamera(app);
            app.ViewFrameFcn();
        end
    end

    % ================================================================ building
    methods (Access = private)
        function createComponents(app)
            % The shell: the title bar, the menu column beside the content area, the
            % status bar; then today's pages, each in its panel (toolPage, hostPage),
            % hidden until its tool opens.
            fig = uifigure('Visible', 'off', 'Color', app.BG, 'Position', windowPosition());
            fig.CloseRequestFcn = @(~, ~) delete(app);
            fig.WindowKeyPressFcn = @(~, e) onKey(app, e);
            app.UIFigure = fig;
            bindText(app, fig, 'Name', 'ui_title');
            main = uigridlayout(fig, [3 1], 'RowHeight', {56, '1x', 24}, 'Padding', [0 0 0 0], ...
                'RowSpacing', 0, 'BackgroundColor', app.BG);

            % ---- title bar: the menu button, the HTML header, the search, the language
            top = uigridlayout(main, [1 4], 'ColumnWidth', {52, '1x', 150, 140}, 'Padding', [0 0 0 0], ...
                'ColumnSpacing', 0, 'BackgroundColor', app.HEAD);
            box = uigridlayout(top, [1 1], 'Padding', [10 12 6 12], 'BackgroundColor', app.HEAD);
            app.MenuButton = uibutton(box, 'Text', '≡', 'FontSize', 18, 'FontWeight', 'bold', ...
                'FontColor', app.WHITE, 'BackgroundColor', [0.180 0.310 0.471], ...
                'ButtonPushedFcn', @(~, ~) shortcut(app, 'ctrl+b'));
            bindText(app, app.MenuButton, 'Tooltip', 'shell_menu');
            app.Header = uihtml(top);               % its badge follows the run (refreshHeader)
            box = uigridlayout(top, [1 1], 'Padding', [6 14 6 14], 'BackgroundColor', app.HEAD);
            app.SearchButton = uibutton(box, 'FontColor', app.WHITE, ...
                'BackgroundColor', [0.180 0.310 0.471], 'ButtonPushedFcn', @(~, ~) shortcut(app, 'ctrl+k'));
            bindText(app, app.SearchButton, 'Text', 'shell_search');
            bindText(app, app.SearchButton, 'Tooltip', 'shell_search_tip');
            box = uigridlayout(top, [1 1], 'Padding', [10 14 18 14], 'BackgroundColor', app.HEAD);
            app.LanguageDropDown = uidropdown(box, 'ItemsData', {'tr', 'en'}, 'Value', 'tr', ...
                'Items', {gbd.ui.str('ui_lang_tr', 'tr'), gbd.ui.str('ui_lang_en', 'tr')}, ...
                'FontColor', app.WHITE, 'BackgroundColor', [0.180 0.310 0.471], ...
                'ValueChangedFcn', @(~, e) onLanguageChosen(app, e.Value));

            % ---- body: the menu column (the search over it while it shows), the content
            app.Body = uigridlayout(main, [1 2], 'ColumnWidth', {app.MENU_WIDTH, '1x'}, ...
                'Padding', [0 0 0 0], 'ColumnSpacing', 0, 'BackgroundColor', app.BG);
            side = uigridlayout(app.Body, [2 1], 'RowHeight', {0, '1x'}, 'Padding', [8 10 8 10], ...
                'RowSpacing', 6, 'BackgroundColor', app.WHITE);
            app.SideGrid = side;
            app.SearchField = place(uieditfield(side, 'text', 'Visible', 'off', ...
                'ValueChangingFcn', @(~, e) onSearchTyped(app, e.Value), ...
                'ValueChangedFcn', @(~, e) onSearchTyped(app, e.Value)), 1, 1);
            bindText(app, app.SearchField, 'Placeholder', 'shell_search_placeholder');
            app.SearchList = place(uilistbox(side, 'Items', {}, 'Visible', 'off', 'FontSize', 12.5, ...
                'ClickedFcn', @(~, e) onSearchClicked(app, e)), 2, 1);
            buildMenu(app, side);
            content = uigridlayout(app.Body, [2 1], 'RowHeight', {'fit', '1x'}, 'Padding', [0 0 0 0], ...
                'RowSpacing', 0, 'BackgroundColor', app.BG);
            head = uigridlayout(content, [1 1], 'Padding', [16 8 16 8], 'BackgroundColor', app.WHITE);
            app.PageTitle = uilabel(head, 'Text', '', 'Interpreter', 'html', 'WordWrap', 'on', ...
                'FontSize', 12.5, 'FontColor', app.INK);
            app.PageArea = uigridlayout(content, [1 1], 'Padding', [0 0 0 0], 'BackgroundColor', app.BG);

            % ---- status bar: the state of the job, then the slots other tools add
            status = uigridlayout(main, [1 1], 'ColumnWidth', {'1x'}, 'Padding', [12 2 12 2], ...
                'ColumnSpacing', 14, 'BackgroundColor', app.STATUS_BG);
            app.StatusBar = uilabel(status, 'Text', '', 'FontSize', 12, 'FontColor', app.MUTED);

            % ---- today's pages, built with the window: its code reaches them any time
            for id = app.HOSTED
                toolPage(app, id{1});
            end
            applyTexts(app);
            refreshMenu(app);
            refreshStatus(app);
            refreshHistory(app, false);
        end

        function buildMenu(app, side)
            % The menu: a node per group of the catalog that has tools, in the order of
            % GROUPS, under it a node per tool; NodeData the id of either. Expanded.
            app.Menu = place(uitree(side, 'FontSize', 13, ...
                'SelectionChangedFcn', @(~, e) onMenuSelected(app, e)), 2, 1);
            app.MenuNodes = containers.Map('KeyType', 'char', 'ValueType', 'any');
            groups = gobjects(1, 0);
            for g = app.GROUPS
                mine = app.Tools(strcmp({app.Tools.group}, g{1}));
                if isempty(mine)
                    continue
                end
                node = uitreenode(app.Menu, 'NodeData', g{1});
                app.MenuNodes(g{1}) = node;
                groups(end + 1) = node; %#ok<AGROW>
                for t = mine
                    app.MenuNodes(t.id) = uitreenode(node, 'NodeData', t.id);
                end
            end
            addStyle(app.Menu, uistyle('FontWeight', 'bold'), 'node', groups);
            expand(app.Menu, 'all');
            side.RowHeight = {0, '1x'};             % the grid grew a row for the tree
        end

        function buildEnginePage(app, root)
            % The engine's page: the three input steps and, under them, the run, in a
            % column of ENGINE_WIDTH pixels (the widths their rows and the estimate of
            % the conflict lists take).
            page = uigridlayout(root, [1 2], 'ColumnWidth', {app.ENGINE_WIDTH, '1x'}, ...
                'Padding', [0 0 0 0], 'ColumnSpacing', 0, 'BackgroundColor', app.BG);
            left = uigridlayout(page, [2 1], 'RowHeight', {'1x', 'fit'}, 'Padding', [0 0 0 0], ...
                'RowSpacing', 0, 'BackgroundColor', app.WHITE);
            % each step's panel, then the list of its conflicts (rows 2k-1 and 2k; a list
            % without conflicts has no height, its spacing keeping 10 px between panels)
            steps = uigridlayout(left, [6 1], 'RowHeight', {'fit', 0, 'fit', 0, 'fit', 0}, ...
                'Scrollable', 'on', 'Padding', [12 12 10 8], 'RowSpacing', 5, 'BackgroundColor', app.WHITE);
            app.StepsGrid = steps;
            app.StepPanels = gobjects(1, 3);
            app.StepStatus = gobjects(1, 3);
            app.MessageLabels = gobjects(1, 3);
            app.ConflictViews = gobjects(1, 3);
            app.StepGrids = gobjects(1, 3);
            for k = 1:3
                createStep(app, steps, k);
            end
            run = uigridlayout(left, [2 1], 'RowHeight', {'fit', 44}, 'Padding', [12 8 12 12], ...
                'RowSpacing', 8, 'BackgroundColor', app.WHITE);
            app.StatusLabel = uilabel(run, 'Text', '', 'WordWrap', 'on', 'FontSize', 12.5, ...
                'VerticalAlignment', 'top');
            buttons = uigridlayout(run, [1 3], 'ColumnWidth', {'1x', 'fit', 'fit'}, ...
                'Padding', [0 0 0 0], 'ColumnSpacing', 8, 'BackgroundColor', app.WHITE);
            app.ComputeButton = uibutton(buttons, 'FontSize', 15, 'FontWeight', 'bold', ...
                'BackgroundColor', app.BLUE, 'FontColor', app.WHITE, 'Enable', 'off', ...
                'ButtonPushedFcn', @(~, ~) compute(app));
            bindText(app, app.ComputeButton, 'Text', 'ui_compute');
            app.InitialValuesButton = uibutton(buttons, 'FontSize', 12.5, ...
                'ButtonPushedFcn', @(~, ~) onResetButton(app, 'study'));
            bindText(app, app.InitialValuesButton, 'Text', 'ui_reset_study');
            bindText(app, app.InitialValuesButton, 'Tooltip', 'ui_tip_reset_study');
            app.ClearAllButton = uibutton(buttons, 'FontSize', 12.5, ...
                'ButtonPushedFcn', @(~, ~) onResetButton(app, 'blank'));
            bindText(app, app.ClearAllButton, 'Text', 'ui_reset_blank');
            bindText(app, app.ClearAllButton, 'Tooltip', 'ui_tip_reset_blank');
        end

        function createStep(app, parent, k)
            % Panel of input step k: status, inputs with unit and range, derived values,
            % notes; under it, outside the panel so that its links work while the step is
            % locked, the list of its conflicts. Step 1 also holds the propeller library.
            defs = app.Defs([app.Defs.step] == k);
            inputs = defs(~strcmp({defs.kind}, 'derived'));
            derived = defs(strcmp({defs.kind}, 'derived'));
            nRows = 3 + numel(inputs) + (~isempty(derived)) * (1 + numel(derived));
            panel = place(uipanel(parent, 'FontWeight', 'bold', 'FontSize', 13.5, 'ForegroundColor', app.INK, ...
                'BackgroundColor', app.WHITE), 2 * k - 1, 1);
            bindText(app, panel, 'Title', sprintf('ui_step%d', k));
            % the conflicts of the step's inputs: links to their fields (refreshConflicts)
            app.ConflictViews(k) = place(uihtml(parent, 'HTMLSource', conflictPage(''), ...
                'HTMLEventReceivedFcn', @(~, e) onConflictLink(app, e)), 2 * k, 1);
            g = uigridlayout(panel, [nRows 4], 'ColumnWidth', {'1x', 96, 46, 104}, ...
                'RowHeight', repmat({'fit'}, 1, nRows), 'RowSpacing', 6, 'ColumnSpacing', 8, ...
                'Padding', [10 8 10 10], 'BackgroundColor', app.WHITE);
            app.StepPanels(k) = panel;
            app.StepGrids(k) = g;
            r = 1;
            app.StepStatus(k) = place(uilabel(g, 'FontSize', 12, 'FontWeight', 'bold', ...
                'Interpreter', 'html'), r, [1 4]);  % a conflict's symbol typeset
            captioned = false;
            for d = inputs
                if strcmp(d.type, 'number') && ~captioned
                    r = r + 1;
                    captionRow(app, g, r);
                    captioned = true;
                end
                r = r + 1;
                if strcmp(d.id, 'engine_id')
                    % the example and library pickers, with room for the entries' names
                    lib = place(uigridlayout(g, [3 2], 'ColumnWidth', {'fit', '1x'}, ...
                        'RowHeight', {'fit', 'fit', 'fit'}, 'Padding', [0 0 0 0], 'RowSpacing', 6, ...
                        'ColumnSpacing', 12, 'BackgroundColor', app.WHITE), r, [1 4]);
                    exampleRow(app, lib, 1);
                    inputRow(app, lib, 2, d, 2);
                    propellerRow(app, lib, 3);
                else
                    inputRow(app, g, r, d, [2 4]);
                end
            end
            if ~isempty(derived)
                r = r + 1;
                h = place(uilabel(g, 'FontSize', 11.5, 'FontWeight', 'bold', 'FontColor', app.MUTED), r, [1 4]);
                bindText(app, h, 'Text', 'ui_derived');
                for d = derived
                    r = r + 1;
                    derivedRow(app, g, r, d);
                end
            end
            r = r + 1;
            app.MessageLabels(k) = place(uilabel(g, 'Text', '', 'WordWrap', 'on', 'FontColor', app.RED), r, [1 4]);
            app.MessageRows(k) = r;
            g.RowHeight{r} = 0;
        end

        function captionRow(app, g, r)
            % Headings of the value, unit and allowed range columns.
            ids = {'ui_col_value', 'ui_col_unit', 'ui_col_range'};
            for c = 1:3
                h = place(uilabel(g, 'FontSize', 10.5, 'FontColor', app.FAINT), r, c + 1);
                bindText(app, h, 'Text', ids{c});
            end
        end

        function inputRow(app, g, r, d, choiceColumns)
            % Label, then the field with its unit and live range, or the drop-down in
            % choiceColumns.
            label = place(uilabel(g, 'WordWrap', 'on', 'FontColor', app.INK), r, 1);
            bind(app, label, 'Text', @(lang) d.(['label_' lang]));
            if strcmp(d.type, 'choice')
                h = place(uidropdown(g, 'ItemsData', [{''}, d.choices], ...
                    'Items', choiceItems(app, d, 'tr'), 'Value', '', ...
                    'ValueChangedFcn', @(src, ~) onChoiceChosen(app, d.id, src.Value)), r, choiceColumns);
                bind(app, h, 'Items', @(lang) choiceItems(app, d, lang));
            else
                h = place(uieditfield(g, 'text', 'HorizontalAlignment', 'right', ...
                    'ValueChangedFcn', @(src, ~) onNumberEntered(app, d.id, src.Value)), r, 2);
                if isnumeric(d.default) && isscalar(d.default) && isnan(d.default)
                    bindText(app, h, 'Placeholder', 'ui_optional');
                else
                    bindText(app, h, 'Placeholder', 'ui_required');
                end
                app.Units.(d.id) = place(uilabel(g, 'Text', d.unit, 'FontColor', app.MUTED), r, 3);
                app.Ranges.(d.id) = place(uilabel(g, 'FontSize', 11, 'FontColor', app.FAINT), r, 4);
                bindText(app, app.Ranges.(d.id), 'Tooltip', 'ui_tip_range');
            end
            app.Fields.(d.id) = h;
        end

        function exampleRow(app, g, r)
            % The example library: a choice of the interface, not a parameter.
            label = place(uilabel(g, 'WordWrap', 'on', 'FontColor', app.INK), r, 1);
            bindText(app, label, 'Text', 'ui_example');
            named = app.Examples.example(app.Examples.param == "name_tr");
            app.ExampleDropDown = place(uidropdown(g, 'ItemsData', [{''}, cellstr(named)'], ...
                'Items', exampleItems(app, 'tr'), 'Value', '', ...
                'ValueChangedFcn', @(src, ~) onExampleChosen(app, src.Value)), r, 2);
            bind(app, app.ExampleDropDown, 'Items', @(lang) exampleItems(app, lang));
            bindText(app, app.ExampleDropDown, 'Tooltip', 'ui_tip_example');
        end

        function propellerRow(app, g, r)
            % The propeller library: a choice of the interface, not a parameter.
            label = place(uilabel(g, 'WordWrap', 'on', 'FontColor', app.INK), r, 1);
            bindText(app, label, 'Text', 'ui_propeller');
            app.PropellerDropDown = place(uidropdown(g, 'ItemsData', [{''}, cellstr(app.Propellers.id)', {'custom'}], ...
                'Items', propellerItems(app, 'tr'), 'Value', '', ...
                'ValueChangedFcn', @(src, ~) onPropellerChosen(app, src.Value)), r, 2);
            bind(app, app.PropellerDropDown, 'Items', @(lang) propellerItems(app, lang));
            bindText(app, app.PropellerDropDown, 'Tooltip', 'ui_tip_propeller');
        end

        function derivedRow(app, g, r, d)
            % Label, the read-only value with the formula as its tooltip, the unit.
            label = place(uilabel(g, 'WordWrap', 'on', 'FontColor', app.MUTED), r, 1);
            bind(app, label, 'Text', @(lang) d.(['label_' lang]));
            h = place(uieditfield(g, 'text', 'Editable', 'off', 'HorizontalAlignment', 'right', ...
                'BackgroundColor', app.READONLY_BG, 'FontColor', app.INK), r, 2);
            bind(app, h, 'Tooltip', @(lang) {sprintf('%s (%s)', d.(['label_' lang]), d.id), ...
                sprintf('%s: %s', gbd.ui.str('ui_tip_formula', lang), gbd.ui.texText(d.formula_tex, lang)), ...
                gbd.ui.str('ui_tip_derived', lang)});
            app.Fields.(d.id) = h;
            app.Units.(d.id) = place(uilabel(g, 'Text', d.unit, 'FontColor', app.MUTED), r, 3);
        end

        function buildResultPage(app, root)
            % The design result: the card of the selected design, the table of the
            % selected design of each group.
            g = uigridlayout(root, [3 1], 'RowHeight', {104, 'fit', '1x'}, ...   % renderCard sets row 1
                'Padding', [14 12 14 14], 'RowSpacing', 8, 'BackgroundColor', app.BG);
            app.ResultCard = uihtml(g);
            title = uilabel(g, 'FontSize', 14, 'FontWeight', 'bold', 'FontColor', app.INK);
            bindText(app, title, 'Text', 'ui_table_title');
            app.SummaryTable = uitable(g, 'RowName', {}, 'FontSize', 13, 'Data', summaryRows([]), ...
                'ColumnWidth', {100, 'auto', 'auto', 80, 90, 'auto'});
            bind(app, app.SummaryTable, 'ColumnName', @(lang) cellfun(@(id) gbd.ui.str(id, lang), ...
                {'ui_col_group', 'ui_col_teeth', 'ui_col_modules', 'ui_col_i', 'ui_col_mass', ...
                'ui_col_state'}, 'UniformOutput', false));
        end

        function buildArchPage(app, root)
            % The comparison of the architectures of a run (gbd.ui.architectureView).
            app.ArchView = gbd.ui.architectureView(root);
            app.ArchitectureTable = app.ArchView.table;
            app.ArchitectureDetail = app.ArchView.detail;
        end

        function buildViewPage(app, root)
            % The 3-D view: its caption, the line of its mouse actions with the reset
            % button, then a borderless panel holding the axes and, over it in the same
            % cell, the transparent axes of its legend. The figure's mouse callbacks act
            % on the view only (viewPress). Two quirks of R2023b set this layout: a
            % second 'fit' row above a uiaxes in one grid is drawn in the middle of the
            % axes, so the caption and the line share one grid in the 'fit' row; and a
            % zoomed or panned drawing paints over the whole grid of its axes, so the
            % axes sit in a panel, which keeps the drawing in its cell.
            g = uigridlayout(root, [2 1], 'RowHeight', {'fit', '1x'}, ...
                'Padding', [14 10 14 6], 'RowSpacing', 4, 'BackgroundColor', app.WHITE);
            head = place(uigridlayout(g, [2 2], 'RowHeight', {'fit', 'fit'}, ...
                'ColumnWidth', {'1x', 'fit'}, 'Padding', [0 0 0 0], 'RowSpacing', 4, ...
                'ColumnSpacing', 10, 'BackgroundColor', app.WHITE), 1, 1);
            app.ViewCaption = place(uilabel(head, 'Text', '', 'WordWrap', 'on', 'FontSize', 12.5, ...
                'FontColor', app.MUTED), 1, [1 2]);
            app.ViewHint = place(uilabel(head, 'FontSize', 11.5, 'FontColor', app.FAINT, ...
                'WordWrap', 'on', 'Visible', 'off'), 2, 1);    % shown with a drawing
            bindText(app, app.ViewHint, 'Text', 'ui_view_hint');
            app.ViewResetButton = place(uibutton(head, 'Enable', 'off', ...
                'ButtonPushedFcn', @(~, ~) resetView(app)), 2, 2);
            bindText(app, app.ViewResetButton, 'Text', 'ui_view_reset');
            panel = place(uipanel(g, 'BorderType', 'none', 'BackgroundColor', app.WHITE), 2, 1);
            cell = uigridlayout(panel, [1 1], 'Padding', [0 0 0 0], 'BackgroundColor', app.WHITE);
            app.ViewAxes = place(uiaxes(cell), 1, 1);
            app.ViewOverlay = place(uiaxes(cell, 'Color', 'none', 'HitTest', 'off', ...
                'PickableParts', 'none'), 1, 1);
            for ax = [app.ViewAxes, app.ViewOverlay]
                ax.Toolbar.Visible = 'off';
                disableDefaultInteractivity(ax);    % the app's own mouse control instead
                axis(ax, 'off');
            end
            fig = app.UIFigure;
            fig.WindowButtonDownFcn = @(f, ~) viewPress(app, f.CurrentPoint, f.SelectionType);
            fig.WindowButtonUpFcn = @(f, ~) viewRelease(app, f.CurrentPoint);
            fig.WindowScrollWheelFcn = @(f, e) viewScroll(app, f.CurrentPoint, e.VerticalScrollCount);
        end

        function buildTracePage(app, root)
            g = uigridlayout(root, [1 2], 'ColumnWidth', {250, '1x'}, ...
                'Padding', [10 10 10 10], 'ColumnSpacing', 10, 'BackgroundColor', app.BG);
            app.TraceTree = uitree(g, 'FontSize', 12.5, ...
                'SelectionChangedFcn', @(~, e) onTraceSelected(app, e));
            app.TraceDetail = uihtml(g);
        end

        function buildReportPage(app, root)
            % The report's page: the outputs' sentence, the output folder, the HTML
            % report and the figures, the message of the outputs (OutputStatus). The
            % folder and the message are those of the script's page too.
            g = outputGrid(app, root, 2);
            [app.OutputFolderField, app.OutputFolderButton] = folderRow(app, g);
            app.ReportButton = outputRow(app, g, 'report', 3);
            app.FiguresButton = outputRow(app, g, 'figures', 4);
            app.OutputStatus = place(uilabel(g, 'Text', '', 'WordWrap', 'on', 'VerticalAlignment', 'top'), ...
                5, [1 3]);
        end

        function buildScriptPage(app, root)
            % The script's page: the outputs' sentence, the output folder, the MATLAB
            % script, the message of the outputs.
            g = outputGrid(app, root, 1);
            [app.ScriptFolderField, app.ScriptFolderButton] = folderRow(app, g);
            app.ScriptButton = outputRow(app, g, 'script', 3);
            app.ScriptStatus = place(uilabel(g, 'Text', '', 'WordWrap', 'on', 'VerticalAlignment', 'top'), ...
                4, [1 3]);
        end

        function g = outputGrid(app, root, n)
            % The grid of an output page with n outputs: the outputs' sentence, the
            % folder, a row per output, the message.
            g = uigridlayout(root, [3 + n, 3], 'RowHeight', [{'fit', 30}, repmat({36}, 1, n), {'1x'}], ...
                'ColumnWidth', {200, '1x', 110}, 'Padding', [18 16 18 16], 'RowSpacing', 12, ...
                'ColumnSpacing', 12, 'BackgroundColor', app.WHITE);
            intro = place(uilabel(g, 'WordWrap', 'on', 'FontColor', app.MUTED), 1, [1 3]);
            bindText(app, intro, 'Text', 'ui_out_intro');
        end

        function [field, button] = folderRow(app, g)
            % The output folder in row 2 of g: its name, the folder, "Seç…".
            label = place(uilabel(g, 'FontWeight', 'bold'), 2, 1);
            bindText(app, label, 'Text', 'ui_out_folder');
            field = place(uieditfield(g, 'text', 'Editable', 'off'), 2, 2);
            bindText(app, field, 'Placeholder', 'ui_out_folder_none');
            button = place(uibutton(g, 'ButtonPushedFcn', @(~, ~) chooseFolder(app)), 2, 3);
            bindText(app, button, 'Text', 'ui_out_choose');
        end

        function button = outputRow(app, g, kind, r)
            % The button of output kind in row r of g, its description beside it.
            button = place(uibutton(g, 'FontWeight', 'bold', 'Enable', 'off', ...
                'ButtonPushedFcn', @(~, ~) onOutputButton(app, kind)), r, 1);
            bindText(app, button, 'Text', ['ui_out_' kind]);
            desc = place(uilabel(g, 'WordWrap', 'on', 'FontColor', app.MUTED), r, [2 3]);
            bindText(app, desc, 'Text', ['ui_out_' kind '_desc']);
        end

        function buildHistoryPage(app, root)
            % The history: a sentence on what it keeps, the table of the runs and the
            % actions on the selected row (refreshHistory fills them).
            g = uigridlayout(root, [3 5], 'RowHeight', {'fit', '1x', 32}, ...
                'ColumnWidth', {'fit', 'fit', 'fit', '1x', 'fit'}, 'Padding', [14 12 14 12], ...
                'RowSpacing', 10, 'ColumnSpacing', 10, 'BackgroundColor', app.WHITE);
            intro = place(uilabel(g, 'WordWrap', 'on', 'FontColor', app.MUTED), 1, [1 5]);
            bindText(app, intro, 'Text', 'ui_hist_intro');
            app.HistoryTable = place(uitable(g, 'RowName', {}, 'FontSize', 12, ...
                'Data', historyRows(emptyHistory(), 'tr'), 'SelectionType', 'row', 'Multiselect', 'off', ...
                'ColumnWidth', {34, 118, 228, 92, 240, 26, 74, 'auto'}, ...
                'SelectionChangedFcn', @(~, ~) refreshHistoryButtons(app)), 2, [1 5]);
            bind(app, app.HistoryTable, 'ColumnName', @(lang) cellfun(@(id) gbd.ui.str(id, lang), ...
                {'ui_hist_col_no', 'ui_hist_col_time', 'ui_hist_col_inputs', 'ui_hist_col_arch', ...
                'ui_hist_col_teeth', 'ui_hist_col_n', 'ui_hist_col_mass', 'ui_hist_col_state'}, ...
                'UniformOutput', false));
            kinds = {'load', 'show', 'delete', '', 'clear'};
            buttons = gobjects(1, 5);
            for j = [1 2 3 5]
                kind = kinds{j};
                buttons(j) = place(uibutton(g, 'Enable', 'off', ...
                    'ButtonPushedFcn', @(~, ~) onHistoryButton(app, kind)), 3, j);
                bindText(app, buttons(j), 'Text', ['ui_hist_' kind]);
            end
            [app.HistoryLoadButton, app.HistoryShowButton, app.HistoryDeleteButton, app.HistoryClearButton] ...
                = deal(buttons(1), buttons(2), buttons(3), buttons(5));
        end

        function buildFeaPage(app, root)
            % The FEA (T700) page: the sentences on its source over both columns, the
            % tree of the items and the detail under them (refreshFea fills and sizes
            % them).
            g = uigridlayout(root, [2 2], 'RowHeight', {'fit', '1x'}, ...
                'ColumnWidth', {app.FEA_TREE_WIDTH, '1x'}, 'Padding', [10 10 10 10], 'RowSpacing', 8, ...
                'ColumnSpacing', 10, 'BackgroundColor', app.BG);
            app.FeaIntro = place(uilabel(g, 'WordWrap', 'on', 'FontSize', 12.5, 'FontColor', app.MUTED), 1, [1 2]);
            bind(app, app.FeaIntro, 'Text', @(lang) cellfun(@(id) gbd.ui.str(id, lang), ...
                {'ui_fea_frame', 'ui_fea_source', 'ui_fea_repro'}, 'UniformOutput', false));
            app.FeaTree = place(uitree(g, 'FontSize', 12.5, ...
                'SelectionChangedFcn', @(~, e) onFeaSelected(app, e)), 2, 1);
            app.FeaDetail = place(uihtml(g), 2, 2);
        end

        function bindText(app, h, prop, id)
            % h.(prop) shows the dictionary text id in the language of the interface.
            bind(app, h, prop, @(lang) gbd.ui.str(id, lang));
        end

        function bind(app, h, prop, text)
            % h.(prop) is text(lang) in the language of the interface (applyTexts).
            app.Bindings(end + 1) = struct('h', h, 'prop', prop, 'text', text);
        end

        function applyTexts(app)
            for b = app.Bindings
                b.h.(b.prop) = b.text(app.Lang);
            end
        end
    end

    % ================================================================ the shell
    methods (Access = private)
        function e = toolEntry(app, id)
            % The catalog entry of tool id; gbd:shell:tool for an id of no tool.
            [e, name] = deal([], '?');
            if ischar(id) || (isstring(id) && isscalar(id))
                name = char(id);
                e = app.Tools(strcmp({app.Tools.id}, name));
            end
            if isempty(e)
                error('gbd:shell:tool', 'There is no tool %s.', name);
            end
        end

        function refreshMenu(app)
            % The texts of the menu in the language of the interface: the groups, the
            % tools with the stale mark on those that show a stale design result.
            lang = app.Lang;
            for g = app.GROUPS
                if isKey(app.MenuNodes, g{1})
                    setIf(app.MenuNodes(g{1}), 'Text', gbd.ui.str(['group_' g{1}], lang));
                end
            end
            for t = app.Tools
                title = t.(['title_' lang]);
                if isMarked(app, t.id)
                    title = sprintf('%s %s', title, gbd.ui.str('ui_stale_mark', lang));
                end
                setIf(app.MenuNodes(t.id), 'Text', title);
            end
        end

        function tf = isMarked(app, id)
            % Tool id shows the design result, which is stale.
            tf = ismember(id, app.STALE_TOOLS) && resultsStale(app);
        end

        function refreshPageTitle(app)
            % The title of the open tool, with the stale mark, and its summary.
            if isempty(app.Current)
                setIf(app.PageTitle, 'Text', '');
                return
            end
            lang = app.Lang;
            e = toolEntry(app, app.Current);
            mark = '';
            if isMarked(app, e.id)
                mark = sprintf(' <span style="color:#9a6700">%s</span>', ...
                    gbd.ui.esc(gbd.ui.str('ui_stale_mark', lang)));
            end
            setIf(app.PageTitle, 'Text', sprintf(['<span style="font-size:17px"><b>%s</b></span>%s' ...
                '<br><span style="color:#5b6675">%s</span>'], gbd.ui.esc(e.(['title_' lang])), mark, ...
                gbd.ui.esc(e.(['summary_' lang]))));
        end

        function selectMenuNode(app)
            % The node of the open tool selected in the menu.
            if ~isempty(app.Current)
                node = app.MenuNodes(app.Current);
                if ~isequal(app.Menu.SelectedNodes, node)
                    app.Menu.SelectedNodes = node;
                end
            end
        end

        function onMenuSelected(app, event)
            % A node of the menu clicked: a tool opens; a group keeps the open tool
            % selected. An error is the red status bar.
            try
                node = event.SelectedNodes;
                if ~isempty(node) && any(strcmp(node(1).NodeData, {app.Tools.id}))
                    openTool(app, node(1).NodeData);
                else
                    selectMenuNode(app);
                end
            catch err
                reportError(app, err);
                selectMenuNode(app);
            end
        end

        function onKey(app, event)
            % A key of the window: Ctrl with a letter, Esc or Enter, to the shortcuts.
            mods = cellstr(event.Modifier);
            if isequal(mods, {'control'})
                keys = ['ctrl+' lower(char(event.Key))];
            elseif isempty(event.Modifier) && any(strcmp(event.Key, {'escape', 'return'}))
                keys = char(event.Key);
            else
                return
            end
            try
                shortcut(app, keys);
            catch err
                reportError(app, err);
            end
        end

        function layoutMenu(app)
            % The menu column: MENU_WIDTH while the user keeps the menu or the search
            % shows, else none; the search field and its list in place of the tree
            % while the search shows.
            width = 0;
            if app.MenuOpen || app.SearchOpen
                width = app.MENU_WIDTH;
            end
            if ~isequal(app.Body.ColumnWidth{1}, width)
                app.Body.ColumnWidth{1} = width;
            end
            searching = onOff(app.SearchOpen);
            setIf(app.SearchField, 'Visible', searching);
            setIf(app.SearchList, 'Visible', searching);
            setIf(app.Menu, 'Visible', onOff(~app.SearchOpen));
            height = 0;
            if app.SearchOpen
                height = 28;
            end
            if ~isequal(app.SideGrid.RowHeight{1}, height)
                app.SideGrid.RowHeight{1} = height;
            end
        end

        function openSearch(app)
            % The search in place of the menu, the focus in its field (visible window).
            app.SearchOpen = true;
            layoutMenu(app);
            if strcmp(app.UIFigure.Visible, 'on')
                focus(app.SearchField);
            end
        end

        function closeSearch(app)
            % The menu again, as the user left it.
            if app.SearchOpen
                app.SearchOpen = false;
                app.SearchField.Value = '';
            end
            layoutMenu(app);
        end

        function ids = fillSearch(app, text)
            % The tools found for text, a line each, "title — summary"; none: a line
            % that says so, which opens nothing.
            ids = gbd.tools.search(app.Tools, text, app.Lang);
            lang = app.Lang;
            list = app.SearchList;
            if isempty(ids)
                set(list, 'Items', {gbd.ui.str('shell_search_none', lang)}, 'ItemsData', {''}, ...
                    'Enable', 'off');
            else
                [~, k] = ismember(ids, {app.Tools.id});
                found = app.Tools(k);
                items = arrayfun(@(e) [e.(['title_' lang]) ' — ' e.(['summary_' lang])], found, ...
                    'UniformOutput', false);
                set(list, 'Items', items, 'ItemsData', ids, 'Enable', 'on');
            end
            list.Value = {};                        % no line chosen
        end

        function onSearchTyped(app, text)
            % The text of the search field changed: each key typed, Enter, or the field
            % losing the focus after a change (R2023b tells these last two apart by no
            % event); the list follows the text and nothing opens.
            if app.SearchOpen
                fillSearch(app, text);
            end
        end

        function onSearchClicked(app, event)
            % A click on the list of the search: the tool of the line clicked opens; a
            % click beside the lines opens nothing.
            k = event.InteractionInformation.Item;
            if ~isempty(k)
                try
                    openSearchResult(app, k);
                catch err
                    reportError(app, err);
                end
            end
        end

        function openChosenResult(app)
            % Enter while the search shows: the line chosen in its list (with the arrow
            % keys) opens; none chosen, nothing.
            id = app.SearchList.Value;
            if app.SearchOpen && ischar(id) && ~isempty(id)
                openTool(app, id);
            end
        end

        function h = statusSlot(app, key)
            % The component of slot key; gbd:shell:slot when there is none.
            key = char(key);
            if ~isvarname(key) || ~isfield(app.StatusSlots, key)
                error('gbd:shell:slot', 'The status bar has no slot %s.', key);
            end
            h = app.StatusSlots.(key);
        end

        function onSlotPressed(app, action)
            % The button of a slot pressed: its action; an error is the red status bar.
            try
                action();
            catch err
                reportError(app, err);
            end
        end

        function c = toneColor(app, tone)
            % The color of a tone: 'ok' green, 'error' red, any other muted.
            switch char(tone)
                case 'ok'
                    c = app.GREEN;
                case 'error'
                    c = app.RED;
                otherwise
                    c = app.MUTED;
            end
        end

        function setJobStatus(app, text, tone)
            % The text of the status bar, @(lang) or of one language, and its tone.
            app.StatusMessage = struct('text', {text}, 'tone', char(tone));
            refreshStatus(app);
        end

        function refreshStatus(app)
            % The status bar in the language of the interface.
            text = app.StatusMessage.text;
            if isa(text, 'function_handle')
                text = text(app.Lang);
            end
            setIf(app.StatusBar, 'Text', text);
            setIf(app.StatusBar, 'FontColor', toneColor(app, app.StatusMessage.tone));
        end

        function file = pickedFile(app, f, folder)
            % The file a file dialog gave (name and folder); '' when given up. The
            % window back to the front after the dialog.
            if strcmp(app.UIFigure.Visible, 'on')
                figure(app.UIFigure);
            end
            file = '';
            if ~isequal(f, 0) && ~isempty(f)
                file = fullfile(char(folder), char(f));
            end
        end
    end

    % ================================================================ inputs
    methods (Access = private)
        function onNumberEntered(app, id, text)
            % A typed number: read in the format of the language, then entered. What the
            % field cannot take is a note under its step. One that counts the numbers is
            % kept as the dictionary text and its arguments, so it follows the language;
            % one on the format of the typed text (which holds for the language it was
            % typed in) and a message of the registry are of one language and go when
            % the language changes.
            x = gbd.ui.parseNum(text, app.Lang);
            d = app.Defs(strcmp({app.Defs.id}, id));
            k = d.step;
            typed = strtrim(text);
            app.Notes = {[], [], []};
            if isscalar(x) && isnan(x)
                app.Notes{k} = sprintf(gbd.ui.str('ui_bad_number', app.Lang), typed);
            elseif numel(x) > 1 && numel(d.default) <= 1
                app.Notes{k} = @(lang) sprintf(gbd.ui.str('ui_one_number', lang), id);
            else
                try
                    enter(app, id, x);
                    app.Notes{k} = groupNote(app, typed, x, d);
                catch err
                    app.Notes{k} = err.message;
                end
            end
            refresh(app);
        end

        function enter(app, id, v)
            % Input id takes v unless it already holds that value: an unchanged value is
            % no change, so the result stays current (the registry counts every set).
            if ~isUnchanged(app.Reg.value(id), v)
                app.Reg.set(id, v);
            end
        end

        function note = groupNote(app, typed, x, d)
            % The note on a number typed with the group separator of the language between
            % digits and read outside the static range of its field: how the text was
            % read ("1.375" is 1375 in Turkish) and, for one separator, the decimal
            % writing; '' otherwise. It holds for the language it was typed in.
            note = '';
            if strcmp(app.Lang, 'tr')
                [group, decimal] = deal('.', ',');
            else
                [group, decimal] = deal(',', '.');
            end
            between = regexp(typed, ['(?<=\d)' regexptranslate('escape', group) '(?=\d)'], 'start');
            if isempty(between) || ~any(x < d.lo | x > d.hi)
                return
            end
            read = strjoin(arrayfun(@(v) strrep(gbd.ui.fmt(v, app.Lang, 'Significant', 15), group, ''), ...
                x, 'UniformOutput', false), ' ');
            example = '';
            if isscalar(between) && ~contains(typed, decimal)
                example = [' (' strrep(typed, group, decimal) ')'];
            end
            note = sprintf(gbd.ui.str('ui_group_read', app.Lang), typed, read, example);
        end

        function onChoiceChosen(app, id, value)
            app.Notes = {[], [], []};
            if strcmp(id, 'engine_id') && any(app.Engines.id == value)
                applyLibrary(app, value);           % the engine with its library data
                return
            end
            enter(app, id, value);                  % '' clears the choice
            refresh(app);
        end

        function onExampleChosen(app, value)
            if ~isempty(value)
                applyExample(app, value);
            end
        end

        function onPropellerChosen(app, value)
            if any(app.Propellers.id == value)
                gbd.lib.applyPropeller(app.Reg, value);
                app.Notes = {[], [], []};
                refresh(app);
            end
        end

        function k = stepOf(app, id)
            k = app.Defs(strcmp({app.Defs.id}, id)).step;
        end

        function tf = isStepOpen(app, k)
            tf = all(arrayfun(@(j) app.Reg.stepComplete(j), 1:k - 1));
        end

        function refresh(app)
            % Every view of the inputs from the registry, then the run controls.
            C = app.Reg.conflicts();
            complete = arrayfun(@(k) app.Reg.stepComplete(k), 1:3);
            open = [true, complete(1), all(complete(1:2))];
            for d = app.Defs
                refreshField(app, d, any(strcmp({C.id}, d.id)));
            end
            if ~isempty(app.Highlighted)            % a highlight lasts its time
                setIf(app.Fields.(app.Highlighted), 'BackgroundColor', app.HIGHLIGHT_COLOR);
            end
            for k = 1:3
                refreshStep(app, k, open, complete, C);
            end
            refreshRun(app);
            refreshFea(app);
        end

        function refreshField(app, d, inConflict)
            h = app.Fields.(d.id);
            v = app.Reg.value(d.id);
            if strcmp(d.kind, 'derived')
                setIf(h, 'Value', app.valueText(v));
                return
            end
            background = app.WHITE;
            if inConflict
                background = app.CONFLICT_BG;
            end
            setIf(h, 'BackgroundColor', background);
            tip = {d.id, sprintf('%s: %s', gbd.ui.str('ui_tip_source', app.Lang), ...
                sourceLabel(app, app.Reg.source(d.id)))};
            if any(strcmp(d.id, gbd.arch.unusedInputs()))
                tip{end + 1} = gbd.ui.str('ui_tip_unused', app.Lang);   % required, not sized yet
            end
            if isfield(app.ReadBy, d.id)            % the architectures that read it
                codes = app.ReadBy.(d.id);
                if isscalar(codes)
                    tip{end + 1} = sprintf(gbd.ui.str('ui_tip_read_one', app.Lang), codes{1});
                else
                    tip{end + 1} = sprintf(gbd.ui.str('ui_tip_read_many', app.Lang), strjoin(codes, ', '));
                end
            end
            setIf(h, 'Tooltip', tip);
            if strcmp(d.type, 'choice')
                setIf(h, 'Value', char(v));
                return
            end
            setIf(h, 'Value', app.inputText(v));
            [lo, hi] = gbd.params.rangeOf(app.Reg, d.id);
            setIf(app.Ranges.(d.id), 'Text', sprintf('%s – %s', app.bound(lo, 'up'), app.bound(hi, 'down')));
        end

        function refreshStep(app, k, open, complete, C)
            % Lock, status line (HTML), note and conflicts of step k. A locked step opened
            % from a conflict stays open while the inputs are those it was opened with.
            ids = {app.Defs([app.Defs.step] == k & ~strcmp({app.Defs.kind}, 'derived')).id};
            mine = C(ismember({C.id}, ids));
            unlocked = app.UnlockedStep == k && app.UnlockedRevision == app.Reg.revision();
            setIf(app.StepPanels(k), 'Enable', onOff(open(k) || unlocked));
            lang = app.Lang;
            if ~open(k)
                text = gbd.ui.esc(sprintf(gbd.ui.str('ui_step_locked', lang), find(~complete, 1)));
                color = app.FAINT;
            elseif ~isempty(mine)
                names = cellfun(@(id) gbd.ui.symbolHtml(id, lang), {mine.id}, 'UniformOutput', false);
                text = sprintf(gbd.ui.esc(gbd.ui.str('ui_step_conflict', lang)), strjoin(names, ', '));
                color = app.RED;
            elseif complete(k)
                text = gbd.ui.esc(gbd.ui.str('ui_step_ok', lang));
                color = app.GREEN;
            else
                blank = nnz(cellfun(@(id) isempty(app.Reg.value(id)), ids));
                if blank > 0
                    text = gbd.ui.esc(sprintf(gbd.ui.str('ui_step_missing', lang), gbd.ui.fmt(blank, lang)));
                else
                    text = gbd.ui.esc(gbd.ui.str('ui_step_unknown', lang));
                end
                color = app.AMBER;
            end
            setIf(app.StepStatus(k), 'Text', text);
            setIf(app.StepStatus(k), 'FontColor', color);
            note = app.Notes{k};
            if isa(note, 'function_handle')
                note = note(lang);
            end
            setIf(app.MessageLabels(k), 'Text', char(note));
            height = 0;
            if ~isempty(note)
                height = 'fit';
            end
            if ~isequal(app.StepGrids(k).RowHeight{app.MessageRows(k)}, height)
                app.StepGrids(k).RowHeight{app.MessageRows(k)} = height;
            end
            refreshConflicts(app, k, mine);
        end

        function refreshConflicts(app, k, mine)
            % The conflicts mine of step k as a list of links (gbd.ui.conflictHtml) under
            % its panel, its height from the lines of the list; none: no list.
            view = app.ConflictViews(k);
            if isempty(mine)
                [body, height] = deal('', 0);
            else
                [body, lines] = gbd.ui.conflictHtml(app.Reg, mine, app.Lang, explanations(app, mine));
                height = conflictHeight(lines, numel(mine));
            end
            setIf(view, 'HTMLSource', conflictPage(body));
            row = view.Layout.Row;
            if ~isequal(app.StepsGrid.RowHeight{row}, height)
                app.StepsGrid.RowHeight{row} = height;
            end
        end

        function P = explanations(app, C)
            % Registry.explain of each conflict of C, kept while the inputs stay those of
            % the revision they were made for (a language switch does not compute them
            % again).
            if ~isequal(app.ExplainedRevision, app.Reg.revision())
                app.Explained = struct();
                app.ExplainedRevision = app.Reg.revision();
            end
            for m = 1:numel(C)
                if ~isfield(app.Explained, C(m).id)
                    app.Explained.(C(m).id) = app.Reg.explain(C(m).id);
                end
                P(m) = app.Explained.(C(m).id); %#ok<AGROW>
            end
        end

        function onConflictLink(app, event)
            % A link of a conflict list (its page sends the id of the input clicked): the
            % field of that input shown. An error is the red status line under Compute.
            try
                if strcmp(event.HTMLEventName, 'input')
                    goToInput(app, char(event.HTMLEventData));
                end
            catch err
                showCallbackError(app, err);
            end
        end

        function endHighlight(app)
            % The highlight (if any) ended before its time: its timer stopped (and so
            % deleted), the field back to its own colors.
            stopTimer(app.HighlightTimer);
            app.HighlightTimer = [];
            unhighlight(app);
        end

        function endHighlightIfOpen(app)
            % The timer of a highlight, which then ends by itself: the field back to its
            % own colors unless the window is closed.
            if isvalid(app)
                app.HighlightTimer = [];
                unhighlight(app);
            end
        end

        function unhighlight(app)
            % The highlighted field and its range back to their own colors.
            id = app.Highlighted;
            if isempty(id)
                return
            end
            app.Highlighted = '';
            d = app.Defs(strcmp({app.Defs.id}, id));
            refreshField(app, d, any(strcmp({app.Reg.conflicts().id}, id)));
            if isfield(app.Ranges, id)
                app.Ranges.(id).BackgroundColor = 'none';
            end
        end

        function onResetButton(app, kind)
            % "Başlangıç değerleri" ('study') or "Hepsini temizle" ('blank'); an error is the
            % red status line under Compute.
            try
                if strcmp(kind, 'study')
                    loadInitialValues(app);
                else
                    clearAll(app);
                end
            catch err
                showCallbackError(app, err);
            end
        end

        function resetInputs(app)
            % Every input as in a fresh window, its source too; no result shown, no note,
            % no highlight, no error, the status bar "Hazır" again; the history stays.
            dropResult(app);
            app.RunError = '';
            app.RunErrorKind = '';
            app.OutputMessage = [];
            refreshOutputMessage(app);
            setJobStatus(app, @(lang) gbd.ui.str('shell_status_ready', lang), 'info');
            endHighlight(app);
            app.UnlockedStep = 0;
            restoreInputs(app, struct(), struct());
            setIf(app.PropellerDropDown, 'Value', '');
            setIf(app.ExampleDropDown, 'Value', '');
            app.Notes = {[], [], []};
        end

        function restoreInputs(app, values, sources)
            % Every input to its value and source in values and sources (an input they
            % lack, or a value the definitions no longer take, to that of a fresh window),
            % set only when it differs, so unchanged inputs keep a result current.
            fresh = gbd.params.Registry();
            for d = app.Defs(~strcmp({app.Defs.kind}, 'derived'))
                [v, src] = deal(fresh.value(d.id), fresh.source(d.id));
                if isfield(values, d.id)
                    v = values.(d.id);
                    src = '';
                    if isfield(sources, d.id)
                        src = char(sources.(d.id));
                    end
                end
                if isequaln(app.Reg.value(d.id), v) && strcmp(app.Reg.source(d.id), src)
                    continue
                end
                try
                    setInput(app.Reg, d.id, v, src);
                catch
                    setInput(app.Reg, d.id, fresh.value(d.id), fresh.source(d.id));
                end
            end
        end

        function tf = confirmed(app, messageId, yesId)
            % The user agrees (ConfirmFcn, uiconfirm by default) to the action of the
            % dictionary text messageId, whose button is the text yesId.
            tf = confirmAction(app, gbd.ui.str(messageId, app.Lang), gbd.ui.str(yesId, app.Lang));
        end

        function s = sourceLabel(app, src)
            % The source of a value in the language: the registry's words through the
            % dictionary rows src_*; a library or an example value, "<prefix> <id>
            % (<source>)", with the prefix of the language (src_library, src_example)
            % and, in English, the English source of its row (source_en of the engines,
            % the propellers or the examples); any other citation as written.
            lang = app.Lang;
            if isempty(src)
                s = gbd.ui.str('src_none', lang);
                return
            end
            for id = {'src_user', 'src_default'}
                if strcmp(src, gbd.ui.str(id{1}, 'tr'))
                    s = gbd.ui.str(id{1}, lang);
                    return
                end
            end
            s = src;
            rows = {'src_library', app.Engines.id, app.Engines.source, app.Engines.source_en
                'src_library', app.Propellers.id, app.Propellers.source, app.Propellers.source_en
                'src_example', app.Examples.example, app.Examples.source, app.Examples.source_en};
            for j = 1:size(rows, 1)
                prefix = gbd.ui.str(rows{j, 1}, 'tr');
                if ~startsWith(src, prefix)
                    continue
                end
                s = [gbd.ui.str(rows{j, 1}, lang) src(numel(prefix) + 1:end)];
                k = find(prefix + " " + rows{j, 2} + " (" + rows{j, 3} + ")" == string(src), 1);
                if ~strcmp(lang, 'tr') && ~isempty(k) && strlength(rows{j, 4}(k)) > 0
                    s = sprintf('%s %s (%s)', gbd.ui.str(rows{j, 1}, lang), rows{j, 2}(k), rows{j, 4}(k));
                    return
                end
            end
        end

        function s = inputText(app, v)
            % An input value in its field: up to ten significant digits; '' when it is
            % not given; a row of numbers with spaces.
            if isempty(v) || (isscalar(v) && isnan(v))
                s = '';
            else
                s = strjoin(arrayfun(@(x) gbd.ui.fmt(x, app.Lang, 'Significant', 10), v, ...
                    'UniformOutput', false), ' ');
            end
        end

        function s = valueText(app, v)
            % A derived value: five significant digits; '—' while it cannot be computed.
            if isempty(v) || any(isnan(v))
                s = '—';
            else
                s = gbd.ui.fmt(v, app.Lang);
            end
        end

        function s = bound(app, x, direction)
            % A bound of a live range, rounded inward; '?' while it is unknown.
            if isnan(x)
                s = '?';
            else
                s = gbd.ui.fmt(x, app.Lang, 'Round', direction);
            end
        end

        function items = choiceItems(app, d, lang)
            % Names of the choices of d: the library names for the engines, each
            % architecture code with its short name, "<code> · <short>"
            % (gbd.arch.genericName: dictionary rows arch_<code>_short), as the conflict
            % messages name the codes, the dictionary rows choice_<id>_<choice> for the
            % others (auto included).
            items = cell(1, numel(d.choices));
            for j = 1:numel(d.choices)
                c = d.choices{j};
                k = find(app.Engines.id == c, 1);
                if strcmp(d.id, 'engine_id') && ~isempty(k)
                    items{j} = char(app.Engines.(['name_' lang])(k));
                elseif strcmp(d.id, 'architecture') && ~strcmp(c, 'auto')
                    items{j} = gbd.arch.genericName(c, lang);
                else
                    items{j} = gbd.ui.str(['choice_' d.id '_' c], lang);
                end
            end
            items = [{gbd.ui.str('ui_choose', lang)}, items];
        end

        function items = exampleItems(app, lang)
            X = app.Examples;
            items = [{gbd.ui.str('ui_choose', lang)}, cellstr(X.value(X.param == "name_" + lang))'];
        end

        function items = propellerItems(app, lang)
            items = [{gbd.ui.str('ui_choose', lang)}, cellstr(app.Propellers.(['name_' lang]))', ...
                {gbd.ui.str('ui_custom_propeller', lang)}];
        end
    end

    % ================================================================ run and results
    methods (Access = private)
        function refreshRun(app)
            % Compute and the reset buttons, the status under them, the stale marks of the
            % menu and the page title, the card, the outputs, the badge of the title bar
            % and the actions of the history; the pages told when the design result
            % arrived, went or went stale.
            ready = ~app.Busy && isempty(app.Reg.conflicts()) ...
                && all(arrayfun(@(k) app.Reg.stepComplete(k), 1:3));
            setIf(app.ComputeButton, 'Enable', onOff(ready));
            setIf(app.InitialValuesButton, 'Enable', onOff(~app.Busy));
            setIf(app.ClearAllButton, 'Enable', onOff(~app.Busy));
            refreshHistoryButtons(app);
            stale = resultsStale(app);
            [text, color] = runStatus(app, ready, stale);
            setIf(app.StatusLabel, 'Text', text);
            setIf(app.StatusLabel, 'FontColor', color);
            refreshMenu(app);
            refreshPageTitle(app);
            buttons = {app.ScriptButton, 'script'; app.ReportButton, 'report'; app.FiguresButton, 'figures'};
            for j = 1:size(buttons, 1)
                setIf(buttons{j, 1}, 'Enable', onOff(isempty(outputRefusal(app, buttons{j, 2}))));
            end
            renderCard(app, app.Result, stale);
            labelView(app, app.Result, stale);
            refreshHeader(app);
            seen = [app.ResultVersion, stale];
            if ~isequal(seen, app.DesignSeen)
                app.DesignSeen = seen;
                for P = values(app.Pages)
                    try
                        designChanged(P{1});
                    catch err
                        reportError(app, err);
                    end
                end
            end
        end

        function refreshHeader(app)
            % The title bar in the language of the interface, its badge naming the
            % architecture input ("Mimari: otomatik", the code of a forced one) until a
            % result with a design is shown, then the short name of the architecture of
            % that result and the word of its label (gbd.arch.labelWord).
            lang = app.Lang;
            L = designOf(app.Result);
            if isempty(L)
                v = char(app.Reg.value('architecture'));
                if strcmp(v, 'auto')
                    v = gbd.ui.str('ui_badge_auto', lang);
                elseif isempty(v)
                    v = gbd.ui.str('ui_choose', lang);
                end
                badge = sprintf(gbd.ui.str('ui_badge_input', lang), v);
            else
                a = gbd.arch.byCode(app.Result.catalog, app.Result.arch);
                d = a.describe(L, lang);
                badge = [d.short ' · ' gbd.arch.labelWord(app.Result.arch, lang)];
            end
            setIf(app.Header, 'HTMLSource', headerHtml(lang, badge));
        end

        function [text, color] = runStatus(app, ready, stale)
            lang = app.Lang;
            res = app.Result;
            if app.Busy
                [text, color] = deal(gbd.ui.str('ui_computing', lang), app.MUTED);
            elseif ~isempty(app.RunError) && app.RunErrorRevision == app.Reg.revision()
                [text, color] = deal(sprintf(gbd.ui.str('ui_status_error', lang), app.RunError), app.RED);
            elseif ~isempty(res) && stale
                [text, color] = deal(gbd.ui.str('ui_status_stale', lang), app.AMBER);
            elseif ~isempty(res) && res.ok && ~isempty(designOf(res))
                L = designOf(res);
                a = gbd.arch.byCode(res.catalog, res.arch);
                d = a.describe(L, lang);
                text = sprintf(gbd.ui.str('ui_status_ok', lang), d.short, ...
                    gbd.ui.fmt(L.mass.total, lang, 'Decimals', 2));
                color = app.GREEN;
            elseif ~isempty(res)
                [text, color] = deal(res.(messageField(lang)), app.RED);
            elseif ready
                [text, color] = deal(gbd.ui.str('ui_status_ready', lang), app.MUTED);
            else
                [text, color] = deal(gbd.ui.str('ui_status_incomplete', lang), app.MUTED);
            end
        end

        function dlg = progressDialog(app)
            % The progress dialog of a run; none while the window is hidden (tests), as
            % uiprogressdlg needs a visible figure.
            dlg = [];
            if strcmp(app.UIFigure.Visible, 'on')
                dlg = uiprogressdlg(app.UIFigure, 'Indeterminate', 'on', ...
                    'Title', gbd.ui.str('ui_progress_title', app.Lang), ...
                    'Message', gbd.ui.str('ui_progress_start', app.Lang));
            end
        end

        function onProgress(app, code, k, K)
            % The progress function of a run, called before the run of each candidate:
            % notes its code, names it in the status bar with how far the run is
            % ("Hesaplanıyor: M2 aranıyor (2/3)…") and, in a visible window, in the
            % dialog. A window closed during the run raises here, which stops the run.
            app.ProgressLog{end + 1} = char(code);
            code = char(code);
            setJobStatus(app, @(lang) sprintf(gbd.ui.str('shell_status_computing', lang), ...
                sprintf(gbd.ui.str('ui_progress_msg', lang), code, k, K)), 'info');
            dlg = app.ProgressDialog;
            if ~isempty(dlg) && isvalid(dlg)
                dlg.Message = sprintf(gbd.ui.str('ui_progress_msg', app.Lang), code, k, K);
                drawnow;
            end
        end

        function showResult(app, res)
            % Shows res in every result view, then takes it as the result. When it cannot
            % be shown, every view shows the last result again, with its formula images
            % (nothing before the first run; nothing either when even that fails, the
            % last result then dropped), so no view shows a result the others do not;
            % the error goes on to compute.
            kept = app.Formulas;
            app.Formulas = struct('tr', {{}}, 'en', {{}});
            try
                renderResults(app, res);
            catch err
                app.Formulas = kept;
                try
                    renderResults(app, app.Result);
                catch
                    dropResult(app);
                end
                rethrow(err);
            end
            app.Result = res;
            app.ResultVersion = app.ResultVersion + 1;
        end

        function dropResult(app)
            % No result: every result view as before the first run.
            app.Result = [];
            app.ResultVersion = app.ResultVersion + 1;
            app.Formulas = struct('tr', {{}}, 'en', {{}});
            renderResults(app, []);
        end

        function noteRunError(app, err, kind)
            % An unexpected error of compute (kind 'compute') or of a callback
            % ('callback'), shown in red while the inputs are those it came with; one of a
            % callback also goes when the next callback goes through (clearCallbackError).
            app.RunError = err.message;
            app.RunErrorRevision = app.Reg.revision();
            app.RunErrorKind = kind;
            app.LastError = err;
        end

        function showCallbackError(app, err)
            % An error of a callback (the trace tree, the language drop-down): the red
            % status line under Compute; raises nothing.
            noteRunError(app, err, 'callback');
            try
                refreshRun(app);
            catch
                showErrorStatus(app, false);
            end
        end

        function clearCallbackError(app)
            % A callback of the trace tree or the language drop-down went through: the
            % error of an earlier one no longer holds, so the status line under Compute
            % shows the state of the run again. An error of compute stays until the
            % inputs change.
            if strcmp(app.RunErrorKind, 'callback')
                app.RunError = '';
                app.RunErrorKind = '';
                refreshRun(app);
            end
        end

        function showErrorStatus(app, computeOn)
            % The last resort when the views cannot be refreshed: the error of RunError
            % written in red under Compute, and Compute on again when computeOn (after a
            % run, whose inputs are still those it ran with); raises nothing.
            try
                app.StatusLabel.Text = sprintf(gbd.ui.str('ui_status_error', app.Lang), app.RunError);
                app.StatusLabel.FontColor = app.RED;
                if computeOn
                    app.ComputeButton.Enable = 'on';
                end
            catch
            end
        end

        function renderResults(app, res)
            % Every view of the result res as just run (not stale): the card, the table,
            % the comparison of the architectures, the 3-D view and the trace; [] for none.
            renderCard(app, res, false);
            app.SummaryTable.Data = summaryRows(res, app.Lang);
            styleSelectedRow(app);
            app.ArchView.update(res, app.Lang);
            drawView(app, res);
            renderTrace(app, res);
        end

        function relabelResults(app)
            % The result's texts in the language of the interface (setLanguage). Each
            % tree node finds its trace entry by its NodeData; the row selected in the
            % comparison of the architectures stays selected.
            app.SummaryTable.Data = summaryRows(app.Result, app.Lang);
            styleSelectedRow(app);
            selected = app.ArchitectureTable.Selection;     % the row the user selected
            app.ArchView.update(app.Result, app.Lang);      % stays, with its state
            if ~isempty(selected) && selected(1) <= height(app.ArchitectureTable.Data)
                app.ArchitectureTable.Selection = selected(1);
                app.ArchitectureTable.SelectionChangedFcn(app.ArchitectureTable, []);
            end
            labelView(app, app.Result, resultsStale(app));
            nodes = app.TraceTree.Children;
            for node = reshape(nodes, 1, [])
                node.Text = nodeText(app.Result.trace(node.NodeData), node.NodeData, app.Lang);
            end
            if isempty(nodes)
                app.TraceDetail.HTMLSource = tracePage(placeholder(gbd.ui.str('ui_trace_none', app.Lang)));
            elseif isempty(app.TraceTree.SelectedNodes)
                showEntry(app, app.Result, nodes(1).NodeData);
            else
                showEntry(app, app.Result, app.TraceTree.SelectedNodes(1).NodeData);
            end
        end

        function renderCard(app, res, stale)
            % The card of the design result for res, its height following its content
            % (cardHeight).
            lang = app.Lang;
            % the notice of gbd.lib.studyNotice: the study's fixed assumptions when the
            % case leaves the T700 study, the CS 23 sentence when MTOW_kg is above
            % 8,618 kg
            notice = '';
            if ~isempty(res) && ~isempty(res.trace)
                notice = gbd.lib.studyNotice(res.params, res.arch, lang);
            end
            rows = cell(0, 2);
            kind = 'muted';
            if isempty(res)
                [title, badge, note] = deal(gbd.ui.str('ui_card_none_title', lang), {}, ...
                    gbd.ui.str('ui_card_none_note', lang));
            else
                badge = {gbd.ui.str('ui_badge_current', lang), 'ok'};
                if stale
                    badge = {gbd.ui.str('ui_badge_stale', lang), 'warn'};
                elseif ~res.ok
                    badge = {gbd.ui.str('ui_badge_failed', lang), 'fail'};
                end
                if res.ok
                    % the lines of the selected design: those before the first heading
                    [~, rows] = gbd.report.summaryText(res, lang);
                    heading = find(cellfun(@isempty, rows(:, 2)), 1);
                    if ~isempty(heading)
                        rows = rows(1:heading - 1, :);
                    end
                    [title, note] = deal(gbd.ui.str('ui_card_title', lang), gbd.ui.str('ui_card_note', lang));
                else
                    [title, note, kind] = deal(gbd.ui.str('ui_card_fail_title', lang), ...
                        res.(messageField(lang)), 'fail');
                end
            end
            grid = app.ResultCard.Parent;
            height = cardHeight(app.ResultCard.Position(3), rows, notice, note, strcmp(kind, 'fail'));
            if ~isequal(grid.RowHeight{1}, height)
                grid.RowHeight{1} = height;
            end
            setIf(app.ResultCard, 'HTMLSource', gbd.ui.cardHtml('Title', title, 'Badge', badge, ...
                'Rows', rows, 'Notice', notice, 'Note', note, 'NoteKind', kind));
        end

        function styleSelectedRow(app)
            % The row of the selected design, highlighted.
            t = app.SummaryTable;
            removeStyle(t);
            k = find(t.Data.state == string(gbd.ui.str('ui_row_selected', app.Lang)));
            if ~isempty(k)
                addStyle(t, uistyle('BackgroundColor', [0.890 0.965 0.918], 'FontColor', app.GREEN, ...
                    'FontWeight', 'bold'), 'row', k);
            end
        end

        function drawView(app, res)
            % The 3-D view of the selected design of res, drawn by the draw of its
            % architecture (gbd.arch.catalog), with a legend of its parts and the
            % directions of the power flow at the points the drawing gives, seen through
            % its fitted camera (fittedCamera), which the mouse then moves (viewPress).
            % Every redraw starts from automatic camera modes: without a design the axes
            % is as a fresh one, so its message stands in the middle whatever the last
            % drawing's camera was. The hint line and the reset button go with a drawing.
            ax = app.ViewAxes;
            delete(app.ViewLegend);
            app.ViewLegend = [];
            cla(app.ViewOverlay);
            app.ViewLabels = gobjects(1, 0);
            app.ViewParts = [];
            endViewDrag(app);
            app.ViewCam = [];
            app.ViewLastPress = [];
            app.ViewWheelTime = -Inf;
            cla(ax);
            set(ax, 'CameraPositionMode', 'auto', 'CameraTargetMode', 'auto', ...
                'CameraUpVectorMode', 'auto', 'CameraViewAngleMode', 'auto');
            L = designOf(res);
            if isempty(L)
                set(ax, 'XLimMode', 'auto', 'YLimMode', 'auto', 'ZLimMode', 'auto', ...
                    'DataAspectRatioMode', 'auto', 'PlotBoxAspectRatioMode', 'auto');
                view(ax, 2);
                axis(ax, 'off');
                app.ViewLabels = text(ax, 0.5, 0.5, '', 'Units', 'normalized', 'FontSize', 13, ...
                    'Color', app.FAINT, 'HorizontalAlignment', 'center');
            else
                a = gbd.arch.byCode(res.catalog, res.arch);
                p = a.draw(ax, L);                  % sets its own view and lights
                lights = lightsOf(ax);              % before the limits move its camera
                axis(ax, 'tight');
                app.ViewParts = struct('parts', {p.parts}, 'counts', p.counts);
                % the legend in the overlay: in the 3-D axes it is drawn again at every
                % change of the camera, a third of the cost of a frame of the study; it
                % takes no mouse (no menu, no item clicks), so a drag may start on it
                app.ViewLegend = legend(app.ViewOverlay, legendProxies(app.ViewOverlay, p.h), ...
                    repmat({''}, 1, numel(p.h)), 'Location', 'northeast', 'FontSize', 11, 'Box', 'off');
                set(app.ViewLegend, 'PickableParts', 'none', 'HitTest', 'off', 'ItemHitFcn', '', ...
                    'ContextMenu', []);
                gray = [0.35 0.38 0.44];
                app.ViewLabels = [ ...
                    text(ax, p.input(1), p.input(2), p.input(3), '', 'HorizontalAlignment', 'center', ...
                        'VerticalAlignment', 'bottom', 'FontSize', 11, 'Color', gray), ...
                    text(ax, p.output(1), p.output(2), p.output(3), '', 'HorizontalAlignment', 'center', ...
                        'VerticalAlignment', 'top', 'FontSize', 11, 'Color', gray)];
                ax.DataAspectRatio = ax.DataAspectRatio;    % kept as drawn: the camera's space
                app.ViewCam = fittedCamera(app, lights);
                applyViewCamera(app);
            end
            setIf(app.ViewResetButton, 'Enable', onOff(~isempty(app.ViewCam)));
            setIf(app.ViewHint, 'Visible', onOff(~isempty(app.ViewCam)));
            labelView(app, res, false);             % a result just drawn is not stale
        end

        function c = fittedCamera(app, lights)
            % The default camera of the drawing just made in the 3-D view, from the
            % drawing alone. In the camera's space (data units divided by the data
            % aspect ratio), the smallest sphere around every point drawn, the anchors
            % of the labels included (enclosingSphere), gives the centre the camera
            % turns about and looks at. The camera looks from the drawing's own view
            % (its elevation within ±VIEW_ELEVATION), VIEW_DISTANCE radii away, with the
            % view angle at which the sphere with VIEW_MARGIN room fills the smaller
            % side of the axes (an orthographic view angle spans that side, whatever
            % the aspect). The size of the axes plays no part, so a drawing made while
            % its page is hidden, or the axes not laid out, fits as one made in view; no
            % part leaves the view at any orientation. lights (lightsOf) are the
            % drawing's lights where they stand to its own camera; applyViewCamera keeps
            % them there, so they move with the camera.
            ax = app.ViewAxes;
            dar = ax.DataAspectRatio;
            [centre, r] = enclosingSphere(drawnPoints(ax) ./ dar);
            if ~(r > 0)
                r = 1;
            end
            v = ax.View;
            home = [v(1), min(max(v(2), -app.VIEW_ELEVATION), app.VIEW_ELEVATION)];
            fit = 2 * atand(app.VIEW_MARGIN / app.VIEW_DISTANCE);
            c = struct('centre', centre, 'dar', dar, 'dist', app.VIEW_DISTANCE * r, 'fit', fit, ...
                'home', home, 'az', home(1), 'el', home(2), 'angle', fit, 'pan', [0 0], ...
                'lights', lights);
        end

        function applyViewCamera(app)
            % The camera of ViewCam on the axes: its target the drawing's centre moved by
            % the pan (along the right and the up of the screen), the camera dist away
            % from it along the view (az, el), z up; all in the camera's space (data
            % units divided by the data aspect ratio). Each light keeps where it stands
            % to the camera: the headlight at the camera, as in CAD viewers, so a turned
            % drawing is lit as at rest.
            c = app.ViewCam;
            [back, right, up] = viewBasis(c.az, c.el);
            target = c.centre + c.pan(1) * right + c.pan(2) * up;
            set(app.ViewAxes, 'CameraTarget', target .* c.dar, ...
                'CameraPosition', (target + c.dist * back) .* c.dar, ...
                'CameraUpVector', [0 0 1], 'CameraViewAngle', c.angle);
            for k = 1:numel(c.lights)
                q = c.lights(k).q;
                w = q(1) * right + q(2) * up + q(3) * back;
                if c.lights(k).local
                    w = target + c.dist * w;
                end
                c.lights(k).h.Position = w .* c.dar;
            end
        end

        function dragTo(app, pos)
            % The camera of the drag going on with the pointer at pos: the camera at its
            % start turned (rotate) by VIEW_GAIN degrees per pixel of the way from the
            % start, or moved in the view plane (pan) so that the drawing follows the
            % pointer; the view angle as it is. At ±VIEW_ELEVATION the elevation stops
            % and the drag goes on from there, so the way back turns the view at once.
            % A rotation notes how far it went from its press (a double-click's first
            % press may not drag).
            d = app.ViewDrag;
            c = app.ViewCam;
            way = pos(1:2) - d.start;
            if strcmp(d.mode, 'rotate')
                c.az = d.cam.az - app.VIEW_GAIN * way(1);
                c.el = d.cam.el - app.VIEW_GAIN * way(2);
                if abs(c.el) > app.VIEW_ELEVATION
                    c.el = sign(c.el) * app.VIEW_ELEVATION;
                    app.ViewDrag.cam.el = c.el;
                    app.ViewDrag.start(2) = pos(2);
                end
                if ~isempty(app.ViewLastPress)
                    app.ViewLastPress.travel = max(app.ViewLastPress.travel, ...
                        norm(pos(1:2) - app.ViewLastPress.pos));
                end
            else
                c.pan = d.cam.pan - d.scale * way;
            end
            app.ViewCam = c;
            applyViewCamera(app);
        end

        function endViewDrag(app)
            % No drag: the figure no longer calls the motion handler.
            app.ViewDrag = [];
            fig = app.UIFigure;
            if ~isempty(fig) && isvalid(fig) && ~isempty(fig.WindowButtonMotionFcn)
                fig.WindowButtonMotionFcn = '';
            end
        end

        function tf = overView(app, pos)
            % pos (figure pixels) lies over the 3-D view, its tool open and a drawing
            % shown.
            tf = ~isempty(app.ViewCam) && strcmp(app.Current, 'design.view');
            if tf
                p = getpixelposition(app.ViewAxes, true);
                tf = all(pos(1:2) >= p(1:2) & pos(1:2) <= p(1:2) + p(3:4));
            end
        end

        function [offset, scale] = viewPixel(app, pos)
            % The offset of pos (figure pixels) from the centre of the camera's viewport
            % (the axes' InnerPosition), in pixels, and the world units per pixel of the
            % camera now (its view angle spans the smaller side of the viewport).
            ax = app.ViewAxes;
            box = getpixelposition(ax, true);
            inner = ax.InnerPosition;
            outer = ax.Position;
            offset = pos(1:2) - (box(1:2) + inner(1:2) - outer(1:2) + inner(3:4) / 2);
            c = app.ViewCam;
            scale = 2 * c.dist * tand(c.angle / 2) / min(inner(3:4));
        end

        function labelView(app, res, stale)
            % Caption, legend and labels of the 3-D view of res in the language of the
            % interface; no caption when res has no design or none is drawn. The caption
            % is the line of the design's description (gbd.arch.catalog) and its mass,
            % the legend the text of each part drawn (gbd.viz.partTexts).
            lang = app.Lang;
            T = gbd.ui.str(lang);
            L = designOf(res);
            if isempty(L) || isempty(app.ViewLegend)
                setIf(app.ViewCaption, 'Text', '');
                if isempty(app.ViewLegend) && ~isempty(app.ViewLabels)
                    hint = T.ui_view_none;
                    if ~isempty(res)
                        hint = T.ui_view_failed;            % a run without a design
                    end
                    setIf(app.ViewLabels(1), 'String', hint);
                end
                return
            end
            a = gbd.arch.byCode(res.catalog, res.arch);
            d = a.describe(L, lang);
            caption = sprintf(T.ui_view_caption, d.line, gbd.ui.fmt(L.mass.total, lang, 'Decimals', 2));
            color = app.MUTED;
            if stale
                caption = [T.ui_stale_mark ' ' caption];
                color = app.AMBER;
            end
            setIf(app.ViewCaption, 'Text', caption);
            setIf(app.ViewCaption, 'FontColor', color);
            setIf(app.ViewLegend, 'String', gbd.viz.partTexts(app.ViewParts, lang));
            setIf(app.ViewLabels(1), 'String', T.fig_from_turbine);
            setIf(app.ViewLabels(2), 'String', T.fig_to_propeller);
        end

        function renderTrace(app, res)
            % One tree node per trace entry of res, its number in NodeData, failed ones in
            % red; the first failed entry (or the first one) is shown.
            clearTrace(app);
            if isempty(res) || isempty(res.trace)
                return
            end
            E = res.trace;
            nodes = gobjects(1, numel(E));
            for k = 1:numel(E)
                nodes(k) = uitreenode(app.TraceTree, 'Text', nodeText(E(k), k, app.Lang), 'NodeData', k);
            end
            failed = arrayfun(@(e) ~all([e.checks.pass]), E);
            if any(failed)
                addStyle(app.TraceTree, uistyle('FontColor', app.RED), 'node', nodes(failed));
            end
            first = find(failed, 1);
            if isempty(first)
                first = 1;
            end
            showEntry(app, res, first);
        end

        function clearTrace(app)
            % No trace: no nodes, the placeholder in the detail.
            delete(app.TraceTree.Children);
            removeStyle(app.TraceTree);
            app.TraceDetail.HTMLSource = tracePage(placeholder(gbd.ui.str('ui_trace_none', app.Lang)));
        end

        function showEntry(app, res, k)
            % Trace entry k of res in the detail, its node (NodeData k) selected; nothing
            % when no node stands for it.
            nodes = app.TraceTree.Children;
            if isempty(nodes)                       % (an empty list has no NodeData)
                return
            end
            node = nodes([nodes.NodeData] == k);
            if isempty(node)
                return
            end
            app.TraceTree.SelectedNodes = node;
            e = res.trace(k);
            section = gbd.report.entryHtml(e, k, app.Lang, formulaImage(app, e, k), 'lang');
            app.TraceDetail.HTMLSource = tracePage(section);
        end

        function onTraceSelected(app, event)
            % A step chosen in the trace tree; an error while showing it (a formula that
            % cannot be drawn) is the red status line, not an error of the callback, until
            % this callback or that of the language goes through.
            if isempty(event.SelectedNodes)
                return
            end
            try
                showTraceStep(app, event.SelectedNodes(1).NodeData);
                clearCallbackError(app);
            catch err
                showCallbackError(app, err);
            end
        end

        function onLanguageChosen(app, lang)
            % The language drop-down; an error while the views take the language (a
            % formula of the shown trace step that cannot be drawn) is the red status line,
            % until this callback or that of the trace tree goes through.
            try
                setLanguage(app, lang);
                clearCallbackError(app);
            catch err
                showCallbackError(app, err);
            end
        end

        function img = formulaImage(app, e, k)
            % The formula image of trace entry e (number k) in the language of the
            % interface as a data URI: gbd.report.texImage of the formula with the
            % language's decimals (gbd.ui.texLocal), kept per language until the next run;
            % [] when the entry has no formula.
            lang = app.Lang;
            if numel(app.Formulas.(lang)) >= k && ~isempty(app.Formulas.(lang){k})
                img = app.Formulas.(lang){k};
                return
            end
            img = [];
            if isempty(strtrim(e.formula_tex))
                return
            end
            file = [tempname '.png'];
            cleaner = onCleanup(@() deleteIfThere(file));
            gbd.report.texImage(gbd.ui.texLocal(e.formula_tex, lang), file, app.FORMULA_WIDTH);
            fid = fopen(file, 'r');
            bytes = fread(fid, Inf, '*uint8');
            fclose(fid);
            info = imfinfo(file);
            img = struct('src', ['data:image/png;base64,' matlab.net.base64encode(bytes)], ...
                'width', round(info.Width / 2));
            app.Formulas.(lang){k} = img;
        end
    end

    % ================================================================ outputs
    methods (Access = private)
        function id = outputRefusal(app, kind)
            % Why output kind ('script', 'report' or 'figures') cannot be written now, as
            % a dictionary id, or '': no result yet or a run going on, stale results, or
            % figures of a result with nothing to draw (gbd.report.figures lists none: a
            % run stopped before its design, mass and safety checks). The script and the
            % report show a failed run as well, and the figures of a run stopped by the
            % mass limit draw its lightest design's mass and safety factors.
            id = '';
            if app.Busy || isempty(app.Result)
                id = 'ui_out_need_run';
            elseif resultsStale(app)
                id = 'ui_out_need_fresh';
            elseif strcmp(kind, 'figures') && isempty(gbd.report.figures(app.Result))
                id = 'ui_out_nothing_to_draw';
            end
        end

        function out = writeOutput(app, kind, folder)
            % Output kind of the current result into folder (the chosen one, or asked for
            % when there is none); gbd:app:outputs when it cannot be written now. The
            % status line names the files written, relative to the folder.
            id = outputRefusal(app, kind);
            if ~isempty(id)
                error('gbd:app:outputs', '%s', gbd.ui.str(id, app.Lang));
            end
            out = '';
            if isempty(folder)
                folder = app.OutputFolder;
            end
            if isempty(folder)
                folder = chooseFolder(app);
                if isempty(folder)
                    return
                end
            end
            folder = char(folder);
            setOutputFolder(app, folder);
            switch kind
                case 'script'                       % always in Turkish
                    out = fullfile(folder, 'gearbox_design.m');
                    gbd.report.writeScript(app.Result, out);
                case 'report'
                    out = gbd.report.writeHtml(app.Result, fullfile(folder, 'report'), app.Lang);
                otherwise
                    out = gbd.report.figures(app.Result, fullfile(folder, 'figures'), app.Lang);
            end
            files = strrep(cellstr(out), [folder filesep], '');      % the folder is shown above
            written = strjoin(files, ', ');         % never none: outputRefusal refuses that
            setOutputMessage(app, @(lang) sprintf(gbd.ui.str('ui_out_written', lang), written), app.GREEN);
        end

        function folder = chooseFolder(app)
            % The output folder asked with FolderFcn (uigetdir); '' when cancelled.
            folder = app.FolderFcn(app.OutputFolder, gbd.ui.str('ui_out_dialog', app.Lang));
            if strcmp(app.UIFigure.Visible, 'on')
                figure(app.UIFigure);               % back to the front after the dialog
            end
            if isequal(folder, 0) || isempty(folder)
                folder = '';
                return
            end
            folder = char(folder);
            setOutputFolder(app, folder);
        end

        function setOutputFolder(app, folder)
            % The output folder, shown on the report's and the script's pages.
            app.OutputFolder = folder;
            app.OutputFolderField.Value = folder;
            app.ScriptFolderField.Value = folder;
        end

        function onOutputButton(app, kind)
            % An output button: what cannot be written is said in red under the buttons,
            % never in a dialog; the reason follows the language, a message of the system
            % (a folder that takes no files) goes when the language changes.
            id = outputRefusal(app, kind);
            if ~isempty(id)
                setOutputMessage(app, @(lang) gbd.ui.str(id, lang), app.RED);
                return
            end
            try
                writeOutput(app, kind, '');
            catch err
                setOutputMessage(app, err.message, app.RED);
            end
        end

        function setOutputMessage(app, text, color)
            % The status line of the outputs in color: text @(lang), which follows the
            % language, or text of one language (char), which goes when it changes.
            app.OutputMessage = struct('text', text, 'color', color);
            refreshOutputMessage(app);
        end

        function refreshOutputMessage(app)
            % The message of the outputs on the report's and the script's pages, in the
            % language of the interface; empty without a message.
            [text, color] = deal('', app.INK);
            if ~isempty(app.OutputMessage)
                [text, color] = deal(app.OutputMessage.text, app.OutputMessage.color);
                if isa(text, 'function_handle')
                    text = text(app.Lang);
                end
            end
            for h = [app.OutputStatus, app.ScriptStatus]
                setIf(h, 'Text', text);
                setIf(h, 'FontColor', color);
            end
        end
    end

    % ================================================================ history
    methods (Access = private)
        function addHistory(app, res)
            % A finished run in the history, newest first: its number, the time, a random
            % id, the inputs (values and sources), its summary and, for this session, res
            % itself without the valid designs of its search (withoutDesigns); the oldest
            % beyond HISTORY_SIZE go. The runs another window wrote to the file meanwhile
            % are merged in first, so the number follows theirs. The file does not stop a
            % run: one that cannot be read or written is left as it is. A summary that
            % fails (runSummary) keeps the row with what it has, the mass and the
            % messages, and its error is raised once the row is in, so that compute shows
            % it in red.
            [summary, failed] = runSummary(res);
            try
                syncHistory(app);
                no = 1;
                if ~isempty(app.History)
                    no = max([app.History.no]) + 1;
                end
                values = app.Reg.toStruct();
                sources = struct();
                for d = app.Defs(~strcmp({app.Defs.kind}, 'derived'))
                    sources.(d.id) = app.Reg.source(d.id);
                end
                values = rmfield(values, {app.Defs(strcmp({app.Defs.kind}, 'derived')).id});
                [~, id] = fileparts(tempname);      % random, whatever the state of rng
                e = struct('no', no, 'time', convertTo(datetime('now'), 'datenum'), 'id', id, ...
                    'inputs', struct('values', values, 'sources', sources), ...
                    'summary', summary, 'result', {withoutDesigns(res)});
                app.History = [e, app.History(1:min(end, app.HISTORY_SIZE - 1))];
                try
                    saveHistory(app);
                catch
                end
                refreshHistory(app, false);
            catch
            end
            if ~isempty(failed)
                rethrow(failed);
            end
        end

        function writable = syncHistory(app)
            % The history merged with its file as it is now (mergeHistory): the runs
            % another window added come in, those it deleted go. Only a file that was
            % read counts: a missing file leaves the window's list whole, and so does a
            % file that exists but cannot be read (another window in the middle of a
            % write, a damaged file), whose missing entries are no deletions. writable
            % says whether the file may be written now: not over a file that could not
            % be read once this window has read entries from it (the next write tries
            % again); a file unreadable since the window opened it is written over, as
            % the window knows none of its runs. Nothing without a file.
            writable = true;
            if isempty(app.HistoryFile)
                return
            end
            [F, state] = readHistory(app.HistoryFile, Inf);
            switch state
                case 'read'
                    app.History = mergeHistory(app.History, F, app.HistorySynced, app.HISTORY_SIZE);
                    app.HistorySynced = historyKeys(F);
                case 'failed'
                    writable = isempty(app.HistorySynced);
            end
        end

        function saveHistory(app)
            % The history merged with its file just before the write (syncHistory), then
            % written without the results, unless the file could not be read
            % (syncHistory); nothing without a file. An error of the file goes to the
            % caller.
            if ~isempty(app.HistoryFile) && syncHistory(app)
                writeHistory(app.HistoryFile, app.History);
                app.HistorySynced = historyKeys(app.History);
            end
        end

        function refreshHistory(app, keepSelection)
            % The table of the history in the language of the interface; the selected
            % row kept when keepSelection (the language changed), else none selected.
            selected = app.HistoryTable.Selection;
            app.HistoryTable.Data = historyRows(app.History, app.Lang);
            if keepSelection && ~isempty(selected) && selected(1) <= numel(app.History)
                app.HistoryTable.Selection = selected(1);
            else
                app.HistoryTable.Selection = [];
            end
            refreshHistoryButtons(app);
        end

        function refreshHistoryButtons(app)
            % The actions on a row while a row is selected and no run is going on; Clear
            % history while there is one.
            r = selectedRun(app);
            for h = [app.HistoryLoadButton, app.HistoryShowButton, app.HistoryDeleteButton]
                setIf(h, 'Enable', onOff(~isempty(r) && ~app.Busy));
            end
            setIf(app.HistoryClearButton, 'Enable', onOff(~isempty(app.History) && ~app.Busy));
        end

        function r = selectedRun(app)
            % The row selected in the history table (its run History(r)); [] for none.
            r = app.HistoryTable.Selection;
            if isempty(r) || r(1) > numel(app.History)
                r = [];
            else
                r = r(1);
            end
        end

        function onHistoryButton(app, kind)
            % An action of the history ('load', 'show', 'delete', 'clear'); an error is
            % the red status line under Compute.
            try
                r = selectedRun(app);
                if isempty(r) && ~strcmp(kind, 'clear')
                    return
                end
                switch kind
                    case 'clear'
                        clearHistory(app);
                    case 'load'
                        loadHistoryInputs(app, r);
                    case 'show'
                        showHistoryResult(app, r);
                    otherwise
                        deleteHistoryEntry(app, r);
                end
            catch err
                showCallbackError(app, err);
            end
        end
    end

    % ================================================================ FEA (T700)
    methods (Access = private)
        function refreshFea(app)
            % The FEA page for the engine and the language of the interface, built again
            % only when one of them changed (refresh runs after every entry): for the T700
            % study its items and the results not shown (gbd.fea), item 1 shown; a red
            % message when its set could not be read; a note for any other engine, with
            % the sentences above and the tree hidden. The language alone rewrites the
            % nodes from their NodeData and shows the selected one again. Never raises.
            engine = char(app.Reg.value('engine_id'));
            if isequal(app.FeaShown, {engine, app.Lang})
                return
            end
            relabel = ~isempty(app.FeaShown) && strcmp(app.FeaShown{1}, engine);
            app.FeaShown = {engine, app.Lang};
            nodes = app.FeaTree.Children;
            try
                if relabel && ~isempty(nodes)
                    texts = gbd.fea.nodeTexts(app.Fea, app.Lang);
                    for node = reshape(nodes, 1, [])     % NodeData 0, the results not shown, last
                        node.Text = texts{node.NodeData + numel(texts) * (node.NodeData == 0)};
                    end
                    selected = [app.FeaTree.SelectedNodes; nodes(1)];
                    showFeaItem(app, selected(1).NodeData);
                    return
                end
                delete(nodes);
                study = strcmp(engine, 'study_t700');
                loaded = study && isstruct(app.Fea);
                sizes = {0, 0; 'fit', 0; 'fit', app.FEA_TREE_WIDTH};  % other engine, unread, read
                app.FeaTree.Parent.RowHeight{1} = sizes{1 + study + loaded, 1};
                app.FeaTree.Parent.ColumnWidth{1} = sizes{1 + study + loaded, 2};
                if loaded
                    texts = gbd.fea.nodeTexts(app.Fea, app.Lang);
                    for k = [1:numel(texts) - 1, 0]
                        uitreenode(app.FeaTree, 'Text', texts{k + numel(texts) * (k == 0)}, 'NodeData', k);
                    end
                    showFeaItem(app, 1);
                elseif study
                    app.FeaDetail.HTMLSource = feaErrorPage(app.Fea.message, app.Lang, app.RED);
                else                                % the note names the engine to choose
                    name = app.Engines.(['name_' app.Lang])(app.Engines.id == "study_t700");
                    app.FeaDetail.HTMLSource = tracePage(placeholder( ...
                        sprintf(gbd.ui.str('ui_fea_other', app.Lang), char(name))));
                end
            catch err
                app.FeaDetail.HTMLSource = feaErrorPage(err.message, app.Lang, app.RED);
            end
        end

        function onFeaSelected(app, event)
            if ~isempty(event.SelectedNodes)
                showFeaItem(app, event.SelectedNodes(1).NodeData);
            end
        end
    end
end

% ================================================================ local functions

function T = menuOrder(T, groups)
% The tools T in the order of the menu: group by group in the order of groups, each
% group's tools in their order in T; a tool of another group left out.
[~, g] = ismember({T.group}, groups);
[~, order] = sort(g);                       % stable
order = order(g(order) > 0);
T = reshape(T(order), 1, []);
end

function pos = windowPosition()
% 1440 x 800 pixels, smaller on a smaller screen, in the middle of it.
screen = get(groot, 'ScreenSize');
w = min(1440, screen(3) - 60);
h = min(800, screen(4) - 100);
pos = [max(1, round((screen(3) - w) / 2)), max(1, round((screen(4) - h) / 2)), w, h];
end

function h = place(h, row, column)
h.Layout.Row = row;
h.Layout.Column = column;
end

function setIf(h, prop, value)
% Sets a property only when it changes (fewer redraws); an on/off state compares as text.
current = h.(prop);
if isa(current, 'matlab.lang.OnOffSwitchState')
    current = char(current);
end
if ~isequal(current, value)
    h.(prop) = value;
end
end

function s = onOff(tf)
if tf
    s = 'on';
else
    s = 'off';
end
end

function h = cardHeight(width, rows, notice, note, fail)
% The height [pixels] of a card of gbd.ui.cardHtml in a component of the given width,
% estimated from its content: the paddings of the page (2 + 8) and the card (2 x 14)
% and the heading (22); each row (13 px text, 17.3 px a line, 7 px of padding above and
% below it and a 1 px border) with the lines its name and value take at about 7 pixels
% a character over the text width of the card, the component's less the paddings of
% the page and the card (2 x (3 + 18)); the notice (12 px text at a line height of 1.45,
% 17.4 px a line, in a box with 8 px of padding above and below and 10 px at each side,
% 10 px of margin above it) and the note (the same text, 10 px of margin above it; in
% the same box when fail, the message of a failed run), each line of them (the note
% keeps its line breaks) at about 6.3 pixels a character; and a few pixels of slack.
% A text longer than its estimate scrolls in the card (gbd.ui.cardHtml).
inner = max(width - 2 * (3 + 18), 200);
h = 2 + 8 + 2 * 14 + 22;
for k = 1:size(rows, 1)
    h = h + 15 + 17.3 * textLines([rows{k, 1} '  ' rows{k, 2}], 7, inner);
end
if ~isempty(notice)
    h = h + 10 + 16 + 17.4 * textLines(notice, 6.3, inner - 20);
end
if ~isempty(note)
    h = h + 10 + 16 * fail + 17.4 * textLines(note, 6.3, inner - 20 * fail);
end
h = ceil(h + 6);
end

function n = textLines(s, perChar, width)
% The lines the text s takes at perChar pixels a character over width pixels: each of
% its own lines (it keeps its line breaks) at least one.
n = sum(max(1, ceil(perChar * strlength(splitlines(string(s))) / width)));
end

function f = messageField(lang)
% The field of a run result that holds its message in lang.
if strcmp(lang, 'tr')
    f = 'message';
else
    f = 'message_en';
end
end

function t = summaryRows(res, lang)
% The summary table: one row per group of the result (R.groups, such as the planet
% counts), the design selected within the limits (R.best_N) described by its
% architecture (gbd.arch.catalog) in the format of lang, the selected one (R.best)
% marked; a group without one gives the reason in its state (gbd.report.emptyGroupText).
% Empty without a successful run.
names = {'group', 'teeth', 'modules', 'i', 'mass', 'state'};
t = table('Size', [0 numel(names)], 'VariableTypes', repmat({'string'}, 1, numel(names)), ...
    'VariableNames', names);
if isempty(res) || ~res.ok
    return
end
R = res.R;
a = gbd.arch.byCode(res.catalog, res.arch);
for j = 1:numel(R.groups)
    L = R.best_N{j};
    if isempty(L)
        row = {R.groups(j).label, "", "", "", "", gbd.report.emptyGroupText(R, j, lang)};
    else
        d = a.describe(L, lang);
        state = "";
        if isequaln(L, R.best)
            state = gbd.ui.str('ui_row_selected', lang);
        end
        row = {R.groups(j).label, d.teeth, d.modules, gbd.ui.fmt(d.ratio, lang, 'Decimals', 3), ...
            gbd.ui.fmt(L.mass.total, lang, 'Decimals', 2), state};
    end
    t(end + 1, :) = cellfun(@string, row, 'UniformOutput', false); %#ok<AGROW>
end
end

function R = readBy(C)
% The architectures of the catalog C that read each input: a struct with a field per
% input id that an entry reads (its reads), holding their codes in catalog order.
R = struct();
for a = reshape(C, 1, [])
    for id = reshape(a.reads, 1, [])
        if ~isfield(R, id{1})
            R.(id{1}) = {};
        end
        R.(id{1}){end + 1} = a.code;
    end
end
end

function s = nodeText(e, k, lang)
% A trace tree node: the verdict of its checks, its number and the head of its title
% (up to the first ':', '(' or ','); the detail shows the whole title.
if isempty(e.checks)
    mark = '·';
elseif all([e.checks.pass])
    mark = '✓';
else
    mark = '✗';
end
s = sprintf('%s  %d. %s', mark, k, regexprep(e.(['title_' lang]), '\s*[:(,].*$', ''));
end

function html = tracePage(section)
% The page of the trace view: the sections' style sheet (gbd.report.entryHtml), with
% the card padding of the narrower panel.
html = ['<!DOCTYPE html><html><head><meta charset="utf-8"><style>' ...
    'body{margin:0;padding:2px 4px 10px;background:#f4f6f9;color:#1d2733;' ...
    'font:14px/1.5 "Segoe UI",Arial,sans-serif}' gbd.report.entryHtml('css') ...
    '.card{margin:0;padding:14px 16px}</style></head><body>' section '</body></html>'];
end

function s = placeholder(text, color)
% A card of one muted line; in color (RGB) when given.
style = '';
if nargin > 1
    style = sprintf(' style="color:#%02x%02x%02x"', round(255 * color));
end
s = ['<section class="card"><p class="muted"' style '>' gbd.ui.esc(text) '</p></section>'];
end

function html = feaErrorPage(message, lang, color)
% The FEA detail of an error: its message after ui_fea_error, in color.
html = tracePage(placeholder(sprintf(gbd.ui.str('ui_fea_error', lang), message), color));
end

function html = headerHtml(lang, badge)
% The title bar: the name of the app, the badge (the architecture) and its promise.
html = ['<!DOCTYPE html><html><head><meta charset="utf-8"><style>' ...
    'body{margin:0;height:56px;display:flex;align-items:center;padding:0 20px;overflow:hidden;' ...
    'font-family:"Segoe UI",Arial,sans-serif;color:#fff;background:linear-gradient(90deg,#0f2540,#1b3b63)}' ...
    '.t{font-size:19px;font-weight:600;letter-spacing:.2px;white-space:nowrap}' ...
    '.b{margin-left:14px;font-size:12px;background:rgba(255,255,255,.14);padding:3px 10px;' ...
    'border-radius:12px;white-space:nowrap}' ...
    '.s{margin-left:auto;font-size:12.5px;opacity:.78;white-space:nowrap}</style></head><body>' ...
    '<div class="t">' gbd.ui.esc(gbd.ui.str('ui_title', lang)) '</div>' ...
    '<div class="b">' gbd.ui.esc(badge) '</div>' ...
    '<div class="s">' gbd.ui.esc(gbd.ui.str('ui_tagline', lang)) '</div></body></html>'];
end

function L = designOf(res)
% The selected design of a run result; [] for none (no result, or a failed run).
L = [];
if ~isempty(res) && ~isempty(res.R) && isfield(res.R, 'best')
    L = res.R.best;
end
end

function P = drawnPoints(ax)
% Every point drawn in ax (n x 3, data units): the vertices of its surfaces, patches and
% lines and the anchors of its texts placed in data units; none with a NaN.
P = zeros(0, 3);
for h = reshape(findobj(ax, 'Type', 'surface'), 1, [])
    [x, y, z] = deal(h.XData, h.YData, h.ZData);
    if isvector(x) && ~isequal(size(x), size(z))
        [x, y] = meshgrid(x, y);
    end
    P = [P; x(:), y(:), z(:)]; %#ok<AGROW>
end
for h = reshape(findobj(ax, 'Type', 'patch'), 1, [])
    V = h.Vertices;
    V(:, end + 1:3) = 0;
    P = [P; V]; %#ok<AGROW>
end
for h = reshape(findobj(ax, 'Type', 'line'), 1, [])
    z = h.ZData;
    if isempty(z)
        z = zeros(size(h.XData));
    end
    P = [P; h.XData(:), h.YData(:), z(:)]; %#ok<AGROW>
end
for h = reshape(findobj(ax, 'Type', 'text'), 1, [])
    if strcmp(h.Units, 'data')
        q = h.Position;
        q(end + 1:3) = 0;
        P = [P; q]; %#ok<AGROW>
    end
end
P = P(all(isfinite(P), 2), :);
end

function [back, right, up] = viewBasis(az, el)
% Unit vectors of the view (az, el) of MATLAB (view) in the camera's space: from the
% target toward the camera, and the right and the up of the screen.
back = [sind(az) * cosd(el), -cosd(az) * cosd(el), sind(el)];
right = [cosd(az), sind(az), 0];
up = cross(right, -back);
end

function [c, r] = enclosingSphere(P)
% The smallest sphere around the points P (n x 3): its centre c and radius r. The search
% (fminsearch from the middle of their box, run again from where it stopped) looks at the
% vertices of their convex hull only, or at all points when no hull can be made; r is
% then the largest distance from c to any point, so the sphere holds every point
% whatever the search reached.
c = [0 0 0];
r = 0;
if isempty(P)
    return
end
c = (min(P, [], 1) + max(P, [], 1)) / 2;
H = P;
try
    H = P(unique(convhulln(P)), :);
catch                                       % flat, or too few points: all of them
end
far = @(x) max(sum((H - x) .^ 2, 2));
s = sqrt(far(c));
if s > 0
    opts = optimset('Display', 'off', 'TolX', 1e-7 * s, 'TolFun', 1e-10 * s ^ 2, ...
        'MaxFunEvals', 4000, 'MaxIter', 4000);
    for pass = 1:3
        c = fminsearch(far, c, opts);
    end
end
r = sqrt(max(sum((P - c) .^ 2, 2)));
end

function L = lightsOf(ax)
% The lights of ax where they stand to its camera, in the camera's space (data units
% divided by the data aspect ratio): for each its handle, whether it is local, and q, its
% offset from the camera's target along the right, the up and the back of the screen in
% units of the camera's distance (a local light; the headlight is [0 0 1]), or its
% direction along them (a light at infinity).
dar = ax.DataAspectRatio;
target = ax.CameraTarget ./ dar;
dist = norm(ax.CameraPosition ./ dar - target);
v = ax.View;
[back, right, up] = viewBasis(v(1), v(2));
L = struct('h', {}, 'local', {}, 'q', {});
for h = reshape(findobj(ax, 'Type', 'light'), 1, [])
    w = h.Position ./ dar;
    local = strcmp(h.Style, 'local');
    if local
        w = (w - target) / dist;
    else
        w = w / norm(w);
    end
    L(end + 1) = struct('h', h, 'local', local, 'q', [w * right.', w * up.', w * back.']); %#ok<AGROW>
end
end

function h = legendProxies(ax, parts)
% Copies of the objects parts in ax, without data: a legend of them shows the parts as
% they are drawn, and is not drawn again when the camera of the parts' axes moves.
h = gobjects(size(parts));
for k = 1:numel(parts)
    h(k) = copyobj(parts(k), ax);
    switch h(k).Type
        case 'patch'
            set(h(k), 'Faces', [], 'Vertices', []);
        case 'surface'
            set(h(k), 'XData', nan(2), 'YData', nan(2), 'ZData', nan(2), 'CData', nan(2));
        otherwise
            set(h(k), 'XData', NaN, 'YData', NaN, 'ZData', NaN);
    end
    h(k).Tag = '';
end
end

function deleteIfThere(file)
if isfile(file)
    delete(file);
end
end

function setInput(reg, id, v, src)
% Input id of the registry reg to the value v with the source src; a value not given
% ([], or NaN of an optional input) clears it, its source then ''.
if isempty(v) || (isnumeric(v) && isscalar(v) && isnan(v))
    reg.set(id, []);
else
    reg.set(id, v, src);
end
end

function stopTimer(t)
% Stops and deletes the timer t, if there is one.
if ~isempty(t) && isvalid(t)
    stop(t);
end
if ~isempty(t) && isvalid(t)                % its StopFcn deletes it
    delete(t);
end
end

function html = conflictPage(body)
% The page of a conflict list (gbd.ui.conflictHtml): red text, its inputs links whose
% click sends the input's id to MATLAB (event 'input', HTMLEventReceivedFcn).
html = ['<!DOCTYPE html><html><head><meta charset="utf-8"><style>' ...
    'html,body{margin:0;background:#fff}body{padding:0 2px 2px;color:#b42318;' ...
    'font:12.5px/1.45 "Segoe UI",Arial,sans-serif;overflow-y:auto}' ...
    '.w{margin:0 0 6px}ul{margin:2px 0 0;padding-left:16px}li{margin:1px 0}' ...
    'a{color:#b42318;text-decoration:underline;cursor:pointer}a:hover{color:#7a1710}' ...
    'sub,sup{font-size:75%;line-height:0}</style><script>' ...
    'function setup(htmlComponent){document.addEventListener("click",function(e){' ...
    'var a=e.target.closest("a[data-id]");if(!a){return;}e.preventDefault();' ...
    'htmlComponent.sendEventToMATLAB("input",a.getAttribute("data-id"));});}' ...
    '</script></head><body>' body '</body></html>'];
end

function h = conflictHeight(lines, n)
% The height [pixels] of a conflict list of n conflicts whose lines hold the texts lines:
% 12.5 px text at a line height of 1.45, about 6.5 pixels a character over the 490 or
% so pixels a step panel gives it, 6 px between conflicts and 4 px of margin.
rows = sum(cellfun(@(s) max(1, ceil(numel(s) / 75)), lines));
h = ceil(18.2 * rows + 8 * n + 4);
end

function H = emptyHistory()
% A history without runs: the fields of its entries.
H = reshape(struct('no', {}, 'time', {}, 'id', {}, 'inputs', {}, 'summary', {}, 'result', {}), 1, 0);
end

function k = historyKeys(H)
% The identity of each entry of the history H: its time (17 significant digits, as the
% file gives the double back) and its id.
k = arrayfun(@(e) sprintf('%.17g|%s', e.time, e.id), H, 'UniformOutput', false);
end

function M = mergeHistory(H, F, synced, n)
% The history H of a window merged with F, the entries its file holds now, synced the
% keys the file held when the window last read or wrote it: an entry of H that was in
% the file then and is not now was deleted by another window and goes; an entry of F
% that H lacks and that was not in the file then was added by another window and comes
% in (one that was there then was deleted by this window and stays out). The newest n
% by time, newest first; an entry of H keeps its result.
kH = historyKeys(H);
kF = historyKeys(F);
M = [H(~(ismember(kH, synced) & ~ismember(kH, kF))), F(~ismember(kF, kH) & ~ismember(kF, synced))];
[~, order] = sort([M.time], 'descend');
M = M(order(1:min(end, n)));
if isempty(M)
    M = emptyHistory();
end
end

function file = defaultHistoryFile()
% The user's history file: <LOCALAPPDATA>/GearboxDesigner/history.mat, under the
% temporary folder when that folder is not set.
base = getenv('LOCALAPPDATA');
if isempty(base)
    base = tempdir;
end
file = fullfile(base, 'GearboxDesigner', 'history.mat');
end

function [H, state] = readHistory(file, n)
% The history in file, its first n entries (the newest), without results; an empty
% history when there is no file or it cannot be read. An entry that is not one, or
% whose summary holds a field of another type than runSummary writes, is left out, so
% no file keeps the window from opening. state says which: 'read' (the file was read,
% entries left out or not), 'missing' (no file) or 'failed' (a file that does not load
% or holds no history), so that a failed read is never taken for an empty history.
H = emptyHistory();
state = 'missing';
if isempty(file) || ~isfile(file)
    return
end
state = 'failed';
try
    S = load(file, 'history');
    h = S.history;
    if ~isstruct(h) || ~all(isfield(h, {'no', 'time', 'inputs', 'summary'}))
        return
    end
    for e = reshape(h, 1, [])
        if isnumeric(e.no) && isscalar(e.no) && isreal(e.no) && isnumeric(e.time) ...
                && isscalar(e.time) && isreal(e.time) && isstruct(e.inputs) && isscalar(e.inputs) ...
                && all(isfield(e.inputs, {'values', 'sources'})) && isstruct(e.inputs.values) ...
                && isscalar(e.inputs.values) && isstruct(e.inputs.sources) ...
                && isscalar(e.inputs.sources) && isSummary(e.summary)
            id = '';                        % a file written before entries had ids
            if isfield(e, 'id') && ischar(e.id) && (isempty(e.id) || isrow(e.id))
                id = e.id;
            end
            entry = struct('no', double(e.no), 'time', double(e.time), 'id', id, 'inputs', e.inputs, ...
                'summary', summaryWith(e.summary), 'result', []);
            if rendersInBoth(entry)
                H(end + 1) = entry; %#ok<AGROW>
            end
        end
    end
    H = H(1:min(end, n));
    state = 'read';
catch
    H = emptyHistory();
    state = 'failed';
end
end

function tf = isSummary(s)
% A run summary whose fields have the types runSummary writes: text rows, ok a logical
% (or a number that is not NaN), N and mass real numbers, not logical, NaN for none
% (fields it lacks take their defaults); N may also be the planet counts of several
% stages as a text row, '3 + 5'. Anything else, a struct array or a text N of another
% form among them, is false, never an error.
tf = isstruct(s) && isscalar(s);
for f = {'arch', 'mode', 'teeth', 'message_tr', 'message_en'}
    tf = tf && (~isfield(s, f{1}) || (ischar(s.(f{1})) && (isempty(s.(f{1})) || isrow(s.(f{1})))));
end
if tf && isfield(s, 'ok')
    tf = isscalar(s.ok) && (islogical(s.ok) || (isnumeric(s.ok) && isreal(s.ok) && ~isnan(s.ok)));
end
for f = {'N', 'mass'}
    counts = tf && strcmp(f{1}, 'N') && isfield(s, 'N') && ischar(s.N) && isrow(s.N) ...
        && ~isempty(regexp(s.N, '^\d+( \+ \d+)+$', 'once'));
    tf = tf && (~isfield(s, f{1}) || counts || (isnumeric(s.(f{1})) && isscalar(s.(f{1})) ...
        && isreal(s.(f{1})) && ~isinf(s.(f{1}))));
end
end

function tf = rendersInBoth(e)
% The history entry e makes a row of the table in both languages (historyRows), so an
% entry kept never stops the window from opening.
try
    historyRows(e, 'tr');
    historyRows(e, 'en');
    tf = true;
catch
    tf = false;
end
end

function writeHistory(file, H)
% The history H in file (a MAT file), its inputs and summaries without the results.
% Written to a temporary file in the same folder that then replaces file, so another
% window reading file finds the old history or the new one, never half of it.
history = rmfield(H, 'result'); %#ok<NASGU> saved by name
folder = fileparts(file);
if isempty(folder)
    folder = pwd;
end
if ~isfolder(folder)
    mkdir(folder);
end
part = [tempname(folder) '.mat'];
try
    save(part, 'history', '-v7');
    [moved, msg] = movefile(part, file, 'f');
    if ~moved
        error('gbd:app:history', 'The history could not be written to %s: %s', file, msg);
    end
catch err
    if isfile(part)
        delete(part);
    end
    rethrow(err);
end
end

function s = summaryWith(fields)
% The summary of a run with every field, those of fields taken over.
s = struct('arch', '', 'mode', '', 'ok', false, 'teeth', '', 'N', NaN, 'mass', NaN, ...
    'message_tr', '', 'message_en', '');
for f = reshape(fieldnames(s), 1, [])
    if isfield(fields, f{1})
        s.(f{1}) = fields.(f{1});
    end
end
end

function [s, err] = runSummary(res)
% The summary of a run result for the history: its architecture and mode, whether it
% passed, the mass of its selected design, its tooth counts (the description of its
% architecture without the planet counts) and its planet count: the count of its one
% planetary stage as a number, or those of several stages as text ('3 + 5', as the 3-D
% view writes them), all read from the description (the catalog's describe), its
% messages. A result without a selected design keeps NaN and ''. err is [] or the error
% that stopped the summary after its messages (the design, its mass or its
% description): s then keeps what was read before it, and addHistory raises err.
err = [];
s = summaryWith(struct('arch', char(res.arch), 'mode', char(res.mode), 'ok', logical(res.ok), ...
    'message_tr', char(res.message), 'message_en', char(res.message_en)));
try
    L = designOf(res);
    if isempty(L)
        return
    end
    s.mass = double(L.mass.total);          % before anything of the architecture
    d = gbd.arch.byCode(res.catalog, res.arch).describe(L, 'tr');
    counts = regexp(d.teeth, '·\s*N[₀-₉]* = (\d+)', 'tokens');
    teeth = strtrim(regexprep(d.teeth, '\s*·\s*N[₀-₉]* = \d+', ''));
    N = NaN;
    if isscalar(counts)
        N = str2double(counts{1}{1});
    elseif ~isempty(counts)
        N = strjoin(cellfun(@(c) c{1}, counts, 'UniformOutput', false), ' + ');
    end
    [s.teeth, s.N] = deal(teeth, N);
catch err
end
end

function res = withoutDesigns(res)
% A run result without the valid designs of its search (R.designs, and those of the
% candidates of an automatic run), which nothing reads after the run and which can hold
% hundreds of megabytes; its selected designs (best, best_N) stay.
if isfield(res, 'R') && isstruct(res.R) && isfield(res.R, 'designs')
    res.R.designs = [];
end
if isfield(res, 'candidates') && isstruct(res.candidates) && isfield(res.candidates, 'R')
    for k = 1:numel(res.candidates)
        if isstruct(res.candidates(k).R) && isfield(res.candidates(k).R, 'designs')
            res.candidates(k).R.designs = [];
        end
    end
end
end

function t = historyRows(H, lang)
% The history table in the format of lang: one row per run, newest first, as text.
names = {'no', 'time', 'inputs', 'arch', 'teeth', 'N', 'mass', 'state'};
t = table('Size', [0 numel(names)], 'VariableTypes', repmat({'string'}, 1, numel(names)), ...
    'VariableNames', names);
T = gbd.ui.str(lang);
formats = struct('tr', 'dd.MM.yyyy HH:mm:ss', 'en', 'yyyy-MM-dd HH:mm:ss');
for e = H
    s = summaryWith(e.summary);
    v = e.inputs.values;
    inputs = '—';
    if all(isfield(v, {'P_TO_kW', 'n_out_rpm', 'n_prop_rpm'})) ...
            && all(cellfun(@(x) isnumeric(x) && isscalar(x) && isreal(x), ...
            {v.P_TO_kW, v.n_out_rpm, v.n_prop_rpm}))
        inputs = sprintf('%s kW · %s → %s rpm · i = %s', gbd.ui.fmt(v.P_TO_kW, lang), ...
            gbd.ui.fmt(v.n_out_rpm, lang), gbd.ui.fmt(v.n_prop_rpm, lang), ...
            gbd.ui.fmt(v.n_out_rpm / v.n_prop_rpm, lang, 'Decimals', 3));
    end
    arch = '—';
    if ~isempty(s.arch)
        arch = s.arch;
        if any(strcmp(s.mode, {'forced', 'auto'}))
            arch = sprintf('%s (%s)', arch, T.(['ui_hist_' s.mode]));
        end
    end
    [teeth, N, mass] = deal('—');
    if ~isempty(s.teeth)
        teeth = s.teeth;
    end
    if ischar(s.N) || isstring(s.N)              % the counts of several stages: '3 + 5'
        N = char(s.N);
    elseif isfinite(s.N)
        N = sprintf('%d', s.N);
    end
    if isfinite(s.mass)
        mass = gbd.ui.fmt(s.mass, lang, 'Decimals', 2);
    end
    if s.ok
        state = T.ui_hist_ok;
    else
        state = strtrim(extractBefore([char(s.(['message_' lang])) newline], newline));
        if isempty(state)
            state = T.ui_hist_failed;
        end
    end
    time = char(datetime(e.time, 'ConvertFrom', 'datenum', 'Format', formats.(lang)));
    t(end + 1, :) = cellfun(@string, {sprintf('%d', e.no), time, inputs, arch, teeth, N, mass, state}, ...
        'UniformOutput', false); %#ok<AGROW>
end
end

function tf = isUnchanged(cur, v)
% Whether entering v leaves the value cur of an input as it is: [] or '' clears it (an
% input unfilled, or an optional one not given, NaN); a number compares as the row of
% doubles the registry keeps, a choice as text.
if isstring(v) && isscalar(v)
    v = char(v);
end
if isempty(v)
    tf = isempty(cur) || isequaln(cur, NaN);
elseif ischar(v)
    tf = ischar(cur) && strcmp(v, cur);
else
    tf = isnumeric(v) && isnumeric(cur) && ~isempty(cur) && isequaln(double(reshape(v, 1, [])), cur);
end
end
