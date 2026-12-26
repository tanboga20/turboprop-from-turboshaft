classdef CadNumberingTest < matlab.unittest.TestCase
    %CADNUMBERINGTEST Part numbers and file names from the template (gbd.cad.numbering,
    %   gbd.cad.asciiName) and the texts of data/strings/cadnumbering.csv.

    methods (Test)

        function testDefaultTemplate(tc)
            % T700, twelve parts: the first in group 1, the last a bearing in group 9
            [P, W] = gbd.cad.numbering(planOf([1 1 2 2 3 3 3 4 4 9 9 9]), '<proje>-<grup>-<sıra>', 'T700');
            tc.verifyEmpty(W);
            tc.verifySize(P.parts, [1 12]);
            tc.verifyEqual(P.parts(1).partNo, 'T700-01-001');
            tc.verifyEqual(P.parts(12).partNo, 'T700-09-012');
            tc.verifyEqual({P.parts.file}, {P.parts.partNo});
            % the same without a template, and with an empty value for one
            tc.verifyEqual(gbd.cad.numbering(planOf([1 9]), [], 'T700').parts(2).partNo, 'T700-09-002');
            [Q, W] = gbd.cad.numbering(planOf([1 9]));
            tc.verifyEqual({Q.parts.partNo}, {'RGB-01-001', 'RGB-09-002'});
            tc.verifyEqual({W.code}, {'cadnumbering_project_empty'});
        end

        function testSequenceUniqueAcrossGroups(tc)
            % 1 to K in the order of the plan, whatever the groups and the template
            groups = [repmat([1 2 3 4], 1, 30) 9 9];
            for t = {'<proje>-<grup>-<sıra>', '<proje>-<sıra>', '<sıra:1><grup:1>', 'P<sıra:2>'}
                P = gbd.cad.numbering(planOf(groups), t{1}, 'T700');
                tc.verifyEqual(numel(unique({P.parts.partNo})), numel(groups), t{1});
                tc.verifyEqual(numel(unique(lower({P.parts.file}))), numel(groups), t{1});
            end
            tc.verifyEqual({P.parts([1 99 100 122]).partNo}, {'P01', 'P99', 'P100', 'P122'});
        end

        function testOnlyTheNumbersChange(tc)
            P = planOf([1 4]);
            Q = gbd.cad.numbering(P, '<proje>-<sıra>', 'T700');
            tc.verifyEqual(rmfield(Q.parts, {'partNo', 'file'}), rmfield(P.parts, {'partNo', 'file'}));
            tc.verifyEqual(rmfield(Q, 'parts'), rmfield(P, 'parts'));
            tc.verifyEqual(gbd.cad.numbering(Q, '<proje>-<grup>-<sıra>', 'T700'), ...
                gbd.cad.numbering(P, '<proje>-<grup>-<sıra>', 'T700'));      % numbered again
            none = struct('parts', P.parts([]));
            tc.verifyEqual(gbd.cad.numbering(none, '<sıra>', 'T700'), none);
        end

        function testWidthsFromTemplate(tc)
            for c = {'<proje>-<sira:4>', 'T700-0001'
                    '<grup:1>-<sıra>', '1-001'
                    '<grup:1>.<sıra:6>', '1.000001'
                    '<grup>/<sıra>', ''
                    '<sıra>_<proje>_<sıra:1>', '001_T700_1'}'
                P = gbd.cad.numbering(planOf(1), c{1}, 'T700');
                tc.verifyEqual(P.parts.partNo, c{2}, c{1});
            end
        end

        function testCaseInsensitiveTokens(tc)
            for t = {'<PROJE>-<GRUP>-<SIRA>', '<Proje>-<Grup>-<Sıra>', '<proje>-<grup>-<SİRA>', ...
                    '<proje>-<grup:2>-<sira:3>', '< proje >-<grup : 2>-<sıra>'}
                [P, W] = gbd.cad.numbering(planOf(1), t{1}, 'T700');
                tc.verifyEmpty(W, t{1});
                tc.verifyEqual(P.parts.partNo, 'T700-01-001', t{1});
            end
        end

        function testTemplateWithoutSequenceRefused(tc)
            for t = {'<proje>-<grup>', '', 'T700'}
                P = planOf([1 2]);
                [Q, W] = gbd.cad.numbering(P, t{1}, 'T700');
                tc.verifyEqual({W.code; W.field; W.severity}, ...
                    {'cadnumbering_sequence'; 'template'; 'error'});
                tc.verifySubstring(W.action_tr, '<sıra> ekle');
                tc.verifySubstring(W.action_en, 'Add <sıra>');
                tc.verifyEqual(Q, P);
                tc.verifyEqual({Q.parts.partNo}, {'', ''});
            end
        end

        function testUnknownTokenNamed(tc)
            [P, W] = gbd.cad.numbering(planOf(1), '<proje>-<parca>-<sıra>', 'T700');
            tc.verifyEqual({W.code; W.field; W.severity}, {'cadnumbering_token'; 'template'; 'error'});
            for part = {'<parca>', '<proje>', '<grup>', '<sıra>'}
                tc.verifySubstring(W.msg_tr, part{1});
                tc.verifySubstring(W.msg_en, part{1});
            end
            tc.verifyEqual(P.parts.partNo, '');
            % a width where none is taken, an empty symbol, two unknown ones at once
            [~, W] = gbd.cad.numbering(planOf(1), '<proje:3>-<sıra>', 'T700');
            tc.verifySubstring(W.msg_tr, '<proje:3>');
            [~, W] = gbd.cad.numbering(planOf(1), '<>-<no>-<sıra>', 'T700');
            tc.verifyEqual({W.code}, {'cadnumbering_token'});
            tc.verifySubstring(W.msg_tr, '<>, <no>');
        end

        function testWidthOutsideItsRangeRefused(tc)
            for t = {'<sıra:0>', '<sıra:7>', '<sıra:12>', '<sıra:x>', '<sıra:>', '<sıra:-2>', '<sıra:2.5>'}
                P = planOf(1);
                [Q, W] = gbd.cad.numbering(P, ['<proje>-' t{1}], 'T700');
                tc.assertEqual({W.code}, {'cadnumbering_width'}, t{1});
                tc.verifyEqual({W.field, W.severity}, {'template', 'error'});
                tc.verifySubstring(W.msg_tr, t{1});
                tc.verifySubstring(W.action_tr, '1 ile 6 arasında');
                tc.verifySubstring(W.action_en, 'from 1 to 6');
                tc.verifyEqual(Q, P);
            end
            tc.verifyEmpty(warningsOf('<grup:6><sıra:1>', 'T700'));
        end

        function testTurkishProjectNameGivesAsciiFileNames(tc)
            [P, W] = gbd.cad.numbering(planOf(1), '<proje>-<grup>-<sıra>', ' Dişli Kutusu ');
            tc.verifyEmpty(W);
            tc.verifyEqual(P.parts.partNo, 'Dişli Kutusu-01-001');
            tc.verifyEqual(P.parts.file, 'Disli_Kutusu-01-001');
            tc.verifyEqual(gbd.cad.asciiName('çğıİöşü ÇĞIÖŞÜ'), 'cgiIosu_CGIOSU');
            tc.verifyEqual(gbd.cad.asciiName("T700.v2_a-b(1)é"), 'T700.v2_a-b_1__');
            tc.verifyEqual(gbd.cad.asciiName(''), '');
        end

        function testForbiddenCharacterRefused(tc)
            P = planOf(1);
            [Q, W] = gbd.cad.numbering(P, '<proje>-<grup>-<sıra>', 'A/B');
            tc.verifyEqual({W.code; W.field; W.severity}, ...
                {'cadnumbering_project_character'; 'project'; 'error'});
            tc.verifySubstring(W.msg_tr, '/');
            tc.verifyEqual(Q, P);
            for c = num2cell('\/:*?"<>|')
                tc.verifyEqual({warningsOf('<sıra>', ['A' c{1} 'B']).field}, {'project'}, c{1});
                W = warningsOf(['<sıra>' c{1}], 'T700');
                tc.verifyEqual({W.code; W.field}, {'cadnumbering_template_character'; 'template'}, c{1});
                tc.verifySubstring(W.msg_en, c{1});
            end
            % a tab has no sign of its own: named by its code
            W = warningsOf('<sıra>', ['A' char(9) 'B']);
            tc.verifySubstring(W.msg_tr, 'U+0009');
            % both fields at fault: a warning on each
            W = warningsOf('<proje>*<sıra:9>', 'A?');
            tc.verifyEqual(sort({W.field}), {'project', 'template', 'template'});
        end

        function testEmptyProjectTakesRGB(tc)
            for name = {'', '   ', []}
                [P, W] = gbd.cad.numbering(planOf(1), '<proje>-<grup>-<sıra>', name{1});
                tc.verifyEqual(P.parts.partNo, 'RGB-01-001');
                tc.verifyEqual({W.field; W.severity}, {'project'; 'info'});
                tc.verifySubstring(W.msg_tr, 'RGB');
            end
            tc.verifyEmpty(warningsOf('T-<sıra>', ''));             % the name is not used
        end

        function testLongFileNameWarned(tc)
            % 60 characters pass, 61 warn on the field that makes the name long; the parts
            % are numbered all the same
            tc.verifyEmpty(warningsOf('<proje>-<sıra>', repmat('a', 1, 56)));
            [P, W] = gbd.cad.numbering(planOf([1 1]), '<proje>-<sıra>', repmat('a', 1, 57));
            tc.verifyEqual({W.code; W.field; W.severity}, {'cadnumbering_long'; 'project'; 'warning'});
            tc.verifySubstring(W.msg_tr, '61');
            tc.verifySubstring(W.action_tr, 'en çok 60');
            tc.verifyEqual(numel(P.parts(2).file), 61);
            W = warningsOf([repmat('b', 1, 60) '<sıra>'], 'T700');
            tc.verifyEqual({W.code; W.field}, {'cadnumbering_long'; 'template'});
        end

        function testPartWithoutAGroupRefused(tc)
            P = planOf([1 NaN]);
            tc.verifyError(@() gbd.cad.numbering(P, '<proje>-<grup>-<sıra>', 'T700'), 'gbd:cad:numbering');
            tc.verifyEqual(gbd.cad.numbering(P, '<proje>-<sıra>', 'T700').parts(2).partNo, 'T700-002');
        end

        function testBothLanguages(tc)
            % every warning says in both languages what is wrong and what to do, without a
            % raw id; every text of the file too
            W = [warningsOf('<proje>', ''), warningsOf('<parca><sıra>', 'T700'), ...
                warningsOf('<sıra:9>|', 'A:B'), warningsOf('<sıra>', repmat('a', 1, 70)), ...
                warningsOf('<proje><sıra>', repmat('a', 1, 70)), warningsOf('<proje><sıra>', '')];
            tc.verifyEqual(unique({W.code}), {'cadnumbering_long', 'cadnumbering_project_character', ...
                'cadnumbering_project_empty', 'cadnumbering_sequence', 'cadnumbering_template_character', ...
                'cadnumbering_token', 'cadnumbering_width'});
            for w = W
                for f = {'msg_tr', 'msg_en', 'action_tr', 'action_en'}
                    tc.verifyNotEmpty(w.(f{1}));
                    tc.verifyEmpty(notationLeaks(w.(f{1})), [w.code ' ' f{1}]);
                    tc.verifyEmpty(regexp(w.(f{1}), '%|cadnumbering', 'once'), [w.code ' ' f{1}]);
                end
                tc.verifyNotEqual(w.msg_tr, w.msg_en);
                tc.verifyNotEqual(w.action_tr, w.action_en);
            end
            file = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'data', 'strings', 'cadnumbering.csv');
            for id = cellstr(gbd.lib.readLibrary(file, {}).id)'
                for lang = {'tr', 'en'}
                    tc.verifyEmpty(notationLeaks(gbd.ui.str(id{1}, lang{1})), id{1});
                end
            end
        end
    end
end

function P = planOf(groups)
% A plan with one part per group number, the parts without their numbers.
parts = repmat(gbd.cad.newPart('part', 'shaft'), 1, numel(groups));
ids = strsplit(sprintf('part_%d ', 1:numel(groups)));
[parts.id] = ids{1:numel(groups)};
g = num2cell(groups);
[parts.group] = g{:};
P = struct('version', 1, 'arch', 'M1', 'parts', parts);
end

function W = warningsOf(template, project)
[~, W] = gbd.cad.numbering(planOf(1), template, project);
end
