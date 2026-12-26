classdef ResultsStoreTest < matlab.unittest.TestCase
    %RESULTSSTORETEST The finished designs kept for the next time (gbd.results): what they are stored
    %   under, that a stored design is the one a run gives, that other inputs or another version of the
    %   calculation leave it aside, what the window says and does with one, and the designs that come
    %   with the app, when they are there (make_results).

    properties
        folder
    end

    methods (TestMethodSetup)
        function open(tc)
            tc.folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
        end
    end

    methods (Test)
        function testStoredDesignIsThatOfARun(tc)
            % the design make_results stores for an engine is opened at once, and the app calculates the
            % same one anew
            library = fullfile(tc.folder, 'library');
            T = make_results('study_t700', library);
            reg = gbd.params.Registry();
            gbd.lib.applyExample(reg, 'study_t700');
            key = gbd.results.key(reg);
            tc.verifyEqual(char(T.key), key);
            app = window(tc, library);
            applyExample(app, 'study_t700');
            start = tic;
            compute(app);
            opening = toc(start);
            tc.assertTrue(app.Result.ok);
            tc.verifyGreaterThan(designSeconds(app), opening);  % what a calculation takes, for the page Sensitivity
            % the formula of the trace waits until its page is opened: it took more than a third of that time
            P = toolPage(app, 'design.trace');
            tc.verifyFalse(contains(P.TraceDetail.HTMLSource, 'src="data:image/png'));
            openTool(app, 'design.trace');
            tc.verifySubstring(P.TraceDetail.HTMLSource, 'src="data:image/png;base64,');
            openTool(app, 'design.result');
            tc.verifyFalse(designStale(app));
            s = storedResult(app);
            tc.assertNotEmpty(s, 'the design of make_results was not found');
            tc.verifyEqual({s.from, s.app, s.sized}, {'library', gbd.version(), false});
            P = toolPage(app, 'design.result');
            tellsOf(tc, app, P, s, 'stored_library');
            first = gbd.diff.keep(app.Result);
            % the sizes found for the housing are stored with it: a new session has them again
            S = sizes(app.Result);
            Q = gbd.results.Store(fullfile(tc.folder, 'results'), 'none');
            setToolInputs(app, 'cad.mounts', S);
            again = window(tc, library);
            applyExample(again, 'study_t700');
            start = tic;
            compute(again);
            openingAgain = toc(start);
            % at once: in the second window, which builds its pages too, but no longer waits for the first
            % call of the functions of MATLAB, as the first one does on a new machine
            tc.verifyEmpty(intersect(builtTools(again), {'design.arch', 'design.view', 'design.trace'}));
            start = tic;                                        % the pages it leaves to their first opening
            cellfun(@(id) toolPage(again, id), {'design.arch', 'design.view', 'design.trace'}, 'UniformOutput', false);
            left = toc(start);
            tc.log(1, sprintf(['a stored design opened in %.1f s, in a second window in %.1f s; ' ...
                'the three pages it no longer builds take %.1f s'], opening, openingAgain, left));
            tc.verifyLessThan(openingAgain, 12);
            tc.verifyTrue(isequaln(toolInputs(again, 'cad.mounts'), S), 'the sizes of the housing did not come back');
            tc.assertNotEmpty(storedResult(again));
            tc.verifyTrue(storedResult(again).sized);
            tc.verifyEqual(gbd.arch.massOf(designResult(again).R.best), gbd.arch.massOf(app.Result.R.best) + 2, 'AbsTol', 1e-9);
            tc.verifySubstring(toolPage(again, 'design.result').Lead.Body, gbd.ui.str('stored_sized', language(again)));
            setToolInputs(again, 'cad.mounts', struct('coupling', 'auto', 'mount', 'auto'));    % taken back on their page
            tc.verifyFalse(storedResult(again).sized);
            tc.verifyEmpty(find(Q, key).sizes);
            setToolInputs(again, 'cad.mounts', S);
            tc.verifyEmpty(again.LastError);
            % the button: a run, though a design is stored
            press(P, 'anew');
            tc.verifyEmpty(storedResult(app));
            tc.verifyFalse(contains(P.Lead.Body, gbd.ui.str('stored_again', 'en')));
            tc.verifyTrue(isequaln(gbd.diff.keep(app.Result), first), 'the stored design is not the one of a run');
            % that run is stored in its turn, with the sizes, which belong to the same design
            rows = numel(app.History);
            compute(app);
            s = storedResult(app);
            tc.assertNotEmpty(s);
            tc.verifyEqual(s.from, 'own');
            tc.verifyTrue(isequaln(gbd.diff.keep(app.Result), first), 'the stored design is another one');
            tc.verifyEqual(numel(app.History), rows, 'the same design takes no new row');
            tellsOf(tc, app, P, s, 'stored_own');
            tc.verifyTrue(isequaln(find(Q, key).sizes, S), 'the sizes are lost when the same design is calculated anew');
            tc.verifyEmpty(app.LastError);
        end

        function testKeyNamesInputsAndVersion(tc)
            reg = gbd.params.Registry();
            gbd.lib.applyExample(reg, 'study_t700');
            k = gbd.results.key(reg);
            tc.verifyMatches(k, '^[0-9a-f]{32}$');
            again = gbd.params.Registry();
            gbd.lib.applyExample(again, 'study_t700');
            tc.verifyEqual(gbd.results.key(again), k);
            tc.verifyNotEqual(gbd.results.key(reg, struct('pitting', 1.3)), k, 'limits of the goal count');
            v = again.value('n_out_rpm');
            again.set('n_out_rpm', v * (1 + 1e-12));
            tc.verifyNotEqual(gbd.results.key(again), k, 'the last digits count');
            again.set('n_out_rpm', v);
            tc.verifyMatches(gbd.results.version(), '^[0-9a-f]{16}$');
        end

        function testStoreKeepsAndFinds(tc)
            Q = gbd.results.Store(fullfile(tc.folder, 'results'), 'none');
            tc.verifyFalse(has(Q, 'a'));
            tc.verifyEmpty(find(Q, 'a'));
            res = designCase('M1');
            goal = struct('designs', [], 'open', []);
            e = gbd.results.pack('a', res, goal, 12, 7);
            keep(Q, e);
            tc.verifyTrue(has(Q, 'a'));
            f = find(Q, 'a');
            tc.verifyEqual({f.from, f.seconds, f.search}, {'own', 12, 7});
            [r, g] = gbd.results.unpack(f);
            tc.verifyTrue(isequaln(r, gbd.diff.keep(res)));
            tc.verifyEqual(g, goal);
            keepCheck(Q, 'a', 'x', auditSample('pass'));
            keepCheck(Q, 'a', 'x', auditSample('fail'));    % the later check of a design takes its place
            f = find(Q, 'a');
            tc.verifyEqual({f.checks.design}, {'x'});
            tc.verifyTrue(isequaln(f.checks.A, auditSample('fail')));
            tc.verifyEmpty(f.sizes);
            keepSizes(Q, 'a', sizes(res));
            f = find(Q, 'a');
            tc.verifyTrue(isequaln(f.sizes, sizes(res)));
            tc.verifyEqual(numel(f.checks), 1);
            % another key, a file that is none, no folder: nothing found, nothing said
            tc.verifyEmpty(find(Q, 'b'));
            tc.verifyEmpty(find(Q, ''));
            gbd.io.writeAtomic(fullfile(tc.folder, 'results', 'c.mat'), 'no such thing');
            tc.verifyWarningFree(@() find(Q, 'c'));
            tc.verifyEmpty(find(Q, 'c'));
            none = gbd.results.Store('', 'none');
            keep(none, e);
            tc.verifyFalse(has(none, 'a'));
        end

        function testDesignsOfSeveralComputers(tc)
            % each engine has its own files, so what several computers made is copied together
            library = fullfile(tc.folder, 'library');
            mkdir(library);
            head = 'engine;key;code;app;time;seconds;layout;mass_kg';
            for id = {'x1', 'x2'}
                e = gbd.results.pack(['k' id{1}], designCase('M1'), [], 1); %#ok<NASGU> saved
                save(fullfile(library, [id{1} '.mat']), 'e');
                gbd.io.writeAtomic(fullfile(library, [id{1} '.csv']), ...
                    sprintf('%s\n%s;k%s;c;1.0.0;2026-12-24;1;M1;80.5\n', head, id{1}, id{1}));
            end
            Q = gbd.results.Store(fullfile(tc.folder, 'own'), library);
            tc.verifyEqual(list(Q).engine, ["x1"; "x2"]);
            tc.verifyEqual(list(Q).mass_kg, [80.5; 80.5]);
            tc.verifyEqual(find(Q, 'kx2').from, 'library');
            keepSizes(Q, 'kx2', sizes(designCase('M1')));    % kept on this computer, still one of the app
            tc.verifyTrue(isfile(fullfile(tc.folder, 'own', 'kx2.mat')));
            tc.verifyEqual(find(Q, 'kx2').from, 'library');
            % one engine by its name, and what has no example is said before anything is calculated
            tc.verifyError(@() make_results('no_such_engine', tc.folder), 'gbd:results:engine');
            X = gbd.lib.examples();
            for id = reshape(setdiff(gbd.lib.engines().id, X.value(X.param == "engine_id")), 1, [])
                tc.verifyError(@() make_results(char(id), tc.folder), 'gbd:results:example');
            end
        end

        function testOldestGoFirst(tc)
            Q = gbd.results.Store(tc.folder, 'none');
            e = gbd.results.pack('0', struct('ok', true, 'params', struct()), [], 1);
            for k = 1:Q.MOST + 2
                e.key = sprintf('k%d', k);
                keep(Q, e);
                java.io.File(fullfile(tc.folder, [e.key '.mat'])).setLastModified(1.7e12 + 1e4 * k);
            end
            e.key = 'last';
            keep(Q, e);
            tc.verifyEqual(numel(dir(fullfile(tc.folder, '*.mat'))), Q.MOST);
            tc.verifyTrue(has(Q, 'last'));
            tc.verifyFalse(has(Q, 'k1'));
        end

        function testVersionFollowsTheCalls(tc)
            % what the listed program files call is listed too, but where a document, a drawing or a page
            % is made from a finished result
            root = fileparts(fileparts(mfilename('fullpath')));
            list = gbd.results.files(root);
            tc.verifyTrue(all(isfile(fullfile(root, list))));
            tc.verifyTrue(all(ismember(["+gbd/run.m", "+gbd/+trace/Recorder.m", "+gbd/+ui/fmt.m", "data/strings.csv", ...
                "data/cad/geometry.csv", "sizing/planet_stage.m"], list)));
            tc.verifyFalse(any(startsWith(list, "legacy/")));      % the published app has no such folder
            tc.verifyFalse(any(contains(list, ["StatusPage", "strings/statuspage", "data/results"])));
            makers = ["+gbd/+prod/", "+gbd/+diff/", "+gbd/+sens/", "+gbd/+maint/", "+gbd/+cad/", "+gbd/+ui/architectureRows.m", ...
                "+gbd/+arch/catalog.m", "+gbd/+audit/criteria.m", "+gbd/+audit/sources.m", "+gbd/+lib/ownData.m"];
            list = list(startsWith(list, "+gbd/"));
            for f = list(~startsWith(list, makers) & ~endsWith(list, ["private/ownData.m", "private/dataOf.m"])).'
                code = regexprep(fileread(fullfile(root, f)), '(^|\n)([^%''"\n]*)%[^\n]*', '$1$2');   % without comments
                for c = reshape(unique(regexp(code, 'gbd(\.\w+)+', 'match')), 1, [])
                    called = fileOf(root, c{1});
                    if called ~= ""
                        tc.verifyTrue(any(list == called), f + " calls " + called);
                    end
                end
            end
        end

        function testDesignsOfTheApp(tc)
            % the designs that come with the app are those of its version; the app works without them
            Q = gbd.results.Store('');
            T = list(Q);
            tc.verifyEqual(T.Properties.VariableNames, {'engine', 'key', 'code', 'app', 'time', 'seconds', 'layout', 'mass_kg'});
            if isempty(T)
                return
            end
            X = gbd.lib.examples();
            % every example the user can choose; one without a name is there for the validation only
            tc.verifyEqual(sort(T.engine), unique(X.example(X.param == "name_tr")));
            for r = 1:height(T)
                reg = gbd.params.Registry();
                gbd.lib.applyExample(reg, char(T.engine(r)));
                if ~duringWork()
                    tc.verifyEqual(char(T.key(r)), gbd.results.key(reg), ...
                        T.engine(r) + " was calculated by an earlier version: run make_results");
                end
                e = find(Q, char(T.key(r)));
                tc.assertNotEmpty(e);
                tc.verifyEqual(e.from, 'library');
                tc.verifyTrue(e.res.ok);
                tc.verifyEqual(gbd.arch.massOf(e.res.R.best), T.mass_kg(r), 'AbsTol', 1e-3);
            end
        end

        function testStoredMassIsStillThatOfTheProgram(tc)
            % while the program changes: the engine that is calculated fastest, within 1 % of the mass (a
            % preliminary design is not more exact than that)
            tc.assumeTrue(duringWork(), 'the designs are those of this program: testDesignsOfTheApp');
            T = list(gbd.results.Store(''));
            tc.assumeNotEmpty(T);
            [~, r] = min(T.seconds);
            reg = gbd.params.Registry();
            gbd.lib.applyExample(reg, char(T.engine(r)));
            res = gbd.size.settle(gbd.run(reg));
            tc.verifyEqual(gbd.arch.massOf(res.R.best), T.mass_kg(r), 'RelTol', 0.01, char(T.engine(r)));
        end
    end
