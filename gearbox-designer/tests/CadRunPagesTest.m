classdef CadRunPagesTest < matlab.unittest.TestCase
    %CADRUNPAGESTEST The CAD pages that run jobs in CATIA: Assembly, Export, Connection and check
    %   (gbd.tools.cad), and the slot of the status bar. In a hidden window with a stand-in for
    %   the shell (StubContext). CATIA is never asked: the look for it and the jobs are
    %   stand-ins that write the reports of a CATIA that built what was planned.

    properties
        ctx
        folder
        arch = 'M0'
    end

    methods (TestMethodSetup)
        function open(tc)
            tc.folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            tc.ctx = StubContext();
            tc.ctx.Result = designCase(tc.arch);
            tc.ctx.OutputFolder = fullfile(tc.folder, 'Çıktı');
            mkdir(tc.ctx.OutputFolder);
        end
    end

    methods (Test)
        function testCatalogListsThePages(tc)
            T = gbd.tools.catalog();
            ids = {T.id};
            tc.verifyTrue(all(ismember({'cad.assembly', 'cad.export', 'cad.link'}, ids)));
            K = gbd.cad.coverage();
            tc.verifyEqual({K(ismember({K.id}, {'assembly', 'export'})).state}, {'supported', 'supported'});
        end

        % ---- without CATIA
        function testEveryPageSaysWhatToDoWithoutCatia(tc)
            for make = {@(p) gbd.tools.cad.AssemblyPage(p, tc.ctx, tc.opts('not_running')), ...
                    @(p) gbd.tools.cad.ExportPage(p, tc.ctx, tc.opts('not_running')), ...
                    @(p) gbd.tools.cad.LinkPage(p, tc.ctx, tc.opts('not_running'))}
                P = make{1}(panelOf(tc));
                shown(P, true);
                tc.verifySubstring(P.LinkLabel.Text, 'CATIA V5 açık değil');
                tc.verifySubstring(P.LinkLabel.Text, 'CATIA V5''i kendin aç');
                if isfield(P.Buttons, 'run')
                    tc.verifyFalse(logical(P.Buttons.run.Enable), class(P));
                    tc.verifyEqual(P.Buttons.run.Tooltip, P.LinkLabel.Text);
                end
                tc.ctx.Lang = 'en';
                relabel(P);
                tc.verifySubstring(P.LinkLabel.Text, 'Start CATIA V5 yourself');
                tc.ctx.Lang = 'tr';
                tc.verifyEmpty(tc.ctx.Errors);
            end
        end

        function testNoDesign(tc)
            tc.ctx.Result = [];
            P = gbd.tools.cad.AssemblyPage(panelOf(tc), tc.ctx, tc.opts('connected'));
            tc.verifyFalse(logical(P.Work.Visible));
            tc.verifyEqual(P.StateLabel.Text, gbd.ui.str('cadpages_no_design', 'tr'));
            % the connection can be checked without one
            P = gbd.tools.cad.LinkPage(panelOf(tc), tc.ctx, tc.opts('connected'));
            shown(P, true);
            tc.verifyTrue(logical(P.Work.Visible));
            tc.verifySubstring(P.LinkLabel.Text, 'V5 R19 SP4');
            tc.verifyEqual(P.JobLabel.Text, gbd.ui.str('cadrun_job_none', 'tr'));
            tc.verifyEmpty(tc.ctx.Errors);
        end

        % ---- the assembly
        function testAssemblyShowsPlacesAndConstraints(tc)
            P = tc.assembly();
            A = assembly(state(P));
            tc.verifySize(P.PlaceTable.Data, [numel(A.normal.instances), 6]);
            tc.verifyEqual(P.PlaceTable.Data(:, 1), {A.normal.instances.name}.');
            tc.verifySize(P.HoldTable.Data, [numel(A.normal.constraints), 5]);
            tc.verifyEqual(unique(P.HoldTable.Data(:, 5)), {'Kurulmadı'});
            tc.verifyEqual(P.FileTable.Data(:, 1), strcat({A.normal.file; A.exploded.file; A.motion.file; ...
                'RGB-montaj-civatali'}, '.CATProduct'));
            tc.verifyFalse(any(contains([P.HoldTable.Data(:); P.PlaceTable.Data(:)], '_')));
        end

        function testRunBuildsAndCompares(tc)
            P = tc.assembly();
            shown(P, true);
            press(P.Buttons.run);
            tc.verifyEmpty(tc.ctx.Errors);
            S = state(P);
            tc.verifyEqual({S.Products.state}, {'pass', 'pass', 'pass'});
            tc.verifySubstring(P.Message.Text, 'tasarımla aynı. Klasör: ');
            tc.verifyEqual(P.FileTable.Data(:, 3), repmat({gbd.ui.str('page_state_pass', 'tr')}, 4, 1));
            tc.verifyEqual(unique(P.HoldTable.Data(:, 5)), {'Kuruldu'});
            r = rows(P.Checks);
            tc.verifyTrue(any(strcmp(r(:, 1), gbd.ui.str('cadassembly_constraints', 'tr'))));
            tc.verifyTrue(logical(P.Buttons.film.Enable));
            for w = {'exploded', 'motion', 'fasteners', 'normal'}
                showProduct(P, w{1});
                tc.verifyNotEmpty(rows(P.Checks), w{1});
            end
            % the parts of the page Part models are there too
            Q = gbd.tools.cad.PartsPage(panelOf(tc), tc.ctx, tc.opts('connected'));
            tc.verifyEqual(unique(Q.PartTable.Data(:, 8)), {gbd.ui.str('page_state_pass', 'tr')});
        end

        function testAssemblyWithItsBoltsNeedsTheCatalogue(tc)
            % a CATIA without the parts catalogue: the other files are as before, and the page says it
            o = tc.opts('connected');
            o.run = @(J, q) withoutCatalogue(built(J, q, {}));
            P = gbd.tools.cad.AssemblyPage(panelOf(tc), tc.ctx, o);
            shown(P, true);
            press(P.Buttons.run);
            tc.verifyEmpty(tc.ctx.Errors);
            tc.verifyEqual(P.FileTable.Data(:, 3), [repmat({gbd.ui.str('page_state_pass', 'tr')}, 3, 1); {'Katalog yok'}]);
            tc.verifySubstring(P.Message.Text, gbd.ui.str('cadrun_fasteners_no_catalogue', 'tr'));
            showProduct(P, 'fasteners');
            tc.verifySubstring(P.CompareLabel.Text, 'standart parça kataloğu kurulu değil');
            tc.verifyEqual(unique(states(P.Checks)), {'not_evaluated'});
        end

        function testConstraintThatDoesNotHoldIsShown(tc)
            P = tc.assembly({'(;constraint;[^;]*-eksen;coincidence;)ok', '$1fallback_fix', 1});
            shown(P, true);
            press(P.Buttons.run);
            tc.verifySubstring(P.Message.Text, 'Karşılaştırma');
            tc.verifyEqual(nnz(strcmp(P.HoldTable.Data(:, 5), 'Kurulamadı')), 1);
            tc.verifyEqual(P.FileTable.Data{1, 3}, gbd.ui.str('page_state_finding', 'tr'));
            n = numel(assembly(state(P)).normal.constraints);
            tc.verifySubstring(P.HoldLabel.Text, sprintf('%d/%d', n - 1, n));
            tc.verifyTrue(any(strcmp(states(P.Checks), 'finding')));
        end

        function testExplodeGapIsKeptAndReset(tc)
            P = tc.assembly();
            before = P.GapField.Value;
            z = @() arrayfun(@(q) q.M(12), assembly(state(P)).exploded.instances);
            z0 = z();
            tc.verifyEqual(P.GapSource.Text, 'uygulamanın değeri');
            P.GapField.ValueChangedFcn(P.GapField, struct('Value', 2 * before));
            tc.verifyEqual(P.GapSource.Text, 'senin değerin');
            tc.verifyEqual(tc.ctx.toolInputs('cad.assembly').gap, 2 * before);
            length_ = @(x) max(x) - min(x);
            tc.verifyGreaterThan(length_(z()), length_(z0));
            Q = tc.assembly();                                % a project opened again
            tc.verifyEqual(Q.GapField.Value, 2 * before);
            press(P.Buttons.reset);
            tc.verifyEqual(P.GapField.Value, before);
            tc.verifyEmpty(tc.ctx.toolInputs('cad.assembly'));
            tc.verifyEqual(z(), z0, 'AbsTol', 1e-9);
        end

        function testPartsMissingForTheAssembly(tc)
            P = tc.assembly();
            shown(P, true);
            setIncluded(state(P), tc.ctx, 'housing_rear', false);
            shown(P, true);
            press(P.Buttons.run);
            tc.verifyEqual(P.Message.Text, gbd.ui.str('cadrun_assembly_parts', 'tr'));
            tc.verifyEmpty(P.PlaceTable.Data);
            tc.verifyEmpty(tc.ctx.Errors);
        end

        function testStoppedJobKeepsTheReason(tc)
            o = tc.opts('connected');
            o.run = @(J, q) stopped(J);
            P = gbd.tools.cad.AssemblyPage(panelOf(tc), tc.ctx, o);
            shown(P, true);
            press(P.Buttons.run);
            tc.verifyEqual(P.Message.Text, 'CATIA penceresine geç.');
            tc.verifyTrue(logical(P.Buttons.run.Enable));
            tc.verifyFalse(logical(P.Buttons.stop.Enable));
        end

        % ---- the export
        function testExportPageWritesDxfWithoutCatia(tc)
            P = tc.exporting('not_running');
            shown(P, true);
            tc.verifyFalse(logical(P.Buttons.run.Enable));
            for f = {'stp', 'igs', 'stl'}
                tick(P, f{1}, false);
            end
            tc.verifyEqual(tc.ctx.toolInputs('cad.export').formats, 'dxf');
            tc.verifyTrue(logical(P.Buttons.run.Enable));
            press(P.Buttons.run);
            tc.verifyEmpty(tc.ctx.Errors);
            S = state(P);
            d = dir(fullfile(S.Job.user, 'Aktarım', '*.dxf'));
            gears = nnz(~cellfun(@isempty, {S.Plan.parts.gear}));
            drawn = nnz(arrayfun(@gbd.cad.hasSection, S.Plan.parts));
            tc.verifyLessThan(drawn, numel(S.Plan.parts));         % tubes and the manifold have no section
            tc.verifyNumElements(d, drawn + gears + 1);
            said = gbd.calc.shared.say('cadrun_export_no_dxf', numel(S.Plan.parts) - drawn);
            tc.verifySubstring(P.Message.Text, said{1});
            tc.verifySize(P.FileTable.Data, [numel(d), 5]);
            tc.verifyEqual(unique(P.FileTable.Data(:, 5)), {gbd.ui.str('page_state_pass', 'tr')});
            tc.verifySubstring(P.Message.Text, S.Job.user);
            P.FileTable.SelectionChangedFcn(P.FileTable, struct('Selection', 1));
            tc.verifySubstring(P.CheckLabel.Text, P.FileTable.Data{1, 1});
            tc.verifyNotEmpty(rows(P.Checks));
            for f = {'stp', 'igs', 'stl'}
                tick(P, f{1}, true);
            end
            tc.verifyEmpty(tc.ctx.toolInputs('cad.export'));   % as the app has it: nothing for the project
            % once CATIA has written the assembly, the package for ANSYS takes it
            step = fullfile(S.Job.user, 'Aktarım', [assembly(S).normal.file '.stp']);
            writelines("ISO-10303-21;", step);
            Q = gbd.tools.cad.AnsysPage(panelOf(tc), tc.ctx);
            shown(Q, true);
            tc.verifySubstring(Q.GeometryLabel.Text, step);
            tc.verifyEmpty(tc.ctx.Errors);
        end

        function testExportBuildsWhatIsMissingFirst(tc)
            calls = containers.Map({'run', 'export', 'reopen'}, {0, 0, ''});
            o = tc.opts('connected');
            built = o.run;
            o.run = @(J, q) count(calls, 'run', @() built(J, q));
            o.export = @(J, q) count(calls, 'export', @() exported(J, q, calls));
            P = gbd.tools.cad.ExportPage(panelOf(tc), tc.ctx, o);
            shown(P, true);
            press(P.Buttons.run);
            tc.verifyEmpty(tc.ctx.Errors);
            tc.verifyEqual([calls('run'), calls('export')], [1 1]);
            tc.verifyEqual(calls('reopen'), '');
            % the files the stand-in did not write are named as missing, never as passed
            tc.verifySubstring(P.Message.Text, 'Geçmeyen ya da eksik olan');
            P.ReopenBox.ValueChangedFcn(P.ReopenBox, struct('Value', true));
            press(P.Buttons.run);
            tc.verifyEqual([calls('run'), calls('export')], [1 2]);        % the parts are there now
            tc.verifyEqual(calls('reopen'), 'all');
        end

        function testExportGoesOnWithoutAPartWhoseScriptIsGone(tc)
            calls = containers.Map({'run', 'export', 'reopen'}, {0, 0, ''});
            o = tc.opts('connected');
            built = o.run;
            o.run = @(J, q) count(calls, 'run', @() lost(built(J, q)));
            o.export = @(J, q) count(calls, 'export', @() exported(J, q, calls));
            P = gbd.tools.cad.ExportPage(panelOf(tc), tc.ctx, o);
            shown(P, true);
            press(P.Buttons.run);
            tc.verifyEmpty(tc.ctx.Errors);
            tc.verifyEqual([calls('run'), calls('export')], [1 1]);
            tc.verifySubstring(P.Message.Text, 'virüs tarayıcısı');
        end

        function testExportSaysWhenCatiaWaits(tc)
            % a window in CATIA that nobody sees: the page says where to look, in both languages
            o = tc.opts('connected');
            o.export = @(J, q) waiting(J);
            P = gbd.tools.cad.ExportPage(panelOf(tc), tc.ctx, o);
            shown(P, true);
            press(P.Buttons.run);
            tc.verifySubstring(P.Message.Text, 'yanıt bekleyen bir pencere');
            tc.ctx.Lang = 'en';
            relabel(P);
            tc.verifySubstring(P.Message.Text, 'a window that waits for an answer');
        end

        % ---- connection and check
        function testLinkPageShowsTheWholeJob(tc)
            P = tc.assembly();
            shown(P, true);
            press(P.Buttons.run);
            S = state(P);
            gbd.io.writeAtomic(fullfile(S.Job.stage, 'GeriOkuma', 'run.log'), sprintf('%s\n%s\n', ...
                '2026-12-22T16:00:00;RGB-01-001.wsf;ok;4.2;', '2026-12-22T16:01:00;kontrol.wsf;timeout;120.0;Reopen'));
            L = gbd.tools.cad.LinkPage(panelOf(tc), tc.ctx, tc.opts('connected'));
            tc.verifySubstring(L.JobLabel.Text, S.Job.user);
            tc.verifySubstring(L.JobLabel.Text, S.Job.stage);
            r = rows(L.Checks);
            tc.verifySize(r, [numel(S.Plan.parts) + 3, 6]);
            tc.verifyEqual(L.LogTable.Data(:, 3), {'Bitti'; 'Süre doldu'});
            tc.verifySubstring(L.LogLabel.Text, 'Hata ile biten: 1');
            % the same from the folder, on another computer
            other = StubContext();
            other.Result = tc.ctx.Result;
            moved = fullfile(tc.folder, 'taşındı');
            copyfile(S.Job.user, moved);
            other.OpenFile = fullfile(moved, 'job.json');
            Q = gbd.tools.cad.LinkPage(panelOf(tc), other, tc.opts('not_running'));
            press(Q.Buttons.compare);
            tc.verifyEmpty(other.Errors);
            tc.verifyEqual({state(Q).Products.state}, {'pass', 'pass', 'pass'});
            tc.verifySize(rows(Q.Checks), size(r));
        end

        % ---- the slot of the status bar
        function testStatusSlotAtStartupAndWorded(tc)
            app = GearboxDesigner('Visible', 'off');
            tc.addTeardown(@() delete(app));
            b = app.StatusSlots.catia;
            tc.verifyEqual(b.Text, 'CATIA · bağlantıyı kontrol et');
            setLanguage(app, 'en');
            tc.verifyEqual(b.Text, 'CATIA · check the connection');
            gbd.tools.cad.catiaSlot(app, link('connected'));
            tc.verifyEqual(b.Text, 'CATIA · connected (V5 R19 SP4)');
            tc.verifyEqual(b.FontColor, gbd.tools.Page.GREEN);
            setLanguage(app, 'tr');
            tc.verifyEqual(b.Text, 'CATIA · bağlı (V5 R19 SP4)');
            for s = {'not_running', 'no_answer', 'timeout', 'no_cscript'}
                gbd.tools.cad.catiaSlot(app, link(s{1}));
                tc.verifyEqual(b.FontColor, gbd.tools.Page.RED, s{1});
                tc.verifyNotEmpty(char(b.Tooltip));
            end
            press(b);                                          % looks for CATIA and leads to the page
            tc.verifyEqual(currentTool(app), 'cad.link');
        end

        % ---- texts
        function testTextsOfTheDictionary(tc)
            T = gbd.lib.readLibrary(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'data', 'strings', ...
                'cadrun.csv'), {});
            for s = reshape([T.tr; T.en], 1, [])
                tc.verifyEmpty(notationLeaks(s), s);
            end
        end
    end

    methods (Access = private)
        function o = opts(tc, answer, varargin)
            % The stand-ins: a CATIA that answers so and builds everything as planned.
            o = struct('probe', @(q) link(answer), 'run', @(J, q) built(J, q, varargin), ...
                'staging', fullfile(tc.folder, 's'));
        end

        function P = assembly(tc, varargin)
            P = gbd.tools.cad.AssemblyPage(panelOf(tc), tc.ctx, tc.opts('connected', varargin{:}));
        end

        function P = exporting(tc, answer)
            P = gbd.tools.cad.ExportPage(panelOf(tc), tc.ctx, tc.opts(answer));
        end
    end
