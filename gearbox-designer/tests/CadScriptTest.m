classdef CadScriptTest < matlab.unittest.TestCase
    %CADSCRIPTTEST The CATIA scripts of the part plans and the jobs they run in
    %   (gbd.cad.vbs, gbd.cad.writeJob, stageJob, collectJob, runJob, stagingRoot and
    %   cad_templates/catlib.vbs). No CATIA is needed; some tests run small scripts with the
    %   32-bit script host. That CATIA builds what the scripts say is CatiaCadTest's.

    properties (TestParameter)
        % cadKindsPlan, a part of every kind; cadEditedPlan, every operation of the part editor; and
        % the designs of the architectures (gbd.cad.partPlan)
        plan = {'kinds', 'edited', 'M0', 'M1', 'M2', 'M3', 'M4'}
    end

    properties (Constant)
        ROUTINE = struct('Shaft', 'RevolveProfile', 'Pad', 'Pad(Path|Circles)Z', ...
            'Pocket', 'Pocket(PathZ|CirclesZ|Radial)', 'CircPattern', 'CircPatternZ', ...
            'CloseSurface', 'HelicalSpace', 'Remove', 'RemoveTool', 'Groove', 'GrooveProfile', ...
            'Drill', 'DrillBetween', 'Fillet', 'PadRadial')
    end

    properties
        Root                               % a temporary folder with a Turkish name in it
    end

    methods (TestMethodSetup)
        function makeRoot(tc)
            f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            tc.Root = f.Folder;
        end
    end

    methods (Test)

        % ---- literals and paths
        function testTextsStandAsTheyAreRead(tc)
            tc.verifyEqual(gbd.cad.vbs.lit('Dişli "İğ"'), '"Dişli ""İğ"""');
            tc.verifyEqual(gbd.cad.vbs.lit(sprintf('a\nb')), '"a b"');
            tc.verifyEqual(gbd.cad.vbs.lit(''), '""');
            tc.verifyEqual(gbd.cad.vbs.lit("plain"), '"plain"');
            tc.verifyFalse(contains(gbd.cad.vbs.lit('a]]>b'), ']]>'));     % it would end the script in its file
        end

        function testScriptHostReadsTextsAndTable(tc)
            % the 32-bit script host reads the letters of a script and of its table whole, and the
            % numbers with a decimal point, on a Windows of any language
            name = ['Dişli İğ ]]> "' char([937 28450])];
            data = gbd.cad.vbs.table({'feature', 'edge', 'kind', 'x'}, {'Çığ', 1, 'line', 264.375; 'Çığ', 2, 'line', -1.5e-7});
            folder = tc.jobWith('letters', sprintf(['For Each c In RowsOf("Çığ")\nWScript.Echo TypeName(c(3)) & " " & c(3) * 2\nNext\n' ...
                't = %s\nFor k = 1 To Len(t)\ns = s & " " & AscW(Mid(t, k, 1))\nNext\nWScript.Echo s\n'], ...
                gbd.cad.vbs.lit(name)), data);
            r = gbd.cad.runScript(fullfile(folder, 'Betikler', 'letters.wsf'), 30);
            tc.verifyEqual(r.stdout, sprintf('Double 528.75\r\nDouble -0.0000003\r\n %s', strjoin(string(double(name)), ' ')), r.stderr);
        end

        function testTableIsOneRowALine(tc)
            data = gbd.cad.vbs.table({'a', 'b'}, {'Diş', 1 / 3; '', -1e-17});
            tc.verifyEqual(data, sprintf('%sa;b\r\nDiş;0.3333333333\r\n;0\r\n', char(65279)));
            tc.verifyError(@() gbd.cad.vbs.table({'a'}, {'x;y'}), 'gbd:cad:vbsTable');
            tc.verifyError(@() gbd.cad.vbs.table({'a'}, {NaN}), 'gbd:cad:vbsNumber');
        end

        function testNumbersUseDotUnderTurkishLocale(tc)
            before = java.util.Locale.getDefault();
            back = onCleanup(@() java.util.Locale.setDefault(before));
            java.util.Locale.setDefault(java.util.Locale('tr', 'TR'));
            tc.verifyEqual(gbd.cad.vbs.num(1234.5), '1234.5');
            tc.verifyEqual(gbd.cad.vbs.num(1e-7), '1e-07');
            tc.verifyEqual(gbd.cad.vbs.num(-3), '-3');
            P = cadKindsPlan();
            [txt, data] = gbd.cad.vbs.partScript(P.parts(1));
            % every number of a call is followed by ', ', ')' or the end of the line
            tc.verifyEmpty(regexp([txt data], '\d,\d', 'once'));
            for x = {NaN, Inf, [1 2], 'a', 1i, []}
                tc.verifyError(@() gbd.cad.vbs.num(x{1}), 'gbd:cad:vbsNumber');
            end
        end

        function testRibIsDrawnInItsOwnPlane(tc)
            % a rib of the housing: its direction, its thickness and the four corners (r, z) of its
            % outline; the routine built three of them in CATIA V5 R19 with the planned volume
            P = gbd.cad.partPlan(designCase('M4'));
            p = P.parts(strcmp({P.parts.id}, 'housing_front'));
            txt = gbd.cad.vbs.partScript(p);
            ribs = p.features(startsWith({p.features.name}, 'Rib_'));
            tc.assertNotEmpty(ribs);
            line = regexp(txt, 'PadGusset "Rib_\d+", ([^\r\n]*)', 'tokens');
            tc.assertNumElements(line, numel(ribs));
            for k = 1:numel(ribs)
                a = ribs(k).args;
                x = str2double(regexp(line{k}{1}, '-?[\d.]+(e[-+]?\d+)?', 'match'));
                tc.verifyEqual(x, [a.angle, a.t, a.r(1), a.z(1), a.r(2), a.z(1), a.r(3), a.z(2), a.r(1), a.z(2)], 'AbsTol', 1e-6);
            end
            lib = readText(templateFile());
            tc.verifySubstring(lib, 'Sub PadGusset(name, angleDeg, t, corners)');
        end

        function testPathsAreClosedAndTrue(tc)
            % the tables of the scripts read back: each edge is the edge of the plan
            parts = {cadKindsPlan().parts, cadEditedPlan().parts};
            for p = [parts{:}]
                for f = p.features
                    if isfield(f.args, 'profile')
                        seg = f.args.profile;
                    elseif isfield(f.args, 'sketch')
                        seg = f.args.sketch;
                    elseif isfield(f.args, 'outline') && ~isempty(f.args.outline)
                        seg = f.args.outline;
                    else
                        continue
                    end
                    e = edgesOf(rowsOf(seg));
                    tc.assertNumElements(e, numel(seg), p.id);
                    for k = 1:numel(e)
                        if strcmp(e(k).type, 'circle')
                            v = seg(k).p(1, :) - seg(k).c;
                            tc.verifyEqual(e(k).x, [seg(k).c, hypot(v(1), v(2))], 'AbsTol', 1e-7);
                            continue
                        end
                        want = reshape(seg(k).p.', 1, []);
                        if strcmp(seg(k).type, 'arc')
                            want = [want, seg(k).c]; %#ok<AGROW>
                            tc.verifyEqual(e(k).ccw, seg(k).ccw, p.id);
                        end
                        tc.verifyEqual(e(k).type, seg(k).type, p.id);
                        tc.verifyEqual(e(k).x, want, 'AbsTol', 1e-7, p.id);
                    end
                end
            end
            full = struct('type', 'arc', 'p', [1 0; 1 0], 'c', [0 0], 'ccw', true);
            tc.verifyEqual(gbd.cad.vbs.pathRows('a', full, 'yz'), {'a', 1, 'circle', [], [], [], [], [], [], [], 0, 0, 1});
            tc.verifyError(@() gbd.cad.vbs.pathRows('a', [full, full], 'xy'), 'gbd:cad:vbsPath');
        end

        function testToothSpaceHasSplineFlanks(tc)
            % the tool of a gear with the root below the base circle: six edges, the flanks
            % splines through the points of the plan, the ends arcs about the axis
            P = cadKindsPlan();
            p = P.parts(strcmp({P.parts.id}, 'sun'));
            a = p.features(2).args;
            e = edgesOf(rowsOf(a));
            tc.verifyEqual({e.type}, {a.edges.type});
            tc.verifyEqual({e.type}, {'line', 'spline', 'arc', 'spline', 'line', 'arc'});
            tc.verifyEqual(e(2).x, reshape(a.points(a.edges(2).i0:a.edges(2).i1, :).', 1, []), 'AbsTol', 1e-7);
            for k = 1:numel(e)
                [~, last] = endsOf(e(k));
                tc.verifyEqual(last, endsOf(e(mod(k, numel(e)) + 1)), 'AbsTol', 1e-9);
            end
            tc.verifyEqual([e(3).ccw, e(6).ccw], [true false]);
            tc.verifyEqual([e(3).x(5:6), e(6).x(5:6)], [0 0 0 0]);
        end

        function testHelicalSpaceStartsOnItsHelix(tc)
            % the section lies at the start of the cutter, turned back by the length before the
            % tooth face, so that the space is centred on +Y at the face: clockwise for a right
            % hand, the other way for a left one
            P = cadKindsPlan();
            for row = {'pinion', 'gear'; -1, 1}
                p = P.parts(strcmp({P.parts.id}, row{1}));
                a = p.features(2).args;
                [txt, data] = gbd.cad.vbs.partScript(p);
                call = callOf(txt, 'HelicalSpace', 'SpaceSolid');
                tail = regexp(call, 'PathOf\("SpaceSolid"\), (.*)$', 'tokens', 'once');
                v = strsplit(tail{1}, ', ');
                x = str2double(v([1 2 3 5 6]));
                tc.verifyEqual(v{4}, char(string(row{2} < 0).replace(["true" "false"], ["True" "False"])));
                turn = row{2} * 2 * pi * (a.z0 - x(4)) / a.lead;
                tc.verifyGreaterThan(a.z0 - x(4), 0);
                tc.verifyEqual(x(1:2), a.radius * [-sin(turn), cos(turn)], 'AbsTol', 1e-7);
                tc.verifyEqual(x(3), a.lead, 'RelTol', 1e-9);
                tc.verifyGreaterThan(x(5), a.z1);
                % the section keeps its shape about that line
                e = edgesOf(cadTable(data, 'SpaceSolid'));
                pt = reshape(e(1).x, 2, []).';
                R = [cos(turn), -sin(turn); sin(turn), cos(turn)];
                tc.verifyEqual(pt(1, :), (R * a.points(1, :).').', 'AbsTol', 1e-7);
            end
        end

        function testCutterStaysOffTheShaft(tc)
            % beside a collar that is thicker than the root circle the cutter goes half way, and
            % not past the face where the collar touches it
            G = struct('z', 31, 'mn', 2, 'alpha_n', 20, 'b', 40);
            seg = @(rz) arrayfun(@(k) struct('type', 'line', 'p', rz([k, mod(k, size(rz, 1)) + 1], :), ...
                'c', [], 'ccw', false), 1:size(rz, 1));
            for gap = [0 0.8 30]
                S.profile = seg([10 0; 20 0; 20 5; 30 5; 30 40 - gap; 20 40 - gap; 20 120; 10 120]);
                S.z0 = 40;
                p = gbd.cad.part.gear('pinion', G, [], struct('shaft', S));
                p.file = 'a';
                p.partNo = 'a';
                call = callOf(gbd.cad.vbs.partScript(p), 'PocketPathZ', 'Space');
                z = regexp(call, 'PathOf\("Space"\), (\S+), (\S+)$', 'tokens', 'once');
                tc.verifyEqual(str2double(z), [40 - min(1, gap / 2), 81], 'AbsTol', 1e-9);
            end
        end

        function testCutsAcrossARadius(tc)
            % a keyway, a cross hole and the fillets at the posts of a carrier: angle, depth and the measurement of what each took away;
            % every number of the axes of its sketch has a decimal point, as R19 reads a whole
            % number there as no number
            P = cadEditedPlan();
            p = P.parts(strcmp({P.parts.id}, 'mid_shaft'));
            txt = gbd.cad.vbs.partScript(p);
            for f = p.features
                if isfield(f.args, 'sketch')
                    x = regexp(callOf(txt, 'PocketRadial', f.name), '"\), (\S+), (\S+), (\S+)$', 'tokens', 'once');
                    tc.verifyEqual(str2double(x), [f.args.angle_deg, f.args.r0, f.args.r1], 'AbsTol', 1e-7, f.name);
                end
                tc.verifyNumElements(regexp(txt, ['^MeasureChange "' f.name '"\r'], 'lineanchors'), 1, f.name);
            end
            axes = regexp(templateText(), 'SetAbsoluteAxisData Array\(([^\n]*)\)\n', 'tokens', 'once');
            v = strtrim(strsplit(axes{1}, ','));
            tc.verifyNumElements(v, 9);
            tc.verifyTrue(all(cellfun(@isempty, regexp(v, '^\d+$', 'once'))));
            % a part as the design has it is not measured feature by feature
            tc.verifyFalse(contains(gbd.cad.vbs.partScript(cadKindsPlan().parts(1)), 'MeasureChange'));
        end

        % ---- the scripts of a plan
        function testScriptsArePlain(tc, plan)
            % a script names its libraries, its letters stand as they are read, no line of it is
            % code in disguise, and every step says in words what it does
            P = tc.planOf(plan);
            P = gbd.cad.numbering(P, [], 'Dişli Kutusu');
            J = gbd.cad.writeJob(P, tc.Root, tc.staging());
            tc.verifyTrue(startsWith(templateText(), ['SetLocale 1033' newline]));
            for s = tc.scriptsOf(J)
                tc.verifyTrue(all(s.name < 128), s.name);
                tc.verifyFalse(contains(s.text, {'ExecuteGlobal', 'Execute ', 'Eval(', 'ChrW('}, 'IgnoreCase', true), s.name);
                if strcmp(s.name, 'catlib.vbs')
                    tc.verifyTrue(all(s.bytes < 128));
                    continue
                end
                line = strsplit(s.text, sprintf('\r\n'));
                tc.verifyEqual(line(1:3), {'<?xml version="1.0" encoding="utf-8"?>', '<job>', ...
                    '<script language="VBScript" src="catlib.vbs"/>'}, s.name);
                tc.verifyTrue(contains(s.text, sprintf(''' %s - ', s.name)), s.name);
                tc.verifyLessThan(max(cellfun(@numel, line)), 250, s.name);
                k = find(startsWith(line, 'BeginStep '));
                tc.verifyTrue(all(startsWith(line(k - 1), ''' ')), s.name);
                file = fullfile(J.stage, 'Betikler', [extractBefore(s.name, '.wsf') '.csv']);
                tc.verifyEqual(readBytes(file).', readBytes(strrep(file, J.stage, J.user)).');
                tc.verifyNotEmpty(cadTable(fileread(file, 'Encoding', 'UTF-8')), s.name);
            end
            tc.verifyTrue(all(readBytes(fullfile(J.user, 'run_all.bat')) < 128));
            % the Turkish number and name reach CATIA whole
            txt = readText(fullfile(J.user, 'Betikler', J.scripts(1).file));
            tc.verifySubstring(txt, sprintf('NewPart "%s", "%s"', P.parts(1).partNo, P.parts(1).name_tr));
            tc.verifySubstring(txt, 'Dişli Kutusu');
        end

        function testEveryPlannedFeatureCreatedOnceByName(tc, plan)
            P = tc.planOf(plan);
            for p = P.parts
                [txt, data] = gbd.cad.vbs.partScript(p);
                at = zeros(1, numel(p.features));
                for k = 1:numel(p.features)
                    f = p.features(k);
                    routine = tc.ROUTINE.(f.type);
                    if isfield(f.args, 'angle')
                        routine = 'PadGusset';                       % a rib of the housing
                    end
                    hit = regexp(txt, sprintf('^%s "%s"[,\\r]', routine, f.name), 'lineanchors');
                    tc.assertNumElements(hit, 1, [p.id ' ' f.name]);
                    at(k) = hit;
                    tc.verifyNumElements(strfind(txt, sprintf('BeginStep "%s"', f.name)), 1, [p.id ' ' f.name]);
                    % its list in the table is there, and the script asks for no other
                    for name = regexp(callOf(txt, routine, f.name), 'Of\("([^"]+)"\)', 'tokens')
                        tc.verifyEqual(name{1}{1}, f.name, p.id);
                        tc.verifyNotEmpty(cadTable(data, f.name), [p.id ' ' f.name]);
                    end
                    if strcmp(f.type, 'CircPattern')
                        tc.verifySubstring(txt, sprintf('CircPatternZ "%s", "%s", %d, ', f.name, f.args.of, f.count));
                    end
                end
                tc.verifyTrue(issorted(at), p.id);
                % nothing else is built
                tc.verifyNumElements(regexp(txt, ['^(' strjoin(struct2cell(tc.ROUTINE), '|') '|PadGusset) '], ...
                    'lineanchors'), numel(at), p.id);
            end
        end

        function testEveryPlannedReferenceCreatedOnce(tc, plan)
            P = tc.planOf(plan);
            for p = P.parts
                [txt, data] = gbd.cad.vbs.partScript(p);
                tc.verifyNumElements(strfind(txt, 'AddRefs RowsOf("Refs")'), 1, p.id);
                row = cadTable(data, 'Refs');
                tc.verifyEqual(row(:, 2).', {p.refs.name}, p.id);
                word = strrep({p.refs.type}, 'line', 'axis');
                tc.verifyEqual(row(:, 3).', word, p.id);
                k = strcmp({p.refs.type}, 'plane');
                tc.verifyEqual(str2double(row(k, 6)).', [p.refs(k).z], 'AbsTol', 1e-7, p.id);
            end
            % the axis of a pin hole goes through its centre and the whole part
            p = P.parts(strcmp({P.parts.id}, 'carrier'));
            if ~isempty(p)
                r = p.refs(strcmp({p.refs.name}, 'AXIS_P2'));
                [~, data] = gbd.cad.vbs.partScript(p);
                row = cadTable(data, 'Refs');
                x = str2double(row(strcmp(row(:, 2), 'AXIS_P2'), 4:9));
                tc.verifyEqual(x([1 2; 4 5]), [r.center; r.center], 'AbsTol', 1e-7);
                tc.verifyLessThan(x(3), 0);
                tc.verifyGreaterThan(x(6), 0);
            end
        end

        function testEveryStepIsChecked(tc, plan)
            % a step that is not checked would hide its error, as errors do not stop a script
            P = tc.planOf(plan);
            for p = P.parts
                line = strsplit(gbd.cad.vbs.partScript(p), sprintf('\r\n'));
                tc.verifyEqual(nnz(startsWith(line, 'BeginStep ')), nnz(strcmp(line, 'Check')), p.id);
                after = line(find(strcmp(line, 'On Error Resume Next'), 1) + 1:end);
                calls = after(~cellfun(@isempty, regexp(after, '^[A-Z]\w+', 'once')) ...
                    & ~startsWith(after, 'BeginStep ') & ~strcmp(after, 'Check') & ~strcmp(after, 'EndReport'));
                tc.verifyNumElements(calls, nnz(strcmp(line, 'Check')), p.id);
            end
        end

        function testScriptsCarryNoAbsolutePath(tc, plan)
            J = tc.jobOf(plan);
            for s = J.scripts
                txt = readText(fullfile(J.user, 'Betikler', s.file));
                tc.verifyEmpty(regexp(txt, '[A-Za-z]:\\', 'once'), s.file);
                tc.verifyFalse(contains(txt, J.name), s.file);
            end
            tc.verifySubstring(readText(fullfile(J.user, 'Betikler', 'catlib.vbs')), 'WScript.ScriptFullName');
        end

        function testNeverStartsCatia(tc)
            for s = tc.scriptsOf(tc.jobOf('kinds'))
                tc.verifyFalse(contains(s.text, 'CreateObject("CATIA', 'IgnoreCase', true), s.name);
                tc.verifyFalse(contains(s.text, {'taskkill', 'WScript.Shell'}, 'IgnoreCase', true), s.name);
            end
            lib = templateText();
            tc.verifySubstring(lib, 'GetObject(, "CATIA.Application")');
            tc.verifyFalse(contains(lib, 'CATIA.Quit'));
        end

        function testUnknownFeatureRefused(tc)
            P = cadKindsPlan();
            p = P.parts(3);
            p.features(2).type = 'Loft';
            tc.verifyError(@() gbd.cad.vbs.partScript(p), 'gbd:cad:vbsFeature');
        end

        function testFileAlertsGoBack(tc)
            % the value is read and noted before it is changed, and every end of a script puts it
            % back
            txt = templateText();
            connect = regexp(txt, 'Sub Connect\(\).*?End Sub', 'match', 'once');
            tc.verifyLessThan(strfind(connect, 'KeepAlerts'), strfind(connect, 'DisplayFileAlerts = False'));
            tc.verifyNumElements(strfind(txt, 'DisplayFileAlerts = False'), 1);
            for s = {'Sub EndReport\(\)', 'Sub Fail\('}
                body = regexp(txt, [s{1} '.*?End Sub'], 'match', 'once');
                tc.verifySubstring(body, 'RestoreAlerts');
            end
            % the note of a stopped script is what the next one goes back to
            folder = tc.jobWith('alerts', sprintf(['KeepAlerts\nWScript.Echo CATIA.DisplayFileAlerts\n' ...
                'RestoreAlerts\nWScript.Echo Abs(CATIA.DisplayFileAlerts)\n']));
            for c = {'0', '0'; '1', '1'}.'
                gbd.io.writeAtomic(fullfile(folder, 'GeriOkuma', 'catia.alerts'), sprintf('%s\r\n', c{1}));
                r = gbd.cad.runScript(fullfile(folder, 'Betikler', 'alerts.wsf'), 30);
                tc.verifyEqual(r.stdout, sprintf('5\r\n%s', c{2}), r.stderr);
                tc.verifyFalse(isfile(fullfile(folder, 'GeriOkuma', 'catia.alerts')));
            end
        end

        % ---- saving and closing, with a document that stands in for one of CATIA
        function testNoCloseWithoutSavedGuard(tc)
            % one place in the library closes a document, under the answer of CloseIfSaved (f and s are
            % text files)
            line = strtrim(strsplit(templateText(), newline));
            k = find(~cellfun(@isempty, regexp(line, '\.Close$', 'once')) & ~ismember(line, {'f.Close', 's.Close'}));
            tc.assertNumElements(k, 1);
            tc.verifyEqual(line(k - 2:k), {'If isSaved Then', 'On Error Resume Next', 'aDoc.Close'});
            from = find(strcmp(line, 'Function CloseIfSaved(aDoc)'));
            to = from + find(strcmp(line(from:end), 'End Function'), 1);
            tc.verifyTrue(k > from && k < to);
            tc.verifyFalse(any(endsWith(line, '.Save') | contains(line, 'Documents.Close')));
        end

        function testUnfinishedPartIsPutAway(tc)
            % A script that fails, or is stopped, leaves no document behind that keeps its number
            % from the next part: it goes to CAD\tmp and is closed, never closed with a change in
            % it. The document of the user (the first of the two) stays as it is.
            away = sprintf('SaveAs CAD\\tmp\\a.CATPart\r\nClose');
            for c = {'fails',   true,  3, ['error;a;Rib_1;440;no rib' newline away], 1, 'a;closed;;;1'
                     'exists',  true,  4, ['error;a;Rib_1;58;CAD\a.CATPart is already there and is not replaced' newline away], 1, 'a;closed;;;1'
                     'fails',   false, 3, ['error;a;Rib_1;440;no rib' newline 'open;a'], 2, 'a;closed;;;0'
                     'stopped', true,  0, [away newline 'open 1, noted 0'], 1, 'a;part_number;'
                     'later',   true,  0, 'open 2, noted 0', 2, 'a;part_number;'}.'
                folder = tempname(tc.Root);
                mkdir(fullfile(folder, 'Betikler'));
                mkdir(fullfile(folder, 'CAD'));
                copyfile(templateFile(), fullfile(folder, 'Betikler', 'catlib.vbs'));
                if strcmp(c{1}, 'exists')
                    gbd.io.writeAtomic(fullfile(folder, 'CAD', 'a.CATPart'), 'the first one');
                end
                word = {'False', 'True'};
                file = fullfile(folder, 'Betikler', 'a.vbs');
                gbd.io.writeAtomic(file, [sprintf('SetLocale 1033\nDim how, saves\nhow = "%s"\nsaves = %s\n', c{1}, word{1 + c{2}}) ...
                    readText(fullfile(fileparts(mfilename('fullpath')), 'fixtures', 'cad', 'unfinished_part.vbs'))]);
                r = gbd.cad.runScript(file, 30);
                want = strrep(strrep(sprintf('open 2, noted 1\n%s', c{4}), sprintf('\r'), ''), newline, sprintf('\r\n'));
                tc.verifyEqual(r.stdout, want, [c{1} ': ' r.stderr]);
                tc.verifyEqual(r.exitCode, c{3}, c{1});
                tc.verifyFalse(isfile(fullfile(folder, 'GeriOkuma', 'catia.open')), c{1});
                tc.verifyEqual(isfile(fullfile(folder, 'CAD', 'tmp', 'a.CATPart')), c{5} == 1, c{1});
                tc.verifySubstring(readText(fullfile(folder, 'GeriOkuma', 'a.csv')), c{6});
            end
        end

        function testNearlyStraightCornerHasNoArc(tc)
            % CATIA V5R19 makes no rib along an arc that passes its corner by less than 0.001 mm
            % (found in the tubes of M3 on 25 December 2026): under 0.002 mm the corner has none.
            folder = fullfile(tempname(tc.Root), 'Betikler');
            mkdir(folder);
            copyfile(templateFile(), fullfile(folder, 'catlib.vbs'));
            copyfile(fullfile(fileparts(mfilename('fullpath')), 'fixtures', 'cad', 'tube_corners.vbs'), folder);
            r = gbd.cad.runScript(fullfile(folder, 'tube_corners.vbs'), 30);
            tc.verifyEqual(r.stdout, sprintf('corner 4 radius 50\r\ncorner 5 radius 13.6\r\ncorner 7 radius 5'), r.stderr);
        end

        function testSaveMovesTheFileAndCloses(tc)
            [r, folder, report] = tc.saveCase('yes', true, false);
            tc.verifyEqual({r.status, r.exitCode}, {'ok', 0});
            tc.verifyMatches(r.stdout, '^SaveAs\r\nClose\r\nok;a;[\d.]+$');
            tc.verifyEqual(readText(fullfile(folder, 'CAD', 'a.CATPart')), 'part');
            tc.verifyFalse(isfile(fullfile(folder, 'CAD', 'tmp', 'a.CATPart')));
            tc.verifySubstring(report, sprintf('a;saved;CAD\\a.CATPart;;1\r\na;closed;;;1\r\na;end;;;'));
        end

        function testErrorOfASaveThatHasWritten(tc)
            % R19 raises an error on some SaveAs whose file is whole: that counts as saved
            [r, folder] = tc.saveCase('yes', true, true);
            tc.verifyEqual(r.status, 'ok');
            tc.verifyTrue(isfile(fullfile(folder, 'CAD', 'a.CATPart')));
        end

        function testChangedDocumentStaysOpen(tc)
            % not saved, no answer, no file: exit code 4, the document is not closed and no file
            % gets the name of the part
            for c = {'no', true; 'error', true; 'yes', false}.'
                [r, folder, report] = tc.saveCase(c{1}, c{2}, false);
                tc.verifyEqual({r.status, r.exitCode, r.step}, {'script_error', 4, 'Save'}, c{1});
                tc.verifyFalse(contains(r.stdout, 'Close'), c{1});
                tc.verifyFalse(isfile(fullfile(folder, 'CAD', 'a.CATPart')), c{1});
                tc.verifySubstring(report, sprintf('a;saved;CAD\\a.CATPart;;0\r\na;closed;;;0\r\na;error;Save;'));
                tc.verifyFalse(contains(report, ';end;'), c{1});
            end
        end

        function testExistingFileIsKept(tc)
            [r, folder, report] = tc.saveCase('yes', true, false, 'the first one');
            tc.verifyEqual(r.exitCode, 4);
            tc.verifyFalse(contains(r.stdout, {'SaveAs', 'Close'}));
            tc.verifyEqual(readText(fullfile(folder, 'CAD', 'a.CATPart')), 'the first one');
            tc.verifySubstring(report, 'is already there and is not replaced');
        end

        function testScriptOfABuiltPartLeavesItsReport(tc)
            % a script started again ends before it touches CATIA or the report
            J = tc.jobOf('kinds');
            part = fullfile(J.stage, J.scripts(1).result);
            report = fullfile(J.stage, 'GeriOkuma', [J.plan.parts(1).file '.csv']);
            gbd.io.writeAtomic(part, 'part');
            gbd.io.writeAtomic(report, 'the report');
            r = gbd.cad.runScript(fullfile(J.stage, 'Betikler', J.scripts(1).file), 30);
            tc.verifyEqual({r.exitCode, r.stdout}, ...
                {4, ['exists;' J.plan.parts(1).file ';' J.scripts(1).result]});
            tc.verifyEqual({readText(part), readText(report)}, {'part', 'the report'});
        end

        function testScriptWithoutCatiaSaysSo(tc)
            tc.assumeEqual(gbd.cad.probe().state, 'not_running', 'CATIA is open');
            J = tc.jobOf('kinds');
            r = gbd.cad.runScript(fullfile(J.stage, 'Betikler', J.scripts(1).file), 60);
            tc.verifyEqual({r.status, r.exitCode, r.step}, {'no_catia', 2, 'Connect'});
            RB = gbd.cad.readback(fullfile(J.stage, 'GeriOkuma', [J.plan.parts(1).file '.csv']));
            tc.verifyFalse(RB.complete);
            tc.verifyEqual({RB.errors.step}, {'Connect'});
        end

        % ---- the folders of a job
        function testNonAsciiUserFolderUsesAsciiStaging(tc)
            J = gbd.cad.writeJob(cadKindsPlan(), fullfile(tc.Root, 'Çıktı ğş'), tc.staging());
            for d = {'Betikler', 'CAD', 'Aktarım', 'Excel', 'GeriOkuma'}
                tc.verifyTrue(isfolder(fullfile(J.user, d{1})), d{1});
            end
            for d = {'Betikler', 'CAD', 'Aktarim', 'GeriOkuma'}
                tc.verifyTrue(isfolder(fullfile(J.stage, d{1})), d{1});
            end
            tc.verifyTrue(all(J.stage < 128));
            tc.verifyTrue(startsWith(J.user, fullfile(tc.Root, 'Çıktı ğş')));
            % both hold the same scripts
            for s = [{J.scripts.file}, {'catlib.vbs'}]
                tc.verifyEqual(readBytes(fullfile(J.stage, 'Betikler', s{1})), ...
                    readBytes(fullfile(J.user, 'Betikler', s{1})), s{1});
            end
            tc.verifyMatches(J.name, '^RGB_M1_\d{8}-\d{6}$');
        end

        function testNeverOverwrites(tc)
            opts = tc.staging();
            opts.time = datetime(2026, 1, 2, 3, 4, 5);
            P = cadKindsPlan();
            A = gbd.cad.writeJob(P, tc.Root, opts);
            B = gbd.cad.writeJob(P, tc.Root, opts);
            rmdir(B.stage, 's');
            C = gbd.cad.writeJob(P, tc.Root, opts);
            tc.verifyEqual({A.name, B.name, C.name}, ...
                {'RGB_M1_20260102-030405', 'RGB_M1_20260102-030405-01', 'RGB_M1_20260102-030405-02'});
            tc.verifyEqual(numel(unique({A.user, B.user, C.user, A.stage, B.stage, C.stage})), 6);
        end

        function testStagingNotAsciiRefused(tc)
            opts.staging = fullfile(tc.Root, 'Çıktı');
            opts.shortPath = @(p) p;       % a drive without short names
            err = tc.verifyStagingError(opts);
            tc.verifySubstring(err.message, 'TEMP klasörünü');
            tc.verifySubstring(err.message, 'Move the TEMP folder');
            tc.verifyError(@() gbd.cad.writeJob(cadKindsPlan(), fullfile(tc.Root, 'out'), opts), 'gbd:cad:staging');
            tc.verifyFalse(isfolder(fullfile(tc.Root, 'out')));     % nothing half made
            % with a short name the job runs under it
            opts.shortPath = @(p) strrep(p, 'Çıktı', 'KTI~1');
            tc.verifyEqual(gbd.cad.stagingRoot(opts), fullfile(tc.Root, 'KTI~1'));
            % too long with the name of the job
            long = struct('staging', fullfile(tc.Root, 's'), 'job', repmat('j', 1, 150));
            err = tc.verifyStagingError(long);
            tc.verifySubstring(err.message, '150');
            tc.verifyTrue(startsWith(gbd.cad.stagingRoot(struct()), tempdir) ...
                || contains(gbd.cad.stagingRoot(struct()), '~'));
        end

        function testCollectMovesResultsIntoTurkishFolders(tc)
            J = gbd.cad.writeJob(cadKindsPlan(), fullfile(tc.Root, 'Çıktı'), tc.staging());
            put = @(name, text) gbd.io.writeAtomic(fullfile(J.stage, name), text);
            put('CAD\a.CATPart', 'part');
            put('CAD\b.CATPart', 'part');
            mkdir(fullfile(J.stage, 'CAD', 'tmp'));
            put('CAD\tmp\c.CATPart', 'not checked yet');
            put('Aktarim\a.stp', 'step');
            put('GeriOkuma\a.csv', 'first run');
            gbd.io.writeAtomic(fullfile(J.user, 'CAD', 'b.CATPart'), 'the one of the user');
            C = gbd.cad.collectJob(J);
            tc.verifyEqual(sort(C.moved), sort({'CAD\a.CATPart', 'Aktarım\a.stp', 'GeriOkuma\a.csv'}));
            tc.verifyEqual(C.skipped, {'CAD\b.CATPart'});
            tc.verifyEmpty(C.failed);
            tc.verifyEqual(readText(fullfile(J.user, 'Aktarım', 'a.stp')), 'step');
            tc.verifyEqual(readText(fullfile(J.user, 'CAD', 'b.CATPart')), 'the one of the user');
            tc.verifyFalse(isfile(fullfile(J.user, 'CAD', 'c.CATPart')));
            tc.verifyFalse(isfolder(fullfile(J.user, 'CAD', 'tmp')));
            tc.verifyTrue(isfile(fullfile(J.stage, 'CAD', 'a.CATPart')));     % for the next steps
            % a report that has grown takes the place of its first part, nothing else does
            put('GeriOkuma\a.csv', 'first run, second run');
            put('CAD\a.CATPart', 'a longer part');
            C = gbd.cad.collectJob(J);
            tc.verifyEqual(C.moved, {'GeriOkuma\a.csv'});
            tc.verifyEqual(readText(fullfile(J.user, 'GeriOkuma', 'a.csv')), 'first run, second run');
            tc.verifyEqual(readText(fullfile(J.user, 'CAD', 'a.CATPart')), 'part');
        end

        function testStagingRebuiltFromTheUserFolder(tc)
            J = gbd.cad.writeJob(cadKindsPlan(), fullfile(tc.Root, 'Çıktı'), tc.staging());
            gbd.io.writeAtomic(fullfile(J.user, 'CAD', 'a.CATPart'), 'part');
            gbd.io.writeAtomic(fullfile(J.user, 'GeriOkuma', 'a.csv'), 'report');
            rmdir(J.stage, 's');
            K = gbd.cad.stageJob(J);
            tc.verifyEqual(K.stage, J.stage);
            for s = [strcat('Betikler\', [{J.scripts.file}, {'catlib.vbs'}]), {'CAD\a.CATPart', 'GeriOkuma\a.csv'}]
                tc.verifyTrue(isfile(fullfile(J.stage, s{1})), s{1});
            end
            tc.verifyTrue(isfolder(fullfile(J.stage, 'Aktarim')));
            % a job read back from job.json does as well
            rmdir(J.stage, 's');
            K = gbd.cad.stageJob(jsondecode(readText(fullfile(J.user, 'job.json'))));
            tc.verifyEqual(K.stage, J.stage);
            tc.verifyTrue(isfile(fullfile(J.stage, 'Betikler', J.scripts(1).file)));
        end

        function testStageClearedOnlyWhenTheUserHasEverything(tc)
            J = tc.jobOf('kinds');
            gbd.io.writeAtomic(fullfile(J.stage, 'CAD', 'a.CATPart'), 'part');
            gbd.io.writeAtomic(fullfile(J.stage, 'GeriOkuma', 'a.step'), '2026;1;Save');
            tc.verifyFalse(gbd.cad.clearStage(J));
            tc.verifyTrue(isfile(fullfile(J.stage, 'CAD', 'a.CATPart')));
            C = gbd.cad.collectJob(J);
            tc.verifyEqual(C.moved, {'CAD\a.CATPart'});              % the step file is no result
            mkdir(fullfile(J.stage, 'CAD', 'tmp'));
            gbd.io.writeAtomic(fullfile(J.stage, 'CAD', 'tmp', 'b.CATPart'), 'not checked');
            tc.verifyFalse(gbd.cad.clearStage(J));
            delete(fullfile(J.stage, 'CAD', 'tmp', 'b.CATPart'));
            tc.verifyTrue(gbd.cad.clearStage(J));
            tc.verifyFalse(isfolder(J.stage));
            tc.verifyTrue(isfile(fullfile(J.user, 'CAD', 'a.CATPart')));
            tc.verifyTrue(gbd.cad.clearStage(J));
        end

        function testManifestRoundTrip(tc, plan)
            J = tc.jobOf(plan);
            K = jsondecode(readText(fullfile(J.user, 'job.json')));
            tc.verifyEqual({K.name, K.user, K.stage, K.version}, {J.name, J.user, J.stage, gbd.version()});
            tc.verifyEqual({K.scripts.file}, {J.scripts.file});
            tc.verifyEqual({K.scripts.result}, {J.scripts.result});
            for k = 1:numel(J.plan.parts)
                p = J.plan.parts(k);
                q = K.plan.parts(k);
                tc.verifyEqual({q.id, q.partNo, q.name_tr}, {p.id, p.partNo, p.name_tr});
                tc.verifyEqual(namesOf(q.features), {p.features.name}, p.id);
                tc.verifyEqual(namesOf(q.refs), {p.refs.name}, p.id);
                tc.verifyEqual(q.volume_mm3, p.volume_mm3, 'RelTol', 1e-12, p.id);
            end
        end

        function testHowToTextBothLanguages(tc)
            J = tc.jobOf('kinds');
            file = fullfile(J.user, 'NASIL_CALISTIRILIR.txt');
            b = readBytes(file);
            tc.verifyEqual(b(1:3).', uint8([239 187 191]));
            txt = readText(file);
            for want = {'CATIA V5''i aç', 'Open CATIA V5', 'run_all.bat', J.name, ...
                    'C:\Windows\SysWOW64\cscript.exe //nologo'}
                tc.verifySubstring(txt, want{1});
            end
            at = cellfun(@(f) strfind(txt, ['   ' f]), [{J.scripts.file}, {J.exports.file}], 'UniformOutput', false);
            tc.verifyTrue(all(cellfun(@numel, at) == 2));       % once per language, in order
            at = vertcat(at{:});
            tc.verifyTrue(issorted(at(:, 1)) && issorted(at(:, 2)));
            tc.verifyEmpty(regexp(txt, '[^\r]\n', 'once'));
            T = gbd.lib.readLibrary(fullfile(fileparts(fileparts(which('gbd.version'))), 'data', ...
                'strings', 'cadjob.csv'), {});
            for t = [T.tr; T.en].'
                tc.verifyFalse(contains(t, {'—', '–'}), t);
                tc.verifyEmpty(notationLeaks(erase(t, 'run_all.bat')), t);
            end
        end

        function testRunAllBatUsesStagingAndCopiesBack(tc)
            J = tc.jobOf('kinds');
            txt = readText(fullfile(J.user, 'run_all.bat'));
            for want = {['set "JOB=' J.name '"'], 'GearboxDesigner\cad\%JOB%', 'SysWOW64\cscript.exe', ...
                    'robocopy', 'for /d %%D in ("%~dp0Aktar*")'}
                tc.verifySubstring(txt, want{1});
            end
            order = regexp(txt, 'call :run "([^"]*)"', 'tokens');
            tc.verifyEqual([order{:}], [{J.scripts.file}, {J.exports.file}]);        % built first, then exported
        end

        function testRunAllBatFromATurkishFolder(tc)
            % the package run by hand: scripts that only write a file stand in for the real ones
            J = gbd.cad.writeJob(cadKindsPlan(), fullfile(tc.Root, 'Çıktı ğş'), tc.staging());
            stage = fullfile(tempdir, 'GearboxDesigner', 'cad', J.name);
            clean = onCleanup(@() rmdir(stage, 's'));
            for s = J.scripts
                gbd.io.writeAtomic(fullfile(J.user, 'Betikler', s.file), standIn(s));
            end
            for s = J.exports                                    % none may reach a CATIA that is open
                gbd.io.writeAtomic(fullfile(J.user, 'Betikler', s.file), asScript('WScript.Quit 0'));
            end
            [code, said] = system(['"' fullfile(J.user, 'run_all.bat') '" < nul']);
            tc.assertEqual(code, 0, said);
            for s = J.scripts
                tc.verifyTrue(isfile(fullfile(J.user, s.result)), s.result);
            end
            tc.verifyTrue(isfile(fullfile(J.user, 'Aktarım', 'a.stp')));
            % a script that is gone is named, and the others run
            for f = {J.user, stage}
                delete(fullfile(f{1}, 'Betikler', J.scripts(1).file));
                delete(fullfile(f{1}, 'CAD', '*.CATPart'));
            end
            [code, said] = system(['"' fullfile(J.user, 'run_all.bat') '" < nul']);
            tc.assertEqual(code, 0, said);
            tc.verifySubstring(said, 'This script is missing');
            tc.verifyFalse(isfile(fullfile(J.user, J.scripts(1).result)));
            tc.verifyTrue(isfile(fullfile(J.user, J.scripts(2).result)));
            gbd.io.writeAtomic(fullfile(J.user, 'Betikler', J.scripts(1).file), standIn(J.scripts(1)));
            gbd.io.writeAtomic(fullfile(J.user, J.scripts(1).result), 'x');
            % without CATIA the first script ends the run
            for s = J.scripts
                delete(fullfile(J.user, s.result));
                gbd.io.writeAtomic(fullfile(stage, 'Betikler', s.file), asScript('WScript.Quit 2'));
            end
            delete(fullfile(stage, 'CAD', '*.CATPart'));
            [~, said] = system(['"' fullfile(J.user, 'run_all.bat') '" < nul']);
            tc.verifySubstring(said, 'CATIA V5 is not open');
            tc.verifySubstring(said, J.scripts(1).file);
            tc.verifyFalse(contains(said, J.scripts(2).file));
        end

        % ---- running a job
        function testRunJobStopsWithoutCatia(tc)
            tc.assumeEqual(gbd.cad.probe().state, 'not_running', 'CATIA is open');
            J = tc.jobOf('kinds');
            R = gbd.cad.runJob(J);
            tc.verifyEqual(R.stopped, 'not_running');
            tc.verifySubstring(R.reason_tr, 'CATIA V5''i kendin aç');
            tc.verifySubstring(R.reason_en, 'Start CATIA V5 yourself');
            tc.verifyEmpty(R.runs);
            tc.verifyTrue(all(strcmp({R.compare.parts.state}, 'not_evaluated')));
            tc.verifyTrue(all(strcmp({R.report.rows.state}, 'skipped')));
        end

        function testRunJobRunsInOrder(tc)
            J = tc.standInJob();
            seen = {};
            R = gbd.cad.runJob(J, struct('probe', connected(), 'progress', @note));
            tc.verifyEqual(seen, {J.scripts.file});
            tc.verifyEqual({R.stopped, R.reason_tr}, {'', ''});
            tc.verifyTrue(all(strcmp({R.runs.status}, 'ok')));
            tc.verifyTrue(isfile(fullfile(J.user, J.scripts(3).result)));
            tc.verifyTrue(isfile(fullfile(J.user, 'GeriOkuma', 'run.log')));
            tc.verifyNumElements(R.report.rows, numel(J.scripts));
            % once more: every part is there, so no script runs and nothing is copied again
            gbd.io.writeAtomic(fullfile(J.stage, 'Betikler', J.scripts(1).file), asScript('WScript.Quit 3'));
            R = gbd.cad.runJob(J, struct('probe', connected()));
            tc.verifyTrue(all([R.runs.exitCode] == 4) && all([R.runs.seconds] == 0));
            tc.verifyTrue(all(strcmp({R.report.rows.state}, 'skipped')));
            tc.verifyEqual(R.stopped, '');
            tc.verifyEmpty(R.collect.moved);
            tc.verifyTrue(all(isfile(fullfile(J.user, 'GeriOkuma', ...
                {'kosu-raporu.csv', 'kosu-raporu.xlsx', 'kosu-raporu-01.csv', 'kosu-raporu-01.xlsx'}))));

            function note(~, ~, file)
                seen{end + 1} = file;
            end
        end

        function testRunJobGoesOnAfterAFailedPart(tc)
            J = tc.standInJob();
            gbd.io.writeAtomic(fullfile(J.stage, 'Betikler', J.scripts(2).file), asScript('WScript.Quit 3'));
            R = gbd.cad.runJob(J, struct('probe', connected()));
            tc.verifyEqual(R.stopped, '');
            tc.verifyEqual(R.runs(2).status, 'script_error');
            tc.verifyTrue(all(strcmp({R.runs([1 3:end]).status}, 'ok')));
            tc.verifyEqual(R.report.rows(2).state, 'error');
        end

        function testRunJobGoesOnWithoutAScriptThatIsGone(tc)
            % removed by another program from both folders, or while it runs: the job names the
            % part and what to do, and the other scripts run
            J = tc.standInJob();
            for f = {J.stage, J.user}
                delete(fullfile(f{1}, 'Betikler', J.scripts(2).file));
            end
            gbd.io.writeAtomic(fullfile(J.stage, 'Betikler', J.scripts(3).file), ...
                asScript('CreateObject("Scripting.FileSystemObject").DeleteFile WScript.ScriptFullName : WScript.Quit 1'));
            R = gbd.cad.runJob(J, struct('probe', connected()));
            tc.verifyEqual(R.stopped, '');
            tc.verifyEqual({R.runs(2:3).status}, {'no_script', 'no_script'});
            tc.verifyTrue(all(strcmp({R.runs([1 4:end]).status}, 'ok')));
            tc.verifyEqual({R.report.rows(1:3).state}, {R.report.rows(1).state, 'error', 'error'});
            tc.verifyNotEqual(R.report.rows(1).state, 'error');
            tc.verifySubstring(R.report.rows(2).reason_tr, 'virüs tarayıcısı');
            for lang = {'tr', 'en'}
                said = R.(['reason_' lang{1}]);
                for k = 2:3
                    p = J.plan.parts(strcmp({J.plan.parts.id}, J.scripts(k).partId));
                    tc.verifySubstring(said, J.scripts(k).file);
                    tc.verifySubstring(said, [p.partNo ' ' p.(['name_' lang{1}])]);
                end
                tc.verifyFalse(contains(said, J.scripts(1).file));
                tc.verifyFalse(contains(said, '%s'), said);
            end
            tc.verifySubstring(R.reason_tr, 'Koruma geçmişi');
            tc.verifySubstring(R.reason_en, 'Protection history');
        end

        function testAScriptThatCannotBeReadCountsAsGone(tc)
            J = tc.standInJob();
            [gone, why] = gbd.cad.lostScripts(J);
            tc.verifyEmpty(gone);
            tc.verifyEqual(why, {'', ''});
            file = fullfile(J.stage, 'Betikler', J.scripts(1).file);
            lock = System.IO.File.Open(file, System.IO.FileMode.Open, System.IO.FileAccess.Read, System.IO.FileShare.None);
            clean = onCleanup(@() lock.Close());
            gone = gbd.cad.lostScripts(J);
            tc.verifyEqual({gone.file}, {J.scripts(1).file});
            tc.verifyEqual(gbd.cad.runScript(file, 30).status, 'no_script');
            clear clean
            tc.verifyEmpty(gbd.cad.lostScripts(J));
            % a long list is cut short, and the scripts of the export have a name as well
            files = [{J.scripts.file}, {J.exports.file}, {'kontrol.wsf'}];
            [gone, why] = gbd.cad.lostScripts(J, files);
            tc.verifyNumElements(gone, numel(files));
            tc.verifyTrue(all(strlength({gone.name_tr}) > 0) && ~any(strcmp({gone.file}, {gone.name_tr})));
            tc.verifySubstring(why{2}, sprintf('and %d more', numel(files) - 4));
        end

        function testRunJobStopsWithoutTheLibrary(tc)
            % catlib.vbs is part of every script: without it none is started
            J = tc.standInJob();
            delete(fullfile(J.stage, 'Betikler', 'catlib.vbs'));
            delete(fullfile(J.user, 'Betikler', 'catlib.vbs'));
            R = gbd.cad.runJob(J, struct('probe', connected()));
            tc.verifyEqual(R.stopped, 'no_library');
            tc.verifyEmpty(R.runs);
            tc.verifySubstring(R.reason_tr, 'catlib.vbs');
            tc.verifySubstring(R.reason_en, 'Protection history');
        end

        function testRunJobStops(tc)
            % a time-out, a lost CATIA and a cancelled job end it before the next script
            bodies = {'timeout', 'WScript.Sleep 60000', 1; 'no_catia', 'WScript.Quit 2', 30};
            for k = 1:size(bodies, 1)
                J = tc.standInJob();
                gbd.io.writeAtomic(fullfile(J.stage, 'Betikler', J.scripts(2).file), asScript(bodies{k, 2}));
                gbd.io.writeAtomic(fullfile(J.stage, 'GeriOkuma', 'catia.alerts'), '1');
                R = gbd.cad.runJob(J, struct('probe', connected(), 'timeout_s', bodies{k, 3}));
                tc.verifyEqual(R.stopped, bodies{k, 1});
                tc.verifyNumElements(R.runs, 2);
                tc.verifyFalse(isfile(fullfile(J.stage, J.scripts(3).result)));
                tc.verifyTrue(isfile(fullfile(J.user, J.scripts(1).result)));     % what was made is kept
                % the script that puts the file alerts of CATIA back is gone again, and the note
                % of them is no result
                tc.verifyFalse(isfile(fullfile(J.stage, 'Betikler', 'restore_alerts.wsf')));
                tc.verifyFalse(isfile(fullfile(J.user, 'GeriOkuma', 'catia.alerts')));
                for s = {R.reason_tr, R.reason_en}
                    tc.verifySubstring(s{1}, J.scripts(2).file);
                    tc.verifyFalse(contains(s{1}, '%'), s{1});
                end
            end
            J = tc.standInJob();
            asked = 0;
            R = gbd.cad.runJob(J, struct('probe', connected(), 'cancel', @twice));
            tc.verifyEqual(R.stopped, 'cancelled');
            tc.verifyNumElements(R.runs, 2);
            tc.verifySubstring(R.reason_en, J.scripts(3).file);

            function tf = twice()
                asked = asked + 1;
                tf = asked > 2;
            end
        end
    end

    methods (Access = private)
        function opts = staging(tc)
            % A staging folder of the test, out of the way of a job of the user.
            opts = struct('staging', fullfile(tc.Root, 's'));
        end

        function P = planOf(tc, plan)
            if strcmp(plan, 'kinds')
                P = cadKindsPlan();
                return
            elseif strcmp(plan, 'edited')
                P = cadEditedPlan();
                return
            end
            tc.assumeNotEmpty(which(['gbd.cad.plan.' lower(plan)]), ['no part plan of ' plan]);
            P = gbd.cad.partPlan(designCase(plan));
        end

        function J = jobOf(tc, plan)
            J = gbd.cad.writeJob(tc.planOf(plan), fullfile(tc.Root, 'Çıktı'), tc.staging());
        end

        function s = scriptsOf(~, J)
            % Name, text and bytes of every script of a job, the library among them.
            names = [{'catlib.vbs'}, {J.scripts.file}];
            for k = numel(names):-1:1
                file = fullfile(J.stage, 'Betikler', names{k});
                s(k) = struct('name', names{k}, 'text', readText(file), 'bytes', readBytes(file));
            end
        end

        function J = standInJob(tc)
            % A job whose scripts only write the file they should make.
            J = tc.jobOf('kinds');
            for s = J.scripts
                gbd.io.writeAtomic(fullfile(J.stage, 'Betikler', s.file), standIn(s));
            end
        end

        function [r, folder, report] = saveCase(tc, answer, writes, complains, there)
            % SafeSaveAs of the library with a stand-in document (fixtures/cad/save_part.vbs);
            % there, the text of a file that has the name already.
            folder = tempname(tc.Root);
            mkdir(fullfile(folder, 'Betikler'));
            mkdir(fullfile(folder, 'CAD'));
            word = {'False', 'True'};
            copyfile(templateFile(), fullfile(folder, 'Betikler', 'catlib.vbs'));
            body = readText(fullfile(fileparts(mfilename('fullpath')), 'fixtures', 'cad', 'save_part.vbs'));
            head = sprintf('SetLocale 1033\nDim answer, writes, complains\nanswer = "%s"\nwrites = %s\ncomplains = %s\n', ...
                answer, word{1 + writes}, word{1 + complains});
            gbd.io.writeAtomic(fullfile(folder, 'Betikler', 'a.vbs'), [head body]);
            if nargin > 4
                gbd.io.writeAtomic(fullfile(folder, 'CAD', 'a.CATPart'), there);
            end
            r = gbd.cad.runScript(fullfile(folder, 'Betikler', 'a.vbs'), 30);
            report = readText(fullfile(folder, 'GeriOkuma', 'a.csv'));
        end

        function folder = jobWith(tc, name, body, data)
            % A job folder with one script that loads the library; CATIA is an object with the one
            % property DisplayFileAlerts, 5 at first. data: the table beside the script.
            folder = tempname(tc.Root);
            mkdir(fullfile(folder, 'Betikler'));
            mkdir(fullfile(folder, 'GeriOkuma'));
            copyfile(templateFile(), fullfile(folder, 'Betikler', 'catlib.vbs'));
            gbd.io.writeAtomic(fullfile(folder, 'Betikler', [name '.wsf']), gbd.cad.vbs.scriptFile([name '.wsf'], 'a test', ...
                {'Class StandIn'; 'Public DisplayFileAlerts'; 'End Class'; 'Set CATIA = New StandIn'; ...
                'CATIA.DisplayFileAlerts = 5'; body}));
            if nargin > 3
                gbd.io.writeAtomic(fullfile(folder, 'Betikler', [name '.csv']), data);
            end
        end

        function err = verifyStagingError(tc, opts)
            err = MException('none:none', '');
            try
                gbd.cad.stagingRoot(opts);
            catch err
            end
            tc.verifyEqual(err.identifier, 'gbd:cad:staging');
            tc.verifyNumElements(strsplit(err.message, newline), 2);
        end
    end
end

function c = connected()
c = struct('state', 'connected');
end

function txt = asScript(line)
% These lines of VBScript as a file the script host runs.
txt = gbd.cad.vbs.scriptFile('test.wsf', 'a test', {line});
end

function txt = standIn(s)
% A script that writes the file of s and, once, an export.
txt = sprintf(['Dim f, root\nSet f = CreateObject("Scripting.FileSystemObject")\n' ...
    'root = f.GetParentFolderName(f.GetParentFolderName(WScript.ScriptFullName))\n' ...
    'f.CreateTextFile(root & "\\%s").Write "part"\n' ...
    'f.CreateTextFile(root & "\\Aktarim\\a.stp").Write "step"\n'], strrep(s.result, '\', '\\'));
txt = gbd.cad.vbs.scriptFile(s.file, 'a test', {strrep(txt, '\\', '\')});
end

function file = templateFile()
file = fullfile(fileparts(fileparts(which('gbd.version'))), 'cad_templates', 'catlib.vbs');
end

function txt = templateText()
txt = strrep(readText(templateFile()), sprintf('\r\n'), newline);
end

function b = readBytes(file)
fid = fopen(file, 'r');
b = fread(fid, Inf, '*uint8');
fclose(fid);
end

function txt = readText(file)
txt = native2unicode(readBytes(file).', 'UTF-8');
if startsWith(txt, char(65279))
    txt = txt(2:end);
end
end

function n = namesOf(list)
% The names of a list of jsondecode: a column of structs, or cells where fields differ.
if iscell(list)
    n = cellfun(@(x) x.name, list, 'UniformOutput', false);
else
    n = {list.name};
end
n = reshape(n, 1, []);
end

function s = callOf(txt, routine, name)
% The whole call of a routine in a script, its continued lines joined; name its first
% argument, '' for a call without one.
if ~isempty(name)
    name = ['"' name '"'];
end
s = regexp(txt, ['(?<=\n)' routine ' ' name '.*?(?=\r\nCheck)'], 'match', 'once');
end

function rows = rowsOf(path)
% The rows of a path (gbd.cad.vbs.pathRows) as they stand in the table of a script.
head = arrayfun(@(k) sprintf('c%d', k), 1:13, 'UniformOutput', false);
rows = cadTable(gbd.cad.vbs.table(head, gbd.cad.vbs.pathRows('a', path, 'xy')));
end

function e = edgesOf(rows)
% The edges of a path in the table of a script: type, the numbers x (the ends, the points of a
% spline or nothing, then the centre, the radius of a circle) and ccw.
number = str2double(rows(:, 2));
e = struct('type', cell(1, max(number)), 'x', [], 'ccw', []);
for k = 1:numel(e)
    row = rows(number == k, :);
    v = str2double(row(:, 4:13));
    used = ~all(isnan(v), 1);
    v = v(:, used);
    e(k).type = extractBefore([row{1, 3} ' '], ' ');
    switch e(k).type
        case 'spline'
            e(k).x = [v(1, 1:2), reshape(v(:, 3:4).', 1, [])];
        case 'arc'
            e(k).ccw = strcmp(row{1, 3}, 'arc ccw');
            e(k).x = v;
        otherwise
            e(k).x = v;
    end
end
end

function [first, last] = endsOf(e)
n = numel(e.x) - 2 * strcmp(e.type, 'arc');
first = e.x(1:2);
last = e.x(n - 1:n);
end