end

% ================================================================ local functions

function app = window(tc, library)
app = GearboxDesigner('Visible', 'off', 'Results', gbd.results.Store(fullfile(tc.folder, 'results'), library));
tc.addTeardown(@delete, app);
end

function tellsOf(tc, app, P, s, key)
% The page of the result says in both languages where it comes from, its day and how to calculate anew.
for lang = {'tr', 'en'}
    setLanguage(app, lang{1});
    start = extractBefore(gbd.ui.str(key, lang{1}), '%');
    for t = {start, gbd.ui.str('stored_again', lang{1}), gbd.ui.day(s.time, lang{1})}
        tc.verifySubstring(P.Lead.Body, t{1});
    end
end
end

function S = sizes(res)
% Sizes of the housing as the page cad.mounts keeps them, 2 kg more than the first ones.
n = numel(gbd.calc.housingfea.zoneNames());
S = struct('coupling', 'auto', 'mount', 'auto', 'of', gbd.tools.cad.designMark(res), 'mass', [10 12], ...
    'walls', table(repmat(6, n, 1), repmat(7, n, 1), 'VariableNames', {'before', 'after'}));
end

function f = fileOf(root, name)
% The program file a dotted name leads to, "" for none: 'gbd.ui.str' and 'gbd.trace.Recorder.x'.
f = "";
q = strsplit(name, '.');
for n = numel(q):-1:2
    p = strjoin(["+" + q(1:n - 1), string(q{n}) + ".m"], '/');
    if isfile(fullfile(root, p))
        f = p;
        return
    end
end
end