end

% ================================================================ local functions

function R = built(J, opts, change)
% What gbd.cad.runJob gives for a CATIA that built the scripts of these kinds as planned;
% change of the report of the assembly, {pattern, replacement, how often}.
kinds = {'part', 'assembly'};
if isfield(opts, 'kinds')
    kinds = opts.kinds;
end
list = J.scripts(ismember({J.scripts.kind}, kinds));
A = gbd.cad.assemblyPlan(J.plan);
for k = 1:numel(list)
    opts.progress(k, numel(list), list(k).file);
    assert(~opts.cancel());
end
for folder = {J.stage, J.user}
    for p = J.plan.parts
        gbd.io.writeAtomic(fullfile(folder{1}, 'GeriOkuma', [p.file '.csv']), cadPartReport(p));
    end
    for s = list
        gbd.io.writeAtomic(fullfile(folder{1}, s.result), 'built');
    end
    for w = {'normal', 'exploded', 'motion'}
        file = cadProductReport(A.(w{1}), folder{1});
        if strcmp(w{1}, 'normal') && ~isempty(change)
            c = change{1};
            text = fileread(file);
            delete(file);
            gbd.io.writeAtomic(file, regexprep(text, c{1}, c{2}, c{3}));
        end
    end
    cadProductReport(gbd.cad.fastenerPlan(J.plan), folder{1});
