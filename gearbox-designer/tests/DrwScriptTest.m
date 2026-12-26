classdef DrwScriptTest < matlab.unittest.TestCase
    %DRWSCRIPTTEST The data file of a sheet (gbd.cad.drw.sheetFile, readSheetFile), the script that
    %   draws it in CATIA (gbd.cad.drw.sheetScript, cad_templates/catdraw.vbs) and the job they run
    %   in. No CATIA is needed; that it draws what they say is CatiaDrawingTest's.

    properties
        Root
        P                                  % the gearbox M1
        D
    end

    methods (TestClassSetup)
        function makeSheets(tc)
            res = designCase('M1');
            tc.P = gbd.cad.numbering(gbd.cad.partPlan(res));
            tc.D = gbd.cad.drawingPlan(tc.P, struct('res', res));
        end
    end

    methods (TestMethodSetup)
        function makeRoot(tc)
            f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            tc.Root = f.Folder;
        end
    end

    methods (Test)
        function testScriptsAreReadTheSameOnEveryComputer(tc)
            % the scripts name their encoding, the libraries are ASCII; numbers with a point
            text = arrayfun(@(s) gbd.cad.drw.sheetScript(s, 'RGB-01-001.CATPart'), tc.D.sheets, 'UniformOutput', false);
            for t = [text, {template('gdtprobe.wsf')}]
                tc.verifyTrue(startsWith(t{1}, ['<?xml version="1.0" encoding="utf-8"?>' char([13 10])]));
                tc.verifySubstring(t{1}, 'src="catlib.vbs"');
            end
            tc.verifyTrue(all(contains(text, 'src="catdraw.vbs"')));
            for t = {template('catlib.vbs'), template('catdraw.vbs')}
                tc.verifyLessThan(max(double(t{1})), 128);
                tc.verifyNotEmpty(regexp(t{1}, '^SetLocale 1033\r$', 'once', 'lineanchors'));
            end
            for t = [text, {template('catlib.vbs'), template('catdraw.vbs'), template('gdtprobe.wsf')}]
                tc.verifyEmpty(regexp(t{1}, '[^\r]\n', 'once'));
                tc.verifyEmpty(regexp(t{1}, '[A-Za-z]:\\', 'once'), 'a path of one computer');
            end
        end

        function testEveryStepIsAProcedureAndChecked(tc)
            txt = gbd.cad.drw.sheetScript(tc.D.sheets(1), 'RGB-01-001.CATPart');
            step = regexp(txt, 'BeginStep "(\w+)"\r\n(\w+)[^\r]*\r\nCheck\r\n', 'tokens');
            tc.verifyNumElements(step, numel(strfind(txt, 'BeginStep')));
            known = [template('catlib.vbs'), template('catdraw.vbs')];
            for s = step
                tc.verifyNotEmpty(regexp(known, ['\nSub ' s{1}{2} '\('], 'once'), s{1}{2});
            end
            names = cellfun(@(s) s{1}, step, 'UniformOutput', false);
            tc.verifyLessThan(find(strcmp(names, 'ExportSheet')), find(strcmp(names, 'SafeSaveAs')));
        end

        function testSectionViewDefinedWithDoubles(tc)
            % the order and types CATIA V5R19 takes: the document first, then real numbers
            txt = template('catdraw.vbs');
            tc.verifySubstring(routine(txt, 'EmptyView'), 'v.GenerativeBehavior.Document = Source.Product');
            cut = routine(txt, 'CutView');
            at = [strfind(cut, 'EmptyView(f)'), strfind(cut, 'g.DefineSectionView')];
            tc.assertNumElements(at, 2);
            tc.verifyLessThan(at(1), at(2));
            path = regexp(cut, 'a = Array\(([^\r\n]*)\)', 'tokens');
            tc.verifyNumElements(path, 2);
            for p = path
                tc.verifyNumElements(regexp(p{1}{1}, 'CDbl\('), 4);
            end
            tc.verifySubstring(cut, 'CInt(side)');
        end

        function testNeverCloseModifiedNorStartsCatia(tc)
            % documents are closed by CloseIfSaved alone
            for f = {'catdraw.vbs', 'gdtprobe.wsf'}
                txt = regexprep(template(f{1}), '(?m)^\s*(s|b)\.Close\s*$', '');    % the streams
                tc.verifyEmpty(regexp(txt, '\.Close\>', 'once'), f{1});
                tc.verifyFalse(contains(txt, 'CreateObject("CATIA'), f{1});
            end
        end

        function testDataFileIsUtf8WithoutBom(tc)
            s = tc.D.sheets(strcmp({tc.D.sheets.partId}, 'sun'));
            f = fopen(tc.written(s));
            b = fread(f, Inf, '*uint8').';
            fclose(f);
            tc.verifyNotEqual(b(1:3), uint8([239 187 191]));
            tc.verifyNotEmpty(strfind(char(b), char(unicode2native('sertliği', 'UTF-8'))));
        end

        function testDataFileRoundTripsTheSheet(tc)
            for s = tc.D.sheets
                S = gbd.cad.drw.readSheetFile(tc.written(s));
                tc.verifyEqual({S.id, S.catiaPaper, S.scale, S.lang}, {s.id, s.catiaPaper, s.scale, s.lang});
                tc.verifyEqual(S.gdtMode, gbd.cad.drw.gdtMode());
                same(tc, S.views, s.views, {'name', 'type', 'parent', 'hv', 'origin', 'scale', 'cut'}, s.id);
                same(tc, S.dims, s.dims, {'id', 'view', 'kind', 'dir', 'nominal', 'before', 'after', ...
                    'basic', 'text', 'textAt', 'turned'}, s.id);
                same(tc, S.prims, s.prims, {'type', 'p', 'r', 'a0', 'a1', 'text', 'h', 'anchor', 'layer', 'lw'}, s.id);
                same(tc, S.frames, s.frames, {'key', 'view', 'characteristic', 'zone', 'value_mm', 'modifier', ...
                    'datumRefs', 'at', 'leader'}, s.id);
                % the file is enough to compare a drawing with
                [A, B] = deal(gbd.cad.drw.checklist(S), gbd.cad.drw.checklist(s));
                tc.verifyEqual(rmfield(A, {'partNo', 'dims', 'views'}), rmfield(B, {'partNo', 'dims', 'views'}));
            end
        end

        function testPointsMeasureTheSizes(tc)
            % what CATIA measures between the points of the file is the size of the plan
            circles = 0;
            for s = tc.D.sheets
                S = gbd.cad.drw.readSheetFile(tc.written(s));
                for k = 1:numel(s.dims)
                    [d, m] = deal(s.dims(k), S.dims(k));
                    what = [s.id ' ' d.id];
                    if ismember(d.kind, {'radius', 'hole'})
                        circles = circles + 1;
                        [~, one] = min(vecnorm(d.a - m.a, 2, 2) + vecnorm(d.b - m.b, 2, 2));
                        tc.verifyEqual([m.a m.b], [d.a(one, :) d.b(one, :)], 'AbsTol', 1e-6, what);
                        r = norm(m.a - m.b);
                        tc.verifyEqual((1 + strcmp(d.kind, 'hole')) * r, d.nominal, 'AbsTol', 1e-6, what);
                        v = s.views(strcmp({s.views.name}, d.view));     % the leader ends on this circle
                        tc.verifyEqual(norm(d.tips(1, :) - v.origin - v.scale * m.a), v.scale * r, 'AbsTol', 1e-6, what);
                    else
                        j = 2 - strcmp(d.dir, 'h');
                        tc.verifyEqual(abs(m.a(j) - m.b(j)), d.nominal, 'AbsTol', 1e-6, what);
                        for q = {{m.a, d.a}, {m.b, d.b}}
                            tc.verifyFalse(any(isnan(q{1}{1})), what);
                            tc.verifyFalse(any(q{1}{1} < min(q{1}{2}, [], 1) - 1e-6), what);
                            tc.verifyFalse(any(q{1}{1} > max(q{1}{2}, [], 1) + 1e-6), what);
                        end
                    end
                end
            end
            tc.verifyGreaterThan(circles, 0);
        end

        function testValuePlacesLieOnTheirLines(tc)
            for s = tc.D.sheets
                S = gbd.cad.drw.readSheetFile(tc.written(s));
                for k = find(ismember({s.dims.kind}, {'linear', 'diameter'}))
                    d = s.dims(k);
                    i = 1 + strcmp(d.dir, 'h');            % the coordinate all points of the line share
                    tc.verifyEqual(S.dims(k).place(i), d.line(1, i), 'AbsTol', 1e-6, d.id);
                    tc.verifyEqual(S.dims(k).place(3 - i), d.textAt(3 - i), 'AbsTol', 1e-6, d.id);
                end
            end
        end

        function testLeadersBendBesideTheirText(tc)
            % a radius and small holes: the place is the bend of the leader, under the text and
            % before its nearer end
            n = 0;
            for s = tc.D.sheets
                S = gbd.cad.drw.readSheetFile(tc.written(s));
                for k = find(ismember({s.dims.kind}, {'radius', 'hole'}))
                    d = s.dims(k);
                    n = n + 1;
                    tc.verifyEqual(S.dims(k).place, d.line(2, :), 'AbsTol', 1e-6, d.id);
                    tc.verifyLessThan(S.dims(k).place(2), d.textAt(2), d.id);
                    half = gbd.cad.drw.textWidth(d.text, gbd.cad.drw.rules().mm.text_dim) / 2;
                    tc.verifyGreaterThan(abs(d.textAt(1) - S.dims(k).place(1)), half, d.id);
                end
            end
            tc.verifyGreaterThan(n, 0);
        end

        function testPartialSectionAndDetailCarryTheirBox(tc)
            s = tc.D.sheets(strcmp({tc.D.sheets.partId}, 'sun'));
            s.views(1).clip = [-20 30];
            S = gbd.cad.drw.readSheetFile(tc.written(s));
            tc.verifyEqual(S.views(1).box([2 4]), [-20 30]);
            tc.verifyLessThan(S.views(1).box(1), min(s.views(1).mask(:, 1)));
            tc.verifyGreaterThan(S.views(1).box(3), max(s.views(1).mask(:, 3)));
            tc.verifyEmpty(S.views(2).box);
        end

        function testBoltsAndPinsAreDrawnOverTheAssembly(tc)
            % the product of CATIA has no bolts, pins and rings, but the parts list and its numbers do
            for s = tc.D.sheets
                S = gbd.cad.drw.readSheetFile(tc.written(s));
                if ~strcmp(s.kind, 'assembly')
                    tc.verifyEmpty(S.edges, s.id);
                    continue
                end
                v = s.views(strcmp({s.views.name}, 'section_A'));
                tc.verifyGreaterThan(numel(S.edges), 4 * numel(tc.P.layout.hardware) - 1);
                p = vertcat(S.edges.p);
                tc.verifyEqual([p(1:2:end, :), p(2:2:end, :)], v.added, 'AbsTol', 1e-6);
                drawn = v.outline(strcmp({v.outline.style}, 'visible'));
                q = arrayfun(@(e) reshape(e.p.', 1, 4), drawn, 'UniformOutput', false);
                tc.verifyTrue(all(ismembertol(v.added, vertcat(q{:}), 1e-9, 'ByRows', true)));
            end
        end

        function testCatiaWritesTheCutLettersAndDetailCircles(tc)
            % the circle round a detail and the letters at a cut are CATIA's own there
            details = 0;
            for s = tc.D.sheets
                tc.verifyFalse(any(ismember({s.prims.layer}, {'view', 'dim'})), s.id);
                for v = s.views
                    letters = {v.zooms(strcmp({v.zooms.type}, 'text')).text};
                    p = gbd.cad.drw.viewPrims(v, gbd.cad.drw.rules().mm);
                    tc.verifyTrue(all(ismember(letters, {p(strcmp({p.type}, 'text')).text})), s.id);
                    details = details + numel(letters);
                end
            end
            tc.verifyGreaterThan(details, 0);
        end

        function testReportOfASheetNamesThePart(tc)
            % the file is <part>.check.csv, its rows name the part: the check looks for that name
            tc.assumeNotEmpty(gbd.cad.cscriptPath(), 'No 32-bit script host on this computer.');
            job = fullfile(tc.Root, 'is');
            mkdir(fullfile(job, 'Betikler'));
            from = fullfile(fileparts(which('gbd.version')), '..', 'cad_templates');
            copyfile(fullfile(from, 'cat*.vbs'), fullfile(job, 'Betikler'));
            file = fullfile(job, 'Betikler', 'deneme.wsf');
            gbd.io.writeAtomic(file, gbd.cad.vbs.scriptFile('deneme.wsf', 'a test', ...
                {'StartSheet "RGB-02-006"'; 'Row "end", "", "", 1'}, {'catdraw.vbs'}));
            r = gbd.cad.runScript(file, 60);
            tc.verifyEqual(r.exitCode, 0);
            RB = gbd.cad.readback(fullfile(job, 'GeriOkuma', 'RGB-02-006.check.csv'));
            tc.verifyEqual({RB.part, RB.complete}, {'RGB-02-006', true});
        end

        function testUnknownRecordRefused(tc)
            file = fullfile(tc.Root, 'x.tsv');
            gbd.io.writeAtomic(file, sprintf('sheet\ta\t3\t1\ttr\tprims\r\nhole\t1\r\n'));
            tc.verifyError(@() gbd.cad.drw.readSheetFile(file), 'gbd:drw:sheetFile');
        end

        function testGdtModeFileReadable(tc)
            [mode, from] = gbd.cad.drw.gdtMode();
            tc.verifyEqual(mode, 'prims');             % the only one catdraw.vbs draws
            tc.verifyNotEmpty(regexp(from.date, '^\d{4}-\d\d-\d\d$', 'once'));
            tc.verifyNotEmpty(regexp(from.catia, '^V5R\d+', 'once'));
        end

        function testDrawingsAddedToTheJob(tc)
            J = tc.job();
            n = numel(tc.D.sheets);
            tc.verifyEqual({J.scripts(end - n + 1:end).kind}, repmat({'drawing'}, 1, n));      % after what they show
            tc.verifyFalse(any(strcmp({J.scripts(1:end - n).kind}, 'drawing')));
            for s = tc.D.sheets
                for folder = {J.user, J.stage}
                    tc.verifyTrue(isfile(fullfile(folder{1}, 'Resimler', [s.id '.sheet.tsv'])), s.id);
                    tc.verifyTrue(isfile(fullfile(folder{1}, 'Betikler', [s.id '-resim.wsf'])), s.id);
                    tc.verifyTrue(isfile(fullfile(folder{1}, 'Betikler', 'catdraw.vbs')));
                end
                % what the script opens is a file the job makes
                txt = fileread(fullfile(J.stage, 'Betikler', [s.id '-resim.wsf']));
                document = regexp(txt, 'OpenSaved "([^"]+)"', 'tokens', 'once');
                tc.verifyTrue(any(endsWith({J.scripts.result}, ['\' document{1}])), document{1});
            end
            txt = fileread(fullfile(J.user, 'run_all.bat'));
            tc.verifySubstring(txt, 'for %%F in (Betikler CAD GeriOkuma Resimler) do');
            tc.verifySubstring(txt, '"%~dp0Resimler"');
            tc.verifySubstring(fileread(fullfile(J.user, 'NASIL_CALISTIRILIR.txt'), 'Encoding', 'UTF-8'), 'CATDrawing');
        end

        function testJobWithoutDrawingsStaysAsItWas(tc)
            J = gbd.cad.writeJob(cadKindsPlan(), tc.Root, struct('staging', fullfile(tc.Root, 'stage')));
            tc.verifyFalse(isfolder(fullfile(J.user, 'Resimler')));
            tc.verifyFalse(contains(fileread(fullfile(J.user, 'run_all.bat')), 'Resimler'));
            J = tc.job(struct('products', {{}}));
            tc.verifyFalse(any(strcmp({J.scripts.partId}, 'drawing_RGB-montaj')), 'no assembly to draw');
        end

        function testRunJobComparesTheDrawings(tc)
            % scripts that only write a report stand in for CATIA: one drawing is whole, one has no report
            J = tc.job();
            draw = find(strcmp({J.scripts.kind}, 'drawing'), 2);
            for s = J.scripts(draw)
                gbd.io.writeAtomic(fullfile(J.stage, 'Betikler', s.file), gbd.cad.vbs.scriptFile(s.file, 'a test', ...
                    {'Set f = CreateObject("Scripting.FileSystemObject")'; sprintf(['f.CreateTextFile(' ...
                    'f.GetParentFolderName(f.GetParentFolderName(WScript.ScriptFullName)) & "\\%s").Write "x"'], s.result)}));
            end
            J.scripts = J.scripts(draw);
            R = gbd.cad.runJob(J, struct('probe', struct('state', 'connected'), 'kinds', {{'drawing'}}));
            tc.verifyNumElements(R.drawings, 2);
            tc.verifyEqual({R.drawings.state}, repmat({'not_evaluated'}, 1, 2));
            tc.verifyEqual({R.report.rows.state}, {'partial', 'partial'});
            tc.verifySubstring(R.report.rows(1).name_tr, 'teknik resim');
            tc.verifySubstring(R.report.rows(1).name_en, 'technical drawing');
            tc.verifyTrue(isfile(fullfile(J.user, J.scripts(1).result)));
            % only what is asked for
            delete(fullfile(J.user, J.scripts(1).result));
            delete(fullfile(J.stage, J.scripts(1).result));
            R = gbd.cad.runJob(J, struct('probe', struct('state', 'connected'), 'only', {{J.scripts(2).partId}}));
            tc.verifyEqual({R.drawings.id}, {J.scripts(2).partId});
            tc.verifyFalse(isfile(fullfile(J.user, J.scripts(1).result)));
        end

        function testDrawingsAreAddedToAJobThatIsThere(tc)
            J = gbd.cad.writeJob(tc.P, tc.Root, struct('staging', fullfile(tc.Root, 'stage')));
            n = numel(J.scripts);
            [J, F] = gbd.cad.addDrawings(J, tc.D);
            ids = {tc.D.sheets.id};
            tc.verifyEqual(F, struct('written', {ids}, 'kept', {{}}, 'left', {{}}));
            tc.verifyNumElements(J.scripts, n + numel(ids));
            kept = jsondecode(fileread(fullfile(J.user, 'job.json')));
            tc.verifyNumElements(kept.scripts, n + numel(ids));
            % the same sheets a day later stay as they are, with what CATIA has made of them
            id = ids{1};
            made = {fullfile('Resimler', [id '.CATDrawing']), fullfile('GeriOkuma', [id '.check.csv']), ...
                fullfile('Aktarım', [id '.pdf'])};
            for f = made
                gbd.io.writeAtomic(fullfile(J.user, f{1}), 'x');
            end
            D = tc.D;
            at = find(strcmp({D.sheets(1).prims.type}, 'text'));
            dated = at(~cellfun(@isempty, regexp({D.sheets(1).prims(at).text}, '^\d{4}-\d{2}-\d{2}$', 'once')));
            tc.assertNotEmpty(dated);
            [D.sheets(1).prims(dated).text] = deal('2031-01-01');
            [J, F] = gbd.cad.addDrawings(J, D);
            tc.verifyEqual(F, struct('written', {{}}, 'kept', {ids}, 'left', {{}}));
            tc.verifyTrue(isfile(fullfile(J.user, made{1})));
            % one that has changed: the old drawing is put aside, not deleted
            D.sheets(1).prims(at(1)).text = 'something else';
            D.sheets(end + 1) = D.sheets(1);
            D.sheets(end).id = 'RGB-99-999';
            [J, F] = gbd.cad.addDrawings(J, D);
            tc.verifyEqual(F, struct('written', {ids(1)}, 'kept', {ids(2:end)}, 'left', {{'RGB-99-999'}}));
            tc.verifyNumElements(J.scripts, n + numel(ids));
            for f = made
                [~, name, ext] = fileparts(f{1});
                tc.verifyFalse(isfile(fullfile(J.user, f{1})), f{1});
                tc.verifyTrue(isfile(fullfile(J.user, 'Resimler', 'eski-01', [name ext])), f{1});
            end
            tc.verifySubstring(fileread(fullfile(J.stage, 'Resimler', [id '.sheet.tsv'])), 'something else');
        end
    end

    methods
        function file = written(tc, sheet)
            file = fullfile(tc.Root, [sheet.id '.sheet.tsv']);
            gbd.cad.drw.sheetFile(sheet, file);
        end

        function J = job(tc, opts)
            if nargin < 2
                opts = struct();
            end
            opts.staging = fullfile(tc.Root, 'stage');
            opts.drawings = tc.D;
            J = gbd.cad.writeJob(tc.P, fullfile(tc.Root, 'Çıktı ğş'), opts);
        end
    end
end

function same(tc, read, given, fields, what)
% The fields of the records against those of the sheet; numbers to 9 digits, an empty field is [].
tc.assertEqual(numel(read), numel(given), what);
for f = fields
    for k = 1:numel(given)
        [a, b] = deal(read(k).(f{1}), given(k).(f{1}));
        if isnumeric(b) || islogical(b)
            tc.verifyEqual(double(reshape(a, 1, [])), double(reshape(b, 1, [])), 'RelTol', 1e-9, 'AbsTol', 1e-7, ...
                sprintf('%s %s %d', what, f{1}, k));
        elseif iscell(b)
            tc.verifyEqual(a, reshape(b, 1, []), sprintf('%s %s %d', what, f{1}, k));
        else
            tc.verifyEqual(a, b, sprintf('%s %s %d', what, f{1}, k));
        end
    end
end
end

function txt = template(name)
txt = fileread(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'cad_templates', name));
if ~contains(txt, char([13 10]))           % as a checkout without line end conversion has it
    txt = strrep(txt, newline, char([13 10]));
end
end

function code = routine(txt, name)
code = regexp(txt, ['\n(Sub|Function) ' name '\(.*?\nEnd (Sub|Function)'], 'match', 'once');
end
