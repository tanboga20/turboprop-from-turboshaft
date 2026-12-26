classdef CadRunnerTest < matlab.unittest.TestCase
    %CADRUNNERTEST The runner of the CATIA scripts (gbd.cad.runScript) and the probe of the
    %   connection (gbd.cad.probe), without CATIA. The scripts are run by the 32-bit script
    %   host of Windows; those that ask a CATIA are left out while one is open, so that no
    %   test touches it. The answers of a CATIA are played by small scripts.

    methods (TestClassSetup)
        function scriptHost(tc)
            tc.assumeNotEmpty(gbd.cad.cscriptPath(), 'No 32-bit script host on this computer.');
        end
    end

    methods (Test)

        % ---- the runner
        function testOkScriptReturnsItsOutput(tc)
            r = gbd.cad.runScript(fixture('echo.vbs'), 30);
            tc.verifyEqual({r.status, r.stdout, r.stderr, r.exitCode, r.killed}, {'ok', 'ok;1.5', '', 0, false});
            tc.verifyGreaterThan(r.pid, 0);
            tc.verifyGreaterThan(r.seconds, 0);
            tc.verifyLessThan(r.seconds, 30);
        end

        function testExitCodes(tc)
            r = gbd.cad.runScript(fixture('exit3.vbs'), 30);
            tc.verifyEqual({r.status, r.exitCode, r.killed}, {'script_error', 3, false});
            r = gbd.cad.runScript(script(tc, 'WScript.Quit 2'), 30);
            tc.verifyEqual({r.status, r.exitCode}, {'no_catia', 2});
            r = gbd.cad.runScript(script(tc, 'WScript.Quit 4'), 30);
            tc.verifyEqual({r.status, r.exitCode}, {'script_error', 4});
        end

        function testUnhandledErrorIsNeverOk(tc)
            % the host ends such a script with exit code 0; its message says where it stopped
            r = gbd.cad.runScript(script(tc, {'WScript.Echo "before"', 'x = 1 / 0', 'WScript.Echo "after"'}), 30);
            tc.verifyEqual({r.status, r.exitCode, r.stdout}, {'script_error', 0, 'before'});
            tc.verifySubstring(r.stderr, '(3, 1)');
            % a script that is not VBScript
            r = gbd.cad.runScript(script(tc, 'Dim a('), 30);
            tc.verifyEqual(r.status, 'script_error');
            tc.verifySubstring(r.stderr, '(2, ');
        end

        function testAScriptThatIsNotThereHasItsOwnState(tc)
            % a virus scanner may have taken the script before its run
            r = gbd.cad.runScript(fullfile(newFolder(tc), 'no_such_script.vbs'), 30);
            tc.verifyEqual({r.status, r.exitCode, r.killed}, {'no_script', NaN, false});
        end

        function testTimeoutKillsOnlyItsOwnProcess(tc)
            info = System.Diagnostics.ProcessStartInfo(gbd.cad.cscriptPath(), ...
                sprintf('//nologo "%s"', fixture('sleep.vbs')));
            info.UseShellExecute = false;
            info.CreateNoWindow = true;
            bystander = System.Diagnostics.Process.Start(info);
            tc.addTeardown(@() stop(bystander));
            r = gbd.cad.runScript(fixture('sleep.vbs'), 2);
            tc.verifyEqual({r.status, r.exitCode, r.killed}, {'timeout', NaN, true});
            tc.verifyGreaterThanOrEqual(r.seconds, 1.9);
            tc.verifyLessThan(r.seconds, 12);
            tc.verifyFalse(bystander.HasExited, 'the other script goes on');
            tc.verifyNotEqual(r.pid, double(bystander.Id));
            tc.verifyFalse(isAlive(r.pid), 'its own process is gone');
        end

        function testStoppedRunNamesItsStep(tc)
            % the script writes its step down before it starts it, as those of a job do
            job = newFolder(tc);
            mkdir(job, 'Betikler');
            mkdir(job, 'GeriOkuma');
            keep = {'Sub Step(n, name)', ...
                'root = CreateObject("Scripting.FileSystemObject").GetParentFolderName(WScript.ScriptFullName)', ...
                'Set f = CreateObject("Scripting.FileSystemObject").CreateTextFile(root & "\..\GeriOkuma\gear.step", True)', ...
                'f.WriteLine "2026-12-22T03:00:00;" & n & ";" & name', 'f.Close', 'End Sub', ...
                'Step 1, "NewPart"', 'Step 2, "Blank"'};
            file = fullfile(job, 'Betikler', 'gear.vbs');
            log = fullfile(job, 'GeriOkuma', 'run.log');
            writeScript(file, [keep, {'WScript.Sleep 60000', 'Step 3, "Teeth"'}]);
            r = gbd.cad.runScript(file, 3, struct('log', log));
            tc.verifyEqual({r.status, r.step, r.stepNo}, {'timeout', 'Blank', 2});
            tc.verifyMatches(fileread(log), ';gear\.vbs;timeout;\d+\.\d;Blank\s*$');
            writeScript(file, [keep, {'WScript.Quit 3'}]);
            r = gbd.cad.runScript(file, 30);
            tc.verifyEqual({r.status, r.step, r.stepNo}, {'script_error', 'Blank', 2});
            % a run that went well was in none, and an older file is of an earlier run
            writeScript(file, keep);
            r = gbd.cad.runScript(file, 30);
            tc.verifyEqual({r.status, r.step, r.stepNo}, {'ok', '', NaN});
            pause(0.5);
            writeScript(file, {'WScript.Quit 3'});
            r = gbd.cad.runScript(file, 30);
            tc.verifyEqual({r.status, r.step, r.stepNo}, {'script_error', '', NaN});
            % a file cut off half way tells nothing
            writeScript(file, [strrep(keep, '& n & ";" & name', '& n'), {'WScript.Quit 3'}]);
            r = gbd.cad.runScript(file, 30);
            tc.verifyEqual(r.step, '');
        end

        function testLongOutputDoesNotBlock(tc)
            % far more than a pipe holds, on both outputs, the errors first
            r = gbd.cad.runScript(script(tc, {'For k = 1 To 4000', ...
                'WScript.StdErr.WriteLine "e" & k & String(100, "x")', 'Next', 'For k = 1 To 4000', ...
                'WScript.StdOut.WriteLine "o" & k & String(100, "y")', 'Next'}), 60);
            tc.verifyFalse(r.killed);
            tc.verifyEqual(r.exitCode, 0);
            out = splitlines(string(r.stdout));
            errors = splitlines(string(r.stderr));
            tc.verifyNumElements(out, 4000);
            tc.verifyNumElements(errors, 4000);
            tc.verifyEqual([out(end), errors(end)], ...
                ["o4000" + string(repmat('y', 1, 100)), "e4000" + string(repmat('x', 1, 100))]);
        end

        function testOutputBeforeATimeoutIsKept(tc)
            r = gbd.cad.runScript(script(tc, {'WScript.Echo "step 1"', 'WScript.Sleep 60000'}), 3);
            tc.verifyEqual({r.status, r.stdout}, {'timeout', 'step 1'});
        end

        function testLettersOutsideASCII(tc)
            % two letters that the console pages of Turkish, English and West European
            % computers all have
            r = gbd.cad.runScript(script(tc, {'WScript.Echo ChrW(252) & ChrW(233)', ...
                'Err.Raise 1001, "catlib", ChrW(252) & " missing"'}), 30);
            tc.verifyEqual({r.status, r.stdout}, {'script_error', 'üé'});
            tc.verifySubstring(r.stderr, 'ü missing');
        end

        function testPathWithSpacesAndRelativePath(tc)
            folder = fullfile(newFolder(tc), 'a folder');
            mkdir(folder);
            copyfile(fixture('echo.vbs'), fullfile(folder, 'my echo.vbs'));
            r = gbd.cad.runScript(strrep(fullfile(folder, 'my echo.vbs'), '\', '/'), 30);
            tc.verifyEqual(r.stdout, 'ok;1.5');
            tc.applyFixture(matlab.unittest.fixtures.CurrentFolderFixture(folder));
            r = gbd.cad.runScript('my echo.vbs', 30);
            tc.verifyEqual(r.stdout, 'ok;1.5');
        end

        function testMissingCscriptReported(tc)
            r = gbd.cad.runScript(fixture('echo.vbs'), 30, struct('cscript', 'C:\yok\cscript.exe'));
            tc.verifyEqual({r.status, r.exitCode, r.pid, r.killed}, {'no_cscript', NaN, NaN, false});
            % a file that is no program does not start
            r = gbd.cad.runScript(fixture('echo.vbs'), 30, struct('cscript', fixture('echo.vbs')));
            tc.verifyEqual(r.status, 'no_cscript');
            tc.verifyNotEmpty(r.stderr);
        end

        function testRunLogAppended(tc)
            file = fullfile(newFolder(tc), 'run.log');
            opts = struct('log', file);
            gbd.cad.runScript(fixture('echo.vbs'), 30, opts);
            gbd.cad.runScript(fixture('exit3.vbs'), 30, opts);
            lines = readlines(file, 'EmptyLineRule', 'skip');
            tc.assertNumElements(lines, 2);
            time = '\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d';
            tc.verifyMatches(lines(1), ['^' time ';echo\.vbs;ok;\d+\.\d;$']);
            tc.verifyMatches(lines(2), ['^' time ';exit3\.vbs;script_error;\d+\.\d;$']);
            % the run counts, not its log
            opts.log = fullfile(tempdir, 'no_such_folder', 'run.log');
            r = tc.verifyWarning(@() gbd.cad.runScript(fixture('echo.vbs'), 30, opts), 'gbd:cad:log');
            tc.verifyEqual(r.status, 'ok');
        end

        % ---- the probe
        function testProbeWithoutCatiaSaysWhatToDo(tc)
            c = gbd.cad.probe(struct('running', false, 'script', fixture('exit3.vbs')));
            tc.verifyEqual({c.state, c.version}, {'not_running', ''});
            tc.verifySubstring(c.action_tr, 'CATIA V5''i kendin aç');
            tc.verifySubstring(c.action_tr, 'uygulama CATIA''yı başlatmaz');
            tc.verifySubstring(c.action_en, 'does not start CATIA');
            tc.assumeFalse(catiaIsOpen(), 'CATIA is open: the probe itself is left to CatiaCadTest.');
            tc.verifyEqual(gbd.cad.probe(), c);
        end

        function testProbeScriptWithoutCatia(tc)
            % the script as shipped, where no CATIA is open: it says so and starts none
            tc.assumeFalse(catiaIsOpen(), 'CATIA is open.');
            r = gbd.cad.runScript(probeScript(), 60);
            tc.verifyEqual({r.status, r.exitCode}, {'no_catia', 2});
            tc.verifyMatches(r.stdout, '^no_catia;-?\d+$');
            tc.verifyFalse(catiaIsOpen());
            c = gbd.cad.probe(struct('running', true));
            tc.verifyEqual(c.state, 'no_answer');
            tc.verifySubstring(c.msg_tr, extractAfter(r.stdout, ';'));
        end

        function testProbeStates(tc)
            ask = @(text, varargin) gbd.cad.probe(struct('running', true, 'script', script(tc, text), varargin{:}));
            c = ask('WScript.Echo "ok;5;19;4"');
            tc.verifyEqual({c.state, c.version, c.action_tr, c.action_en}, {'connected', 'V5 R19 SP4', '', ''});
            tc.verifyEqual({c.msg_tr, c.msg_en}, {'CATIA V5 R19 SP4 bağlı.', 'Connected to CATIA V5 R19 SP4.'});
            c = ask({'WScript.Echo "no_catia;429"', 'WScript.Quit 2'});
            tc.verifyEqual(c.state, 'no_answer');
            tc.verifySubstring(c.msg_tr, '429');
            tc.verifySubstring(c.action_tr, '64 bit');
            tc.verifySubstring(c.action_tr, 'komut');
            c = ask('WScript.Sleep 60000', 'timeout_s', 1);
            tc.verifyEqual(c.state, 'timeout');
            tc.verifySubstring(c.msg_en, 'within 1 s');
            % the host does not run the script: its own words are passed on
            c = ask({'WScript.StdErr.WriteLine "switched off"', 'WScript.Quit 1'});
            tc.verifyEqual(c.state, 'no_cscript');
            tc.verifySubstring(c.msg_en, 'switched off');
            % the script of the question itself is gone
            c = gbd.cad.probe(struct('running', true, 'script', fullfile(newFolder(tc), 'gone.vbs')));
            tc.verifyEqual(c.state, 'no_script');
            tc.verifySubstring(c.action_tr, 'Windows Güvenliği');
            tc.verifySubstring(c.action_en, 'Windows Security');
            % an answer in another form never counts as a connection
            c = ask('WScript.Echo "ok"');
            tc.verifyEqual(c.state, 'no_cscript');
            c = gbd.cad.probe(struct('cscript', '', 'running', true));
            tc.verifyEqual(c.state, 'no_cscript');
        end

        function testProbeScriptNeverStartsCatia(tc)
            text = fileread(probeScript());
            tc.verifyTrue(startsWith(text, ['SetLocale 1033' newline]) || startsWith(text, sprintf('SetLocale 1033\r\n')));
            tc.verifyTrue(contains(text, 'GetObject(, "CATIA.Application")'));
            tc.verifyFalse(contains(text, {'CreateObject', 'Shell', 'Documents', '.Close', 'Quit 0'}, 'IgnoreCase', true));
            tc.verifyLessThan(double(text), 128);
        end

        function testTexts(tc)
            % every row of the dictionary reads without a symbol in its source form
            T = gbd.lib.readLibrary(fullfile(root(), 'data', 'strings', 'cadlink.csv'), {});
            for s = reshape([T.tr; T.en], 1, [])
                tc.verifyEmpty(notationLeaks(s), s);
            end
        end
    end
end

function f = root()
f = fileparts(fileparts(mfilename('fullpath')));
end

function f = fixture(name)
f = fullfile(root(), 'tests', 'fixtures', 'cad', name);
end

function f = probeScript()
f = fullfile(root(), 'cad_templates', 'probe.vbs');
end

function f = script(tc, lines)
% A script of these lines after the locale, as those of the app begin, in a folder of its own.
f = fullfile(newFolder(tc), 'script.vbs');
writeScript(f, cellstr(lines));
end

function writeScript(file, lines)
gbd.io.writeAtomic(file, strjoin([{'SetLocale 1033'}, lines, {''}], sprintf('\r\n')));
end

function f = newFolder(tc)
f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
end

function tf = catiaIsOpen()
tf = System.Diagnostics.Process.GetProcessesByName('CNEXT').Length > 0;
end

function tf = isAlive(pid)
try
    tf = ~System.Diagnostics.Process.GetProcessById(int32(pid)).HasExited;
catch
    tf = false;
end
end

function stop(p)
% Ends a process this test has started, through its own object.
if ~p.HasExited
    p.Kill();
end
p.Dispose();
end