end
runs = repmat(struct('status', 'ok', 'exitCode', 0, 'pid', 1, 'seconds', 1, 'stdout', '', 'stderr', '', ...
    'killed', false, 'step', '', 'stepNo', NaN), 1, numel(list));
C = gbd.cad.compare(J.plan, J.stage);
products = [gbd.cad.compareProduct(A, J.stage, 'normal'), gbd.cad.compareProduct(A, J.stage, 'exploded'), ...
    gbd.cad.compareProduct(A, J.stage, 'motion')];
R = struct('job', J, 'compare', C, 'products', products, 'tree', ...
    gbd.cad.compareTree(J.plan, fullfile(J.stage, 'GeriOkuma', [A.normal.file '.csv'])), ...
    'fasteners', gbd.cad.compareFasteners(J.plan, J.stage), ...
    'report', gbd.cad.batchReport(J.plan, list, runs, C), 'reason_tr', '', 'reason_en', '');
end

function R = withoutCatalogue(R)
% The same of a CATIA that was installed without the parts catalogue.
X = gbd.cad.fastenerPlan(R.job.plan);
line = strcat(X.file, {';start;;;2026-01-02T03:04:05', ';catalogue;;;0', ';end;;;0.4'});
file = fullfile(R.job.stage, 'GeriOkuma', [X.file '.csv']);
delete(file);
gbd.io.writeAtomic(file, strjoin([line, {''}], sprintf('\r\n')));
R.fasteners = gbd.cad.compareFasteners(R.job.plan, R.job.stage);
end

