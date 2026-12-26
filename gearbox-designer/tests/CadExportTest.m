classdef CadExportTest < matlab.unittest.TestCase
    %CADEXPORTTEST The files for other programs: the scripts that make CATIA write them, the
    %   routines of catlib.vbs that clean their headers and keep the user's settings, the DXF
    %   and STL files of the app itself, and the checks of every file read back
    %   (gbd.cad.runExport, checkExport, checkExports, partDxf, assemblyDxf, gbd.cad.stl). No
    %   CATIA is needed; small scripts run with the 32-bit script host. That CATIA's files are
    %   right is CatiaCadTest's.

    properties (TestParameter)
        arch = {'M0', 'M1', 'M2', 'M3', 'M4'}
    end

    properties
        Root                               % a temporary folder
    end

    methods (TestMethodSetup)
        function makeRoot(tc)
            tc.Root = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
        end
    end

    methods (Test)

        % ---- STEP
        function testStepAp214Recognised(tc)
            E = gbd.cad.checkExport(tc.put('a.stp', stepText('AUTOMOTIVE_DESIGN { 1 0 10303 214 1 1 1 1 }', 'a.stp')));
            tc.verifyEqual({E.format, E.schema, E.state, E.name}, {'step', 'AP214', 'pass', 'a.stp'});
            tc.verifyEqual({E.rows.id}, {'whole', 'schema', 'private', 'solids'});
        end

        function testStepAp203IsAFindingWithTheSetting(tc)
            E = gbd.cad.checkExport(tc.put('a.stp', stepText('CONFIG_CONTROL_DESIGN', 'a.stp')));
            tc.verifyEqual({E.schema, E.state}, {'AP203', 'finding'});
            r = E.rows(strcmp({E.rows.id}, 'schema'));
            tc.verifySubstring(r.reason_tr, 'AP214');
            tc.verifySubstring(r.reason_tr, 'Araçlar > Seçenekler > Genel > Uyumluluk > STEP');
            tc.verifySubstring(r.reason_en, 'Tools > Options > General > Compatibility > STEP');
            E = gbd.cad.checkExport(tc.put('b.stp', stepText('SOMETHING_ELSE', 'b.stp')));
            tc.verifyEqual(E.state, 'finding');
        end

        function testTruncatedStepIsAFinding(tc)
            t = stepText('AUTOMOTIVE_DESIGN', 'a.stp');
            E = gbd.cad.checkExport(tc.put('a.stp', extractBefore(t, 'END-ISO')));
            tc.verifyEqual({E.state, E.rows.id}, {'finding', 'whole'});
            tc.verifyNotEmpty(E.rows.reason_tr);
        end

        function testNumbersOfAnAssembly(tc)
            t = stepText('AUTOMOTIVE_DESIGN', 'a.stp');
            f = tc.put('a.stp', t);
            tc.verifyEqual(gbd.cad.checkExport(f, struct('solids', 1, 'instances', 1)).state, 'pass');
            E = gbd.cad.checkExport(f, struct('solids', 2, 'instances', 3));
            tc.verifyEqual({E.rows(ismember({E.rows.id}, {'solids', 'instances'})).state}, {'finding', 'finding'});
            tc.verifyEqual([E.rows(end).value, E.rows(end).limit], [1 3]);
            % the tree alone, as CATIA writes an assembly with its own setting
            E = gbd.cad.checkExport(tc.put('b.stp', strrep(t, 'MANIFOLD_SOLID_BREP', 'SHAPE_REPRESENTATION')));
            tc.verifyEqual(E.state, 'finding');
        end

        function testPersonalDataInAHeaderIsAFinding(tc)
            user = getenv('USERNAME');
            tc.assumeNotEmpty(user);
            for name = {'C:\\Users\\x\\a.stp', user, ['by ' user]}
                E = gbd.cad.checkExport(tc.put('a.stp', stepText('AUTOMOTIVE_DESIGN', name{1})));
                tc.verifyEqual(E.rows(strcmp({E.rows.id}, 'private')).state, 'finding', name{1});
            end
            E = gbd.cad.checkExport(tc.put('a.igs', igesText(user, 'PC')));
            tc.verifyEqual(E.rows(strcmp({E.rows.id}, 'private')).state, 'finding');
        end

        % ---- IGES
        function testIgesColumnsAndSections(tc)
            good = igesText('', '');
            E = gbd.cad.checkExport(tc.put('a.igs', good));
            tc.verifyEqual({E.format, E.state}, {'iges', 'pass'});
            tc.verifyEqual(E.rows(strcmp({E.rows.id}, 'surfaces')).value, 1);
            line = strsplit(good, newline);
            short = line;
            short{3}(end) = [];
            E = gbd.cad.checkExport(tc.put('b.igs', strjoin(short, newline)));
            tc.verifyEqual({E.state, E.rows.id}, {'finding', 'whole'});
            tc.verifySubstring(E.rows.reason_tr, '3. satır');
            % a line that is missing: the counts of the last record do not match
            E = gbd.cad.checkExport(tc.put('c.igs', strjoin(line([1:3, 5:end]), newline)));
            tc.verifyEqual(E.state, 'finding');
            E = gbd.cad.checkExport(tc.put('d.igs', strjoin(line(1:end - 2), newline)));
            tc.verifyEqual(E.state, 'finding');
        end

        % ---- STL
        function testStlOfACube(tc)
            v = cube(2);
            for f = {fullfile(tc.Root, 'bin.stl'), tc.put('ascii.stl', asciiStl(v))}
                if endsWith(f{1}, 'bin.stl')
                    gbd.cad.stl.write(f{1}, v, 'a cube');
                end
                tc.verifyEqual(gbd.cad.stl.read(f{1}), v, 'AbsTol', 1e-6);
                E = gbd.cad.checkExport(f{1}, struct('volume_mm3', 8, 'bbox', [0 0 0 2 2 2]));
                tc.verifyEqual({E.format, E.state}, {'stl', 'pass'}, f{1});
                tc.verifyEqual({E.rows.id}, {'whole', 'closed', 'volume', 'bbox'});
            end
            m = gbd.cad.stl.measure(v);
            tc.verifyEqual([m.volume, m.area, m.open_edges, m.triangles], [8 24 0 12], 'AbsTol', 1e-12);
        end

        function testStlOfABentTube(tc)
            % the elbow of a tube as CATIA cuts it: the chords of the circle and those of the bend
            % each stay within rule('stl_sag'). The outermost point of the bend lies in the middle
            % of both, so the side of the box is short by the sum. A tube bent wrongly is still found
            sag = gbd.cad.rule('stl_sag');
            [r, bore] = deal(3.4, 2.5);
            p = gbd.cad.oil.tube('oil_tube_t', [0 0 0; 0 0 60; 60 * sind(120), 0, 60 + 60 * cosd(120)], 2 * bore, 2 * r);
            box = gbd.cad.partBox(p);
            f = fullfile(tc.Root, 'RGB-05-039.stl');
            [v, short] = bentTube(p.features(1).args.path, p.features(1).args.r, r, bore, sag);
            tc.verifyLessThanOrEqual(max(short), sag);
            gbd.cad.stl.write(f, v, 'a bent tube');
            want = struct('volume_mm3', p.volume_mm3, 'bbox', box, 'elbows', true);
            E = gbd.cad.checkExport(f, want);
            tc.verifyEqual({E.rows.state}, repmat({'pass'}, 1, 4), strjoin({E.rows.reason_en}, ' | '));
            m = gbd.cad.stl.measure(v);
            off = max(abs(m.box - box));
            tc.verifyGreaterThan(off, sag + gbd.cad.rule('bbox_tol'));
            tc.verifyEqual(off, sum(short), 'AbsTol', 1e-4);
            % the same difference on a solid without an elbow, and 0.02 mm more on one with it
            tc.verifyEqual(state(gbd.cad.checkExport(f, rmfield(want, 'elbows'))), 'finding');
            want.bbox(6) = want.bbox(6) + 0.02;
            tc.verifyEqual(state(gbd.cad.checkExport(f, want)), 'finding');

            function s = state(E)
                s = E.rows(strcmp({E.rows.id}, 'bbox')).state;
            end
        end

        function testStlFindings(tc)
            v = 1 + cube(2);                                  % away from the origin, so that every face counts
            f = fullfile(tc.Root, 'a.stl');
            gbd.cad.stl.write(f, v(:, :, 1:11), 'one triangle less');
            E = gbd.cad.checkExport(f, struct('volume_mm3', 8, 'bbox', [1 1 1 3 3 3]));
            tc.verifyEqual({E.rows.state}, {'pass', 'finding', 'finding', 'pass'});
            tc.verifyEqual(E.rows(2).value, 3);
            % a byte short, and an ASCII file without its end
            b = readBytes(f);
            writeBytes(f, b(1:end - 1));
            tc.verifyEqual(gbd.cad.checkExport(f).rows.state, 'finding');
            t = asciiStl(v);
            E = gbd.cad.checkExport(tc.put('b.stl', extractBefore(t, 'endsolid')));
            tc.verifyEqual({E.state, E.rows.id}, {'finding', 'whole'});
        end

        function testUnknownFileNotEvaluated(tc)
            for f = {tc.put('a.stp', ''), tc.put('a.txt', 'text'), fullfile(tc.Root, 'none.stp')}
                E = gbd.cad.checkExport(f{1});
                tc.verifyEqual(E.state, 'not_evaluated', f{1});
                tc.verifyNotEmpty(E.rows.reason_tr);
                tc.verifyNotEqual(E.rows.reason_tr, E.rows.reason_en);
            end
        end

        % ---- the DXF files
        function testDrawingOfEveryPart(tc, arch)
            % every part that is there now, whatever it is called: its section is as long as the
            % part, a housing with a boss beside the plane a little shorter, and the file reads back
            P = numbered(arch);
            for p = P.parts
                f = fullfile(tc.Root, [p.file '.dxf']);
                gbd.cad.partDxf(f, p, 'tr');
                box = gbd.cad.partBox(p);
                E = gbd.cad.checkExport(f, struct('layer', 'KESIT', 'along', box([3 6])));
                if strcmp(p.kind, 'housing') && numel(gbd.cad.drw.viewsOf(p)) > 2
                    tc.verifyLessThanOrEqual(E.rows(end).value, E.rows(end).limit + 0.01, p.id);
                    tc.verifyGreaterThan(E.rows(end).value, 0.8 * E.rows(end).limit, p.id);
                else
                    tc.verifyEqual({E.rows.state}, {'pass', 'pass'}, [p.id ': ' E.rows(end).reason_en]);
                end
                [D, T] = gbd.cad.dxf.read(f);
                tc.verifyTrue(all(ismember({D.layer}, {T.layers.name})), p.id);
                text = D(strcmp({D.type}, 'TEXT'));
                tc.verifySubstring(text(1).text, p.partNo);
            end
            E = gbd.cad.checkExport(f, struct('layer', 'KESIT', 'along', box([3 6]) + [0 1]));
            tc.verifyEqual(E.state, 'finding');
        end

        function testSectionOfTheAssembly(tc, arch)
            P = numbered(arch);
            f = fullfile(tc.Root, 'a.dxf');
            gbd.cad.assemblyDxf(f, P, 'en');
            [D, T] = gbd.cad.dxf.read(f);
            tc.verifyTrue(all(ismember(upper({P.parts.file}), {T.layers.name})));
            for p = P.parts                                   % at its height in the assembly
                x = zeros(0, 2);
                for e = D(strcmp({D.layer}, upper(p.file)) & strcmp({D.type}, 'LINE'))
                    x = [x; e.xy]; %#ok<AGROW>
                end
                z = arrayfun(@(q) q.t(3), p.instances);
                box = gbd.cad.partBox(p);
                tc.verifyGreaterThanOrEqual(min(x(:, 1)), min(z) + box(3) - 0.01, p.id);
                tc.verifyLessThanOrEqual(max(x(:, 1)), max(z) + box(6) + 0.01, p.id);
                if ~strcmp(p.kind, 'housing')
                    tc.verifyEqual(max(x(:, 1)) - min(x(:, 1)), max(z) - min(z) + box(6) - box(3), 'AbsTol', 0.01, p.id);
                end
            end
        end

        function testDrawingsOfThePlanOfThePage(tc, arch)
            % with the oil system and the accessory gearbox, as the page exports it: every drawing
            % is written and checked, also where the longest part is a tube, which has none
            P = gbd.cad.partPlan(designCase(arch), struct('lube', true, 'agb', true));
            P = gbd.cad.numbering(P, [], 'RGB');
            one = P.parts(cellfun(@isscalar, {P.parts.instances}));
            box = cell2mat(arrayfun(@gbd.cad.partBox, one.', 'UniformOutput', false));
            [~, k] = max(box(:, 6) - box(:, 3));
            tc.log(1, sprintf('%s: the longest part is %s', arch, one(k).id));
            J = gbd.cad.writeJob(P, fullfile(tc.Root, 'Çıktı'), struct('staging', fullfile(tc.Root, 's')));
            R = gbd.cad.runExport(J, struct('formats', 'dxf'));
            tc.verifyEqual(R.stopped, '');
            for c = R.checks
                tc.verifyEqual(c.state, 'pass', [c.name ': ' strjoin({c.rows.reason_en}, ' ')]);
            end
            drawn = {P.parts(arrayfun(@gbd.cad.hasSection, P.parts)).id};
            tc.verifyEqual(sort(unique({R.checks.partId})), sort([drawn, {'assembly'}]));
        end

        function testACheckThatFailsLeavesTheOthers(tc)
            % a part whose plan cannot be read: its files and the section of the assembly, which
            % needs it, say so, and every other file is checked
            J = tc.jobOf('M0');
            gbd.cad.runExport(J, struct('formats', 'dxf'));
            q = J.plan.parts;
            k = find(~strcmp({q.kind}, 'housing') & cellfun(@isscalar, {q.instances}) & cellfun(@isempty, {q.gear}), 1);
            J.plan.parts(k).features = J.plan.parts(k).features([]);
            J.plan.parts(k).profile(1).type = 'unknown';
            C = gbd.cad.checkExports(J, {'dxf'});
            lost = ismember({C.partId}, {J.plan.parts(k).id, 'assembly'});
            tc.verifyEqual(unique({C(~lost).state}), {'pass'});
            for c = C(lost)
                tc.verifyEqual({c.state, c.rows.id}, {'not_evaluated', 'checked'}, c.name);
                tc.verifySubstring(c.rows.reason_tr, 'kontrolünü bitiremedi');
            end
        end

        function testToothProfileOfEveryGear(tc)
            J = tc.jobOf('M3');                               % its rear housing has a boss beside the plane
            R = gbd.cad.runExport(J, struct('formats', 'dxf'));
            tc.verifyEqual(R.stopped, '');
            tc.verifyEmpty(R.runs);                           % no CATIA for them
            tc.verifyEqual(unique({R.checks.state}), {'pass'});
            for p = J.plan.parts
                f = fullfile(J.user, 'Aktarım', [p.file '-profil.dxf']);
                tc.verifyEqual(isfile(f), ~isempty(p.gear), p.id);
                if isfile(f)
                    tc.verifyTrue(any(strcmp({gbd.cad.dxf.read(f).layer}, 'PROFIL')), p.id);
                end
            end
            tc.verifyTrue(isfile(fullfile(J.user, 'Aktarım', 'RGB-montaj-kesit.dxf')));
            % once more from job.json, as a job opened again: the same drawings
            first = fileread(fullfile(J.user, 'Aktarım', [J.plan.parts(1).file '.dxf']));
            delete(fullfile(J.user, 'Aktarım', '*.dxf'));
            K = jsondecode(fileread(fullfile(J.user, 'job.json'), 'Encoding', 'UTF-8'));
            R = gbd.cad.runExport(K, struct('formats', 'dxf'));
            tc.verifyEqual(unique({R.checks.state}), {'pass'});
            tc.verifyEqual(fileread(fullfile(J.user, 'Aktarım', [J.plan.parts(1).file '.dxf'])), first);
        end

        % ---- the scripts
        function testExportScriptsOnlyRead(tc, arch)
            J = tc.jobOf(arch);
            tc.verifyEqual({J.exports.partId}, [{J.plan.parts.id}, {'assembly'}]);
            for s = J.exports
                txt = fileread(fullfile(J.stage, 'Betikler', s.file));
                calls = regexp(txt, '^([A-Z]\w+)', 'match', 'lineanchors');
                calls = setdiff(calls, {'On', 'BeginStep', 'Check', 'If'});
                tc.verifyTrue(all(ismember(calls, {'OpenReport', 'Connect', 'UseExportSettings', 'OpenSaved', ...
                    'MeasureArea', 'CloseSaved', 'EndReport'})), strjoin(calls, ' '));
                tc.verifyEqual(regexp(txt, 'Then ExportAs "[^"]*", "(\w+)"', 'tokens'), ...
                    cellfun(@(f) {f}, s.formats, 'UniformOutput', false), s.file);
            end
            tc.verifyTrue(isfile(fullfile(J.user, 'Betikler', 'kontrol.wsf')));
            tc.verifySubstring(fileread(fullfile(J.user, 'run_all.bat')), J.exports(end).file);
        end

        function testSettingsGoBack(tc)
            % the user's settings are noted, changed and put back, with a decimal point whatever
            % the language of Windows; a note of a stopped script is the user's
            body = ['UseExportSettings 0.02' newline 'WScript.Echo Shown()' newline 'RestoreExportSettings' newline ...
                'WScript.Echo Shown()' newline];
            [r, folder] = tc.runWith(body);
            tc.verifyEqual(strsplit(r.stdout, sprintf('\r\n')), {'2 1 0.02', '0 3 0.2'}, r.stderr);
            tc.verifyFalse(isfile(fullfile(folder, 'GeriOkuma', 'catia.export.alerts')));
            % stopped before it could put them back
            [r, folder] = tc.runWith(['UseExportSettings 0.02' newline]);
            tc.verifyEqual(r.status, 'ok', r.stderr);
            note = strsplit(strtrim(fileread(fullfile(folder, 'GeriOkuma', 'catia.export.alerts'))), sprintf('\r\n'));
            tc.verifyEqual(note, {'0', '3', '0.2'});
            [r, ~] = tc.runWith(body, note);
            tc.verifyEqual(strsplit(r.stdout, sprintf('\r\n')), {'2 1 0.02', '0 3 0.2'}, r.stderr);
        end

        function testStepHeaderIsCleaned(tc)
            t = stepText('AUTOMOTIVE_DESIGN', 'C:\\Users\\Can''''s\\a.stp');
            [r, folder] = tc.runWith(['CleanStep Root & "\in.stp", Root & "\out.stp", "a.stp"' newline], {}, 'in.stp', t);
            tc.verifyEqual(r.status, 'ok', [r.stdout r.stderr]);
            out = fileread(fullfile(folder, 'out.stp'));
            tc.verifyEqual(out, stepText('AUTOMOTIVE_DESIGN', 'a.stp'));
            tc.verifyEqual(gbd.cad.checkExport(fullfile(folder, 'out.stp')).state, 'pass');
        end

        function testIgesHeaderIsCleaned(tc)
            % the author and the computer go, everything else stays: also a text with a comma in it
            t = igesText('Some, Body', 'DESKTOP-1');
            [r, folder] = tc.runWith(['CleanIges Root & "\in.igs", Root & "\out.igs"' newline], {}, 'in.igs', t);
            tc.verifyEqual(r.status, 'ok', [r.stdout r.stderr]);
            out = strrep(fileread(fullfile(folder, 'out.igs')), sprintf('\r\n'), newline);
            tc.verifyFalse(contains(out, {'Some', 'DESKTOP'}));
            tc.verifyEqual(gbd.cad.checkExport(fullfile(folder, 'out.igs')).state, 'pass');
            global_ = @(s) strtrim(strrep(strjoin(regexp(s, '^(.{72})G', 'tokens', 'lineanchors').' + "", ''), ' ', ''));
            want = strrep(strrep(igesGlobal('Some, Body', 'DESKTOP-1'), '10HSome, Body', ''), '9HDESKTOP-1', '');
            tc.verifyEqual(char(global_(out)), strrep(want, ' ', ''));
            tc.verifyEqual(regexp(out, '^.{72}[DPS].*$', 'match', 'lineanchors', 'dotexceptnewline'), ...
                regexp(t, '^.{72}[DPS].*$', 'match', 'lineanchors', 'dotexceptnewline'));
        end

        function testWholeFilesAreTold(tc)
            % an error CATIA raises on a file that is whole is none; a cut one counts
            body = ['WScript.Echo CInt(IsWhole(Root & "\in.stp", "stp")) & CInt(IsWhole(Root & "\none.stp", "stp"))' newline];
            t = stepText('AUTOMOTIVE_DESIGN', 'a.stp');
            r = tc.runWith(body, {}, 'in.stp', t);
            tc.verifyEqual(r.stdout, '-10', r.stderr);
            r = tc.runWith(body, {}, 'in.stp', extractBefore(t, 'END-ISO'));
            tc.verifyEqual(r.stdout, '00', r.stderr);
        end

        % ---- the run
        function testNothingBuiltSaysWhatToDo(tc)
            J = tc.jobOf('M1');
            R = gbd.cad.runExport(J);
            tc.verifyEqual(R.stopped, 'not_built');
            tc.verifySubstring(R.reason_tr, 'Parça modelleri');
            tc.verifySubstring(R.reason_en, 'Run in CATIA');
            tc.verifyEmpty(R.runs);
            k = endsWith({R.checks.name}, '.dxf');            % the drawings are there all the same
            tc.verifyEqual(unique({R.checks(k).state}), {'pass'});
            tc.verifyEqual(unique({R.checks(~k).state}), {'not_evaluated'});
        end

        function testNothingIsAddedToAFolderOfAnotherVersion(tc)
            % the catlib.vbs of the job is not the one of the app: no new script goes beside it, and
            % the page gets the sentence that says so. Other ends of the lines are no other version
            J = tc.standIn();
            tc.verifyEqual(gbd.cad.olderJob(J), {'', ''});
            files = fullfile({J.user, J.stage}, 'Betikler', 'catlib.vbs');
            text = strrep(fileread(files{1}, 'Encoding', 'UTF-8'), sprintf('\r'), '');
            old = @(t) cellfun(@(f) gbd.io.writeAtomic(f, t), files);
            old(text);
            tc.verifyEqual(gbd.cad.olderJob(J), {'', ''});
            old([text, sprintf('\n''\n')]);
            why = gbd.calc.shared.say('cadjob_older');
            tc.verifyEqual(gbd.cad.olderJob(J), why);
            A = gbd.cad.assemblyPlan(J.plan);
            for name = {A.normal.file, A.motion.file}
                gbd.io.writeAtomic(fullfile(J.stage, 'CAD', [name{1} '.CATProduct']), 'built');
            end
            before = dir(fullfile(J.user, 'Betikler'));
            R = gbd.cad.runExport(J, struct('probe', struct('state', 'connected')));
            tc.verifyEqual({R.stopped, R.reason_tr, R.reason_en}, [{'older_job'}, why]);
            tc.verifyEmpty(R.runs);
            for V = {gbd.cad.stagePictures(J), gbd.cad.motionVideo(J)}
                tc.verifyEqual({V{1}.reason_tr, V{1}.reason_en}, why);
                tc.verifyEmpty(V{1}.run);
            end
            tc.verifyError(@() gbd.cad.addDrawings(J, gbd.cad.drawingPlan(J.plan, struct('include', {{'assembly'}}))), 'gbd:cad:olderJob');
            after = dir(fullfile(J.user, 'Betikler'));
            tc.verifyEqual({after.name}, {before.name});
        end

        function testRunWritesReadsBackAndAssembles(tc)
            % scripts that stand in for CATIA write a cube for every part: the STL of the
            % assembly has them all at their places, and the read-back of CATIA is compared
            J = tc.standIn();
            seen = {};
            R = gbd.cad.runExport(J, struct('probe', struct('state', 'connected'), 'progress', @note));
            tc.verifyEqual(R.stopped, '', R.reason_en);
            tc.verifyEmpty(R.failed);
            tc.verifyEqual(nnz(strcmp(seen, 'kontrol.wsf')), numel(J.plan.parts) + 1);
            f = fullfile(J.user, 'Aktarım', 'RGB-montaj.stl');
            tc.assertTrue(isfile(f));
            m = gbd.cad.stl.measure(gbd.cad.stl.read(f));
            tc.verifyEqual(m.triangles, 12 * sum([J.plan.parts.qty]));
            A = gbd.cad.assemblyPlan(J.plan);
            at = vertcat(A.normal.instances.M);
            tc.verifyLessThanOrEqual(m.box(1:3), min(at(:, 10:12)) + 1e-3);
            tc.verifyGreaterThanOrEqual(m.box(4:6), max(at(:, 10:12)) - 1e-3);
            % what CATIA read back of the STEP file of the assembly: as planned
            c = R.checks(strcmp({R.checks.name}, 'RGB-montaj.stp'));
            ids = {c.rows.id};
            tc.verifyEqual(nnz(startsWith(ids, 'volume_')), numel(J.plan.parts));
            tc.verifyEqual(unique({c.rows(startsWith(ids, 'volume_') | contains(ids, '_placed')).state}), {'pass'});
            % once more: every file is there, so no script runs
            R = gbd.cad.runExport(J, struct('probe', struct('state', 'connected')));
            tc.verifyTrue(all([R.runs.exitCode] == 4));

            function note(~, ~, file)
                seen{end + 1} = file;
            end
        end

        function testTheOilSystemIsInTheFileOfTheAssembly(tc)
            % the STEP file of the assembly has the oil system as one product and its parts in it;
            % the pump and the tank stand beside the gearbox and are in no product
            P = gbd.cad.numbering(gbd.cad.partPlan(designCase('M1'), struct('lube', true)), [], 'RGB');
            J = gbd.cad.writeJob(P, fullfile(tc.Root, 'Çıktı'), struct('staging', fullfile(tc.Root, 's')));
            A = gbd.cad.assemblyPlan(P);
            beside = unique({A.beside.partId});
            tc.assertNotEmpty(beside);
            in = P.parts(~ismember({P.parts.id}, beside));
            [n, m] = deal(numel(in), sum([in.qty]) + 1);
            t = stepText('AUTOMOTIVE_DESIGN', 'a.stp');
            line = regexp(t, '#[13]=[^\r\n]*\r\n', 'match');
            t = strrep(strrep(t, line{1}, repmat(line{1}, 1, n)), line{2}, repmat(line{2}, 1, m));
            for d = {'Aktarım', 'GeriOkuma'}
                [~, ~] = mkdir(fullfile(J.user, d{1}));
            end
            writeBytes(fullfile(J.user, 'Aktarım', [A.normal.file '.stp']), unicode2native(t, 'UTF-8'));
            row = {'part;item;name;type;value', 'a;start;;;1'};
            for p = in
                row{end + 1} = sprintf('a;solid;%s;;%.10g', p.partNo, p.volume_mm3); %#ok<AGROW>
            end
            for q = A.normal.instances
                row{end + 1} = sprintf('a;instance;%s;%s;%s', q.name, q.partNo, strjoin(compose('%.15g', q.M), ' ')); %#ok<AGROW>
            end
            writeBytes(fullfile(J.user, 'GeriOkuma', ['kontrol-' A.normal.file '-stp.csv']), ...
                unicode2native(strjoin([row, {'a;end;;;1', ''}], newline), 'UTF-8'));
            c = gbd.cad.checkExports(J, {'stp'}, {'assembly'});
            tc.verifyEqual(c.state, 'pass', strjoin({c.rows(~strcmp({c.rows.state}, 'pass')).id}));
            ids = {c.rows.id};
            tc.verifyTrue(all(ismember({'solids', 'instances', 'instances_placed', 'turn_placed'}, ids)));
            tc.verifyEqual(nnz(startsWith(ids, 'volume_')), n);
        end

        function testFileCatiaFindsNothingInFails(tc)
            % a file that is cut off opens in CATIA as an empty part, one that is no STEP file not
            % at all: neither passes
            J = tc.standIn();
            gbd.cad.runExport(J, struct('probe', struct('state', 'connected'), 'formats', {{'stp', 'igs'}}, 'reopen', 'all'));
            name = J.plan.parts(1).file;
            put = @(file, row) writeBytes(fullfile(J.user, 'GeriOkuma', ['kontrol-' name '-' file '.csv']), ...
                unicode2native(strjoin([{'part;item;name;type;value', 'a;start;;;1'}, row, {''}], newline), 'UTF-8'));
            of = @(ext) R(gbd.cad.checkExports(J), [name ext]);
            put('stp', {'a;surfaces;x;0;0', 'a;end;;;1'});
            c = of('.stp');
            tc.verifyEqual(c.rows(end).state, 'finding');
            tc.verifySubstring(c.rows(end).reason_tr, 'katı gövdesi yok');
            put('igs', {'a;surfaces;x;0;0', 'a;end;;;1'});
            tc.verifyEqual(of('.igs').rows(end).state, 'finding');
            put('stp', {'a;error;Reopen;-1;The method Open failed'});
            c = of('.stp');
            tc.verifyEqual({c.state, c.rows(end).id}, {'finding', 'reopened'});
            tc.verifySubstring(c.rows(end).reason_en, 'could not open or measure');

            function c = R(C, n)
                c = C(strcmp({C.name}, n));
            end
        end

        function testAnExportScriptThatIsGoneIsNamed(tc)
            % nothing can be written at its place, as when a virus scanner takes the file away:
            % the files of the other parts are written, and the job says which part is missing
            J = tc.standIn();
            file = J.exports(2).file;
            for f = {J.stage, J.user}
                delete(fullfile(f{1}, 'Betikler', file));
            end
            mkdir(fullfile(J.stage, 'Betikler', file));
            R = gbd.cad.runExport(J, struct('probe', struct('state', 'connected'), 'formats', {{'stp'}}));
            tc.verifyEqual(R.stopped, '');
            tc.verifyEqual(nnz(strcmp({R.runs.status}, 'no_script')), 1);
            tc.verifySubstring(R.reason_tr, file);
            tc.verifySubstring(R.reason_en, 'Protection history');
            tc.verifyTrue(any(contains({R.failed.reason_tr}, 'virüs tarayıcısı')));
            tc.verifyTrue(isfile(fullfile(J.user, 'Aktarım', [J.exports(1).name '.stp'])));
            tc.verifyTrue(isfile(fullfile(J.user, 'Aktarım', [J.exports(3).name '.stp'])));
            tc.verifyFalse(isfile(fullfile(J.user, 'Aktarım', [J.exports(2).name '.stp'])));
        end

        function testMessageThatWaitsStopsOnlyTheMeasurement(tc)
            % CATIA shows a window and does not answer: the script is stopped at the limit of one
            % file, the user is told to look at CATIA, and the exported files stay
            J = tc.standIn();
            gbd.io.writeAtomic(fullfile(J.stage, 'Betikler', 'kontrol.wsf'), gbd.cad.vbs.scriptFile('kontrol.wsf', 'a test', {'WScript.Sleep 60000'}));
            limit = gbd.cad.rule('reopen_timeout_s');
            tc.verifyLessThan(limit, gbd.cad.rule('script_timeout_s'));
            R = gbd.cad.runExport(J, struct('probe', struct('state', 'connected'), 'formats', {{'stp'}}, ...
                'include', {{'assembly'}}, 'reopen_timeout_s', 1));
            tc.verifyEqual(R.stopped, 'timeout');
            tc.verifySubstring(R.reason_tr, 'RGB-montaj.stp');
            tc.verifySubstring(R.reason_tr, 'CATIA penceresine geç');
            tc.verifySubstring(R.reason_en, 'Go to the CATIA window');
            tc.verifyTrue(isfile(fullfile(J.user, 'Aktarım', 'RGB-montaj.stp')));
        end

        function testTextsWithoutLeaks(tc)
            T = gbd.lib.readLibrary(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'data', 'strings', ...
                'cadexport.csv'), {});
            for s = reshape([T.tr; T.en], 1, [])
                tc.verifyEmpty(notationLeaks(s), s);
            end
        end
    end

    methods (Access = private)
        function f = put(tc, name, text)
            f = fullfile(tc.Root, name);
            writeBytes(f, unicode2native(text, 'UTF-8'));
        end

        function J = jobOf(tc, arch)
            J = gbd.cad.writeJob(numbered(arch), fullfile(tc.Root, 'Çıktı'), struct('staging', fullfile(tc.Root, 's')));
        end

        function [r, folder] = runWith(tc, body, note, name, text)
            % Lines run after catlib.vbs with a stand-in for CATIA that has the two objects of
            % the settings; Root is the job folder. note: the lines of a settings note that is
            % there; name, text: a file in the job folder.
            folder = tempname(tc.Root);
            mkdir(fullfile(folder, 'Betikler'));
            mkdir(fullfile(folder, 'GeriOkuma'));
            here = fileparts(fileparts(which('gbd.version')));
            copyfile(fullfile(here, 'cad_templates', 'catlib.vbs'), fullfile(folder, 'Betikler', 'catlib.vbs'));
            if nargin > 2 && ~isempty(note)
                gbd.io.writeAtomic(fullfile(folder, 'GeriOkuma', 'catia.export.alerts'), [strjoin(note, sprintf('\r\n')) sprintf('\r\n')]);
            end
            if nargin > 3
                writeBytes(fullfile(folder, name), unicode2native(text, 'UTF-8'));
            end
            head = {'Class StepAtt', 'Public AttAP, AttASM', 'End Class', 'Class ViewAtt', 'Public Viz3DFixedAccuracy', ...
                'End Class', 'Class Controllers', 'Public Step, View', 'Public Function Item(name)', ...
                'If name = "CATSdeStepSettingCtrl" Then Set Item = Step Else Set Item = View', 'End Function', 'End Class', ...
                'Class StandIn', 'Public SettingControllers', 'End Class', 'Set CATIA = New StandIn', ...
                'Set CATIA.SettingControllers = New Controllers', 'Set CATIA.SettingControllers.Step = New StepAtt', ...
                'Set CATIA.SettingControllers.View = New ViewAtt', 'StepSettings.AttAP = 0', 'StepSettings.AttASM = 3', ...
                'ViewSettings.Viz3DFixedAccuracy = 0.2', 'Dim Root', 'Root = JobRoot', 'Function Shown()', ...
                'Shown = StepSettings.AttAP & " " & StepSettings.AttASM & " " & ViewSettings.Viz3DFixedAccuracy', 'End Function'};
            script = fullfile(folder, 'Betikler', 'a.wsf');
            gbd.io.writeAtomic(script, gbd.cad.vbs.scriptFile('a.wsf', 'a test', [head(:); {body}]));
            r = gbd.cad.runScript(script, 30);
        end

        function J = standIn(tc)
            % A job of M0 whose parts are built and whose export scripts write a cube or a small
            % STEP or IGES file; kontrol.wsf writes the read-back of a file that is as planned.
            J = tc.jobOf('M0');
            A = gbd.cad.assemblyPlan(J.plan);
            files = fullfile(tc.Root, 'files');
            mkdir(files);
            writeBytes(fullfile(files, 'x.stl'), unicode2native(asciiStl(cube(1)), 'UTF-8'));
            writeBytes(fullfile(files, 'x.stp'), unicode2native(stepText('AUTOMOTIVE_DESIGN', 'x.stp'), 'UTF-8'));
            writeBytes(fullfile(files, 'x.igs'), unicode2native(igesText('', ''), 'UTF-8'));
            for s = J.exports
                gbd.io.writeAtomic(fullfile(J.stage, 'CAD', s.document), 'built');
                line = {'Set f = CreateObject("Scripting.FileSystemObject")', ...
                    'r = f.GetParentFolderName(f.GetParentFolderName(WScript.ScriptFullName))', ...
                    'For Each a In WScript.Arguments', ...
                    sprintf('f.CopyFile "%s\\x." & a, r & "\\Aktarim\\%s." & a', files, s.name), 'Next', ...
                    sprintf('f.CreateTextFile(r & "\\GeriOkuma\\aktar-%s.csv").Write Replace("part;item;name;type;value|a;start;;;1|a;area;PartBody;;100|a;end;;;1|", "|", vbCrLf)', s.name)};
                gbd.io.writeAtomic(fullfile(J.stage, 'Betikler', s.file), gbd.cad.vbs.scriptFile(s.file, 'a test', line(:)));
            end
            row = {'part;item;name;type;value', 'a;start;;;1'};
            for p = J.plan.parts
                row{end + 1} = sprintf('a;solid;%s;;%.10g', p.partNo, p.volume_mm3); %#ok<AGROW>
            end
            for q = A.normal.instances
                row{end + 1} = sprintf('a;instance;%s;%s;%s', q.name, q.partNo, strjoin(compose('%.15g', q.M), ' ')); %#ok<AGROW>
            end
            writeBytes(fullfile(files, 'whole.csv'), unicode2native([strjoin([row, {'a;end;;;1', ''}], newline)], 'UTF-8'));
            writeBytes(fullfile(files, 'surfaces.csv'), unicode2native(strjoin({'part;item;name;type;value', 'a;start;;;1', ...
                'a;surfaces;x;4;100.001', 'a;end;;;1', ''}, newline), 'UTF-8'));
            line = {'Set f = CreateObject("Scripting.FileSystemObject")', ...
                'r = f.GetParentFolderName(f.GetParentFolderName(WScript.ScriptFullName))', 'n = WScript.Arguments(0)', ...
                'from = "whole.csv"', 'If Right(n, 3) = "igs" Then from = "surfaces.csv"', ...
                sprintf('f.CopyFile "%s\\" & from, r & "\\GeriOkuma\\kontrol-" & Replace(n, ".", "-") & ".csv"', files)};
            gbd.io.writeAtomic(fullfile(J.stage, 'Betikler', 'kontrol.wsf'), gbd.cad.vbs.scriptFile('kontrol.wsf', 'a test', line(:)));
        end
    end
end

% ================================================================ local functions

function P = numbered(arch)
P = gbd.cad.numbering(gbd.cad.partPlan(designCase(arch)), [], 'RGB');
end

function t = stepText(schema, name)
t = strjoin({'ISO-10303-21;', 'HEADER;', 'FILE_DESCRIPTION((''CATIA V5 STEP Exchange''),''2;1'');', '', ...
    ['FILE_NAME(''' name ''',''2026-01-02T03:04:05+00:00'',(''none''),(''none''),''V5'',''STEP'',''none'');'], '', ...
    ['FILE_SCHEMA((''' schema '''));'], '', 'ENDSEC;', 'DATA;', '#1=MANIFOLD_SOLID_BREP(''PartBody'',#2) ;', ...
    '#3=NEXT_ASSEMBLY_USAGE_OCCURRENCE(''a.1'',''a.1'','''',#4,#5,'' '') ;', 'ENDSEC;', 'END-ISO-10303-21;', ''}, ...
    sprintf('\r\n'));
end

function s = igesGlobal(author, computer)
h = @(t) sprintf('%dH%s', numel(t), t);
s = strjoin({'1H,', '1H;', h('CNEXT - IGES PRODUCT'), h('a.igs'), h('CATIA Version 5 Release 19'), h('CATIA Version 5'), ...
    '32', '75', '6', '75', '15', h('a'), '1.0', '2', '2HMM', '1000', '1.0', h('20260102.030405'), '0.001', '10000.0', ...
    h(author), h(computer), '11', '0', h('20260102.030405')}, ',');
s = [s ',;'];
end

function t = igesText(author, computer)
% A small IGES file with one trimmed surface, its lines 80 columns wide.
g = igesGlobal(author, computer);
g = [g, repmat(' ', 1, mod(-numel(g), 72))];
g = cellstr(reshape(g, 72, []).');
rec = @(s, k, n) sprintf('%-72s%s%7d', s, k, n);
line = {rec('START', 'S', 1)};
for k = 1:numel(g)
    line{end + 1} = rec(g{k}, 'G', k); %#ok<AGROW>
end
line = [line, {rec('     144       1       0       0       0       0       0       000000000', 'D', 1), ...
    rec('     144       0       0       1       0', 'D', 2), rec('144,1,1,0,1,0,0;', 'P', 1), ...
    rec(sprintf('S%7dG%7dD%7dP%7d', 1, numel(g), 2, 1), 'T', 1), ''}];
t = strjoin(line, newline);
end

function [v, short] = bentTube(path, bend, r, bore, sag)
% The triangles of a tube with one elbow of 120 degrees, bend its radius, both ways cut into chords
% that lie at most sag off the surface. The numbers of chords put the outermost point of the elbow
% in the middle of a chord both ways. short: how far that chord lies off the circle and the bend.
u = diff(path) ./ vecnorm(diff(path), 2, 2);
turn = acos(u(1, :) * u(2, :).');
from = path(2, :) - bend * tan(turn / 2) * u(1, :);
in = u(2, :) - (u(2, :) * u(1, :).') * u(1, :);
in = in / norm(in);                                       % towards the centre of the bend
[n, m] = deal(2);
while r * (1 - cos(pi / n)) > sag
    n = n + 4;
end
while (bend + r) * (1 - cos(turn / 2 / m)) > sag
    m = m + 4;
end
short = [r * (1 - cos(pi / n)), (bend + r) * (1 - cos(turn / 2 / m))];
q = linspace(0, turn, m + 1).';
at = [path(1, :); from + bend * (sin(q) * u(1, :) + (1 - cos(q)) * in); path(3, :)];
out = -cos(q) * in + sin(q) * u(1, :);
out = [out(1, :); out; out(end, :)];
side = cross(u(1, :), out(1, :));
phi = ((0:n - 1) + 0.5) * 2 * pi / n;
ring = @(i, R) (at(i, :) + R * (cos(phi).' * out(i, :) + sin(phi).' * side)).';
v = zeros(3, 3, 0);
for i = 1:size(at, 1) - 1
    v = cat(3, v, strip(ring(i, r), ring(i + 1, r)), strip(ring(i + 1, bore), ring(i, bore)));
end
v = cat(3, v, strip(ring(1, bore), ring(1, r)), strip(ring(size(at, 1), r), ring(size(at, 1), bore)));
end

function v = strip(A, B)
% The triangles between two rings of points, the ends joined.
[A2, B2] = deal(circshift(A, -1, 2), circshift(B, -1, 2));
v = cat(3, permute(cat(3, A, A2, B2), [1 3 2]), permute(cat(3, A, B2, B), [1 3 2]));
end

function v = cube(a)
% The twelve triangles of a cube, their corners anticlockwise from outside.
p = a * [0 0 0; 1 0 0; 1 1 0; 0 1 0; 0 0 1; 1 0 1; 1 1 1; 0 1 1];
f = [1 3 2; 1 4 3; 5 6 7; 5 7 8; 1 2 6; 1 6 5; 2 3 7; 2 7 6; 3 4 8; 3 8 7; 4 1 5; 4 5 8];
v = permute(reshape(p(f.', :).', 3, 3, []), [1 2 3]);
end

function t = asciiStl(v)
line = {'solid CATIA STL'};
for k = 1:size(v, 3)
    line = [line, {'  facet normal 0 0 0', '    outer loop'}, ...
        arrayfun(@(j) sprintf('      vertex  %e %e %e', v(:, j, k)), 1:3, 'UniformOutput', false), ...
        {'    endloop', '  endfacet'}]; %#ok<AGROW>
end
t = strjoin([line, {'endsolid CATIA STL', ''}], sprintf('\r\n'));
end

function b = readBytes(file)
fid = fopen(file, 'r');
b = fread(fid, Inf, '*uint8').';
fclose(fid);
end

function writeBytes(file, b)
fid = fopen(file, 'w');
fwrite(fid, b, 'uint8');
fclose(fid);
end
