classdef CadBatchTest < matlab.unittest.TestCase
    %CADBATCHTEST The report of a CATIA job over many scripts (gbd.cad.batchReport,
    %   gbd.cad.writeBatchReport), without CATIA: the runs are written out here as
    %   gbd.cad.runScript returns them, the comparison comes from the stored reports of
    %   CadCompareTest.

    methods (Test)
        function testStateOfEveryScript(tc)
            [P, scripts, runs, C] = job(tc);
            B = gbd.cad.batchReport(P, scripts, runs, C);
            tc.verifyEqual({B.rows.state}, {'done', 'partial', 'error', 'skipped'});
            tc.verifyEqual({B.rows.id}, {'p1', 'p2', 'p3', 'p4'});
            tc.verifyEqual({B.rows.partNo}, {'RGB-01-001', 'RGB-01-002', 'RGB-01-003', 'RGB-01-004'});
            tc.verifyEqual(B.counts, struct('done', 1, 'partial', 1, 'skipped', 1, 'error', 1, 'total', 4));
            tc.verifyEqual(B.seconds, 612.5, 'AbsTol', 1e-12);
            tc.verifyEqual([B.rows.seconds], [5 7.5 600 NaN]);
            tc.verifyEqual([B.rows.created; B.rows.planned], [5 4 0 NaN; 5 5 5 NaN]);
            % a reason for every state but the first, in both languages
            tc.verifyEqual({B.rows(1).reason_tr, B.rows(1).reason_en}, {'', ''});
            tc.verifySubstring(B.rows(2).reason_tr, 'Teeth');
            tc.verifyEqual(B.rows(3).step, 'Teeth');
            tc.verifySubstring(B.rows(3).reason_tr, '600 s');
            tc.verifySubstring(B.rows(3).reason_en, 'Last step: Teeth.');
            tc.verifySubstring(B.rows(4).reason_tr, 'c.vbs');
            for r = B.rows(2:end)
                tc.verifyNotEmpty(r.reason_en);
                tc.verifyNotEqual(r.reason_tr, r.reason_en);
            end
            tc.verifyEqual(B.planned_tr, C.summary.text_tr);
        end

        function testNothingIsDoneWithoutAComparison(tc)
            [P, scripts, runs, C] = job(tc);
            B = gbd.cad.batchReport(P, scripts, runs(1:2), []);
            tc.verifyEqual({B.rows.state}, {'partial', 'partial', 'skipped', 'skipped'});
            tc.verifySubstring(B.rows(1).reason_en, 'not compared');
            tc.verifyEmpty(B.planned_tr);
            % a report that is not there leaves the script partial, though it ran
            C.parts(1).state = 'not_evaluated';
            C.parts(1).rows = gbd.calc.check('report', {'Rapor', 'Report'}, 'not_evaluated', NaN, NaN, '', {'yok', 'missing'});
            B = gbd.cad.batchReport(P, scripts, runs, C);
            tc.verifyEqual(B.rows(1).state, 'partial');
            tc.verifySubstring(B.rows(1).reason_en, 'Report: missing');
            % no run at all
            B = gbd.cad.batchReport(P, scripts, [], C);
            tc.verifyEqual(B.counts.skipped, 4);
            tc.verifyEqual(B.seconds, 0);
        end

        function testWhyARunFailed(tc)
            [P, scripts, ~, C] = job(tc);
            runs = [ran('no_catia', 0.4), ran('no_cscript', 0), ran('script_error', 12)];
            runs(3).exitCode = 0;
            runs(3).stderr = sprintf('a.vbs(4, 1)\n  Sıfıra bölme');
            B = gbd.cad.batchReport(P, scripts, runs, C);
            tc.verifyEqual({B.rows.state}, {'error', 'error', 'error', 'skipped'});
            tc.verifySubstring(B.rows(1).reason_tr, 'CATIA yanıt vermedi');
            tc.verifySubstring(B.rows(2).reason_en, 'script host');
            tc.verifySubstring(B.rows(3).reason_tr, 'a.vbs(4, 1) Sıfıra bölme');
            B = gbd.cad.batchReport(P, scripts(1), ran('no_script', 0), C);
            tc.verifyEqual(B.rows.state, 'error');
            tc.verifySubstring(B.rows.reason_en, 'gone or cannot be opened');
            % the file was there before: its script did nothing, which is no error
            runs = ran('script_error', 0.3);
            [runs.exitCode, runs.stdout] = deal(4, 'exists;RGB-01-001;CAD\RGB-01-001.CATPart');
            B = gbd.cad.batchReport(P, scripts(1), runs, C);
            tc.verifyEqual({B.rows.state, B.rows.seconds}, {'skipped', 0.3});
            tc.verifySubstring(B.rows.reason_tr, 'zaten vardı');
            runs.stdout = 'error;RGB-01-001;SaveAs;57;not saved';
            tc.verifyEqual(gbd.cad.batchReport(P, scripts(1), runs, C).rows.state, 'error');
            % an error counts even when what stands in CATIA is as planned
            B = gbd.cad.batchReport(P, scripts(1), ran('script_error', 3), C);
            tc.verifyEqual(B.rows.state, 'error');
        end

        function testPlanFromTheFileAndScriptOfNoPart(tc)
            [P, scripts, runs, C] = job(tc);
            B = gbd.cad.batchReport(P, scripts, runs, C);
            Q = jsondecode(jsonencode(struct('P', P, 'scripts', scripts)));
            tc.verifyEqual(gbd.cad.batchReport(Q.P, Q.scripts, runs, C), B);
            % an assembly: its row takes the comparison of its own
            C.parts(end + 1) = C.parts(1);
            C.parts(end).id = 'assembly';
            both = [scripts(1), struct('file', 'montaj.vbs', 'partId', 'assembly')];
            B = gbd.cad.batchReport(P, both, runs([1 1]), C);
            tc.verifyEqual({B.rows.state; B.rows.partNo}, {'done', 'done'; 'RGB-01-001', ''});
        end

        function testFilesReadBack(tc)
            [P, scripts, runs, C] = job(tc);
            B = gbd.cad.batchReport(P, scripts, runs, C);
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            words = struct('tr', {{'Başarılı', 'Kısmen', 'Hata', 'Atlandı'}}, 'en', {{'Done', 'Partial', 'Error', 'Skipped'}});
            for lang = {'tr', 'en'}
                files = gbd.cad.writeBatchReport(B, folder, ['rapor-' lang{1}], lang{1});
                sheets = {gbd.ui.str('cadbatch_sheet_summary', lang{1}), gbd.ui.str('cadbatch_sheet_scripts', lang{1})};
                tc.verifyEqual(cellstr(sheetnames(files{2}))', sheets);
                S = readcell(files{2}, 'Sheet', sheets{1});
                counts = S(2:6, 2);
                tc.verifyEqual([counts{:}], [1 1 1 1 4]);
                tc.verifyEqual(S{7, 2}, 612.5);
                tc.verifyEqual(S{8, 1}, B.(['planned_' lang{1}]));
                X = readcell(files{2}, 'Sheet', sheets{2});
                tc.verifySize(X, [5 12]);
                tc.verifyEqual(X(2:5, 5)', words.(lang{1}));
                tc.verifyEqual(X{2, 10}, 100 * B.rows(1).volume_rel, 'RelTol', 1e-9);
                tc.verifyTrue(ismissing(X{5, 6}), 'the time of a skipped script is an empty cell');
                % the CSV in the numbers of its language
                fid = fopen(files{1});
                bytes = fread(fid, 3)';
                fclose(fid);
                tc.verifyEqual(bytes, [239 187 191]);
                lines = splitlines(strtrim(erase(string(fileread(files{1}, 'Encoding', 'UTF-8')), char(65279))));
                tc.verifyNumElements(lines, 5);
                cells = split(lines(3), ';');
                tc.verifyEqual(cells(5), string(words.(lang{1}){2}));
                tc.verifyEqual(cells(6), string(gbd.ui.fmt(7.5, lang{1})));
            end
            % an earlier report is kept, the new pair takes one number
            again = gbd.cad.writeBatchReport(B, folder, 'rapor-tr', 'tr');
            tc.verifyEqual(again, strcat(fullfile(folder, 'rapor-tr-01'), {'.csv', '.xlsx'}));
            delete(fullfile(folder, 'rapor-tr-01.csv'));
            again = gbd.cad.writeBatchReport(B, folder, 'rapor-tr', 'tr');
            tc.verifyEqual(again, strcat(fullfile(folder, 'rapor-tr-02'), {'.csv', '.xlsx'}));
        end

        function testTexts(tc)
            T = gbd.lib.readLibrary(fullfile(fileparts(fileparts(mfilename('fullpath'))), ...
                'data', 'strings', 'cadbatch.csv'), {});
            for s = reshape([T.tr; T.en], 1, [])
                tc.verifyEmpty(notationLeaks(s), s);
            end
        end
    end
end

function [P, scripts, runs, C] = job(tc)
% Four parts, each the stored gear: the first whole, the second without its teeth, the third
% stopped at the time limit, the fourth not run.
P = oneSpurGearPlan();
P.parts = repmat(P.parts, 1, 4);
[P.parts.id] = deal('p1', 'p2', 'p3', 'p4');
P = gbd.cad.numbering(P, [], 'RGB');
folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
stored = fullfile(fileparts(mfilename('fullpath')), 'fixtures', 'cad');
reports = {'rb_complete', 'rb_missing_feature', 'rb_half'};
for k = 1:3
    text = strrep(fileread(fullfile(stored, [reports{k} '.csv'])), 'RGB-01-001;', [P.parts(k).file ';']);
    gbd.io.writeAtomic(fullfile(folder, [P.parts(k).file '.csv']), text);
end
C = gbd.cad.compare(P, folder);
scripts = struct('file', {'a.vbs', 'b.vbs', 'c.vbs', 'd.vbs'}, 'partId', {'p1', 'p2', 'p3', 'p4'});
runs = [ran('ok', 5), ran('ok', 7.5), ran('timeout', 600)];
runs(3).step = 'Teeth';
end

function r = ran(status, seconds)
% A result of gbd.cad.runScript.
r = struct('status', status, 'exitCode', NaN, 'pid', 1, 'seconds', seconds, 'stdout', '', 'stderr', '', ...
    'killed', strcmp(status, 'timeout'), 'step', '', 'stepNo', NaN);
end