function R = stopped(J)
C = gbd.cad.compare(J.plan, J.stage);
R = struct('job', J, 'compare', C, 'products', [], 'tree', [], 'report', gbd.cad.batchReport(J.plan, J.scripts, [], C), ...
    'reason_tr', 'CATIA penceresine geç.', 'reason_en', 'Go to the CATIA window.');
end

function R = lost(R)
% A run that had to leave out the first script, as another program had removed it.
[~, why] = gbd.cad.lostScripts(R.job, {R.job.scripts(1).file});
[R.stopped, R.reason_tr, R.reason_en] = deal('', why{:});
end

function R = exported(J, opts, calls)
if isfield(opts, 'reopen')
    calls('reopen') = opts.reopen; %#ok<NASGU> a handle
end
R = struct('job', J, 'checks', gbd.cad.checkExports(J, opts.formats), 'failed', [], 'reason_tr', '', 'reason_en', '');
end

function R = waiting(J)
why = gbd.calc.shared.say('cadjob_stop_reopen', 'RGB-montaj.stp', 120);
R = struct('job', J, 'checks', gbd.cad.checkExports(J, {'stp'}), 'failed', [], 'reason_tr', why{1}, 'reason_en', why{2});
end

function R = count(calls, key, fcn)
calls(key) = calls(key) + 1; %#ok<NASGU> a handle
R = fcn();
end

function c = link(state)
% What gbd.cad.probe says, without a look for CATIA.
if strcmp(state, 'connected')
    msg = gbd.calc.shared.say('cadlink_connected', 'V5 R19 SP4');
    action = {'', ''};
else
    msg = gbd.calc.shared.say(['cadlink_' state], '', '');
    action = gbd.calc.shared.say(['cadlink_' state '_action']);
end
c = struct('state', state, 'version', 'V5 R19 SP4', 'msg_tr', msg{1}, 'msg_en', msg{2}, ...
    'action_tr', action{1}, 'action_en', action{2});
end

function p = panelOf(tc)
f = uifigure('Visible', 'off', 'Position', [50 50 1200 760]);
tc.addTeardown(@() delete(f));
p = uipanel(uigridlayout(f, [1 1], 'Padding', [0 0 0 0]), 'BorderType', 'none');
end

function press(b)
b.ButtonPushedFcn(b, []);
end
