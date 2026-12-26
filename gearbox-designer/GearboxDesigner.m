classdef GearboxDesigner < matlab.apps.AppBase
%GEARBOXDESIGNER Preliminary design of turboprop reduction gearboxes: the app window.
%   GearboxDesigner() opens the window; app = GearboxDesigner('Visible', 'off') opens it
%   hidden (tests), GearboxDesigner(..., 'FeaFolder', folder) reads the FEA results that
%   come with the app from folder (gbd.fea.library; tests), GearboxDesigner(..., 'Tools', T)
%   lists the tools of T in place of gbd.tools.catalog() (tests; T holds the tools of PAGES
%   and RESULT_PAGES, else gbd:shell:tool) and GearboxDesigner(..., 'HistoryFile', file) keeps the
%   run history in file ('' keeps it in memory only). Without it a visible window keeps
%   it in the user's file, <LOCALAPPDATA>/GearboxDesigner/history.mat (under tempdir when
%   that folder is not set), and a hidden one in memory only, so tests and the self-test
%   of the executable never touch it. GearboxDesigner(..., 'SettingsFile', file) and
%   GearboxDesigner(..., 'RecoveryFolder', folder) keep the settings of the window and
%   the recovery copy of the work there ('' for none); without them a visible window
%   keeps them in the user's folder (settings.json and recovery/ beside the history),
%   a hidden one nowhere. GearboxDesigner(..., 'ChoiceFcn', f) sets ChoiceFcn before
%   the window asks about a recovery copy at its start (tests). It starts in Turkish;
%   English is the second language.
%   Opened from the repository folder without gbd_setup (the sizing functions not on the
%   path), it runs gbd_setup itself; the executable has its path built in.
%
%   The window is a shell of tools. Its title bar holds the menu button (≡, as Ctrl+B),
%   the header, the search button ("Ara (Ctrl+K)", as Ctrl+K) and the language; under it
%   the menu (Menu, a uitree) stands beside the content area, and the status bar runs
%   along the bottom. The menu lists the tools of the catalog (gbd.tools.catalog) under a
%   node per group, in the order of GROUPS (design, calc, advanced, cad, production,
%   reports, help; a group without tools is not shown), the NodeData of a node its id; a
%   click on a tool opens it, a click on a group keeps the open tool. Ctrl+B or the menu
%   button collapses the menu column to nothing and expands it again. Ctrl+K or the search
%   button shows the search in place of the menu (a collapsed menu opens while it
%   shows): the tools whose title, summary or keywords in the language of the interface
%   hold the text typed, the case and the dotted and dotless i of Turkish folded
%   (gbd.tools.search), a line each, the list following every key typed. Only an
%   explicit act opens a tool from it: a click on a line, or Enter on the line chosen in
%   the list with the arrow keys (where the window gets the key). Enter in the field
%   and the field losing the focus open nothing (R2023b tells them apart by no event).
%   Ctrl+K or the search button again, or Esc (where the window gets the key), closes
%   the search, the line chosen in its list cleared (as a tool opened does), and changes
%   nothing else. The content area shows the title and summary of the open tool
%   (PageTitle) over its page, with the button of its terms; every page stands in a borderless panel in the one cell
%   of the area, only the open tool's visible. Only the page of the start tool
%   (START_TOOL, the engine and mission) is built with the window; the other pages of
%   the inputs, the history and the outputs (PAGES) at their first use (their
%   opening, or a hook or a component property that reaches them), each then filled
%   with what the window holds (fillPage), and so the pages that show the design
%   result (RESULT_PAGES), which then show the result there is; any other page at its
%   first opening, a calculator's as gbd.tools.CalcPage, any other by the build of its
%   entry, and kept.
%   A window of MATLAB draws slower with every component in it, those of hidden pages
%   too, and with some forty pages in it drawnow never came back. So the window holds
%   the pages opened last while they have KEEP_PARTS components together; the panel of
%   any other page is taken out of the window (trimPages) and put in again when its
%   tool is opened (putIn). Its components stay as they are all the while: a page out of
%   the window keeps its inputs, results and tabs and takes a new design or language.
%   Opening a tool tells the page left (shown(P, false)) and the one opened (shown(P,
%   true)); a language switch relabels every page built, and a design result shown,
%   dropped or gone stale is told to each (designChanged). The window opens on the
%   engine and mission (design.engine); a run started there that gives a design opens
%   the design result, one started on another tool leaves that tool open. While a
%   result is stale, the tools that show it (STALE_TOOLS) carry the stale mark in the
%   menu and in the page title. The status bar names the state of the job: "Hazır",
%   during a run "Hesaplanıyor: M2 aranıyor (2/3)…" (the progress of gbd.run), then
%   "Son sonuç: 14:32" (the time of ClockFcn; for a result shown from the history, the
%   time of its run) or, in red, "Son hesap başarısız", and "Hazır" again when
%   "Örnek yükle" or "Hepsini temizle" drops the result; a page's text
%   (setStatus) or error (reportError) stands until the next event of the job. The
%   slots other tools add follow it at the right (addStatusSlot).
%
%   The window keeps the parameter model, the runs, the history and the writing of the
%   outputs; the pages are classes of gbd.tools.design and gbd.tools.reports that show
%   them. The engine's page (design.engine, EnginePage), a column of input steps that
%   shows the registry and passes what is entered to the window: the three input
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
%   source. "Hepsini temizle" and inputs loaded from the history set the list back to
%   its prompt.
%   Beside Compute, "Örnek yükle" lists every example of the library and enters the one
%   chosen in a fresh window; "Hepsini temizle", after asking, returns every input to the
%   state of a fresh window. Both drop the result shown and keep the history.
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
%   alone stands in red under Compute. The pages that show the design result, each its
%   own class of gbd.tools.design: the design result (design.result, ResultPage: a card
%   of the selected design and the selected design of each group of the result), the
%   comparison of the architectures (design.arch, ArchPage, gbd.ui.architectureView: one
%   row per candidate of the run, the row the user selects kept over a language
%   switch), the 3-D view (design.view, ViewPage: the drawing of the selected design
%   with its own mouse control, which the figure's mouse callbacks reach through the
%   hooks below) and the calculation trace (design.trace, TracePage: a tree of the steps
%   and the selected entry rendered as in the HTML report). A result shown is drawn on
%   those built (render, showResult), on any other when it is opened first (fillPage):
%   the 3-D view and the trace take seconds nobody waits for. The report, the other
%   files and the search do not read the pages. Each page shows a result of whichever architecture it holds
%   (res.arch) through the describe and the draw of its entry in the catalog of the run
%   (res.catalog, gbd.arch.catalog, found by gbd.arch.byCode). The outputs
%   (reports.report: HTML report and figures; reports.script: MATLAB script) both show
%   the output folder and the message of the outputs. The badge of the title bar names
%   the architecture input ("Mimari: otomatik") until a result with a design is shown,
%   then the short name of its architecture and the word of its label
%   (gbd.arch.labelWord). After a run, any change of the inputs (Registry.revision)
%   marks the results stale until the next run. The report's page (reports.report,
%   ReportPage) also prints the report to PDF through Microsoft Edge (printPdf):
%   report/report.pdf beside report/index.html; without Edge the message of the outputs
%   says so in red and the HTML stays. The history (design.history, HistoryPage) lists every
%   finished run, newest first, the last 50 (History): its time, inputs (values and
%   sources) and summary (architecture and mode, teeth, N, mass, or the message of a run
%   without a design), and for the runs of this session the result without the valid
%   designs of its search. Its actions on the selected row: load the inputs (the result
%   shown then stale), show the result (in every view at once, its inputs loaded; a run
%   of an earlier session is computed again; the Design result tool then opens), delete,
%   and clear the history after asking; two selected rows are compared (design.compare,
%   ComparePage: why the later one gives another result), and so are the result shown and the
%   run before it from the line of the Design result. Its file holds the inputs, the summary,
%   the digest (gbd.diff.digest) and the time of each run, never a result; a
%   missing or unreadable one starts an empty history, and an entry of another form is
%   left out. A summary that cannot be made (the description
%   of the result fails) keeps the row with the mass and the messages, and its error is
%   shown in red under Compute. Two windows may share one file: before each
%   write a window reads the file again and merges it with its own list by entry (its
%   time and a random id written with it), so the runs of the other window stay, and a
%   run deleted or cleared in one window does not come back from the other; the file
%   is written whole (gbd.io.writeAtomic; gbd.history reads it). The page of the FEA
%   results (design.fea, FeaPage) shows the finite element analyses of the gearbox of any
%   engine of the library, which come with the app, and of the design that is open, which
%   it keeps in the folder of the user (feaFolders). Every text comes from the dictionary (data/strings.csv and
%   the files of data/strings, gbd.ui.str) and every number is written in the format of the language (gbd.ui.fmt;
%   typed numbers are read with gbd.ui.parseNum).
%
%   The project is the work of the window in one file (gbd.project, .rgbproj.json):
%   every input of the design with its source, the inputs of each tool and the tool
%   open; never a result. The Project tool (reports.project, ProjectPage) shows its
%   file and state and has New, Open, Save and Save as. Opening a file empties the
%   parameter model and enters the inputs of the file with their sources, computes the
%   design again when it can be computed, writes each tool's inputs to the context,
%   computes the result of each calculator (its compute), passes the inputs to the
%   pages built (setInputs) and opens the file's last tool; a tool the catalog lacks,
%   an input the definitions lack, a value they refuse and a field the format does not
%   know are left out with a note in the status bar; a file that cannot be taken (no
%   project, a newer format) is a red message and the work stays as it was. The work
%   has changed when the canonical text of its inputs and tools (gbd.project.encode
%   without the language and the last tool, which are a view of the work, not work)
%   differs from that of the file last saved or opened, or of a fresh window. With
%   changed work, closing the window, New and Open ask first (ChoiceFcn): Kaydet (a
%   file dialog given up stops the action), Kaydetme, or Vazgeç, which changes nothing.
%   Saving completes the name to .rgbproj.json; when that file exists and is not the
%   name the file dialog confirmed (nor the project's own file), the window asks before
%   writing in its place (Üzerine yaz or Vazgeç).
%   A window with a recovery folder writes the project to its own recovery copy there,
%   recovery-<process id>-<time stamp>.rgbproj.json (RecoveryFile: the name records the
%   process that owns it), every 60 s (a timer) while the work has changed and differs
%   from the copy written; saving, New, Open and a clean close (requestClose) delete
%   that copy only. At the start the copies whose owner process is no longer running
%   (a window that ended without closing) are offered, newest first: Kurtar opens one
%   as unsaved, changed work, which becomes this window's copy; Sil deletes it; Sonra
%   leaves it as it is for the next start. The copy of a window still open is never
%   offered, deleted or written over. A window with a settings file opens on the tool, the menu state,
%   the collapsed groups and the position it was closed with (gbd.io.readSettings: a
%   damaged file is renamed .bad, which the status bar says once; a position on no
%   screen gives the default) and writes them when it closes. The title bar's
%   "Hakkında" opens the About window (gbd.tools.AboutDialog): the version, the release
%   notes and the error report of LastError with the settings file.
%
%   Public methods (test hooks):
%     setValue(app, id, v)          enters a value as the user would: a number, a row of
%                                   numbers or a choice; [] clears it. Errors of the
%                                   registry (gbd:params:derived, gbd:params:value) and
%                                   gbd:app:locked while the step of id is closed
%     applyLibrary(app, engineId, propId)  sets engine_id and enters the library data
%                                   of the engine (gbd.lib.applyEngine; none for
%                                   'custom') and, when given, of the propeller
%                                   (gbd.lib.applyPropeller); the list of examples
%                                   shows its prompt again
%     applyExample(app, id)         enters the example id as the list of examples does
%                                   (gbd.lib.applyExample) and names it and its
%                                   propeller in the two lists
%     compute(app)                  runs gbd.run; returns at once while a run is going
%                                   on or when Compute is off
%     C = getConflicts(app)         Registry.conflicts
%     tf = isComputeEnabled(app)
%     tf = resultsStale(app)        a result whose inputs changed after its run
%     setLanguage(app, lang)        'tr' or 'en' (gbd:ui:lang otherwise)
%     exportScreenshot(app, file)   PNG of the window (exportapp, written whole)
%     rest = holdStill(app)         the window ready for a picture: the view of the open page
%                                   is loaded and no word is marked until rest is cleared
%     t = summaryTable(app)         the data of the summary table, one row per group of
%                                   the result (columns group, teeth, modules, i, mass,
%                                   state; text in the format of the language)
%     t = architectureTable(app)    the data of the table of the architectures, one row
%                                   per candidate of the result (gbd.ui.architectureRows)
%     resetView(app)                "Görünümü sıfırla": the default view of the drawing
%                                   shown (nothing without one)
%     viewPress(app, pos, kind)     hidden: the mouse handlers of the 3-D view, as the
%     viewMove(app, pos)            figure calls them, passed to its page, which acts
%     viewRelease(app, pos)         only while its tool is open; pos the pointer [x y]
%     viewScroll(app, pos, count)   in figure pixels, kind its SelectionType ('normal'
%                                   rotates, 'alt' and 'extend' pan, 'open' resets),
%                                   count the wheel's VerticalScrollCount (±1 in
%                                   R2023b)
%     n = traceNodeCount(app)       nodes of the trace tree (one per trace entry)
%     showTraceStep(app, k)         shows trace entry k
%   The hooks of the result pages build their page when it is not yet built;
%   resetView, the mouse handlers and showTraceStep do nothing instead.
%   The hooks of the history and the outputs build their page when it is not
%   yet built.
%     S = inputState(app)           values (Registry.toStruct) and sources of every
%                                   parameter: S.values, S.sources
%     loadExample(app, id)          "Örnek yükle": an example of the library in a fresh window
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
%     file = exportPdf(app, folder) the report written as exportReport writes it, then
%                                   printed (printPdf) from report/index.html to
%                                   report/report.pdf; file '' when it was not printed
%                                   (the HTML stays, the message of the outputs says
%                                   why in red); refused as exportReport is
%   The project, the window's closing and the About window:
%     newProject(app)               a fresh project, after the question on changed work
%     openProject(app, file)        the project file opened, after that question; without
%                                   file the user is asked for one (askOpenFile)
%     file = saveProject(app, file) the project written to file, else to its file, else
%                                   to one asked for (askSaveFile); '' when none is
%                                   given, another file in its place is not to be
%                                   replaced or it cannot be written (the status bar
%                                   says why). The file name ends in .rgbproj.json
%     file = saveProjectAs(app)     the project written to a file asked for
%     tf = projectChanged(app)      the work changed since it was saved or opened
%     f = projectFile(app)          the file of the project, '' before one
%     requestClose(app)             what closing the window does (its CloseRequestFcn):
%                                   the question on changed work, then the settings
%                                   written, the window's recovery copy deleted, the
%                                   window gone
%     writeRecoveryNow(app)         what the timer does: its recovery copy written when
%                                   the work changed and differs from the copy
%     D = aboutDialog(app)          the About window (gbd.tools.AboutDialog) with
%                                   LastError and the settings file
%   The shell (test hooks):
%     openTool(app, id)             opens tool id (gbd:shell:tool for an id of no tool)
%     id = currentTool(app)         the open tool
%     r = exportPage(app, kind, place)    the full report ('pdf') or all the data ('excel',
%                                   'csv') of the open page written (gbd.tools.writePage),
%                                   as the buttons ExportButtons beside its title do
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
%   language, designResult, designStale, currentInputs, statusLog, toolInputs and setToolInputs,
%   toolResult and setToolResult (by tool id, [] before any), setStatus(app, text, tone),
%   reportError(app, err), copyText(app, text), askSaveFile(app, ext, name) and
%   askOpenFile(app, ext) ('' when the user gives up), confirmAction(app, text, yes),
%   openTool, currentTool, goToInput(app, id) (the engine's page opened, the field of
%   input id shown as a conflict's link shows it), [ok, why] = printPdf(app, htmlFile,
%   pdfFile), outputFolder, chooseOutputFolder and showOutputMessage(app, text, tone)
%   (text @(lang) or of one language), feaFolders (where the FEA results are kept) and
%   designSeconds (the time the architecture of the result shown took in its last run of
%   this session [s], NaN when unknown).
%   The pages also reach the window by hidden methods: the engine's page gets the
%   model it shows with M = inputModel(app) and passes what is entered with
%   enterInput(app, id, text) (a typed number), chooseInput(app, id, value),
%   choosePropeller(app, value), chooseExample(app, id) and enterRecommended(app, id, v)
%   (the flat rating its banner recommends, source "öneri"), and asks
%   mayReplaceInputs(app) before "Örnek yükle" (the question on changed work,
%   as chooseExample and the history's load and show ask it); the history's page passes
%   its buttons with historyAction(app, kind) ('load', 'show', 'delete', 'compare', 'clear'),
%   the comparison of two runs reads the history with runHistory(app) and gives back a result
%   it computed again with keepRunResult(app, key, res, seconds) (keys: gbd.history.keys),
%   compareRuns(app, old, new) opens it with two runs, [a, b] = runsAroundResult(app) are
%   the run before the result shown and its own. The page of the full check tries other thicknesses
%   of the gear bodies with tryChange(app, check, ids, values): the new design beside the present
%   one, T = openTrial(app) what is on trial, endTrial(app, take) the answer. The
%   output pages theirs with outputAction(app, kind) ('report', 'pdf', 'figures',
%   'script'); showCallbackError(app, err) shows the error of a page's callback (a
%   conflict's link, a reset button) as the red status line under Compute, and
%   pageCallback(app, fcn) runs fcn for a callback of a result page (a trace step
%   chosen): its error is the red status line under Compute, as one of the language
%   drop-down, until this or another such callback goes through.
%   The shell's components are read-only properties (MenuButton, SearchButton,
%   AboutButton, Menu, SearchField, SearchList, PageTitle, ExportButtons, StatusBar
%   and StatusSlots);
%   those of the pages
%   are dependent ones, reading one builds its page when it is not yet built:
%   StepPanels, StepStatus, MessageLabels, ConflictViews, Fields, Units, Ranges,
%   PropellerDropDown, ExampleDropDown, StatusLabel, ComputeButton,
%   LoadExampleDropDown, ClearAllButton and Highlighted (the id of the field
%   highlighted from a conflict, '' when none) of the engine's page; HistoryTable,
%   HistoryLoadButton, HistoryShowButton, HistoryDeleteButton and HistoryClearButton
%   of the history; OutputFolderField, OutputFolderButton, ReportButton, FiguresButton
%   and OutputStatus of the report's page, ScriptFolderField, ScriptFolderButton,
%   ScriptButton and ScriptStatus of the script's; ArchView, ArchitectureTable and ArchitectureDetail of the
%   comparison, ResultCard and SummaryTable of the design result, ViewAxes,
%   ViewCaption, ViewHint and ViewResetButton of the 3-D view, TraceTree and
%   TraceDetail of the trace. Read-only too are
%   Lang, LastError (the last unexpected error, of a page, a run or a callback),
%   Result (the last gbd.run result that was shown, [] before the first run or after a
%   result was dropped), RunCount (gbd.run calls),
%   ProgressDialog (the progress dialog while a run is going on in a visible window),
%   the hidden ProgressLog (the codes the progress of the last run named, in order),
%   and History (the entries of the history, newest first: no, time as a datenum, a
%   random id, inputs with values and sources, summary, digest, seconds, result).
%   The hidden RunFcn (default @gbd.run) is what compute runs with the registry,
%   FolderFcn (default @uigetdir) what "Seç…" asks the output folder with, and
%   ConfirmFcn (default @uiconfirm) what a clearing asks with, ViewFrameFcn (default
%   drawnow limitrate) what the mouse handlers of the 3-D view draw a frame with, and
%   ViewClockFcn (default the time in seconds) what they read the time of a wheel event
%   or a press from, ClockFcn (default the time now) what the status bar reads the time
%   of a result from, and ClipboardFcn (clipboard), SaveFileFcn (uiputfile), OpenFileFcn
%   (uigetfile) and PdfFcn (gbd.report.printPdf) what copyText, askSaveFile, askOpenFile
%   and printPdf act through, and ChoiceFcn what the questions on changed work, on a
%   file to replace and on a recovery copy ask with: k = f(text, options), the number
%   of the option chosen; empty (default) asks with uiconfirm, or, in a hidden window,
%   which cannot ask, takes the last option (Vazgeç, Sonra): tests replace them. Hidden
%   and read-only are SettingsFile and RecoveryFolder ('' for none), RecoveryFile (the
%   window's own recovery copy, '' without a folder) and RecoveryTimer (the timer of
%   the recovery copy, [] without a recovery folder).
%   FORMULA_WIDTH is the widest formula line of the trace (TracePage's), HIGHLIGHT_COLOR
%   the color of a highlighted field; VIEW_GAIN, VIEW_ZOOM, VIEW_ZOOM_TIME,
%   VIEW_ZOOM_RANGE, VIEW_ELEVATION and VIEW_DOUBLE_CLICK those of the mouse control of
%   the 3-D view (ViewPage's).

    properties (SetAccess = private)
        UIFigure
        Header                  % uihtml: the title bar
        LanguageDropDown
        MenuButton              % the title bar's button that collapses the menu (Ctrl+B)
        SearchButton            % the title bar's button that opens or closes the search (Ctrl+K)
        AboutButton             % the title bar's "Hakkında": the About window
        Menu                    % uitree: a node per group, under it a node per tool
        SearchField             % the text of the search, over the list of its tools
        SearchList              % the tools found, in place of the menu while searching
        PageTitle               % the title and summary of the open tool (HTML)
        TermsButton             % "Terimler": the terms of the open page, explained (F1)
        ExportButtons = struct()    % pdf, excel, csv: the open page's report and data
        StatusBar               % the state of the job, at the left of the status bar
        StatusSlots = struct()  % key -> the component of each slot of the status bar
        LastError = []          % the last unexpected error (reportError, a run, a callback)
        Lang = 'tr'             % language of the interface
        Result = []             % last gbd.run result that was shown
        RunCount = 0            % gbd.run calls
        ProgressDialog = []     % the progress dialog while a run is going on, else []
        History = []            % the run history, newest first (struct array)
    end

    properties (Dependent, SetAccess = private)
        % the components of the pages (gbd.tools.design, gbd.tools.reports): reading one
        % builds its page (toolPage) when it is not yet built
        % the engine and mission (design.engine), built with the window
        StepPanels              % 1x3 uipanel, one per input step
        StepStatus              % 1x3 uilabel (HTML): complete, missing inputs, conflict or locked
        MessageLabels           % 1x3 uilabel: notes on what a field could not take (red)
        ConflictViews           % 1x3 uihtml: the conflicts of the step's inputs, as links
        Fields                  % id -> edit field or drop-down of each parameter
        Units                   % id -> unit label of each number parameter
        Ranges                  % id -> live range label of each number input
        PropellerDropDown       % propeller library (not a parameter)
        ExampleDropDown         % example library (not a parameter)
        StatusLabel             % state of the run, under the Compute button
        ComputeButton
        LoadExampleDropDown     % "Örnek yükle": an example of the library in a fresh window
        ClearAllButton          % "Hepsini temizle": a fresh window, after asking
        Highlighted             % id of the field highlighted from a conflict, '' for none
        % the pages of the design result
        ArchView                % the comparison of the architectures (design.arch):
                                % gbd.ui.architectureView, its components and update
        ArchitectureTable       % one row per candidate of the run (gbd.ui.architectureRows)
        ArchitectureDetail      % the whole state of the row selected in it
        ResultCard              % uihtml: the card of the selected design (design.result)
        SummaryTable            % the selected design of each group (planet count)
        ViewAxes                % the 3-D view (design.view): the axes of its drawing
        ViewCaption             % the line of the design drawn and its mass
        ViewHint                % the mouse actions, under the caption
        ViewResetButton         % "Görünümü sıfırla": the default view of the drawing
        TraceTree               % the trace (design.trace): a node per trace entry
        TraceDetail             % uihtml: the selected trace entry
        % the components of the history (design.history): reading one builds its page
        HistoryTable            % one row per run, newest first
        HistoryLoadButton       % the actions on the selected run: load its inputs,
        HistoryShowButton       % show its result, delete it
        HistoryDeleteButton
        HistoryClearButton      % clear the history, after asking
        % the components of the output pages: reading one builds its page
        OutputFolderField       % the output folder on the report's page (reports.report)
        OutputFolderButton      % its "Seç…"
        ReportButton            % the HTML report
        FiguresButton           % the figures
        OutputStatus            % the message of the outputs on the report's page
        ScriptFolderField       % the output folder on the script's page (reports.script)
        ScriptFolderButton      % its "Seç…"
        ScriptButton            % the MATLAB script
        ScriptStatus            % the message of the outputs on the script's page
    end

    properties (SetAccess = private, Hidden)
        ProgressLog = {}        % the codes the progress of the last run named, in order
        SettingsFile = ''       % the settings file of the window, '' for none
        RecoveryFolder = ''     % the folder of the recovery copy, '' for none
        RecoveryFile = ''       % the window's own recovery copy in it, '' for none
        RecoveryTimer = []      % writes the recovery copy every 60 s; [] without a folder
        NormalPosition = []     % the position of the window when it opened, kept as its
                                % normal one while it is maximised
    end

    properties (Hidden)
        RunFcn = @gbd.run       % what compute runs with the registry (tests replace it)
        AuditFcn = []           % what checks a design, f(res, opt); [] for gbd.audit.run when the
                                % app has it (tests replace it)
        SizeFcn = []            % what sizes the housing before a detailed check, f(res, S, say); [] for
                                % gbd.tools.cad.sizedDesign, and with an AuditFcn for none
        AutoCheck = false       % the quick check, and the detailed one when the user wants it, run
                                % by themselves after a run: in a visible window
        StopFcn = @() false     % stops a run or a check besides the dialog (tests replace it)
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
        PdfFcn = @(html, pdf) gbd.report.printPdf(html, pdf, 'Bookmarks', true)  % printPdf
        OpenFcn = @winopen      % what "Open" and "Folder" open a written file with
        ChoiceFcn = []          % k = f(text, options): the questions on changed work and
                                % on a recovery copy; [] asks with uiconfirm
    end

    properties (Constant)
        FORMULA_WIDTH = gbd.tools.design.TracePage.FORMULA_WIDTH    % widest formula line
                                % of the trace, pixels (texImage)
        HIGHLIGHT_COLOR = [1 0.925 0.608]   % a field shown from a conflict (#ffec9b)
        HISTORY_SIZE = 50       % runs the history keeps
        % the mouse control of the 3-D view (gbd.tools.design.ViewPage)
        VIEW_GAIN = gbd.tools.design.ViewPage.VIEW_GAIN
        VIEW_ZOOM = gbd.tools.design.ViewPage.VIEW_ZOOM
        VIEW_ZOOM_TIME = gbd.tools.design.ViewPage.VIEW_ZOOM_TIME
        VIEW_ZOOM_RANGE = gbd.tools.design.ViewPage.VIEW_ZOOM_RANGE
        VIEW_ELEVATION = gbd.tools.design.ViewPage.VIEW_ELEVATION
        VIEW_DOUBLE_CLICK = gbd.tools.design.ViewPage.VIEW_DOUBLE_CLICK
    end

    properties (Access = private)
        Reg                     % gbd.params.Registry of the inputs
        Defs                    % gbd.params.definitions
        Engines                 % gbd.lib.engines
        Propellers              % gbd.lib.propellers
        Examples                % gbd.lib.examples
        Notes = {[], [], []}    % per step, a note on an entry its field cannot take:
                                % @(lang) text, written again when the language
                                % changes, or text of one language (char), which goes
        OutputMessage = []      % status line of the outputs: text (as a note) and color
        Busy = false            % a run is going on
        RunSeconds = struct()   % architecture code -> time of its last run [s]
        RunMark = {}            % the code being run and the tic of its start
        Rounds = {1, ''}        % while a design is settled: which round it is, and the word on its cause
        Told = {'', []}         % the last part of the settling the window was told, and the tic of it
        RunError = ''           % unexpected error of the last compute or of a callback,
        RunErrorRevision = NaN  % shown while the inputs are those it came with
        RunErrorKind = ''       % 'compute' or 'callback'; a callback's error also goes
                                % when the next callback goes through
        Bindings = struct('h', {}, 'prop', {}, 'text', {})  % texts set by language
        OutputFolder = ''
        FeaFolder = ''          % the FEA results that come with the app, '' for data/fea
        HistoryFile = ''        % the file of the history, '' for none
        ShownRun = ''           % the key of the run whose result is shown (gbd.history.keys)
        Trial = []              % a change on trial (tryChange), [] for none
        HistorySynced = {}      % keys of the entries of the file when this window last
                                % read or wrote it (gbd.history.keys)
        ReadBy = struct()       % input id -> the codes of the architectures that read it
        Tools                   % the catalog of the window's tools, in menu order
        Pages                   % tool id -> its page (gbd.tools.Page), once built
        Recent = {}             % the ids of the built pages, the one opened last first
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
        ProjectPath = ''        % the file of the project, '' before one is saved or opened
        SavedWork = ''          % the canonical text of the work saved or opened (workText)
        RecoveryWork = ''       % that of the recovery copy last written, '' for none
        CollapsedGroups = cell(1, 0)    % the groups of the menu the user collapsed
        About = []              % the About window last opened
        Terms = []              % gbd.tools.TermHelp: the explanations of the words on the
                                % pages; [] in a hidden window until they are asked for
        WrittenFile = ''        % the file or folder exportPage wrote last
        Limits = struct()       % the limits of the full check the user set (gbd.audit.limits)
        Checks                  % gbd.audit.designKey -> the full check of a design, for the inputs
                                % of the result shown
        Goal = []               % the designs found with the result shown (gbd.goal.search,
                                % gbd.goal.others); [] for none
        Tried = struct('of', '', 'list', [])    % the goals searched with the same inputs
        Stopped = false         % the user stopped the run under way
        Results = []            % gbd.results.Store: the finished designs at hand, [] for none
        ResultKey = ''          % what the inputs of the result shown are stored under
                                % (gbd.results.key), '' for a result that is not stored
        Steps                   % gbd.status.Log: what each finished step was done for
        Stored = []             % where the result shown was taken from, [] for one just
                                % calculated: from ('own', 'library'), time, app, seconds,
                                % sized
    end

    properties (Constant, Access = private)
        KEEP_PARTS = 800        % components of the pages the window holds: drawnow took 0.2 s
                                % with that many, up to 14 s with 2000, no end with 4600
        BG = [0.957 0.965 0.976]            % window background (#f4f6f9)
        WHITE = [1 1 1]
        INK = [0.114 0.153 0.200]           % text (#1d2733)
        MUTED = [0.357 0.400 0.459]         % secondary text (#5b6675)
        RED = [0.706 0.137 0.094]           % conflicts, failures (#b42318)
        GREEN = [0.086 0.475 0.290]         % complete, passed (#16794a)
        AMBER = [0.604 0.404 0]             % missing, stale (#9a6700)
        HEAD = [0.106 0.231 0.388]          % right end of the title bar (#1b3b63)
        STATUS_BG = [0.910 0.925 0.945]     % the status bar
        MENU_WIDTH = 260                    % the menu column, pixels (0 collapsed)
        GROUPS = {'design', 'calc', 'advanced', 'cad', 'production', 'reports', 'help'}  % the menu's order
        PAGES = {'design.engine', 'design.history', 'reports.report', ...
            'reports.script'}               % the pages of the inputs, the history and the
                                % outputs, which the window's code reaches
        RESULT_PAGES = {'design.result', 'design.arch', 'design.view', 'design.trace'}
                                % the pages that show the design result, in the order
                                % they render it, each built at its first use
        STALE_TOOLS = {'design.arch', 'design.result', 'design.materials', 'design.audit', 'design.failure', 'design.status', 'design.goals', ...
            'design.view', 'design.trace', 'reports.report', 'reports.excel', 'reports.script'}  % marked when stale
        START_TOOL = 'design.engine'
        PROJECT_EXT = '.rgbproj.json'       % the extension of a project file
        RECOVERY_NAME = '^recovery-(\d+)-\d+\.rgbproj\.json$'   % a recovery copy: its owner's process id
        RECOVERY_PERIOD = 60                % seconds between two looks at the work
    end

    % ================================================================ public
    methods (Access = public)
        function app = GearboxDesigner(varargin)
            p = inputParser;
            p.addParameter('Visible', 'on', @(v) any(strcmp(char(v), {'on', 'off'})));
            p.addParameter('FeaFolder', '');        % '' for the app's own results
            p.addParameter('HistoryFile', '');      % '' keeps the history in memory only
            p.addParameter('Tools', []);            % [] for gbd.tools.catalog()
            p.addParameter('SettingsFile', '');     % '' reads and writes no settings
            p.addParameter('RecoveryFolder', '');   % '' writes no recovery copy
            p.addParameter('ChoiceFcn', []);        % [] asks with uiconfirm
            p.addParameter('Results', []);          % gbd.results.Store; [] for that beside the
                                                    % history, none without a visible window
            p.parse(varargin{:});
            if ~isdeployed && exist('rgb_search', 'file') ~= 2
                gbd_setup();                        % opened without it: the sizing functions
            end
            T = p.Results.Tools;
            if isempty(T)
                T = gbd.tools.catalog();
            end
            missing = setdiff([app.PAGES, app.RESULT_PAGES], {T.id}, 'stable');
            if ~isempty(missing)
                error('gbd:shell:tool', 'Tools lacks %s, whose pages the window needs.', ...
                    strjoin(missing, ', '));
            end
            app.Tools = menuOrder(T, app.GROUPS);
            app.Pages = containers.Map('KeyType', 'char', 'ValueType', 'any');
            app.ToolInputs = containers.Map('KeyType', 'char', 'ValueType', 'any');
            app.ToolResults = containers.Map('KeyType', 'char', 'ValueType', 'any');
            app.Checks = containers.Map('KeyType', 'char', 'ValueType', 'any');
            app.Steps = gbd.status.Log();
            app.StatusMessage = struct('text', @(lang) gbd.ui.str('shell_status_ready', lang), ...
                'tone', 'info');
            visible = strcmp(char(p.Results.Visible), 'on');
            app.AutoCheck = visible;
            app.HistoryFile = char(p.Results.HistoryFile);
            app.SettingsFile = char(p.Results.SettingsFile);
            app.RecoveryFolder = char(p.Results.RecoveryFolder);
            if visible                              % the user's files, for a visible window
                if any(strcmp(p.UsingDefaults, 'HistoryFile'))
                    app.HistoryFile = fullfile(userFolder(), 'history.mat');
                end
                if any(strcmp(p.UsingDefaults, 'SettingsFile'))
                    app.SettingsFile = fullfile(userFolder(), 'settings.json');
                end
                if any(strcmp(p.UsingDefaults, 'RecoveryFolder'))
                    app.RecoveryFolder = fullfile(userFolder(), 'recovery');
                end
            end
            app.Results = p.Results.Results;
            if visible && isempty(app.Results) && ~isempty(app.HistoryFile)
                app.Results = gbd.results.Store(fullfile(fileparts(app.HistoryFile), 'results'));
            end
            app.ChoiceFcn = p.Results.ChoiceFcn;
            if ~isempty(app.RecoveryFolder)         % its own copy: process id, time, chance
                app.RecoveryFile = fullfile(app.RecoveryFolder, sprintf('recovery-%d-%s%04d.rgbproj.json', ...
                    processId(), char(datetime('now', 'Format', 'yyyyMMddHHmmssSSS')), randi([0 9999])));
            end
            app.History = gbd.history.read(app.HistoryFile, app.HISTORY_SIZE);
            app.HistorySynced = gbd.history.keys(app.History);
            app.Defs = gbd.params.definitions();
            app.Reg = gbd.params.Registry();
            app.Engines = gbd.lib.engines();
            app.FeaFolder = char(p.Results.FeaFolder);
            app.Propellers = gbd.lib.propellers();
            app.ReadBy = readBy(gbd.arch.catalog());
            app.Examples = gbd.lib.examples();
            createComponents(app);
            registerApp(app, app.UIFigure);
            gbd.tools.cad.catiaSlot(app);           % whether CATIA answers, asked by a press only
            settings = gbd.io.readSettings(app.SettingsFile);
            applySettings(app, settings);           % its last tool built and filled (fillPage)
            app.SavedWork = workText(app);          % a fresh window: nothing changed
            if settings.recovered
                bad = [app.SettingsFile '.bad'];
                setJobStatus(app, @(lang) sprintf(gbd.ui.str('project_status_settings_bad', lang), bad), ...
                    'error');
            end
            app.UIFigure.Visible = char(p.Results.Visible);
            if visible
                drawnow;                            % the window first, then its explanations
                try
                    termHelp(app);
                catch err                           % the app works without them
                    app.LastError = err;
                end
            end
            if ~isempty(app.RecoveryFolder)
                offerRecovery(app);
                app.RecoveryTimer = timer('Name', 'GearboxDesigner recovery', ...
                    'ExecutionMode', 'fixedSpacing', 'Period', app.RECOVERY_PERIOD, ...
                    'StartDelay', app.RECOVERY_PERIOD, 'BusyMode', 'drop', ...
                    'TimerFcn', @(~, ~) onRecoveryTimer(app));
                start(app.RecoveryTimer);
            end
            if nargout == 0
                clear app
            end
        end

        function delete(app)
            % The window gone, with its timer and its About window; nothing is asked or
            % written (requestClose does that).
            t = app.RecoveryTimer;
            if ~isempty(t) && isvalid(t)
                stop(t);
                delete(t);
            end
            if ~isempty(app.About) && isvalid(app.About)
                delete(app.About);
            end
            if ~isempty(app.UIFigure) && isvalid(app.UIFigure)
                delete(app.UIFigure);
            end
        end

        function setValue(app, id, v)
            takeValue(app, id, v);
            app.Notes = {[], [], []};
            refresh(app);
        end

        function setValues(app, S)
            failed = [];
            for id = reshape(fieldnames(S), 1, [])
                try
                    takeValue(app, id{1}, S.(id{1}));
                catch failed
                    break
                end
            end
            app.Notes = {[], [], []};
            refresh(app);
            if ~isempty(failed)                     % the inputs before it are entered and shown
                rethrow(failed);
            end
        end

        function applyLibrary(app, engineId, propId)
            app.Reg.set('engine_id', engineId);     % a choice of the definitions
            fromLibrary = @() startsWith(app.Reg.source('prop_mass_kg'), 'kütüphane: ');
            had = fromLibrary();
            gbd.lib.applyEngine(app.Reg, engineId); % its data; those of the engine before go
            % the inputs no longer hold the values of an example: the list shows its prompt,
            % and so does that of the propellers when the propeller went with its engine
            if nargin > 2 && ~isempty(propId)
                gbd.lib.applyPropeller(app.Reg, propId);
                showLists(app, '', char(propId));
            elseif had && ~fromLibrary()
                showLists(app, '', '');
            else
                showLists(app, '', []);
            end
            app.Notes = {[], [], []};
            refresh(app);
        end

        function applyExample(app, id)
            gbd.lib.applyExample(app.Reg, id, app.Examples);
            X = app.Examples(app.Examples.example == string(id), :);
            showLists(app, char(id), X.typed{X.param == "propeller_id"});
            app.Notes = {[], [], []};
            refresh(app);
        end

        function compute(app)
            % The design of the inputs: the stored one when the same inputs were calculated before
            % by the same version (gbd.results.Store), else a run. The housing gets the sizes found
            % for that design again.
            runDesign(app, [], false, true);
        end

        function computeAgain(app)
            % The design of the inputs calculated anew, though a stored one is there.
            runDesign(app, [], true);
        end

        function s = storedResult(app)
            % Where the result shown was taken from when it was not calculated just now: from
            % ('own' or 'library'), time (datenum), app (the version of the app), seconds and sized,
            % whether the housing took its sizes of then; [] for a result just calculated.
            s = app.Stored;
        end

        function chooseDesign(app, choice)
            % A design of the list the search found (its choice, gbd.arch.choice) goes through the
            % whole app: built again, not searched, and shown on every page, drawing and report.
            % The list stays, so another one can be chosen, or the lightest one again.
            if ~isempty(choice) && ~resultsStale(app)
                runDesign(app, choice, false);
            end
        end

        function runDesign(app, choice, anew, sizes, written)
            % The run of the inputs, or with choice the design of that choice. A stored result of
            % the same inputs takes the place of the run, unless anew. With sizes it brings the sizes
            % of its housing; a project has its own, and opens as it was saved. written: what a project
            % file holds of the settled design (gbd.size.written), which is then built again as it was;
            % a stored result takes its place only where it is the same design.
            if app.Busy || ~isComputeEnabled(app)
                return
            end
            leaveSteps(app);
            from = app.Current;
            app.Stopped = false;
            chosen = ~isempty(choice);
            again = nargin > 4 && ~isempty(written);
            kept = app.Goal;
            app.Busy = true;
            before = {app.RunSeconds, app.OutputMessage, app.RunError, app.RunErrorKind};
            app.OutputMessage = [];                 % it named the files of the last run
            refreshOutputMessage(app);
            setJobStatus(app, @(lang) gbd.ui.str('ui_computing', lang), 'info');
            failed = false;
            found = [];
            try
                app.RunError = '';
                app.RunErrorKind = '';
                refreshRun(app);                    % Compute off, "computing"
                app.ProgressDialog = progressDialog(app);
                if ~isempty(app.ProgressDialog)     % a hidden window has nothing to draw
                    drawnow;
                end
                app.RunCount = app.RunCount + 1;
                app.ProgressLog = {};
                app.RunMark = {};
                started = tic;
                key = '';
                if ~chosen
                    key = resultKey(app);
                    if ~anew && ~isempty(key)
                        found = find(app.Results, key);
                    end
                    if again && ~isempty(found) && ~gbd.size.isWritten(gbd.results.unpack(found), written)
                        [found, key] = deal([], '');    % the store keeps its own design
                    end
                end
                if ~isempty(found)                  % calculated before: shown at once
                    [res, goal] = gbd.results.unpack(found);
                    res.revision = app.Reg.revision();
                    app.RunSeconds.(res.arch) = found.search;
                elseif nargin(app.RunFcn) == 1      % a stand-in of one input (tests)
                    res = app.RunFcn(app.Reg);
                else
                    opt = {'Progress', @(code, k, K) onProgress(app, code, k, K)};
                    if again
                        res = settled(app, @(told) gbd.size.rebuild(app.Reg, choice, written, told, {}, ...
                            @(varargin) app.RunFcn(varargin{:}, opt{:})));
                        noteSeconds(app, '');
                    elseif chosen
                        opt = [opt, {'Choice', choice}];
                    elseif searchesForGoal(app)
                        opt = [opt, {'Stop', @() stopAsked(app), 'Limits', app.Limits}];
                    end
                    if ~again
                        res = app.RunFcn(app.Reg, opt{:});
                        noteSeconds(app, '');
                        if chosen && res.ok && isfield(res, 'near') && isempty(res.near) && isfield(app.Result, 'near')
                            res.near = gbd.goal.near(app.Result.near, res);     % the list it was chosen from stays
                        end
                    end
                    if ~again && res.ok             % shafts, bearings and oil as its temperatures ask
                        settling = tic;
                        res = settled(app, @(told) gbd.size.settle(res, told));
                        res = compared(app, res);
                        if res.ok && isfield(app.RunSeconds, res.arch)   % a run again takes it too
                            app.RunSeconds.(res.arch) = app.RunSeconds.(res.arch) + toc(settling);
                        end
                    end
                end
                if app.Stopped && ~res.ok           % stopped before there was a design: as before
                    stoppedRun(app, before);
                    return
                end
                if ~isempty(found)
                    noteStored(app, found, res);
                    kept = foundWith(app, res, goal);
                    if nargin > 3 && sizes
                        sizesBack(app, res, found.sizes);
                    end
                else
                    addHistory(app, res, toc(started)); % whether it gave a design or not
                    if ~chosen
                        app.Checks = containers.Map('KeyType', 'char', 'ValueType', 'any');
                        kept = foundWith(app, res);
                        [app.Stored, app.ResultKey] = deal([], '');
                        if ~isempty(key) && res.ok && ~app.Stopped
                            app.ResultKey = key;
                            search = NaN;
                            if isfield(app.RunSeconds, res.arch)
                                search = app.RunSeconds.(res.arch);
                            end
                            keep(app.Results, gbd.results.pack(key, res, kept, toc(started), search));
                            noteSizes(app, res);    % the housing sized before this run of the same design
                        end
                    end
                end
                if chosen
                    app.Stored = [];                % built just now; its checks stay with the inputs
                end
                app.Goal = kept;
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
                text = @(lang) sprintf(gbd.ui.str('shell_status_last', lang), time);
                if chosen && ~isempty(fieldOf(app.Result, 'stale'))     % a saved choice made with other inputs
                    text = @(lang) gbd.ui.str('goalpage_status_old_choice', lang);
                elseif chosen
                    text = @(lang) sprintf(gbd.ui.str('goalpage_status_chosen', lang), designName(app.Result, lang));
                elseif ~isempty(found)
                    text = @(lang) sprintf(gbd.ui.str('stored_status_shown', lang), gbd.ui.day(found.time, lang));
                end
                setJobStatus(app, text, 'info');
                if strcmp(from, 'design.engine')
                    openTool(app, 'design.result');
                end
                if app.AutoCheck
                    A = designCheck(app);
                    if isempty(A) || ~A.complete    % a stored design brings its check with it
                        checkDesign(app, 'fast');
                    end
                    if ~chosen && wantsDetailed(app) && ~app.Stopped && ~(isstruct(A) && strcmp(A.tier, 'final'))
                        checkDesign(app, 'final');
                    end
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

        function loadExample(app, id)
            % The example id of the library in a fresh window (applyExample), each value
            % with its source, so that another engine chosen later leaves none of them
            % behind. The result shown goes, the history stays.
            if app.Busy
                return
            end
            resetInputs(app);
            applyExample(app, id);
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

        function notes = loadHistoryInputs(app, r)
            % The inputs of run r of the history in the registry and the fields; a result
            % shown is then stale. notes holds a note for each value of an input this
            % version no longer has, left out (a run of an earlier version), as those of a
            % project file; the status bar gives them.
            notes = struct('code', {}, 'msg_tr', {}, 'msg_en', {});
            if app.Busy
                return
            end
            e = app.History(r);
            [values, sources, own] = gbd.lib.ownValues(e.inputs.values, e.inputs.sources);
            restoreInputs(app, values, sources);
            showLists(app, '', '');
            app.Notes = {[], ownNote(own), []};
            refresh(app);
            [~, notes] = gbd.lib.earlierWidth(e.inputs.values);
            for id = reshape(setdiff(fieldnames(e.inputs.values), {app.Defs.id}, 'stable'), 1, [])
                v = e.inputs.values.(id{1});
                if ~isempty(v) && ~isequaln(v, NaN)         % a blank input held nothing
                    notes = addNote(notes, 'ui_hist_note_input', plainName(id{1}));
                end
            end
            if ~isempty(notes)
                setJobStatus(app, @(lang) notesText(notes, lang), 'info');
            end
        end

        function showHistoryResult(app, r)
            % Run r of the history in every result view at once, its inputs loaded: the
            % result it keeps (a run of this session), current as its inputs are again,
            % the status bar giving the time of that run (or, for a run without a
            % design, the failure); a run of an earlier session is computed again, the
            % notes of its inputs after the status of that run. Either way the Design
            % result tool opens when there is a design to show.
            if app.Busy
                return
            end
            e = app.History(r);
            notes = loadHistoryInputs(app, r);
            if isempty(e.result)                    % computed again: its design shown
                runs = app.RunCount;
                compute(app);
                if ~isempty(notes) && app.RunCount > runs
                    s = app.StatusMessage;
                    setJobStatus(app, @(lang) [s.text(lang) '. ' notesText(notes, lang)], s.tone);
                end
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
            app.ShownRun = char(gbd.history.keys(e));
            [app.Stored, app.ResultKey] = deal([], '');
            if ~sameInputs(app.Result, res)         % the list and the checks belong to other inputs
                app.Goal = [];
                app.Checks = containers.Map('KeyType', 'char', 'ValueType', 'any');
            end
            showResult(app, res);
            refresh(app);
            if res.ok
                time = char(datetime(e.time, 'ConvertFrom', 'datenum'), 'HH:mm');
                setJobStatus(app, @(lang) sprintf(gbd.ui.str('shell_status_last', lang), time), 'info');
            else
                setJobStatus(app, @(lang) gbd.ui.str('shell_status_failed', lang), 'error');
            end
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
            app.History = gbd.history.empty();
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
            if ~isempty(app.Terms)
                setLanguage(app.Terms, app.Lang);
                tellTerms(app);
            end
            refresh(app);                           % the notes under the steps too
            for id = app.RESULT_PAGES               % the result's texts: an error (a formula
                if isKey(app.Pages, id{1})          % that cannot be drawn) goes to the caller
                    relabel(app.Pages(id{1}));
                end
            end
            refreshOutputMessage(app);
            refreshStatus(app);
            for id = setdiff(keys(app.Pages), app.RESULT_PAGES)     % the other pages
                try
                    relabel(app.Pages(id{1}));
                catch err
                    reportError(app, err);
                end
            end
            if app.SearchOpen
                fillSearch(app, app.SearchField.Value);
            end
            gbd.tools.cad.catiaSlot(app, 'relabel');
        end

        function exportScreenshot(app, file)
            rest = holdStill(app); %#ok<NASGU>
            pause(1);                               % let the embedded HTML finish drawing
            gbd.io.writeAtomic(file, @(part) exportapp(app.UIFigure, part));
        end

        function rest = holdStill(app)
            drawnow;
            if isKey(app.Pages, app.Current) && ismethod(app.Pages(app.Current), 'awaitView')
                awaitView(app.Pages(app.Current), 20);      % its view is loaded after the page
            end
            rest = [];
            if ~isempty(app.Terms)
                still(app.Terms, true);             % exportapp has no time limit: see still
                rest = onCleanup(@() still(app.Terms, false));
            end
        end

        function t = summaryTable(app)
            P = toolPage(app, 'design.result');
            t = P.summaryTable();
        end

        function t = architectureTable(app)
            P = toolPage(app, 'design.arch');
            t = P.architectureTable();
        end

        function n = traceNodeCount(app)
            P = toolPage(app, 'design.trace');
            n = P.traceNodeCount();
        end

        function showTraceStep(app, k)
            % Trace entry k of the result shown; nothing without a result.
            if ~isempty(app.Result)
                P = toolPage(app, 'design.trace');
                P.showTraceStep(k);
            end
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

        function file = exportPdf(app, folder)
            % The report written (exportReport), then printed by printPdf from
            % report/index.html to report/report.pdf in folder; '' when it was not
            % printed (the HTML stays, the message of the outputs says why).
            if nargin < 2
                folder = '';
            end
            file = writeOutput(app, 'pdf', folder);
        end

        function resetView(app)
            % "Görünümü sıfırla" of the 3-D view; nothing before its page is built.
            P = builtPage(app, 'design.view');
            if ~isempty(P)
                P.resetView();
            end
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
            % (gbd.tools.CalcPage), any other by the build of its entry, then filled with
            % what the window holds (fillPage). A page that cannot be built leaves no
            % panel, nor does one that cannot show the design result: both are built again
            % at the next call.
            e = toolEntry(app, id);
            if isKey(app.Pages, e.id)
                P = app.Pages(e.id);
                return
            end
            P = newPage(app, e);
            try
                fillPage(app, e.id);
            catch err
                if any(strcmp(e.id, app.RESULT_PAGES))
                    remove(app.Pages, e.id);
                    app.Recent(strcmp(app.Recent, e.id)) = [];
                    delete(P.Root);
                end
                rethrow(err);
            end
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
            % 'f1' lists the terms of the open page with their explanations (showTerms);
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
                case 'f1'
                    showTerms(app);
            end
        end

        function H = termHelp(app)
            % The explanations of the words of the glossary on the pages, begun when they are
            % first asked for: with a visible window, else by showTerms.
            if isempty(app.Terms)
                app.Terms = gbd.tools.TermHelp(app.UIFigure, app.Lang, @(id, word) openTerm(app, id, word));
                tellTerms(app);
            end
            H = app.Terms;
        end

        function showTerms(app)
            % The terms of the open page, listed with their explanations (F1, or the button
            % beside the title of the page).
            showList(termHelp(app));
        end

        function openTerm(app, id, word)
            % Tool id opened from an explanation; on the page of the glossary the entry of
            % word shown ('' for all).
            openTool(app, id);
            P = app.Pages(id);
            if isa(P, 'gbd.tools.help.GlossaryPage')
                if isempty(word)
                    lookFor(P, '');
                else
                    showEntry(P, word);
                end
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

    % ================================================================ the project
    methods (Access = public)
        function newProject(app)
            % A fresh project after the question on changed work: every input as in a
            % fresh window, no tool inputs or results, no file; the history stays.
            if app.Busy || ~resolveUnsaved(app)
                return
            end
            resetInputs(app);
            refresh(app);
            clearToolInputs(app);
            app.ProjectPath = '';
            app.SavedWork = workText(app);
            deleteRecovery(app);
            setJobStatus(app, @(lang) gbd.ui.str('project_status_new', lang), 'info');
            refreshProjectPage(app);
        end

        function openProject(app, file)
            % The project file opened, after the question on changed work; without file
            % the user is asked for one. A file that cannot be taken is a red message in
            % the status bar and changes nothing.
            if app.Busy || ~resolveUnsaved(app)
                return
            end
            if nargin < 2 || isempty(file)
                file = askOpenFile(app, app.PROJECT_EXT);
                if isempty(file)
                    return
                end
            end
            file = char(file);
            try
                [P, notes] = gbd.project.read(file, app.Lang);
            catch err
                if ~startsWith(err.identifier, 'gbd:project:')
                    rethrow(err);
                end
                why = readFailure(file, err);   % in both languages
                setJobStatus(app, @(lang) sprintf(gbd.ui.str('project_status_open_failed', lang), why.(lang)), ...
                    'error');
                return
            end
            [notes, failed] = applyProject(app, P, notes);
            app.ProjectPath = file;
            app.SavedWork = workText(app);
            deleteRecovery(app);
            [~, name, ext] = fileparts(file);
            projectStatus(app, 'project_status_opened', [name ext], notes, failed);
            refreshProjectPage(app);
        end

        function file = saveProject(app, file)
            % The project written to file, else to its file, else to a file asked for
            % (saveProjectAs); '' when none is given, a file in its place is not to be
            % replaced, or it cannot be written (the status bar says why).
            if nargin >= 2 && ~isempty(file)
                file = writeProject(app, char(file), {app.ProjectPath});
            elseif ~isempty(app.ProjectPath)
                file = writeProject(app, app.ProjectPath, {app.ProjectPath});
            else
                file = saveProjectAs(app);
            end
        end

        function file = saveProjectAs(app)
            % The project written to a file asked for; '' when given up or not written.
            file = '';
            chosen = askProjectFile(app);
            if ~isempty(chosen)
                file = writeProject(app, chosen, {app.ProjectPath, chosen});
            end
        end

        function tf = projectChanged(app)
            % The work (the inputs of the design and the tools) differs from that of the
            % file last saved or opened, or of a fresh window.
            tf = ~strcmp(workText(app), app.SavedWork);
        end

        function f = projectFile(app)
            f = app.ProjectPath;
        end

        function requestClose(app)
            % Closing the window: the question on changed work (Vazgeç keeps it open, a
            % file dialog given up or a save that failed after Kaydet too), then the
            % settings written, the recovery copy deleted and the window gone. After the
            % question nothing keeps it open: work that cannot be read is asked about as
            % changed (resolveUnsaved), and an error of the settings is kept as LastError.
            if ~resolveUnsaved(app)
                return
            end
            if ~isempty(app.SettingsFile)
                try
                    gbd.io.writeSettings(app.SettingsFile, currentSettings(app));
                catch err
                    app.LastError = err;
                end
            end
            deleteRecovery(app);
            delete(app);
        end

        function writeRecoveryNow(app)
            % The project written to the window's own recovery copy (RecoveryFile) when
            % the work changed and is not what the copy holds already; nothing without a
            % recovery folder. Another window's copy is never written.
            if isempty(app.RecoveryFolder) || ~projectChanged(app)
                return
            end
            work = workText(app);
            if strcmp(work, app.RecoveryWork) && isfile(app.RecoveryFile)
                return
            end
            if ~isfolder(app.RecoveryFolder)
                mkdir(app.RecoveryFolder);
            end
            gbd.project.write(app.RecoveryFile, projectData(app));
            app.RecoveryWork = work;
        end

        function D = aboutDialog(app)
            % The About window: the version, the release notes and the error report of
            % LastError with the settings file; hidden in a hidden window.
            if ~isempty(app.About) && isvalid(app.About)
                delete(app.About);
            end
            D = gbd.tools.AboutDialog(app, app.LastError, app.SettingsFile, ...
                'Visible', char(app.UIFigure.Visible));
            app.About = D;
        end
    end

    % ================================================================ the context API
    % What a page reaches the window by (StubContext stands in for it in the tests).
    methods (Access = public)
        function lang = language(app)
            lang = app.Lang;
        end

        function res = designResult(app)
            res = gbd.tools.cad.withDetail(app.Result, toolInputs(app, 'cad.mounts'), toolInputs(app, 'cad.parts'));
        end

        function tf = designStale(app)
            tf = resultsStale(app);
        end

        function T = currentInputs(app)
            % The inputs as they are now, as texts (gbd.arch.inputTexts).
            T = gbd.arch.inputTexts(app.Reg.toStruct());
        end

        function L = statusLog(app)
            % What each finished step of the design was done for (gbd.status.Log).
            L = app.Steps;
        end

        function setAccessoryGearbox(app, B)
            % The accessory gearbox B (gbd.agb.run) beside the design shown, for the tools that
            % read it there (res.agb); the design itself stays as it is. B = [] takes the box off,
            % and the distance it gave (gbd.agb.again) goes with it: the one before comes back.
            box = gbd.agb.readFromBox(char(app.Reg.source('overhang_mm')));
            if isempty(B) && box.is
                enterInputs(app, struct('overhang_mm', box.before{1}), box.before{2});
            end
            if isempty(app.Result)
                return
            end
            leaveSteps(app);
            app.Result.agb = B;
            r = find(strcmp(gbd.history.keys(app.History), app.ShownRun), 1);
            if isempty(r)
                return
            end
            if ~isempty(app.History(r).result)      % a comparison shows its mass too
                app.History(r).result.agb = B;
            end
            if ~isempty(app.History(r).digest)
                app.History(r).digest.box = gbd.diff.boxOf(app.Result);
                try                                 % the file does not stop the page
                    saveHistory(app);
                catch
                end
            end
        end

        function F = goalOf(app)
            % The designs found with the result shown (gbd.goal.search, or gbd.goal.others for the
            % lightest design); [] for none.
            F = app.Goal;
        end

        function G = goalsTried(app)
            % The goals searched with the same inputs in this session, the last one first: struct
            % array of goal (gbd.goal.catalog) and design, the best found.
            G = app.Tried.list;
        end

        function v = goalInput(app)
            % The goal chosen in the inputs, '' for none.
            v = char(app.Reg.value('objective'));
        end

        function A = designCheck(app, d)
            % The full check (gbd.audit.run) of the design shown, or of the design d of goalOf; []
            % when it was not made.
            A = [];
            if nargin < 2
                d = designResult(app);
            end
            if app.Checks.Count == 0 || isempty(d) || isfield(d, 'ok') && isempty(designOf(d))
                return
            end
            key = gbd.audit.designKey(d);
            if isKey(app.Checks, key)
                A = app.Checks(key);
            end
        end

        function checkDesign(app, tier)
            % The full check of the design shown, tier 'fast' (seconds) or 'final' (the finite
            % elements and the temperatures too), kept for designCheck. The dialog names the
            % calculation under way and stops the check after it; what it found until then stays.
            % The detailed check first sizes the housing and the planet carriers (sizeFirst), and both
            % judge the design with what the page 'cad.mounts' keeps for it. Its dialog says from the start when the
            % free memory is short for the finite elements.
            f = app.AuditFcn;
            if isempty(f) && ~isempty(which('gbd.audit.run'))
                f = @gbd.audit.run;
            end
            if app.Busy || isempty(f) || isempty(designOf(app.Result)) || resultsStale(app)
                return
            end
            app.Busy = true;
            app.Stopped = false;
            refreshRun(app);
            app.ProgressDialog = progressDialog(app, 'auditpage_progress_title');
            note = {};
            try
                if strcmp(tier, 'final')
                    note = gbd.ui.memoryNote(app.Lang);
                    sizeFirst(app, note);
                    if ~isvalid(app)
                        return
                    end
                end
                res = designResult(app);
                old = designCheck(app);
                A = f(res, struct('tier', tier, 'limits', app.Limits, 'Progress', @(p) onCheck(app, p, note)));
                if ~isvalid(app)
                    return
                end
                % a detailed check that was stopped does not take the place of a whole quick one
                if A.complete || isempty(old) || ~old.complete
                    app.Checks(gbd.audit.designKey(res)) = A;
                    if A.complete && ~isempty(app.ResultKey) && isempty(fieldOf(res, 'agb'))
                        keepCheck(app.Results, app.ResultKey, gbd.audit.designKey(res), A);
                    end
                end
                v = gbd.audit.verdict(A);
                text = @(lang) sprintf(gbd.ui.str('auditpage_status_done', lang), v.(['name_' lang]));
                if ~A.complete
                    text = @(lang) gbd.ui.str('auditpage_status_stopped', lang);
                end
                setJobStatus(app, text, 'info');
            catch err
                if ~isvalid(app)
                    return
                end
                reportError(app, err);
            end
            closeProgress(app);
            app.Busy = false;
            app.ResultVersion = app.ResultVersion + 1;      % the pages show the check
            refreshRun(app);
        end

        function own = ownLimits(app)
            % The limits of the full check the user set (gbd.audit.limits), a struct with a field per
            % condition; the project keeps them.
            own = app.Limits;
        end

        function setOwnLimits(app, own)
            % Other limits of the user: the checks made are judged again with them.
            app.Limits = own;
            for key = reshape(keys(app.Checks), 1, [])
                A = app.Checks(key{1});
                if isfield(A, 'checks') && ~isempty(which('gbd.audit.judge'))
                    app.Checks(key{1}) = gbd.audit.judge(A, own);
                end
            end
            app.ResultVersion = app.ResultVersion + 1;
            refreshRun(app);
        end

        function s = designSeconds(app)
            % The time the architecture of the result shown took in its last run of this
            % session [s]; NaN without one.
            s = NaN;
            if ~isempty(app.Result) && isfield(app.RunSeconds, app.Result.arch)
                s = app.RunSeconds.(app.Result.arch);
            end
        end

        function S = toolInputs(app, id)
            % The inputs of tool id; [] before any.
            S = [];
            if isKey(app.ToolInputs, id)
                S = app.ToolInputs(id);
            end
        end

        function setToolInputs(app, id, S)
            if any(strcmp(id, {'cad.mounts', 'cad.partedit'})) && ~isequaln(S, toolInputs(app, id))
                leaveSteps(app);                    % the housing or a part changes
            end
            app.ToolInputs(id) = S;
            if strcmp(id, 'cad.mounts')
                noteSizes(app, app.Result);         % they are there again when this result is opened
            end
            if strcmp(id, app.Current) && isempty(toolResult(app, id))
                tellTerms(app);                     % with a result, setToolResult does it
            end
            if strcmp(id, 'cad.mounts') && ~app.Busy
                refreshRun(app);                    % the sized housing changes the mass of the design
            end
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
            if strcmp(id, app.Current)
                tellTerms(app);                     % the values of its symbols
            end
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
            % ('.csv'), name the name it suggests; '' when the user gives up. A name
            % without a folder starts the dialog in the output folder when there is one
            % (not in the working folder, which in the executable is where it started).
            name = char(name);
            if isempty(fileparts(name)) && ~isempty(app.OutputFolder) && isfolder(app.OutputFolder)
                name = fullfile(app.OutputFolder, name);
            end
            [f, folder] = app.SaveFileFcn({['*' char(ext)]}, gbd.ui.str('shell_save_title', app.Lang), name);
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

        function openTool(app, id, given)
            % Tool id opened: its page built when it is not yet, the page left hidden
            % (shown(P, false)), this one shown (shown(P, true)), its menu node selected,
            % the page title its own; the search closes. gbd:shell:tool for an unknown id.
            % given, when there is one, is what the page of a calculation opens with: its
            % inputs and a stored result (gbd.tools.CalcPage.take).
            e = toolEntry(app, id);
            closeSearch(app);
            if ~strcmp(e.id, app.Current)
                P = toolPage(app, e.id);
                if ~isempty(app.Current)
                    Q = app.Pages(app.Current);
                    Q.Root.Visible = 'off';
                    shown(Q, false);
                end
                app.Current = e.id;
                app.Recent = [{e.id}, app.Recent(~strcmp(app.Recent, e.id))];
                putIn(app, P.Root);
                P.Root.Visible = 'on';
                trimPages(app);
                shown(P, true);
            end
            selectMenuNode(app);
            refreshPageTitle(app);
            tellTerms(app);
            if nargin > 2
                take(app.Pages(e.id), given);
            end
        end

        function r = exportPage(app, kind, place)
            % The full report ('pdf') or all the data ('excel', 'csv') of the open page
            % written (gbd.tools.writePage) to place, or where the user says. The status
            % bar has the message and, beside it, the buttons that open the file and its
            % folder.
            if nargin < 3
                place = '';
            end
            r = gbd.tools.writePage(app.Pages(app.Current), app, kind, place);
            if ~isempty(r.text)
                setJobStatus(app, r.text, r.tone);
            end
            if ~isempty(r.file)
                showWritten(app, r.file);
            end
        end

        function id = currentTool(app)
            id = app.Current;
        end

        function goToInput(app, id)
            % The field of input id shown on the engine's page, opened first
            % (gbd.tools.design.EnginePage.focusField): its step opened when it is
            % locked, scrolled into view, the focus in it (in a visible window) and the
            % field and its allowed range highlighted for about three seconds; nothing for
            % an id that is no input.
            d = app.Defs(strcmp({app.Defs.id}, id));
            if isempty(d) || strcmp(d.kind, 'derived')
                return
            end
            openTool(app, 'design.engine');
            focusField(app.Pages('design.engine'), id);
        end

        function [ok, why] = printPdf(app, htmlFile, pdfFile)
            % htmlFile printed to pdfFile with PdfFcn; why '' or why it was not. While it
            % prints (up to a minute) the status bar says so, then shows again what it
            % showed before, unless a status was set during the print (a callback run
            % while the printer waits), which stays.
            before = app.StatusMessage;
            setJobStatus(app, @(lang) gbd.ui.str('shell_status_printing', lang), 'info');
            printing = app.StatusMessage;
            drawnow;
            restore = onCleanup(@() restoreStatus(app, before, printing));   % also on an error
            [ok, why] = app.PdfFcn(htmlFile, pdfFile);
        end

        function folder = outputFolder(app)
            % The output folder the report's and the script's pages share; '' for none.
            folder = app.OutputFolder;
        end

        function folders = feaFolders(app)
            % Where the FEA results are kept, {the user's own, those of the app}: '' for
            % none, that is in memory only, and '' for the app's data/fea (gbd.fea.Store).
            folders = {'', app.FeaFolder};
            if ~isempty(app.HistoryFile)
                folders{1} = fullfile(fileparts(app.HistoryFile), 'fea');
            end
        end

        function folder = chooseOutputFolder(app)
            % The output folder asked with FolderFcn; '' when the user gives up, the
            % folder then as it was.
            folder = chooseFolder(app);
        end

        function showOutputMessage(app, text, tone)
            % The message of the output pages: text in tone ('info', 'ok' or 'error'),
            % @(lang), which follows the language, or text of one language.
            if ~isa(text, 'function_handle')
                text = char(text);
            end
            setOutputMessage(app, text, toneColor(app, tone));
        end
    end

    % ================================================================ what the pages call
    methods (Hidden)
        function M = inputModel(app)
            % The parameter model the engine's page shows: the registry (Reg, a handle
            % the page only reads), the definitions (Defs), the libraries (Engines,
            % Propellers, Examples) and the architectures that read each input (ReadBy).
            M = struct('Reg', app.Reg, 'Defs', app.Defs, 'Engines', app.Engines, ...
                'Propellers', app.Propellers, 'Examples', app.Examples, 'ReadBy', app.ReadBy);
        end

        function enterInput(app, id, text)
            % A number typed in the field of input id: read in the format of the
            % language, then entered. What the field cannot take is a note under its
            % step. One that counts the numbers is kept as the dictionary text and its
            % arguments, so it follows the language; one on the format of the typed text
            % (which holds for the language it was typed in) and a message of the
            % registry are of one language and go when the language changes.
            x = gbd.ui.parseNum(text, app.Lang);
            d = app.Defs(strcmp({app.Defs.id}, id));
            k = d.step;
            typed = strtrim(text);
            app.Notes = {[], [], []};
            if isscalar(x) && isnan(x)
                app.Notes{k} = sprintf(gbd.ui.str('ui_bad_number', app.Lang), typed);
            elseif numel(x) > 1 && ~d.vector
                app.Notes{k} = @(lang) sprintf(gbd.ui.str('ui_one_number', lang), inputName(d, lang));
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

        function chooseInput(app, id, value)
            % A choice of input id in its list ('' clears it); an engine of the library
            % enters its library data with it.
            app.Notes = {[], [], []};
            if strcmp(id, 'engine_id') && ~isempty(value)
                applyLibrary(app, value);           % the engine with its own data, or none
                return
            end
            enter(app, id, value);                  % '' clears the choice
            refresh(app);
        end

        function enterInputs(app, S, source)
            % Several inputs at once (the mass allowance of the goal): the fields of S. With
            % a source text they are set with it, also where the value does not change: a
            % decision about an empty input is its source (gbd.params.decision).
            app.Notes = {[], [], []};
            for id = reshape(fieldnames(S), 1, [])
                if nargin > 2
                    app.Reg.set(id{1}, S.(id{1}), source);
                else
                    enter(app, id{1}, S.(id{1}));
                end
            end
            refresh(app);
        end

        function choosePropeller(app, value)
            % A propeller of the library chosen in its list: its data entered, and the
            % list of examples back to its prompt, as the inputs no longer hold the values
            % of an example.
            if any(app.Propellers.id == value)
                gbd.lib.applyPropeller(app.Reg, value);
                showLists(app, '', []);
                app.Notes = {[], [], []};
                refresh(app);
            end
        end

        function tf = chooseExample(app, id)
            % An example chosen in its list, entered as applyExample enters it after the
            % question on changed work (mayReplaceInputs); the prompt enters nothing.
            % tf is false when the inputs stay as they were (Vazgeç), the list then to
            % be set back by the page.
            tf = true;
            if ~isempty(id)
                tf = mayReplaceInputs(app);
                if tf
                    applyExample(app, id);
                end
            end
        end

        function enterRecommended(app, id, v)
            % A value the engine's page recommends (the flat rating of its banner)
            % entered in input id, its source "öneri" (src_recommended); nothing changes
            % when the input already holds it with that source.
            src = gbd.ui.str('src_recommended', 'tr');
            app.Notes = {[], [], []};
            if ~isUnchanged(app.Reg.value(id), v) || ~strcmp(app.Reg.source(id), src)
                app.Reg.set(id, v, src);
            end
            refresh(app);
        end

        function tf = mayReplaceInputs(app)
            % Whether an action of the user that replaces every design input
            % (an example, the inputs of a run of the history)
            % may go on: not during a run; else the question on changed work, asked
            % only when the work has changed (Kaydet, Kaydetme or Vazgeç, as New and
            % Open ask it).
            tf = ~app.Busy && resolveUnsaved(app);
        end

        function showCallbackError(app, err)
            % An error of a callback (the trace tree, the language drop-down, a page's
            % link or button): the red status line under Compute; raises nothing.
            noteRunError(app, err, 'callback');
            try
                refreshRun(app);
            catch
                showErrorStatus(app, false);
            end
        end

        function historyAction(app, kind)
            % An action of the history page on its selected row ('load', 'show',
            % 'delete'), on two ('compare') or 'clear', 'load' and 'show' after the question
            % on changed work (mayReplaceInputs), 'show' only when the run's inputs are not those the
            % window holds; an error is the red status line under Compute.
            try
                page = toolPage(app, 'design.history');
                r = selectedRun(page);
                if isempty(r) && ~any(strcmp(kind, {'clear', 'compare'}))
                    return
                end
                switch kind
                    case 'compare'                  % the older of the two against the newer
                        E = app.History(selectedRuns(page));
                        if numel(E) == 2
                            [~, order] = sort([E.time]);
                            keys = gbd.history.keys(E(order));
                            compareRuns(app, keys{:});
                        end
                    case 'clear'
                        clearHistory(app);
                    case 'load'
                        if mayReplaceInputs(app)
                            loadHistoryInputs(app, r);
                        end
                    case 'show'                     % asked only when its inputs differ
                        e = app.History(r);
                        [values, sources] = gbd.lib.ownValues(e.inputs.values, e.inputs.sources);
                        if holdsInputs(app, values, sources) || mayReplaceInputs(app)
                            showHistoryResult(app, r);
                        end
                    otherwise
                        deleteHistoryEntry(app, r);
                end
            catch err
                showCallbackError(app, err);
            end
        end

        function H = runHistory(app)
            % The entries of the history, newest first.
            H = app.History;
        end

        function keepRunResult(app, key, res, seconds)
            % The result of the run with this key, computed again by the page that compares:
            % kept for this session as compute keeps one, with its digest and its time.
            r = find(strcmp(gbd.history.keys(app.History), key), 1);
            if isempty(r)
                return                              % deleted meanwhile
            end
            if isfield(app.History(r).digest, 'box')
                res.box = app.History(r).digest.box;    % the box its record had
            end
            app.History(r).result = gbd.diff.keep(res);
            app.History(r).seconds = seconds;
            if isempty(app.History(r).digest)       % a record of an earlier version
                app.History(r).digest = digestOf(res);
                try                                 % the file does not stop the comparison
                    saveHistory(app);
                catch
                end
            end
        end

        function compareRuns(app, old, new)
            % The runs with the keys old and new compared on their page, opened first.
            P = toolPage(app, 'design.compare');
            choose(P, old, new, false);             % then its opening compares no other pair
            openTool(app, 'design.compare');
            choose(P, old, new);
        end

        function tryChange(app, check, ids, values)
            % Other thicknesses of the gear bodies on trial, from the condition check of the full check
            % (gbd.audit.criteria): the design is calculated from a copy of the inputs, with values(k) for the
            % input ids{k} (gbd.arch.gearBody; NaN leaves it to the app) and with the same teeth where they
            % allow it (trialRun). It is sized and checked as the present one was, and shown beside it on the
            % page of the comparison. The present one stays the design of the window until the user takes the
            % new one there (endTrial). A value that is out of range, values that change nothing and a missing
            % design are said, and nothing changes. Who stops the check has the comparison with what was
            % checked until then.
            [ids, changed] = deal(cellstr(ids), []);
            if app.Busy
                return
            elseif isempty(designOf(app.Result)) || resultsStale(app)
                setJobStatus(app, @(lang) gbd.ui.str('shell_trial_stale', lang), 'error');
                return
            end
            now = gbd.arch.gearBody(app.Result.R.in);
            own = gbd.arch.gearBody();
            for k = 1:numel(ids)
                d = app.Defs(strcmp({app.Defs.id}, ids{k}));
                v = values(k);
                if isnan(v)
                    v = own.(ids{k});
                elseif v < d.lo || v > d.hi
                    setJobStatus(app, @(lang) sprintf(gbd.ui.str('shell_trial_range', lang), d.(['label_' lang]), ...
                        gbd.ui.fmt(d.lo, lang), gbd.ui.fmt(d.hi, lang), gbd.ui.fmt(v, lang)), 'error');
                    return
                end
                if abs(v - now.(ids{k})) >= 5e-4    % the field holds three decimals
                    changed(end + 1) = k; %#ok<AGROW>
                end
            end
            if isempty(changed)
                setJobStatus(app, @(lang) gbd.ui.str('shell_trial_same', lang), 'info');
                return
            end
            if ~any(strcmp(gbd.history.keys(app.History), app.ShownRun))
                addHistory(app, app.Result, NaN);   % its row was deleted: it is needed to compare
            end
            [app.Trial, app.Stopped, app.Busy] = deal([], false, true);
            [app.ProgressLog, app.RunMark] = deal({});
            T = struct('old', app.ShownRun, 'new', '', 'check', check, 'ids', {ids(changed)}, 'values', values(changed), ...
                'kept', false, 'why', {{'', ''}}, 'res', [], 'sizes', [], 'before', designCheck(app), 'after', [], ...
                'mass', [NaN NaN], 'seconds', NaN, 'revision', app.Reg.revision(), 'from', []);
            T.from = presentDesign(app, T.ids);
            refreshRun(app);
            app.ProgressDialog = progressDialog(app, 'shell_trial_title');
            said = @(lang) gbd.ui.str('shell_trial_stopped', lang);
            tone = 'info';
            try
                reg = copy(app.Reg);
                for k = 1:numel(T.ids)
                    setInput(reg, T.ids{k}, T.values(k), 'kullanıcı');
                end
                started = tic;
                [res, T.why] = trialRun(app, reg);
                if res.ok
                    T.seconds = toc(started);
                    T = checkedTrial(app, T, res);
                    if ~isvalid(app)
                        return
                    end
                    addHistory(app, res, T.seconds, reg);
                    [T.new, T.res, app.ShownRun] = deal(app.ShownRun, res, T.old);
                    app.Trial = T;
                elseif ~app.Stopped
                    why = {res.message, res.message_en};
                    said = @(lang) sprintf(gbd.ui.str('shell_trial_none', lang), why{1 + strcmp(lang, 'en')});
                    tone = 'error';
                end
            catch err
                if ~isvalid(app)                    % the window was closed during the run
                    return
                end
                if ~app.Stopped
                    noteRunError(app, err, 'callback');
                    said = [];
                end
            end
            closeProgress(app);
            app.Busy = false;
            refresh(app);
            if ~isempty(app.Trial)
                compareRuns(app, T.old, T.new);
                said = @(lang) gbd.ui.str('shell_trial_ready', lang);
            end
            if ~isempty(said)
                setJobStatus(app, said, tone);
            end
        end

        function T = openTrial(app)
            % The change on trial (tryChange): old and new, the keys of the two runs in the history; ids and
            % values of the inputs; check, the condition it is for; kept, whether the new design was taken;
            % before and after, the two full checks; mass, of the two designs [kg]; res, sizes and seconds of
            % the new design and from, the old one (presentDesign). [] for none, also once the inputs or the
            % design shown are no longer those of the trial.
            T = app.Trial;
            if isempty(T)
                return
            end
            shown = {T.old, T.new};
            if ~strcmp(shown{1 + T.kept}, app.ShownRun) || T.revision ~= app.Reg.revision()
                T = [];
            end
        end

        function endTrial(app, take)
            % The answer to a change on trial. With take its inputs are entered and its design is shown on every
            % page, with its check; the trial stays open as long as nothing else changes, so that the old
            % design is one click away. Without take all is as it was before. The history has both designs.
            T = openTrial(app);
            if app.Busy || isempty(T) || take && T.kept
                return
            end
            if take
                app.Trial = takeTrial(app, T);
                said = 'shell_trial_kept';
            else
                app.Trial = [];
                said = 'shell_trial_back';
                if T.kept
                    putBack(app, T);
                    said = 'shell_trial_returned';
                end
            end
            refresh(app);
            C = builtPage(app, 'design.compare');
            if ~isempty(C)
                designChanged(C);                   % the question goes, or turns into the way back
            end
            if ~take
                openTool(app, 'design.audit');
            end
            setJobStatus(app, @(lang) gbd.ui.str(said, lang), 'info');
        end

        function [a, b] = runsAroundResult(app)
            % The run before the one whose result is shown, and that one; [] when the history
            % does not hold them or the window has no page that compares.
            [a, b] = deal([]);
            r = find(strcmp(gbd.history.keys(app.History), app.ShownRun), 1);
            if isempty(r) || r == numel(app.History) || ~any(strcmp({app.Tools.id}, 'design.compare'))
                return
            end
            [a, b] = deal(app.History(r + 1), app.History(r));
        end

        function outputAction(app, kind)
            % A button of the output pages ('script', 'report', 'pdf' or 'figures'):
            % what cannot be written is said in red in the message of the outputs, never
            % in a dialog; the reason follows the language, a message of the system (a
            % folder that takes no files) goes when the language changes.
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

        function pageCallback(app, fcn)
            % A callback of a page of the design result (a step chosen in the trace
            % tree): fcn run; its error is the red status line under Compute, not an
            % error of the callback, until this or another callback goes through.
            try
                fcn();
                clearCallbackError(app);
            catch err
                showCallbackError(app, err);
            end
        end
    end

    % ================================================================ the pages' components
    methods
        function h = get.StepPanels(app)
            h = toolPage(app, 'design.engine').StepPanels;
        end

        function h = get.StepStatus(app)
            h = toolPage(app, 'design.engine').StepStatus;
        end

        function h = get.MessageLabels(app)
            h = toolPage(app, 'design.engine').MessageLabels;
        end

        function h = get.ConflictViews(app)
            h = toolPage(app, 'design.engine').ConflictViews;
        end

        function h = get.Fields(app)
            h = toolPage(app, 'design.engine').Fields;
        end

        function h = get.Units(app)
            h = toolPage(app, 'design.engine').Units;
        end

        function h = get.Ranges(app)
            h = toolPage(app, 'design.engine').Ranges;
        end

        function h = get.PropellerDropDown(app)
            h = toolPage(app, 'design.engine').PropellerDropDown;
        end

        function h = get.ExampleDropDown(app)
            h = toolPage(app, 'design.engine').ExampleDropDown;
        end

        function h = get.StatusLabel(app)
            h = toolPage(app, 'design.engine').StatusLabel;
        end

        function h = get.ComputeButton(app)
            h = toolPage(app, 'design.engine').ComputeButton;
        end

        function h = get.LoadExampleDropDown(app)
            h = toolPage(app, 'design.engine').LoadExampleDropDown;
        end

        function h = get.ClearAllButton(app)
            h = toolPage(app, 'design.engine').ClearAllButton;
        end

        function id = get.Highlighted(app)
            id = toolPage(app, 'design.engine').Highlighted;
        end

        function v = get.ArchView(app)
            v = toolPage(app, 'design.arch').ArchView;
        end

        function h = get.ArchitectureTable(app)
            h = toolPage(app, 'design.arch').ArchitectureTable;
        end

        function h = get.ArchitectureDetail(app)
            h = toolPage(app, 'design.arch').ArchitectureDetail;
        end

        function h = get.ResultCard(app)
            h = toolPage(app, 'design.result').ResultCard;
        end

        function h = get.SummaryTable(app)
            h = toolPage(app, 'design.result').SummaryTable;
        end

        function h = get.ViewAxes(app)
            h = toolPage(app, 'design.view').ViewAxes;
        end

        function h = get.ViewCaption(app)
            h = toolPage(app, 'design.view').ViewCaption;
        end

        function h = get.ViewHint(app)
            h = toolPage(app, 'design.view').ViewHint;
        end

        function h = get.ViewResetButton(app)
            h = toolPage(app, 'design.view').ViewResetButton;
        end

        function h = get.TraceTree(app)
            h = toolPage(app, 'design.trace').TraceTree;
        end

        function h = get.TraceDetail(app)
            P = toolPage(app, 'design.trace');
            settle(P);                          % (its formula waits until the page is opened)
            h = P.TraceDetail;
        end

        function h = get.HistoryTable(app)
            h = toolPage(app, 'design.history').HistoryTable;
        end

        function h = get.HistoryLoadButton(app)
            h = toolPage(app, 'design.history').HistoryLoadButton;
        end

        function h = get.HistoryShowButton(app)
            h = toolPage(app, 'design.history').HistoryShowButton;
        end

        function h = get.HistoryDeleteButton(app)
            h = toolPage(app, 'design.history').HistoryDeleteButton;
        end

        function h = get.HistoryClearButton(app)
            h = toolPage(app, 'design.history').HistoryClearButton;
        end

        function h = get.OutputFolderField(app)
            h = toolPage(app, 'reports.report').FolderField;
        end

        function h = get.OutputFolderButton(app)
            h = toolPage(app, 'reports.report').FolderButton;
        end

        function h = get.ReportButton(app)
            h = toolPage(app, 'reports.report').Buttons.report;
        end

        function h = get.FiguresButton(app)
            h = toolPage(app, 'reports.report').Buttons.figures;
        end

        function h = get.OutputStatus(app)
            h = toolPage(app, 'reports.report').Status;
        end

        function h = get.ScriptFolderField(app)
            h = toolPage(app, 'reports.script').FolderField;
        end

        function h = get.ScriptFolderButton(app)
            h = toolPage(app, 'reports.script').FolderButton;
        end

        function h = get.ScriptButton(app)
            h = toolPage(app, 'reports.script').Buttons.script;
        end

        function h = get.ScriptStatus(app)
            h = toolPage(app, 'reports.script').Status;
        end
    end

    % ================================================================ mouse of the 3-D view
    methods (Hidden)
        function viewPress(app, pos, kind)
            % The mouse handlers of the 3-D view, as the figure calls them, passed to its
            % page (gbd.tools.design.ViewPage), which acts only while its tool is open;
            % nothing before the page is built.
            P = builtPage(app, 'design.view');
            if ~isempty(P)
                P.viewPress(pos, kind);
            end
        end

        function viewMove(app, pos)
            P = builtPage(app, 'design.view');
            if ~isempty(P)
                P.viewMove(pos);
            end
        end

        function viewRelease(app, pos)
            P = builtPage(app, 'design.view');
            if ~isempty(P)
                P.viewRelease(pos);
            end
        end

        function viewScroll(app, pos, count)
            P = builtPage(app, 'design.view');
            if ~isempty(P)
                P.viewScroll(pos, count);
            end
        end
    end

    % ================================================================ building
    methods (Access = private)
        function createComponents(app)
            % The shell: the title bar, the menu column beside the content area, the
            % status bar. The pages come later, each in its panel (toolPage).
            fig = uifigure('Visible', 'off', 'Color', app.BG, 'Position', windowPosition());
            fig.CloseRequestFcn = @(~, ~) onCloseRequest(app);   % the question on changed work
            pages = app.Pages;
            fig.DeleteFcn = @(~, ~) deleteOutside(pages);        % the app may be gone by then
            fig.WindowKeyPressFcn = @(~, e) onKey(app, e);
            % the mouse of the 3-D view: its page acts on it only (viewPress)
            fig.WindowButtonDownFcn = @(f, ~) viewPress(app, f.CurrentPoint, f.SelectionType);
            fig.WindowButtonUpFcn = @(f, ~) viewRelease(app, f.CurrentPoint);
            fig.WindowScrollWheelFcn = @(f, e) viewScroll(app, f.CurrentPoint, e.VerticalScrollCount);
            app.UIFigure = fig;
            bindText(app, fig, 'Name', 'ui_title');
            main = uigridlayout(fig, [3 1], 'RowHeight', {56, '1x', 24}, 'Padding', [0 0 0 0], ...
                'RowSpacing', 0, 'BackgroundColor', app.BG);

            % ---- title bar: the menu button, the HTML header, the search, About, the language
            top = uigridlayout(main, [1 5], 'ColumnWidth', {52, '1x', 150, 112, 140}, 'Padding', [0 0 0 0], ...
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
            box = uigridlayout(top, [1 1], 'Padding', [0 14 6 14], 'BackgroundColor', app.HEAD);
            app.AboutButton = uibutton(box, 'FontColor', app.WHITE, ...
                'BackgroundColor', [0.180 0.310 0.471], 'ButtonPushedFcn', @(~, ~) onAbout(app));
            bindText(app, app.AboutButton, 'Text', 'project_about_button');
            bindText(app, app.AboutButton, 'Tooltip', 'project_about_button_tip');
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
            head = uigridlayout(content, [1 5], 'ColumnWidth', {'1x', 72, 104, 58, 52}, 'RowHeight', {'fit'}, ...
                'Padding', [16 8 16 8], 'ColumnSpacing', 6, 'BackgroundColor', app.WHITE);
            app.PageTitle = uilabel(head, 'Text', '', 'Interpreter', 'html', 'WordWrap', 'on', ...
                'FontSize', 12.5, 'FontColor', app.INK);
            box = uigridlayout(head, [1 1], 'RowHeight', {28}, 'Padding', [0 4 0 4], 'BackgroundColor', app.WHITE);
            app.TermsButton = uibutton(box, 'ButtonPushedFcn', @(~, ~) shortcut(app, 'f1'));
            bindText(app, app.TermsButton, 'Text', 'terms_button');
            bindText(app, app.TermsButton, 'Tooltip', 'terms_button_tip');
            for kind = {'pdf', 'excel', 'csv'}      % what the open page shows, written
                box = uigridlayout(head, [1 1], 'RowHeight', {28}, 'Padding', [0 4 0 4], 'BackgroundColor', app.WHITE);
                app.ExportButtons.(kind{1}) = uibutton(box, 'Enable', 'off', ...
                    'ButtonPushedFcn', @(~, ~) exportPage(app, kind{1}));
                bindText(app, app.ExportButtons.(kind{1}), 'Text', ['page_export_' kind{1}]);
            end
            app.PageArea = uigridlayout(content, [1 1], 'Padding', [0 0 0 0], 'BackgroundColor', app.BG);

            % ---- status bar: the state of the job, then the slots other tools add
            status = uigridlayout(main, [1 1], 'ColumnWidth', {'1x'}, 'Padding', [12 2 12 2], ...
                'ColumnSpacing', 14, 'BackgroundColor', app.STATUS_BG);
            app.StatusBar = uilabel(status, 'Text', '', 'FontSize', 12, 'FontColor', app.MUTED);
            applyTexts(app);
            refreshMenu(app);
            refreshStatus(app);
        end

        function buildMenu(app, side)
            % The menu: a node per group of the catalog that has tools, in the order of
            % GROUPS, under it a node per tool; NodeData the id of either. Expanded.
            app.Menu = place(uitree(side, 'FontSize', 13, ...
                'SelectionChangedFcn', @(~, e) onMenuSelected(app, e), ...
                'NodeCollapsedFcn', @(~, e) onGroupToggled(app, e.Node, true), ...
                'NodeExpandedFcn', @(~, e) onGroupToggled(app, e.Node, false)), 2, 1);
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

        function P = builtPage(app, id)
            % The page of tool id when it is built; [] when it is not (none is built).
            P = [];
            if isKey(app.Pages, id)
                P = app.Pages(id);
            end
        end

        function P = newPage(app, e)
            % The page of the catalog entry e, built and entered in Pages, still without what
            % the window holds.
            panel = uipanel(app.PageArea, 'BorderType', 'none', 'Visible', 'off', ...
                'BackgroundColor', app.BG);
            putIn(app, panel);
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
            app.Recent{end + 1} = e.id;
            addlistener(P, 'ExportsChanged', @(~, ~) refreshExports(app));
        end

        function fillPage(app, id)
            % A page of PAGES or RESULT_PAGES just built shows what the window holds now.
            switch id
                case app.RESULT_PAGES
                    if ~isempty(app.Result)
                        P = app.Pages(id);
                        if strcmp(id, 'design.result')
                            drawnow;                % its card is as high as its width asks
                        end
                        render(P, app.Result, resultsStale(app));
                        designChanged(P);
                    end
                case 'design.engine'
                    refresh(app);
                case 'design.history'
                    refreshHistory(app, false);
                case {'reports.report', 'reports.script'}
                    showFolder(app.Pages(id), app.OutputFolder);
                    refreshOutputMessage(app);
                    refreshOutputButtons(app);
                case 'reports.excel'
                    refreshOutputMessage(app);
            end
        end

        function putIn(app, panel)
            % The panel of a page in the one cell of the content area.
            if isempty(panel.Parent)
                panel.Parent = app.PageArea;
            end
            place(panel, 1, 1);
            app.PageArea.RowHeight = {'1x'};    % the grid grew a row for the panel
            app.PageArea.ColumnWidth = {'1x'};
        end

        function trimPages(app)
            % The window holds the open page and those opened before it while they have
            % KEEP_PARTS components together; the panels of the others are taken out of it.
            n = 0;
            for id = app.Recent
                P = app.Pages(id{1});
                if isempty(P.Root.Parent)
                    continue
                end
                n = n + numel(findall(P.Root));
                if n > app.KEEP_PARTS && ~strcmp(id{1}, app.Current)
                    P.Root.Parent = [];
                    takenOut(P);
                end
            end
        end

        function readyToShow(app)
            % The page a run from the engine's page opens, built before its result is shown,
            % so that a result it cannot show is not taken (showResult); the window is laid
            % out first, so the page has the size of the window. The other pages of the
            % result (RESULT_PAGES) are built when they are opened.
            if strcmp(app.Current, app.START_TOOL) && ~isKey(app.Pages, 'design.result')
                newPage(app, toolEntry(app, 'design.result'));
                drawnow;
                trimPages(app);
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

        function tellTerms(app)
            % The open page and the symbols it defines, for the explanations of the words
            % (gbd.tools.TermHelp): those of a calculator with the values of its result, on the
            % pages of the design those of its inputs. An error of it is kept as LastError and
            % stops nothing: the page works without its explanations.
            if isempty(app.Terms) || isempty(app.Current)
                return
            end
            try
                P = app.Pages(app.Current);
                S = [];
                if isa(P, 'gbd.tools.CalcPage')
                    S = gbd.terms.symbolsOf(app.Current, P.Spec, P.In, toolResult(app, app.Current), app.Lang);
                elseif startsWith(app.Current, 'design.')
                    S = gbd.terms.symbolsOf(app.Current, app.Defs, [], [], app.Lang);
                end
                setPage(app.Terms, app.Current, S);
            catch err
                app.LastError = err;
            end
        end

        function refreshPageTitle(app)
            % The title of the open tool, with the stale mark, and its summary; and what
            % the page can write (refreshExports).
            refreshExports(app);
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

        function refreshExports(app)
            % The buttons of the open page's report and data: on when it has something to
            % write, their tooltips then saying what they write, else why not.
            if ~isfield(app.ExportButtons, 'csv') || isempty(app.Current)
                return
            end
            why = exportWhy(app.Pages(app.Current));
            for kind = {'pdf', 'excel', 'csv'}
                key = why;
                if isempty(why)
                    key = ['page_export_tip_' kind{1}];
                end
                setIf(app.ExportButtons.(kind{1}), 'Enable', onOff(isempty(why)));
                setIf(app.ExportButtons.(kind{1}), 'Tooltip', gbd.ui.str(key, app.Lang));
            end
            if ~isempty(app.WrittenFile) && ~strcmp(app.StatusSlots.written.Text, gbd.ui.str('page_export_open', app.Lang))
                showWritten(app, app.WrittenFile);  % after a language switch
            end
        end

        function showWritten(app, file)
            % The two slots of the status bar that open the file written last and its folder.
            app.WrittenFile = file;
            if ~isfield(app.StatusSlots, 'written')
                addStatusSlot(app, 'written', 'Action', @() app.OpenFcn(app.WrittenFile));
                addStatusSlot(app, 'writtenFolder', 'Action', @() app.OpenFcn(folderOf(app.WrittenFile)));
            end
            lang = app.Lang;
            setStatusSlot(app, 'written', gbd.ui.str('page_export_open', lang), 'info', ...
                sprintf(gbd.ui.str('page_export_open_tip', lang), file));
            setStatusSlot(app, 'writtenFolder', gbd.ui.str('page_export_folder', lang), 'info', ...
                sprintf(gbd.ui.str('page_export_folder_tip', lang), folderOf(file)));
        end

        function selectMenuNode(app)
            % The node of the open tool selected in the menu, and in sight: a page opened by
            % the search or a link may stand below the part of the menu that shows.
            if ~isempty(app.Current)
                node = app.MenuNodes(app.Current);
                if ~isequal(app.Menu.SelectedNodes, node)
                    app.Menu.SelectedNodes = node;
                    scroll(app.Menu, node);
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
            % A key of the window: Ctrl with a letter, Esc, Enter or F1, to the shortcuts.
            mods = cellstr(event.Modifier);
            if isequal(mods, {'control'})
                keys = ['ctrl+' lower(char(event.Key))];
            elseif isempty(event.Modifier) && any(strcmp(event.Key, {'escape', 'return', 'f1'}))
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
            % The menu again, as the user left it; no line of the search's list chosen,
            % so an Enter typed later elsewhere (where the window gets the key) opens
            % nothing.
            if app.SearchOpen
                app.SearchOpen = false;
                app.SearchField.Value = '';
                app.SearchList.Value = {};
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

        function restoreStatus(app, message, shown)
            % The status bar back to message (a StatusMessage), in a window still open,
            % while it still shows the message shown; a newer one stays.
            if isvalid(app) && isequal(app.StatusMessage, shown)
                app.StatusMessage = message;
                refreshStatus(app);
            end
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

    % ================================================================ project, settings, recovery
    methods (Access = private)
        function P = projectData(app)
            % The project of the window (gbd.project.encode): every input of the design
            % with its value ([] for one not given) and source, and the origin and choice
            % of the engine's own data, the inputs of each tool the context holds, the
            % language and the open tool.
            inputs = gbd.project.inputsOf(app.Reg);
            tools = containers.Map('KeyType', 'char', 'ValueType', 'any');
            for id = reshape(keys(app.ToolInputs), 1, [])
                S = app.ToolInputs(id{1});
                if isstruct(S) && isscalar(S)
                    tools(id{1}) = struct('inputs', S);
                end
            end
            P = struct('schema', 'rgbproj', 'version', 2, 'units', 'SI-mm', 'language', app.Lang, ...
                'design', struct('inputs', inputs), 'tools', tools, 'ui', struct('lastTool', app.Current));
            if ~isempty(fieldnames(app.Limits))
                P.design.limits = app.Limits;
            end
            choice = fieldOf(app.Result, 'choice');
            if ~isempty(choice) && ~resultsStale(app)
                P.design.choice = choice;
            end
            if ~resultsStale(app)
                P.design.settled = gbd.size.written(app.Result);    % [] without a settled design: left out
            end
        end

        function text = workText(app)
            % The canonical text of the work: the project without its language and last
            % tool, which are a view of the work, and without what the app settled itself.
            % A calculator whose inputs are its defaults holds no work: a Reset to the
            % values it already had changes nothing.
            P = projectData(app);
            P.language = 'tr';
            P.ui.lastTool = '';
            P.design.settled = [];
            for id = reshape(keys(P.tools), 1, [])
                e = app.Tools(strcmp({app.Tools.id}, id{1}));
                if ~isempty(e) && ~isempty(e.calc) && atDefaults(e, P.tools(id{1}).inputs)
                    remove(P.tools, id{1});
                end
            end
            text = gbd.project.encode(P);
        end

        function tf = resolveUnsaved(app)
            % Whether an action that drops the work may go on: yes when the work has not
            % changed; else the question: Kaydet (yes once saved; no when the file
            % dialog is given up or the file cannot be written), Kaydetme (yes) or
            % Vazgeç (no). Work that cannot be read is asked about as changed work, and a
            % save that throws is one not written; either error is kept as LastError,
            % so Kaydetme always lets the action go on.
            tf = true;
            try
                changed = projectChanged(app);
            catch err
                app.LastError = err;
                changed = true;
            end
            if ~changed
                return
            end
            lang = app.Lang;
            k = askChoice(app, gbd.ui.str('project_question', lang), gbd.ui.str('project_question_title', lang), ...
                {gbd.ui.str('project_choice_save', lang), gbd.ui.str('project_choice_discard', lang), ...
                gbd.ui.str('project_choice_cancel', lang)});
            switch k
                case 1
                    try
                        tf = ~isempty(saveProject(app));
                    catch err
                        reportError(app, err);      % LastError, the status bar red
                        tf = false;
                    end
                case 2
                    tf = true;
                otherwise
                    tf = false;
            end
        end

        function k = askChoice(app, text, title, options)
            % The number of the option chosen: ChoiceFcn(text, options), or uiconfirm in
            % a visible window; a hidden window, which cannot ask, takes the last option.
            n = numel(options);
            if ~isempty(app.ChoiceFcn)
                k = app.ChoiceFcn(text, options);
            elseif strcmp(app.UIFigure.Visible, 'on')
                answer = uiconfirm(app.UIFigure, text, title, 'Options', options, ...
                    'DefaultOption', 1, 'CancelOption', n, 'Icon', 'warning');
                k = find(strcmp(options, answer), 1);
            else
                k = n;
            end
            if isempty(k) || ~isnumeric(k) || ~isscalar(k) || k < 1 || k > n
                k = n;
            end
        end

        function [notes, failed] = applyProject(app, P, notes)
            % The project P in the window: the parameter model emptied and the inputs of
            % P entered with their sources; each tool's inputs in the context and the
            % result of each calculator computed (compute), the pages built given their
            % inputs (setInputs); the design computed again when it can be; the last
            % tool of P opened. notes gains a note for each input, tool or value left
            % out; failed is true when the design was computed and the run failed.
            resetInputs(app);
            values = struct();
            sources = struct();
            inputs = P.design.inputs;
            for id = reshape(fieldnames(inputs), 1, [])
                d = app.Defs(strcmp({app.Defs.id}, id{1}));
                if isempty(d) || strcmp(d.kind, 'derived')
                    notes = addNote(notes, 'project_note_input', plainName(id{1}));
                    continue
                end
                values.(id{1}) = inputs.(id{1}).value;
                sources.(id{1}) = inputs.(id{1}).source;
            end
            [values, sources, own] = gbd.lib.ownValues(values, sources);   % an earlier version
            [~, width] = gbd.lib.earlierWidth(values);
            notes = [reshape(notes, 1, []), width];
            refused = restoreInputs(app, values, sources);
            if ~isempty(own)
                app.Notes{2} = ownNote(own);
                notes(end + 1) = struct('code', 'own_data', ...
                    'msg_tr', sprintf(gbd.ui.str('input_note_own_status', 'tr'), numel(own)), ...
                    'msg_en', sprintf(gbd.ui.str('input_note_own_status', 'en'), numel(own)));
            end
            for id = refused
                d = app.Defs(strcmp({app.Defs.id}, id{1}));
                notes = addLabelNote(notes, 'project_note_value', d.label_tr, d.label_en);
            end
            notes = [notes, gbd.project.originNotes(inputs, app.Reg)];
            refresh(app);
            app.Limits = gbd.audit.limits(P);
            % the tools: their inputs and results in the context, then the pages
            clearToolInputs(app);
            for id = reshape(keys(P.tools), 1, [])
                e = app.Tools(strcmp({app.Tools.id}, id{1}));
                if isempty(e)
                    notes = addNote(notes, 'project_note_tool', plainName(id{1}));
                    continue
                end
                S = P.tools(id{1}).inputs;
                if isempty(e.calc)                  % a page of its own reads them: only
                    [S, notes] = toolValues(e, S, notes);  % what a project file holds
                    app.ToolInputs(e.id) = S;
                    continue
                end
                [in, notes] = calcInputs(e, S, notes);
                app.ToolInputs(e.id) = in;
                try
                    out = e.compute(in);
                    gbd.calc.validateOut(out, e.calc());
                    app.ToolResults(e.id) = out;
                catch err
                    app.LastError = err;            % for the error report
                    note = struct('code', 'compute', ...
                        'msg_tr', sprintf(gbd.ui.str('project_note_compute', 'tr'), e.title_tr), ...
                        'msg_en', sprintf(gbd.ui.str('project_note_compute', 'en'), e.title_en));
                    notes = [notes, note]; %#ok<AGROW> one per tool that fails
                end
            end
            for id = reshape(keys(app.Pages), 1, [])
                page = app.Pages(id{1});
                if ismethod(page, 'setInputs')
                    setInputs(page, toolInputs(app, id{1}));
                end
            end
            % the design, computed again when it can be
            failed = false;
            if isempty(app.Reg.conflicts()) && all(arrayfun(@(k) app.Reg.stepComplete(k), 1:3))
                [choice, written] = deal([]);
                if isfield(P.design, 'choice')
                    choice = P.design.choice;       % the design saved: built again, not searched
                end
                if isfield(P.design, 'settled')
                    written = P.design.settled;     % with the shafts and materials it had
                end
                runDesign(app, choice, false, false, written);
                failed = isempty(app.Result) || ~app.Result.ok;
            end
            last = P.ui.lastTool;
            if ~isempty(last) && any(strcmp(last, {app.Tools.id}))
                openTool(app, last);
            end
        end

        function projectStatus(app, key, name, notes, failed)
            % The status bar after a project came in: the text key with the name of the
            % file, the failure of its run, its notes; red when the run failed.
            tone = 'info';
            if failed
                tone = 'error';
            end
            setJobStatus(app, @(lang) projectMessage(key, name, notes, failed, lang), tone);
        end

        function clearToolInputs(app)
            % No tool inputs or results in the context (the tool pages built keep
            % theirs until setInputs).
            app.ToolInputs = containers.Map('KeyType', 'char', 'ValueType', 'any');
            app.ToolResults = containers.Map('KeyType', 'char', 'ValueType', 'any');
            clear(app.Steps);
            for id = reshape(keys(app.Pages), 1, [])
                page = app.Pages(id{1});
                if ismethod(page, 'setInputs')
                    setInputs(page, []);
                end
            end
        end

        function file = askProjectFile(app)
            % The file to save the project to as the file dialog gave it (askSaveFile;
            % writeProject completes its name); '' when given up. The dialog starts at
            % the project's own file, else in the output folder (askSaveFile).
            name = gbd.ui.str('project_save_name', app.Lang);
            if ~isempty(app.ProjectPath)
                name = app.ProjectPath;
            end
            file = askSaveFile(app, app.PROJECT_EXT, name);
        end

        function file = writeProject(app, file, confirmed)
            % The project written to file, its name completed to .rgbproj.json; a file
            % of that name that is none of confirmed (the name the file dialog confirmed,
            % the project's own file) is replaced only after the question. '' when it is
            % not to be replaced or cannot be written (the status bar says why).
            file = projectName(char(file), app.PROJECT_EXT);
            if isfile(file) && ~any(samePath(file, confirmed)) && ~askReplace(app, file)
                file = '';
                return
            end
            [~, name, ext] = fileparts(file);
            shown = [name ext];
            try
                gbd.project.write(file, projectData(app));
            catch err
                setJobStatus(app, @(lang) sprintf(gbd.ui.str('project_status_save_failed', lang), ...
                    writeFailure(err, file, lang)), 'error');
                file = '';
                return
            end
            app.ProjectPath = file;
            app.SavedWork = workText(app);
            deleteRecovery(app);
            setJobStatus(app, @(lang) sprintf(gbd.ui.str('project_status_saved', lang), shown), 'ok');
            refreshProjectPage(app);
        end

        function tf = askReplace(app, file)
            % Whether the project may be written in the place of file, which exists.
            [~, name, ext] = fileparts(file);
            lang = app.Lang;
            k = askChoice(app, sprintf(gbd.ui.str('project_replace_question', lang), [name ext]), ...
                gbd.ui.str('project_replace_title', lang), ...
                {gbd.ui.str('project_choice_replace', lang), gbd.ui.str('project_choice_cancel', lang)});
            tf = k == 1;
        end

        function deleteRecovery(app)
            % The window's own recovery copy deleted (saved or given up work), never
            % another window's; never raises.
            app.RecoveryWork = '';
            if isempty(app.RecoveryFile)
                return
            end
            try
                if isfile(app.RecoveryFile)
                    delete(app.RecoveryFile);
                end
            catch
            end
        end

        function offerRecovery(app)
            % The recovery copies whose owner process is no longer running, newest
            % first, each with the question: Kurtar opens it as unsaved, changed work,
            % written at once as this window's own copy, then the old copy is deleted
            % (the others stay for the next start); Sil deletes it; Sonra leaves it.
            copies = orphanCopies(app.RecoveryFolder, app.RECOVERY_NAME, app.RecoveryFile);
            lang = app.Lang;
            for c = reshape(copies, 1, [])
                question = [gbd.ui.str('project_recovery_question', lang) ' ' ...
                    sprintf(gbd.ui.str('project_recovery_time', lang), c.time)];
                k = askChoice(app, question, gbd.ui.str('project_recovery_title', lang), ...
                    {gbd.ui.str('project_choice_recover', lang), gbd.ui.str('project_choice_delete', lang), ...
                    gbd.ui.str('project_choice_later', lang)});
                if k == 2
                    try
                        delete(c.file);
                    catch
                    end
                elseif k == 1
                    try
                        [P, notes] = gbd.project.read(c.file, lang);
                    catch err
                        why = readFailure(c.file, err);    % the copy stays
                        setJobStatus(app, @(l) sprintf(gbd.ui.str('project_status_open_failed', l), why.(l)), ...
                            'error');
                        continue
                    end
                    [notes, failed] = applyProject(app, P, notes);
                    try
                        writeRecoveryNow(app);          % the work safe in this window's copy
                        delete(c.file);                 % before the old one goes
                    catch
                    end
                    projectStatus(app, 'project_status_recovered', '', notes, failed);
                    refreshProjectPage(app);
                    return
                end
            end
        end

        function onRecoveryTimer(app)
            % The timer of the recovery copy; a copy that cannot be written is said in
            % the status bar.
            if ~isvalid(app) || app.Busy
                return
            end
            try
                writeRecoveryNow(app);
            catch err
                folder = app.RecoveryFolder;
                setJobStatus(app, @(lang) sprintf(gbd.ui.str('project_status_recovery_failed', lang), ...
                    writeFailure(err, folder, lang)), 'error');
            end
        end

        function applySettings(app, S)
            % The settings S (gbd.io.readSettings): the position of the window, the menu
            % and its collapsed groups, and the last tool opened (the start tool when it
            % is no tool of the window or its page cannot be built).
            if ~isempty(S.windowPosition)
                app.UIFigure.Position = S.windowPosition;
            end
            app.NormalPosition = app.UIFigure.Position;
            if S.windowMaximized
                app.UIFigure.WindowState = 'maximized';
            end
            app.MenuOpen = ~S.menuCollapsed;
            layoutMenu(app);
            groups = intersect(S.collapsedGroups, app.GROUPS, 'stable');
            groups = groups(isKey(app.MenuNodes, groups));
            for g = groups
                collapse(app.MenuNodes(g{1}));
            end
            app.CollapsedGroups = reshape(groups, 1, []);
            tool = app.START_TOOL;
            if any(strcmp(S.lastTool, {app.Tools.id}))
                tool = S.lastTool;
            end
            try
                openTool(app, tool);
            catch
                openTool(app, app.START_TOOL);
            end
        end

        function S = currentSettings(app)
            % The settings of the window now, as gbd.io.writeSettings writes them: a
            % maximised window keeps that state and, as its position, the normal one it
            % opened with (the position of the maximised window is the screen's).
            maximized = strcmp(char(app.UIFigure.WindowState), 'maximized');
            position = app.UIFigure.Position;
            if maximized && ~isempty(app.NormalPosition)
                position = app.NormalPosition;
            end
            S = struct('lastTool', app.Current, 'menuCollapsed', ~app.MenuOpen, ...
                'collapsedGroups', {app.CollapsedGroups}, 'windowPosition', position, ...
                'windowMaximized', maximized);
        end

        function onGroupToggled(app, node, collapsed)
            % A group of the menu collapsed or expanded by the user: kept for the settings.
            id = node.NodeData;
            if ~any(strcmp(id, app.GROUPS))
                return
            end
            groups = setdiff(app.CollapsedGroups, {id}, 'stable');
            if collapsed
                groups{end + 1} = id;
            end
            app.CollapsedGroups = reshape(groups, 1, []);
        end

        function refreshProjectPage(app)
            % The project page, when it is built, shows the file and state of the project.
            P = builtPage(app, 'reports.project');
            if ~isempty(P)
                showState(P);
            end
        end

        function onCloseRequest(app)
            % The close button of the window's title bar (requestClose); an error is the
            % red status bar and the window stays.
            try
                requestClose(app);
            catch err
                if isvalid(app)
                    reportError(app, err);
                end
            end
        end

        function onAbout(app)
            % "Hakkında" of the title bar; an error is the red status bar.
            try
                aboutDialog(app);
            catch err
                reportError(app, err);
            end
        end
    end

    % ================================================================ inputs
    methods (Access = private)
        function takeValue(app, id, v)
            % Input id takes v, as a user would enter it: no derived value, no input of a
            % step that is still closed.
            if app.Reg.isDerived(id)                % gbd:params:unknown for an unknown id
                app.Reg.set(id, v);                 % gbd:params:derived names the inputs
            end
            k = app.stepOf(id);
            if ~app.isStepOpen(k)
                error('gbd:app:locked', 'Step %d is closed until step %d is complete (%s).', ...
                    k, k - 1, id);
            end
            enter(app, id, v);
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
            if isempty(between) || ~any(x < d.lo | x > d.hi) || ~all(isfinite(x))
                return                      % an infinite reading has no digits to show
            end
            read = strjoin(arrayfun(@(v) strrep(gbd.ui.fmt(v, app.Lang, 'Significant', 15), group, ''), ...
                x, 'UniformOutput', false), ' ');
            example = '';
            if isscalar(between) && ~contains(typed, decimal)
                example = [' (' strrep(typed, group, decimal) ')'];
            end
            note = sprintf(gbd.ui.str('ui_group_read', app.Lang), typed, read, example);
        end

        function k = stepOf(app, id)
            k = app.Defs(strcmp({app.Defs.id}, id)).step;
        end

        function tf = isStepOpen(app, k)
            tf = all(arrayfun(@(j) app.Reg.stepComplete(j), 1:k - 1));
        end

        function refresh(app)
            % Every view of the inputs from the registry (the engine's page, when it is
            % built: refreshInputs), then the run controls.
            P = builtPage(app, 'design.engine');
            if ~isempty(P)
                refreshInputs(P, app.Notes);
            end
            refreshRun(app);
        end

        function showLists(app, example, propeller)
            % The lists of examples and propellers of the engine's page set to an id
            % ('' for their prompt; [] leaves a list as it is).
            P = builtPage(app, 'design.engine');
            if ~isempty(P)
                setLists(P, example, propeller);
            end
        end

        function resetInputs(app)
            % Every input as in a fresh window, its source too; no result shown, no note,
            % no highlight, no error, the status bar "Hazır" again; the history stays.
            dropResult(app);
            app.Limits = struct();
            app.Tried = struct('of', '', 'list', []);
            app.RunError = '';
            app.RunErrorKind = '';
            app.OutputMessage = [];
            refreshOutputMessage(app);
            setJobStatus(app, @(lang) gbd.ui.str('shell_status_ready', lang), 'info');
            P = builtPage(app, 'design.engine');
            if ~isempty(P)
                inputsReset(P);                     % no highlight, no step opened
            end
            restoreInputs(app, struct(), struct());
            showLists(app, '', '');
            app.Notes = {[], [], []};
        end

        function refused = restoreInputs(app, values, sources)
            % Every input to its value and source in values and sources (an input they
            % lack, or a value the definitions no longer take, to that of a fresh window),
            % set only when it differs, so unchanged inputs keep a result current.
            % refused: the ids of the values the definitions did not take.
            refused = {};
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
                    refused{end + 1} = d.id; %#ok<AGROW>
                end
            end
        end

        function tf = holdsInputs(app, values, sources)
            % Whether the inputs are already those restoreInputs would set from values
            % and sources (an input they lack at that of a fresh window), so that
            % restoring them changes nothing.
            tf = true;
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
                if ~(isequaln(app.Reg.value(d.id), v) && strcmp(app.Reg.source(d.id), src))
                    tf = false;
                    return
                end
            end
        end

        function tf = confirmed(app, messageId, yesId)
            % The user agrees (ConfirmFcn, uiconfirm by default) to the action of the
            % dictionary text messageId, whose button is the text yesId.
            tf = confirmAction(app, gbd.ui.str(messageId, app.Lang), gbd.ui.str(yesId, app.Lang));
        end
    end

    % ================================================================ run and results
    methods (Access = private)
        function refreshRun(app)
            % Compute and the reset buttons, the status under them, the stale marks of the
            % menu and the page title, the outputs, the badge of the title bar and the
            % actions of the history; the pages told when the design result arrived, went
            % or went stale.
            ready = ~app.Busy && isempty(app.Reg.conflicts()) ...
                && all(arrayfun(@(k) app.Reg.stepComplete(k), 1:3));
            stale = resultsStale(app);
            [text, color] = runStatus(app, ready, stale);
            P = builtPage(app, 'design.engine');
            if ~isempty(P)
                showRun(P, ready, app.Busy, text, color);
            end
            H = builtPage(app, 'design.history');
            if ~isempty(H)
                setBusy(H, app.Busy);
            end
            refreshMenu(app);
            refreshPageTitle(app);
            refreshOutputButtons(app);
            refreshHeader(app);
            refreshGoalSlot(app);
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

        function refreshGoalSlot(app)
            % The goal the design shown was found for, in the status bar; a press opens the goals.
            L = designOf(app.Result);
            if isempty(L) || ~any(strcmp({app.Tools.id}, 'design.goals'))
                if isfield(app.StatusSlots, 'goal')
                    removeStatusSlot(app, 'goal');
                end
                return
            end
            if ~isfield(app.StatusSlots, 'goal')
                addStatusSlot(app, 'goal', 'Action', @() openTool(app, 'design.goals'));
            end
            g = gbd.goal.catalog(gbd.goal.spec(app.Result.params).goal);
            setStatusSlot(app, 'goal', sprintf(gbd.ui.str('goalpage_slot', app.Lang), g.(['name_' app.Lang])), 'info', ...
                gbd.ui.str('goalpage_slot_tip', app.Lang));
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
            res = designResult(app);                    % with the mass of the housing sized by its loads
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
                    gbd.ui.fmt(gbd.arch.massOf(L), lang, 'Decimals', 2));
                color = app.GREEN;
            elseif ~isempty(res)
                [text, color] = deal(res.(messageField(lang)), app.RED);
            elseif ready
                [text, color] = deal(gbd.ui.str('ui_status_ready', lang), app.MUTED);
                if ~isempty(app.Results) && has(app.Results, resultKey(app))
                    text = gbd.ui.str('stored_status_ready', lang);
                end
            else
                [text, color] = deal(gbd.ui.str('ui_status_incomplete', lang), app.MUTED);
                waits = waitsFor(app);
                if ~isempty(waits)                  % only data nothing can stand in for
                    [text, color] = deal(sprintf(gbd.ui.str('engdata_waiting', lang), strjoin(waits, ', ')), app.AMBER);
                end
            end
            text = gbd.ui.prose(text, 'plain');     % a plain line: its symbols zs, mn
        end

        function names = waitsFor(app)
            % The names of the missing data a run waits for (gbd.params.Registry missing), once
            % every other input is filled and none is in conflict; {} before.
            names = {};
            M = app.Reg.missing();
            M = M([M.blocks]);
            ids = {app.Defs(~strcmp({app.Defs.kind}, 'derived')).id};
            blank = ids(cellfun(@(id) isempty(app.Reg.value(id)), ids));
            if isempty(M) || ~isempty(setdiff(blank, {M.id})) || ~isempty(app.Reg.conflicts())
                return
            end
            T = gbd.ui.str(app.Lang);
            names = cell(1, numel(M));
            for k = 1:numel(M)
                key = strrep(['owndata_name_' M(k).id], 'mission_mode', 'mission_t');
                if isfield(T, key)
                    names{k} = T.(key);
                else
                    names{k} = app.Defs(strcmp({app.Defs.id}, M(k).id)).(['label_' app.Lang]);
                end
            end
        end

        function tf = searchesForGoal(app)
            % The inputs ask for another goal than the lightest design, or for a condition: the run
            % then searches for it after the lightest design, and can be stopped there.
            q = gbd.goal.spec(app.Reg.toStruct());
            tf = ~strcmp(q.goal, 'mass') || ~all(isnan([q.eta_min, q.life_min, q.D_max, q.L_max, q.dry_min]));
        end

        function key = resultKey(app)
            % What the result of the inputs as they are now is stored under (gbd.results.key); ''
            % without a store and for a stand-in of the run (tests).
            key = '';
            if isempty(app.Results) || ~isequal(app.RunFcn, @gbd.run)
                return
            end
            limits = [];
            if searchesForGoal(app)
                limits = app.Limits;
            end
            key = gbd.results.key(app.Reg, limits);
        end

        function leaveSteps(app)
            % The design shown is about to change: the table of the steps keeps what is done now, to
            % say later what changed (gbd.status.Log). A fault of it does not stop the change.
            if isempty(app.Result) || ~app.Result.ok
                return
            end
            try
                leave(app.Steps, gbd.status.facts(app, app.Steps, true));
            catch err
                app.LastError = err;
            end
        end

        function noteStored(app, e, res)
            % A stored result takes its place: its full checks, judged with the limits of the user, and
            % its row of the history, the one it has or a new one.
            app.Stored = struct('from', e.from, 'time', e.time, 'app', e.app, 'seconds', e.seconds, 'sized', false);
            app.ResultKey = e.key;
            app.Checks = containers.Map('KeyType', 'char', 'ValueType', 'any');
            for c = e.checks
                app.Checks(c.design) = gbd.audit.judge(c.A, app.Limits);
            end
            syncHistory(app);
            of = gbd.arch.inputTexts(res.params);
            summary = runSummary(res);
            for r = 1:numel(app.History)
                h = app.History(r);
                if isequal(gbd.arch.inputTexts(h.inputs.values), of) && isequaln(h.summary, summary)
                    app.History(r).result = res;
                    app.ShownRun = char(gbd.history.keys(app.History(r)));
                    refreshHistory(app, false);
                    return
                end
            end
            addHistory(app, res, e.seconds);
        end

        function F = foundWith(app, res, F)
            % The designs to show beside the result res: those of its search for a goal, else, in a
            % visible window, the lightest ones its ordinary search found. The best one joins the
            % goals tried with the same inputs. F are those of a stored result.
            if nargin < 3
                F = fieldOf(res, 'goal');
            end
            if ~res.ok || isempty(designOf(res))
                F = [];
                return
            end
            if isempty(F) && app.AutoCheck && nargin < 3
                try
                    F = gbd.goal.others(res);
                catch err                           % the design itself is shown all the same
                    app.LastError = err;
                end
            end
            if isempty(F) || isempty(F.designs)
                return
            end
            S = gbd.arch.inputTexts(res.params);
            names = fieldnames(S);
            of = jsonencode(rmfield(S, names(startsWith(names, 'goal_') | strcmp(names, 'objective'))));
            if ~strcmp(of, app.Tried.of)
                app.Tried = struct('of', of, 'list', []);
            end
            G = app.Tried.list;
            if ~isempty(G)
                G = G(~arrayfun(@(g) strcmp(g.goal.id, F.goal.id), G));
            end
            app.Tried.list = [struct('goal', F.goal, 'design', F.designs(1)), G];
        end

        function tf = wantsDetailed(app)
            % The user chose to have the detailed check after every run (the page Full check).
            S = toolInputs(app, 'design.audit');
            tf = isstruct(S) && isfield(S, 'auto') && isequal(double(S.auto), 1);
        end

        function tf = stopAsked(app)
            % Whether the user pressed Stop in the dialog of a run or a check.
            dlg = app.ProgressDialog;
            if ~isempty(dlg) && isvalid(dlg)
                drawnow limitrate
                app.Stopped = app.Stopped || dlg.CancelRequested;
            end
            app.Stopped = app.Stopped || app.StopFcn();
            tf = app.Stopped;
        end

        function res = settled(app, make)
            % The design with the shafts, bearings and oil its temperatures ask for: make(told), told the
            % progress function of gbd.size.settle, which raises an error when the user stops. When the
            % user stops this, there is no design to show (ok false): before it the mass is another one.
            app.Rounds = {1, ''};
            app.Told = {'', []};
            if app.Stopped                          % the user ended the search for a goal: its design counts
                res = make(@(code, k, K) onSettling(app, code, k, K));
                return
            end
            try
                res = make(@(code, k, K) stopHere(app, @() onSettling(app, code, k, K)));
            catch err
                if ~app.Stopped
                    rethrow(err);
                end
                res = struct('ok', false);
            end
        end

        function stopHere(app, show)
            % Raises an error when the user has pressed Stop: the calculation under way ends. Else show().
            if ~stopAsked(app)
                show();
            else
                error('gbd:app:stopped', 'The user stopped the calculation.');
            end
        end

        function [res, why] = trialRun(app, reg)
            % The present design built with the inputs reg: its arrangement, teeth, modules and face widths stay
            % (gbd.arch.choice), for the thickness advised for a gear of this one says nothing about another
            % gearbox. Where these teeth give no design with the inputs, the lightest one is searched as in a run
            % of the window; why = {tr, en} then says what the teeth fail at, else it is {'', ''}.
            why = {'', ''};
            if nargin(app.RunFcn) == 1              % a stand-in of one input (tests)
                res = app.RunFcn(reg);
                return
            end
            choice = fieldOf(app.Result, 'choice');
            if isempty(choice)
                choice = gbd.arch.choice(app.Result, designOf(app.Result), '');
            end
            choice.goal = '';                       % the user asks for this one, whatever it was found for
            choice.inputs = gbd.arch.inputTexts(reg.toStruct());            % it holds for the new inputs too
            res = builtFor(app, reg, 'Choice', choice);
            if ~res.ok && ~app.Stopped
                why = {res.message, res.message_en};
                opt = {};
                if searchesForGoal(app)
                    opt = {'Stop', @() stopAsked(app), 'Limits', app.Limits};
                end
                res = builtFor(app, reg, opt{:});
            end
        end

        function res = builtFor(app, reg, varargin)
            % A run of the inputs reg with further options, its parts sized for its temperatures.
            res = app.RunFcn(reg, 'Progress', @(code, k, K) onProgress(app, code, k, K), varargin{:});
            noteSeconds(app, '');
            if res.ok
                res = settled(app, @(told) gbd.size.settle(res, told));
            end
        end

        function T = checkedTrial(app, T, res)
            % The trial T with the sizes and the full check of its design res, in the tier the present design was
            % checked in, and with the masses of both designs. The masses hold the sized housing where both have one.
            f = app.AuditFcn;
            if isempty(f)
                f = @gbd.audit.run;
            end
            tier = 'final';
            if ~isempty(T.before)
                tier = T.before.tier;
            end
            note = {};
            if strcmp(tier, 'final')
                note = gbd.ui.memoryNote(app.Lang);
                T.sizes = sizesFor(app, res, note);
            end
            if ~isvalid(app)
                return
            end
            sized = gbd.tools.cad.withDetail(res, T.sizes);
            showProgress(app, @(lang) gbd.ui.str('shell_trial_checking', lang));
            T.after = f(sized, struct('tier', tier, 'limits', app.Limits, 'Progress', @(p) onCheck(app, p, note)));
            if ~isvalid(app)
                return
            end
            two = {app.Result, res};
            if sizedFor(T.sizes, res) && sizedFor(T.from.sizes, app.Result)
                two = {designResult(app), sized};
            end
            T.mass = cellfun(@(r) gbd.arch.massOf(r.R.best), two);
        end

        function F = presentDesign(app, ids)
            % What endTrial needs to go back to the design shown: the design with its checks, the sizes of its
            % housing and what is stored of it, and the inputs ids with their sources.
            F = struct('res', app.Result, 'checks', app.Checks, 'goal', app.Goal, 'stored', app.Stored, 'key', app.ResultKey, ...
                'sizes', toolInputs(app, 'cad.mounts'), 'values', cellfun(@(id) app.Reg.value(id), ids), ...
                'sources', {cellfun(@(id) char(app.Reg.source(id)), ids, 'UniformOutput', false)});
        end

        function T = takeTrial(app, T)
            % The design on trial becomes the design of the window, with its sizes and its check, so none of them
            % has to be calculated again. One with the teeth of the design before is not stored as the result of
            % its inputs, for a search with them may find another one; one that was searched is.
            leaveSteps(app);
            for k = 1:numel(T.ids)
                setInput(app.Reg, T.ids{k}, T.values(k), 'kullanıcı');
            end
            T.res.revision = app.Reg.revision();
            [T.kept, T.revision] = deal(true, T.res.revision);
            [app.RunError, app.RunErrorKind, app.OutputMessage] = deal('', '', []);
            refreshOutputMessage(app);
            app.ShownRun = T.new;
            app.Goal = foundWith(app, T.res);
            [app.Stored, app.ResultKey] = deal([], '');
            if ~wasChosen(T.res)
                app.ResultKey = resultKey(app);
            end
            if ~isempty(T.sizes)
                app.ToolInputs('cad.mounts') = T.sizes;
            end
            app.Checks = containers.Map('KeyType', 'char', 'ValueType', 'any');
            mark = gbd.audit.designKey(gbd.tools.cad.withDetail(T.res, toolInputs(app, 'cad.mounts')));
            if ~isempty(T.after)
                app.Checks(mark) = T.after;
            end
            if ~isempty(app.ResultKey)
                keep(app.Results, gbd.results.pack(app.ResultKey, T.res, app.Goal, T.seconds));
                noteSizes(app, T.res);
                if ~isempty(T.after) && T.after.complete
                    keepCheck(app.Results, app.ResultKey, mark, T.after);
                end
            end
            showResult(app, T.res);
        end

        function putBack(app, T)
            % The design before the trial T is the design of the window again.
            F = T.from;
            leaveSteps(app);
            for k = 1:numel(T.ids)
                setInput(app.Reg, T.ids{k}, F.values(k), F.sources{k});
            end
            F.res.revision = app.Reg.revision();
            app.ShownRun = T.old;
            [app.Checks, app.Goal, app.Stored, app.ResultKey] = deal(F.checks, F.goal, F.stored, F.key);
            if ~isempty(F.sizes)
                app.ToolInputs('cad.mounts') = F.sizes;
            elseif isKey(app.ToolInputs, 'cad.mounts')
                remove(app.ToolInputs, 'cad.mounts');
            end
            showResult(app, F.res);
        end

        function stoppedRun(app, before)
            % A run stopped before it had a design: the earlier result stays, and the app stands as
            % before the click: before are the times, the message and the error it showed then.
            [app.RunSeconds, app.OutputMessage, app.RunError, app.RunErrorKind] = before{:};
            app.RunMark = {};
            closeProgress(app);
            app.Busy = false;
            refresh(app);
            refreshOutputMessage(app);
            key = 'goalpage_status_stopped';
            if isempty(app.Result)
                key = 'goalpage_status_stopped_first';
            end
            setJobStatus(app, @(lang) gbd.ui.str(key, lang), 'info');
        end

        function closeProgress(app)
            if ~isempty(app.ProgressDialog) && isvalid(app.ProgressDialog)
                close(app.ProgressDialog);
            end
            app.ProgressDialog = [];
        end

        function noteSizes(app, res)
            % What "Gövdeyi boyutlandır" found is stored with the result it belongs to. Sizes taken
            % back go from there too. Those of a design chosen from the list are not stored.
            if isempty(app.ResultKey) || isempty(res) || ~res.ok
                return
            end
            e = find(app.Results, app.ResultKey);
            if isempty(e) || ~strcmp(gbd.tools.cad.designMark(res), gbd.tools.cad.designMark(e.res))
                return
            end
            S = toolInputs(app, 'cad.mounts');
            if ~sizedFor(S, res)
                S = [];
                if ~isempty(app.Stored)
                    app.Stored.sized = false;       % the page of the result does not name them any more
                end
            end
            keepSizes(app.Results, app.ResultKey, S);
        end

        function sizesBack(app, res, S)
            % The sizes S of the housing stored with the result res just opened, unless this design
            % has its sizes already or the user asks for another crown or mount of the planets.
            now = toolInputs(app, 'cad.mounts');
            if isempty(S) || sizedFor(now, res)
                return
            end
            for name = {'coupling', 'mount'}
                if isfield(now, name{1}) && ~strcmp(now.(name{1}), S.(name{1}))
                    return
                end
            end
            app.ToolInputs('cad.mounts') = S;
            app.Stored.sized = true;
        end

        function sizeFirst(app, note)
            % Sizes the housing and what holds the planets (gbd.tools.cad.sizedDesign) and keeps it for the page
            % 'cad.mounts', unless this design has its sizes already. A check by AuditFcn does without, except
            % with a SizeFcn beside it.
            S = sizesFor(app, app.Result, note);
            if isvalid(app) && ~isempty(S)
                setToolInputs(app, 'cad.mounts', S);
            end
        end

        function S = sizesFor(app, res, note)
            % What sizeFirst finds for the design res; [] where it has its sizes already, where the check does
            % without them and when the sizing was stopped or failed.
            f = app.SizeFcn;
            if isempty(f)
                f = @gbd.tools.cad.sizedDesign;
            end
            S0 = toolInputs(app, 'cad.mounts');
            if ~isstruct(S0)
                S0 = struct();
            end
            S = [];
            if sizedFor(S0, res) || ~isempty(app.AuditFcn) && isempty(app.SizeFcn)
                return
            end
            for name = {'coupling', 'mount'}
                if ~isfield(S0, name{1})
                    S0.(name{1}) = 'auto';
                end
            end
            try
                S = f(res, S0, @(step, k, share) onSizing(app, step, k, share, note));
            catch err
                if ~isvalid(app)
                    return
                end
                if ~app.Stopped
                    reportError(app, err);            % the check goes on with the design as it is
                end
            end
        end

        function tf = onSizing(app, step, k, share, note)
            % Before each solution of the sizing: names it as onCheck does, with the part of the work that is done; true
            % stops the sizing. note, a cell with texts, stands below in the dialog.
            words = @(lang) [gbd.ui.withUnit(gbd.ui.fmt(round(100 * share), lang), '%', lang) ' ' ...
                sprintf(gbd.ui.str('ladder_progress', lang), gbd.ui.str(sprintf('ladder_stage_%d', step), lang), k)];
            setJobStatus(app, words, 'info');
            dlg = app.ProgressDialog;
            if ~isempty(dlg) && isvalid(dlg)
                dlg.Message = [{words(app.Lang)}, note];
                dlg.Value = min(max(share, 0), 1);
                drawnow;
            end
            tf = stopAsked(app);
        end

        function tf = onCheck(app, p, note)
            % Before each calculation of the full check: names it in the status bar and the
            % dialog; true stops the check.
            words = @(key, lang) sprintf(gbd.ui.str(key, lang), p.(['title_' lang]), gbd.ui.fmt(p.k, lang), gbd.ui.fmt(p.K, lang));
            setJobStatus(app, @(lang) words('auditpage_status_running', lang), 'info');
            dlg = app.ProgressDialog;
            if ~isempty(dlg) && isvalid(dlg)
                dlg.Message = [{words('auditpage_progress', app.Lang)}, note];
                dlg.Value = (p.k - 1) / p.K;
                drawnow;
            end
            tf = stopAsked(app);
        end

        function dlg = progressDialog(app, title)
            % The progress dialog of a run; none while the window is hidden (tests), as
            % uiprogressdlg needs a visible figure.
            dlg = [];
            if strcmp(app.UIFigure.Visible, 'on')
                if nargin < 2
                    title = 'ui_progress_title';
                end
                dlg = uiprogressdlg(app.UIFigure, 'Indeterminate', onOff(nargin < 2), ...
                    'Title', gbd.ui.str(title, app.Lang), 'Message', gbd.ui.str('ui_progress_start', app.Lang), ...
                    'Cancelable', 'on', 'CancelText', gbd.ui.str('auditpage_stop', app.Lang));
            end
        end

        function onProgress(app, code, k, K)
            % The progress function of a run, called before the run of each candidate:
            % notes its code, names it in the status bar with how far the run is
            % ("Hesaplanıyor: M2 aranıyor (2/3)…") and, in a visible window, in the
            % dialog. A window closed during the run raises here, which stops the run.
            code = char(code);
            text = @(lang) gbd.ui.progressText(code, k, K, lang);
            if ~startsWith(code, {'width_', 'weigh_'})   % else a word from within the run of a candidate
                app.ProgressLog{end + 1} = code;
            end
            noteSeconds(app, code);
            more = @(lang) {};
            goal = startsWith(code, 'goal_');
            if goal                                 % the search for a goal, after the lightest
                parts = gbd.goal.parts();
                text = @(lang) sprintf(gbd.ui.str('goalpage_progress', lang), gbd.ui.str(code, lang));
                more = @(lang) {gbd.ui.str(['goalpage_progress_' parts{min(k, 3)}], lang), ...
                    gbd.ui.str('goalpage_progress_busy', lang)};
            end
            showProgress(app, text, more);
            if ~goal && stopAsked(app)              % the search for a goal ends by itself (Stop)
                error('gbd:app:stopped', 'The user stopped the calculation.');
            end
        end

        function onSettling(app, code, k, K)
            % The progress function of the settling of a design (gbd.size.settle): names the part under
            % way and, once the design is calculated anew, which round this is and why. The words come
            % for every design weighed, so the window is written a few times a second at most.
            code = char(code);
            if startsWith(code, 'size_round_')
                app.Rounds = {app.Rounds{1} + 1, code};
                return
            end
            if strcmp(code, app.Told{1}) && toc(app.Told{2}) < 0.25
                return
            end
            app.Told = {code, tic};
            showProgress(app, @(lang) gbd.ui.progressText(code, k, K, lang), @(lang) furtherLines(app, lang));
        end

        function res = compared(app, res)
            % The design with what the page Arrangements and the reports say of the designs that are nearly
            % as light (gbd.goal.withNear). Who stops this has the design all the same: the page works it
            % out when it is opened.
            try
                res = gbd.goal.withNear(res, @(code, k, K) stopHere(app, @() ...
                    showProgress(app, @(lang) gbd.ui.progressText(code, k, K, lang))));
            catch err
                if ~app.Stopped
                    rethrow(err);
                end
            end
        end

        function lines = furtherLines(app, lang)
            % Below the words of the settling: the round with its cause, and what a stop does.
            lines = {};
            if app.Rounds{1} > 1
                lines = {'', sprintf(gbd.ui.str(app.Rounds{2}, lang), app.Rounds{1})};
            end
            if ~isempty(app.Result) && ~app.Stopped
                lines = [lines, {'', gbd.ui.str('size_progress_stop', lang)}];
            end
        end

        function showProgress(app, text, more)
            % What is being calculated, text(lang), in the status bar and in the dialog of a
            % visible window, there with further lines more(lang).
            setJobStatus(app, @(lang) sprintf(gbd.ui.str('shell_status_computing', lang), text(lang)), 'info');
            dlg = app.ProgressDialog;
            if ~isempty(dlg) && isvalid(dlg)
                lines = {text(app.Lang)};
                if nargin > 2
                    lines = [lines, more(app.Lang)];
                end
                dlg.Message = strjoin(lines, newline);
                drawnow;
            end
        end

        function noteSeconds(app, code)
            % The run of architecture code starts ('' for none), or goes on with a word from
            % within it (width_M1): the time since the call before is added to RunSeconds of
            % the architecture that one named. They may run next to each other.
            if ~isempty(app.RunMark) && isfield(app.RunSeconds, app.RunMark{1})
                app.RunSeconds.(app.RunMark{1}) = app.RunSeconds.(app.RunMark{1}) + toc(app.RunMark{2});
            end
            app.RunMark = {};
            if ~isempty(code)
                name = regexprep(code, '^(width|weigh)_', '');
                if isvarname(name) && (strcmp(name, code) || ~isfield(app.RunSeconds, name))
                    app.RunSeconds.(name) = 0;
                end
                app.RunMark = {name, tic};
            end
        end

        function showResult(app, res)
            % Shows res in every result view that is built, then takes it as the result; the
            % page it opens is built first when it is not yet (readyToShow). When
            % it cannot be shown, every view shows the last result again (nothing before
            % the first run; nothing either when even that fails, the last result then
            % dropped), so no view shows a result the others do not; the error goes on
            % to compute.
            readyToShow(app);
            try
                renderResults(app, res);
            catch err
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
            app.ShownRun = '';
            app.Goal = [];
            [app.Stored, app.ResultKey] = deal([], '');
            app.Checks = containers.Map('KeyType', 'char', 'ValueType', 'any');
            app.ResultVersion = app.ResultVersion + 1;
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
            % The result res ([] for none) on each page of the design result that is
            % built (RESULT_PAGES, render), stale when the inputs changed after its run
            % (the last result drawn again after a newer one could not be shown).
            stale = ~isempty(res) && res.revision ~= app.Reg.revision();
            for id = app.RESULT_PAGES
                if isKey(app.Pages, id{1})
                    render(app.Pages(id{1}), res, stale);
                end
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
    end

    % ================================================================ outputs
    methods (Access = private)
        function id = outputRefusal(app, kind)
            % Why output kind ('script', 'report', 'pdf' or 'figures') cannot be written now, as
            % a dictionary id, or '': no result yet or a run going on, stale results, or
            % figures of a result with nothing to draw (gbd.report.figures lists none: a
            % run stopped before its design, mass and safety checks). The script and the
            % report show a failed run as well, and the figures of a run stopped by the
            % minimum axis offset draw its lightest design's mass and safety factors.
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
            relative = @(f) strrep(cellstr(f), [folder filesep], '');  % the folder is shown above
            switch kind
                case 'script'                       % always in Turkish
                    out = fullfile(folder, 'gearbox_design.m');
                    gbd.report.writeScript(designResult(app), out);
                    files = out;
                case {'report', 'pdf'}
                    out = gbd.report.writeHtml(designResult(app), fullfile(folder, 'report'), app.Lang, ...
                        toolResult(app, 'design.sensitivity'), gbd.status.now(app), gbd.failure.now(app));
                    files = out;
                    if strcmp(kind, 'pdf')          % the report printed by Edge
                        [out, files] = printReport(app, out, relative);
                        if isempty(out)
                            return
                        end
                    end
                otherwise
                    out = gbd.report.figures(designResult(app), fullfile(folder, 'figures'), app.Lang);
                    files = out;
            end
            written = strjoin(relative(files), ', ');   % never none: outputRefusal refuses that
            setOutputMessage(app, @(lang) sprintf(gbd.ui.str('ui_out_written', lang), written), app.GREEN);
        end

        function [pdf, files] = printReport(app, html, relative)
            % The report html printed (printPdf) to report.pdf beside it: pdf and the
            % files written, html and pdf; when it cannot be, pdf '' and the message of
            % the outputs in red says why and where the HTML is (and that a PDF of that
            % name in the folder is an earlier one).
            pdf = fullfile(fileparts(html), 'report.pdf');
            old = isfile(pdf);
            [ok, why] = printPdf(app, html, pdf);
            files = {html, pdf};
            if ok
                return
            end
            if ~any(strcmp(why, {'no_edge', 'timeout', 'failed'}))
                why = 'failed';
            end
            [shown, kept] = deal(char(relative(html)), char(relative(pdf)));
            setOutputMessage(app, @(lang) pdfMessage(why, shown, kept, old, lang), app.RED);
            pdf = '';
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
            for P = outputPages(app)
                showFolder(P{1}, folder);
            end
        end

        function refreshOutputButtons(app)
            % The buttons of the output pages: each on while its output can be written.
            % Whether each can be written is read even when no output page is built, so
            % that a result whose outputs cannot be read fails the refresh after its run
            % (and is not taken) whichever pages are built.
            allowed = struct();
            for kind = {'script', 'report', 'pdf', 'figures'}
                allowed.(kind{1}) = isempty(outputRefusal(app, kind{1}));
            end
            for P = outputPages(app)
                enableOutputs(P{1}, @(kind) allowed.(kind));
            end
        end

        function P = outputPages(app)
            % The output pages that are built (reports.report, reports.script), a cell.
            P = {builtPage(app, 'reports.report'), builtPage(app, 'reports.script')};
            P = P(~cellfun(@isempty, P));
        end

        function setOutputMessage(app, text, color)
            % The status line of the outputs in color: text @(lang), which follows the
            % language, or text of one language (char), which goes when it changes.
            app.OutputMessage = struct('text', text, 'color', color);
            refreshOutputMessage(app);
        end

        function refreshOutputMessage(app)
            % The message of the outputs on the report's, the script's and the Excel
            % workbook's pages, in the language of the interface; empty without a
            % message (after a new run too).
            [text, color] = deal('', app.INK);
            if ~isempty(app.OutputMessage)
                [text, color] = deal(app.OutputMessage.text, app.OutputMessage.color);
                if isa(text, 'function_handle')
                    text = text(app.Lang);
                end
            end
            for P = outputPages(app)
                showMessage(P{1}, text, color);
            end
            X = builtPage(app, 'reports.excel');
            if ~isempty(X)
                showSharedMessage(X, text, color);
            end
        end
    end

    % ================================================================ history
    methods (Access = private)
        function addHistory(app, res, seconds, reg)
            % A finished run in the history, newest first: its number, the time, a random
            % id, the inputs (values and sources, those of reg when given), its summary, its digest, the seconds it
            % took and, for this session, res itself without the valid designs of its search
            % (gbd.diff.keep); the oldest
            % beyond HISTORY_SIZE go. The runs another window wrote to the file meanwhile
            % are merged in first, so the number follows theirs. The file does not stop a
            % run: one that cannot be read or written is left as it is. A summary that
            % fails (runSummary) keeps the row with what it has, the mass and the
            % messages, and its error is raised once the row is in, so that compute shows
            % it in red.
            if nargin < 4
                reg = app.Reg;
            end
            [summary, failed] = runSummary(res);
            try
                syncHistory(app);
                no = 1;
                if ~isempty(app.History)
                    no = max([app.History.no]) + 1;
                end
                values = reg.toStruct();
                sources = struct();
                for d = app.Defs(~strcmp({app.Defs.kind}, 'derived'))
                    sources.(d.id) = reg.source(d.id);
                end
                values = rmfield(values, {app.Defs(strcmp({app.Defs.kind}, 'derived')).id});
                [~, id] = fileparts(tempname);      % random, whatever the state of rng
                e = struct('no', no, 'time', convertTo(datetime('now'), 'datenum'), 'id', id, ...
                    'inputs', struct('values', values, 'sources', sources), ...
                    'summary', summary, 'digest', {digestOf(res)}, 'seconds', seconds, ...
                    'result', {gbd.diff.keep(res)});
                app.ShownRun = char(gbd.history.keys(e));   % compute shows it next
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
            [F, state] = gbd.history.read(app.HistoryFile, Inf);
            switch state
                case 'read'
                    app.History = mergeHistory(app.History, F, app.HistorySynced, app.HISTORY_SIZE);
                    app.HistorySynced = gbd.history.keys(F);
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
                app.HistorySynced = gbd.history.keys(app.History);
            end
        end

        function refreshHistory(app, keepSelection)
            % The history page, when it is built, shows the history; the selected row
            % kept when keepSelection, else none selected.
            P = builtPage(app, 'design.history');
            if ~isempty(P)
                show(P, app.History, app.Busy, keepSelection);
            end
            C = builtPage(app, 'design.compare');
            if ~isempty(C)
                runsChanged(C);
            end
            R = builtPage(app, 'design.result');
            if ~isempty(R)
                showChange(R);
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

function deleteOutside(pages)
% The window is being deleted: the panels that stand outside it (trimPages) go with it, and
% each page with its panel.
for P = values(pages)
    if isvalid(P{1}) && isvalid(P{1}.Root) && isempty(P{1}.Root.Parent)
        delete(P{1}.Root);
    end
end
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

function folder = folderOf(file)
% The folder a written file stands in; that of the CSV files is the file itself.
folder = file;
if ~isfolder(file)
    folder = fileparts(file);
end
end

function s = onOff(tf)
if tf
    s = 'on';
else
    s = 'off';
end
end

function f = messageField(lang)
% The field of a run result that holds its message in lang.
if strcmp(lang, 'tr')
    f = 'message';
else
    f = 'message_en';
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

function html = headerHtml(lang, badge)
% The title bar: the name of the app, the badge (the architecture) and its promise. A narrow
% window drops the promise first, then the badge goes under the name, so nothing is cut.
html = ['<!DOCTYPE html><html><head><meta charset="utf-8"><style>' ...
    'body{margin:0;height:56px;display:flex;align-items:center;padding:0 20px;overflow:hidden;' ...
    'font-family:"Segoe UI",Arial,sans-serif;color:#fff;background:linear-gradient(90deg,#0f2540,#1b3b63)}' ...
    '.t{font-size:19px;font-weight:600;letter-spacing:.2px;white-space:nowrap}' ...
    '.b{margin-left:14px;font-size:12px;background:rgba(255,255,255,.14);padding:3px 10px;' ...
    'border-radius:12px;white-space:nowrap}' ...
    '.s{margin-left:auto;font-size:12.5px;opacity:.78;white-space:nowrap}' ...
    '@media(max-width:940px){.s{display:none}}' ...
    '@media(max-width:665px){body{flex-direction:column;align-items:flex-start;justify-content:center}' ...
    '.t{font-size:17px;line-height:21px}.b{margin:3px 0 0;padding:1px 10px}}</style></head><body data-noterms>' ...
    '<div class="t">' gbd.ui.esc(gbd.ui.str('ui_title', lang)) '</div>' ...
    '<div class="b">' gbd.ui.prose(badge, 'html') '</div>' ...
    '<div class="s">' gbd.ui.esc(gbd.ui.str('ui_tagline', lang)) '</div></body></html>'];
end

function tf = sameInputs(a, b)
% Whether two run results were made from the same inputs.
[a, b] = deal(fieldOf(a, 'params'), fieldOf(b, 'params'));
tf = isstruct(a) && isstruct(b) && isequal(gbd.arch.inputTexts(a), gbd.arch.inputTexts(b));
end

function tf = sizedFor(S, res)
% Whether S, the inputs of the tool 'cad.mounts', has sizes of the housing found for the design of res.
tf = isstruct(S) && isfield(S, 'of') && isfield(S, 'walls') && istable(S.walls) && ...
    strcmp(S.of, gbd.tools.cad.designMark(res));
end

function v = fieldOf(res, name)
% The field name of a run result, [] for a result without it (a stand-in of the tests).
v = [];
if ~isempty(res) && isfield(res, name)
    v = res.(name);
end
end

function s = designName(res, lang)
% The arrangement of the design of res in words with its mass.
s = [gbd.arch.byCode(res.catalog, res.arch).describe(res.R.best, lang).name ', ' ...
    gbd.ui.fmt(gbd.arch.massOf(res.R.best), lang, 'Decimals', 1) ' kg'];
end

function L = designOf(res)
% The selected design of a run result; [] for none (no result, or a failed run).
L = [];
if ~isempty(res) && ~isempty(res.R) && isfield(res.R, 'best')
    L = res.R.best;
end
end

function tf = wasChosen(res)
% Whether the design of res was given with its teeth: it is not the one its inputs find.
tf = ~isempty(fieldOf(res, 'choice')) && isempty(fieldOf(res, 'goal'));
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

function M = mergeHistory(H, F, synced, n)
% The history H of a window merged with F, the entries its file holds now, synced the
% keys the file held when the window last read or wrote it: an entry of H that was in
% the file then and is not now was deleted by another window and goes; an entry of F
% that H lacks and that was not in the file then was added by another window and comes
% in (one that was there then was deleted by this window and stays out). The newest n
% by time, newest first; an entry of H keeps its result.
kH = gbd.history.keys(H);
kF = gbd.history.keys(F);
M = [H(~(ismember(kH, synced) & ~ismember(kH, kF))), F(~ismember(kF, kH) & ~ismember(kF, synced))];
[~, order] = sort([M.time], 'descend');
M = M(order(1:min(end, n)));
if isempty(M)
    M = gbd.history.empty();
end
end

function folder = userFolder()
% The user's folder of the app, where a visible window keeps its history (history.mat),
% its settings (settings.json) and its recovery copy (recovery/):
% <LOCALAPPDATA>/GearboxDesigner, under the temporary folder when that is not set.
base = getenv('LOCALAPPDATA');
if isempty(base)
    base = tempdir;
end
folder = fullfile(base, 'GearboxDesigner');
end

function why = readFailure(file, err)
% Why the project file file could not be opened, in both languages (struct tr, en): a
% gbd:project error err read again in each language, any other the dictionary's
% words that the file cannot be read.
why = struct('tr', sprintf(gbd.ui.str('project_err_read', 'tr'), file), ...
    'en', sprintf(gbd.ui.str('project_err_read', 'en'), file));
if ~startsWith(err.identifier, 'gbd:project:')
    return
end
for lang = {'tr', 'en'}
    try
        gbd.project.read(file, lang{1});
    catch again
        if startsWith(again.identifier, 'gbd:project:')
            why.(lang{1}) = again.message;
        end
    end
end
end

function text = writeFailure(err, place, lang)
% Why a project file could not be written to place, in the words of the dictionary: a
% value no project file holds, else the place that takes no file.
if strcmp(err.identifier, 'gbd:project:value')
    text = gbd.ui.str('project_err_store', lang);
else
    text = sprintf(gbd.ui.str('project_err_write', lang), place);
end
end

function tf = samePath(file, others)
% Whether file is each of the paths others (case ignored on Windows).
if ispc
    tf = strcmpi(file, others);
else
    tf = strcmp(file, others);
end
end

function copies = orphanCopies(folder, pattern, own)
% The recovery copies in folder (names matching pattern, the owner's process id its
% token) but own whose owner process no longer runs, newest first: struct array file
% and time (the time it was written, as text).
copies = struct('file', {}, 'time', {}, 'date', {});
listed = dir(fullfile(folder, 'recovery-*.rgbproj.json'));
for f = reshape(listed, 1, [])
    token = regexp(f.name, pattern, 'tokens', 'once');
    file = fullfile(f.folder, f.name);
    if isempty(token) || samePath(file, {own}) || processRunning(str2double(token{1}))
        continue
    end
    copies(end + 1) = struct('file', file, 'time', ...
        char(datetime(f.datenum, 'ConvertFrom', 'datenum', 'Format', 'dd.MM.yyyy HH:mm')), ...
        'date', f.datenum); %#ok<AGROW> a few copies
end
[~, order] = sort([copies.date], 'descend');
copies = copies(order);
end

function pid = processId()
% The id of the process this window runs in.
try
    pid = double(feature('getpid'));
catch
    pid = double(System.Diagnostics.Process.GetCurrentProcess().Id);
end
end

function tf = processRunning(pid)
% Whether a process of id pid runs now. When that cannot be found out, true: a copy is
% then left alone rather than taken from a window that may be open.
if pid == processId()
    tf = true;
    return
end
tf = true;
try
    if ispc && NET.isNETSupported
        try
            p = System.Diagnostics.Process.GetProcessById(int32(pid));
        catch
            tf = false;                     % no process of that id
            return
        end
        try
            tf = ~p.HasExited;
        catch
        end                                 % another user's process: running
    elseif ispc
        [status, out] = system(sprintf('tasklist /FI "PID eq %d" /NH /FO CSV', pid));
        tf = status ~= 0 || contains(out, sprintf('"%d"', pid));
    else
        tf = system(sprintf('kill -0 %d 2>/dev/null', pid)) == 0;
    end
catch
end
end

function file = projectName(file, ext)
% file ending in the extension of a project file, ext ('.rgbproj.json'): a name a file
% dialog gave with part of it ('.json', '.rgbproj') or none gets the rest.
if endsWith(file, ext, 'IgnoreCase', true)
    return
end
for part = {'.json', '.rgbproj'}
    if endsWith(file, part{1}, 'IgnoreCase', true)
        file = file(1:end - numel(part{1}));
        break
    end
end
file = [file ext];
end

function notes = addNote(notes, key, name)
% A note of the dictionary text key (a format of one %s) about name, in both languages.
notes(end + 1) = struct('code', key, 'msg_tr', sprintf(gbd.ui.str(key, 'tr'), name), ...
    'msg_en', sprintf(gbd.ui.str(key, 'en'), name));
end

function s = inputName(d, lang)
% The name of the input of definition d for a reader in lang: its label, then its
% symbol in parentheses where it has one, as plain text (gbd.ui.symbolText).
s = d.(['label_' lang]);
sym = gbd.ui.symbolText(d.id);
if ~isempty(sym)
    s = [s ' (' sym ')'];
end
end

function s = plainName(name)
% A name as a project file writes it (an input or a tool the app does not know, so it
% has no label), shown to a reader: its underscores spaces.
s = strrep(char(name), '_', ' ');
end

function notes = addLabelNote(notes, key, label_tr, label_en)
% A note of the dictionary text key about an input named by its label in each language.
notes(end + 1) = struct('code', key, 'msg_tr', sprintf(gbd.ui.str(key, 'tr'), label_tr), ...
    'msg_en', sprintf(gbd.ui.str(key, 'en'), label_en));
end

function note = ownNote(own)
% The notes of gbd.lib.ownValues as the note of a step, @(lang) one line each; [] for none.
note = [];
if ~isempty(own)
    note = @(lang) strjoin(strcat({'• '}, {own.(['msg_' lang])}), newline);
end
end

function text = projectMessage(key, name, notes, failed, lang)
% The status of a project that came in: the text key (with name when it takes one),
% the failure of its run, then its notes, in lang.
text = gbd.ui.str(key, lang);
if contains(text, '%s')
    text = sprintf(text, name);
end
if failed
    text = [text ' ' gbd.ui.str('shell_status_failed', lang) '.'];
end
if ~isempty(notes)
    text = [text ' ' notesText(notes, lang)];
end
end

function text = notesText(notes, lang)
% The notes on what was left out, as the status bar gives them in lang.
text = sprintf(gbd.ui.str('project_status_notes', lang), strjoin({notes.(['msg_' lang])}, ' '));
end

function [in, notes] = calcInputs(e, S, notes)
% The inputs of the calculator of entry e from the inputs S of a project: the defaults
% of its definition, each replaced by the value of S that fits the input (restoreValue);
% a value that does not fit keeps the default with a note, an input S has and the
% definition lacks is left out with one.
spec = e.calc();
in = gbd.calc.defaults(spec);
ids = {spec.inputs.id};
for name = reshape(fieldnames(S), 1, [])
    d = spec.inputs(strcmp(ids, name{1}));
    if isempty(d)
        notes(end + 1) = struct('code', 'project_note_tool_input', ...
            'msg_tr', sprintf(gbd.ui.str('project_note_tool_input', 'tr'), e.title_tr, plainName(name{1})), ...
            'msg_en', sprintf(gbd.ui.str('project_note_tool_input', 'en'), e.title_en, plainName(name{1}))); %#ok<AGROW>
        continue
    end
    [v, ok] = restoreValue(d, S.(name{1}));
    if ok
        in.(d.id) = v;
    else
        notes = addLabelNote(notes, 'project_note_value', d.label_tr, d.label_en);
    end
end
end

function tf = atDefaults(e, S)
% The inputs S of the calculator of entry e are its defaults (an input S lacks at its
% default), as a project file writes them (gbd.project.encode).
spec = e.calc();
D = gbd.calc.defaults(spec);
in = D;
for name = reshape(fieldnames(S), 1, [])
    if ~isfield(D, name{1})
        tf = false;
        return
    end
    in.(name{1}) = S.(name{1});
end
text = @(X) gbd.project.encode(struct('tools', containers.Map({e.id}, {struct('inputs', orderfields(X))})));
tf = strcmp(text(in), text(D));
end

function [kept, notes] = toolValues(e, S, notes)
% The inputs S of a project for the tool of entry e, which has no calculator: each
% value a project file can hold (gbd.project.encode: a number, a row of numbers, a
% text, a table) kept as it is; any other (a matrix, a list of mixed values) left out
% with one note naming the tool by its title, so the work can always be saved again.
kept = struct();
dropped = false;
for name = reshape(fieldnames(S), 1, [])
    one = containers.Map({e.id}, {struct('inputs', struct(name{1}, {S.(name{1})}))});
    try
        gbd.project.encode(struct('tools', one));
        kept.(name{1}) = S.(name{1});
    catch err
        if ~strcmp(err.identifier, 'gbd:project:value')
            rethrow(err);
        end
        dropped = true;
    end
end
if dropped
    notes = addLabelNote(notes, 'project_note_tool_value', e.title_tr, e.title_en);
end
end

function [v, ok] = restoreValue(d, v)
% The value v of a project file as the input d of a calculator takes it: a number or a
% row of numbers ([] for a blank field), a text among the choices, or a table with the
% columns of the default (its units and labels taken from it, a missing cell NaN, [] without
% rows); ok
% false for a value of another kind.
switch d.type
    case 'number'
        ok = isempty(v) || (isnumeric(v) && isreal(v) && isvector(v));
        if ok && ~isempty(v)
            v = reshape(double(v), 1, []);
        elseif ok
            v = [];
        end
    case 'choice'
        ok = ischar(v) && (isempty(v) || any(strcmp(v, d.choices)));
    otherwise
        if isnumeric(v) && isempty(v)       % a table without rows, a design has no such part
            v = d.default([], :);
        end
        names = d.default.Properties.VariableNames;
        ok = istable(v) && all(ismember(names, v.Properties.VariableNames));
        if ok
            v = v(:, names);
            ok = all(cellfun(@(c) isnumeric(v.(c)) == isnumeric(d.default.(c)), names));
        end
        if ok
            t = d.default([], :);           % its properties, no rows
            v = [t; v];
        end
end
end

function writeHistory(file, H)
% The history H in file (a MAT file), its inputs and summaries without the results,
% written whole (gbd.io.writeAtomic), so another window reading file finds the old
% history or the new one, never half of it.
folder = fileparts(file);
if ~isempty(folder) && ~isfolder(folder)
    mkdir(folder);
end
gbd.io.writeAtomic(file, @(part) saveHistoryFile(part, rmfield(H, 'result')));
end

function saveHistoryFile(file, history)
% The history in the MAT file file, as the variable history.
save(file, 'history', '-v7');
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
s = gbd.history.summaryWith(struct('arch', char(res.arch), 'mode', char(res.mode), 'ok', logical(res.ok), ...
    'message_tr', char(res.message), 'message_en', char(res.message_en)));
try
    L = designOf(res);
    if isempty(L)
        return
    end
    s.mass = double(gbd.arch.massOf(L));          % before anything of the architecture
    d = gbd.arch.byCode(res.catalog, res.arch).describe(L, 'tr');
    counts = regexp(d.teeth, '·\s*N(?:_\d+)? = (\d+)', 'tokens');
    teeth = strtrim(regexprep(d.teeth, '\s*·\s*N(?:_\d+)? = \d+', ''));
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

function G = digestOf(res)
% The digest of a run for the history (gbd.diff.digest); [] for a result of another form.
try
    G = gbd.diff.digest(res);
catch
    G = [];
end
end

function text = pdfMessage(why, html, pdf, old, lang)
% Why the report was not printed to PDF and where its HTML is; when a PDF of that name
% was there already, that it is the earlier one.
text = sprintf(gbd.ui.str(['export_pdf_' why], lang), html);
if old
    text = [text ' ' sprintf(gbd.ui.str('export_pdf_old_kept', lang), pdf)];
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
