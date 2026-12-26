classdef FailureTest < matlab.unittest.TestCase
%FAILURETEST How the parts of a design fail (gbd.failure): its tables, the analysis of every
%   arrangement, the chain of causes of a loss of power, and the texts of the report and the workbook.

    properties (Constant)
        CODES = {'M0', 'M1', 'M2', 'M3', 'M4'}
        LANGS = {'tr', 'en'}
    end

    methods (Test)
        function testAValueThatIsNotJudgedSaysWhy(tc)
            c = struct('state', 'not_evaluated', 'cause', 'data', 'value', 225, 'limit', 176, 'sense', 'max', 'unit', '°C', ...
                'part_tr', 'Pinyon', 'part_en', 'Pinion', 'reason_tr', 'Sıcaklık tahmindir.', 'reason_en', 'The temperature is an estimate.');
            [~, words] = gbd.failure.checkText(c, 'tr');
            tc.verifySubstring(words, 'en çok 176');
            tc.verifySubstring(words, 'Pinyon. Sıcaklık tahmindir.');
            [~, words] = gbd.failure.checkText(c, 'en');
            tc.verifySubstring(words, 'Pinion. The temperature is an estimate.');
            c.state = 'pass';
            [~, words] = gbd.failure.checkText(c, 'en');
            tc.verifyThat(words, matlab.unittest.constraints.EndsWithSubstring('Pinion'));
        end

        function testTablesHoldTogether(tc)
            % every failure names a part, two effects and conditions of the full check that exist
            M = gbd.failure.data('modes');
            E = gbd.failure.data('effects');
            parts = gbd.failure.data('parts').id;
            tc.verifyEmpty(setdiff(M.part, parts));
            tc.verifyEmpty(setdiff(parts, M.part), 'every part has a failure');
            tc.verifyEmpty(setdiff([M.usual; M.worst], E.id));
            tc.verifyEmpty(setdiff(E.level, gbd.failure.data('levels').id));
            known = {gbd.audit.criteria().id};
            for k = 1:height(M)
                id = strsplit(char(M.checks(k)), ',');
                tc.verifyEmpty(setdiff(id(~cellfun(@isempty, id)), known), char(M.id(k)));
                tc.verifyGreaterThanOrEqual(E.rank(E.id == M.worst(k)), E.rank(E.id == M.usual(k)), char(M.id(k)));
            end
            for c = gbd.failure.data('cases').modes.'
                tc.verifyEmpty(setdiff(strsplit(char(c), ','), cellstr(M.id)), char(c));
            end
            % the questions sort every hazardous effect into one of the lists of the page or leave
            % it to its own row
            q = gbd.failure.questions();
            tc.verifyEmpty(setdiff([q.effects], cellstr(E.id)));
        end

        function testNumbersComeFromAnAddress(tc)
            % a published rate has a source with an address; no row holds a probability of the app's own
            R = gbd.failure.data('removal_rates');
            tc.verifyTrue(all(startsWith(R.source_url, 'https://')));
            tc.verifyTrue(all(startsWith(gbd.failure.data('levels').source_url, 'https://')));
            tc.verifyTrue(all(startsWith(gbd.failure.data('cases').source_url, 'https://')));
            for k = 1:height(R)
                for lang = tc.LANGS
                    tc.verifyMatches(gbd.failure.rateText(R(k, :), lang{1}), '\d');
                end
            end
        end

        function testTheArrangementDecidesWhatCanFail(tc)
            for code = tc.CODES
                res = designCase(code{1});
                F = gbd.failure.analysis(res);
                tc.verifyEqual(F.layout.arch, code{1});
                planetary = ~any(strcmp(code{1}, {'M0', 'M3'}));
                tc.verifyEqual(any(strcmp({F.modes.part}, 'planets')), planetary, code{1});
                tc.verifyEqual(any(strcmp({F.modes.part}, 'carrier')), planetary, code{1});
                tc.verifyEqual(numel(F.layout.planets), sum(strcmp(code{1}, {'M1', 'M4'})) + 2 * strcmp(code{1}, 'M2'));
                hit = {F.single([F.single.critical]).part};
                tc.verifyEmpty(setxor(hit, {'teeth', 'prop_shaft', 'housing', 'pitch'}), code{1});
                tc.verifyEqual(F.tier, '');
                c = [F.modes.checks];
                tc.verifyTrue(all(ismember({c.state}, {'waiting', 'not_evaluated'})), 'nothing is checked yet');
            end
        end

        function testChainFollowsThePower(tc)
            want = struct('M0', {{'input', 'pinion', 'gear', 'prop_shaft'}}, ...
                'M1', {{'input', 'pinion', 'gear', 'mid_shaft', 'sun', 'planet', 'ring', 'carrier', 'coupling', 'prop_shaft'}}, ...
                'M2', {{'input', 'sun', 'planet', 'ring', 'carrier', 'between', 'sun', 'planet', 'ring', 'carrier', 'coupling', 'prop_shaft'}}, ...
                'M3', {{'input', 'pinion', 'paths', 'gear', 'prop_shaft'}}, ...
                'M4', {{'input', 'sun', 'planet', 'ring', 'carrier', 'coupling', 'prop_shaft'}});
            for code = tc.CODES
                n = (numel(want.(code{1})) > 5) * 3;
                L = struct('arch', code{1}, 'planets', n * ones(1, sum(strcmp(want.(code{1}), 'planet'))), 'plain', false);
                T = gbd.failure.tree(L, []);
                tc.verifyEqual({T.groups.id}, {'path', 'jam', 'oil', 'stop', 'engine'});
                path = T.groups(1).items;
                tc.verifyEqual({path.id}, want.(code{1}), code{1});
                tc.verifyEqual([path.order], 1:numel(path));
                % the planets and the two paths share the load, everything else is there once
                shared = ismember({path.id}, {'planet', 'paths'});
                tc.verifyEqual(strcmp({path.mark}, 'shared'), shared, code{1});
                tc.verifyEqual(strcmp({path.mark}, 'single'), ~shared, code{1});
                tc.verifyEqual(any(strcmp({T.groups(2).items.id}, 'planet_jam')), any(strcmp({path.id}, 'planet')));
            end
            tc.verifyError(@() gbd.failure.tree(struct('arch', 'M9', 'planets', [], 'plain', []), []), 'gbd:failure:arrangement');
        end

        function testTheAnswerIsThatOfTheFullCheck(tc)
            % the page shows the value and the limit of the check, never a number of its own
            L = struct('arch', 'M1', 'planets', 4, 'plain', false);
            A = auditSample('fail');
            F = gbd.failure.analysis(L, A);
            tc.verifyEqual(F.tier, 'fast');
            for m = F.modes
                for c = m.checks
                    r = A.rows(strcmp({A.rows.id}, c.id));
                    tc.verifyEqual({c.state, c.value, c.limit, c.unit}, {r.state, r.value, r.limit, r.unit}, [m.id ': ' c.id]);
                end
            end
            all_ = [F.modes.checks];
            tc.verifyTrue(any(strcmp({all_.state}, 'fail')));
            [state, words] = gbd.failure.checkText(all_(find(strcmp({all_.id}, 'shaft_yield'), 1)), 'en');
            tc.verifyEqual(state, gbd.ui.str('auditpage_word_fail', 'en'));
            tc.verifySubstring(words, '0.81');
            % whether the other planets hold when one carries nothing stands in the chain of causes
            planet = F.tree.groups(1).items(strcmp({F.tree.groups(1).items.id}, 'planet'));
            tc.verifyEqual(planet.note_en, gbd.ui.str('failure_note_others_hold', 'en'));
        end

        function testAConditionThatIsNotCalculatedSaysSo(tc)
            F = gbd.failure.analysis(struct('arch', 'M4', 'planets', 5, 'plain', false), auditSample('pass'));
            c = [F.modes.checks];
            none = c(strcmp({c.cause}, 'none'));
            tc.assertNotEmpty(none);
            for lang = tc.LANGS
                [state, words] = gbd.failure.checkText(none(1), lang{1});
                tc.verifyEqual(state, gbd.ui.str('failure_state_none', lang{1}));
                tc.verifyEqual(words, none(1).(['reason_' lang{1}]));
                tc.verifyNotEmpty(words);
            end
        end

        function testTextsForPaperAreFilled(tc)
            F = gbd.failure.analysis(struct('arch', 'M2', 'planets', [3 3], 'plain', [true false]), auditSample('final'));
            for lang = tc.LANGS
                C = gbd.failure.cells(F, lang{1});
                tc.verifySize(C, [numel(F.modes) + 1, 11]);
                tc.verifyFalse(any(cellfun(@isempty, C), 'all'));
                tc.verifySize(gbd.failure.cells(F, lang{1}, 'short'), [numel(F.modes) + 1, 5]);
                S = gbd.failure.singleCells(F, lang{1});
                tc.verifySize(S, [numel(F.single) + 1, 5]);
                tc.verifyFalse(any(cellfun(@isempty, S), 'all'));
            end
        end

        function testPictureOfEveryArrangement(tc)
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            before = numel(findall(groot, 'Type', 'figure'));
            for code = tc.CODES
                n = 3 * ones(1, 1 + strcmp(code{1}, 'M2'));
                n(ismember(code{1}, {'M0', 'M3'}) | false(size(n))) = [];
                T = gbd.failure.tree(struct('arch', code{1}, 'planets', n, 'plain', false(size(n))), []);
                file = fullfile(folder, [code{1} '.png']);
                gbd.failure.picture(file, T, 'tr');
                size_ = size(imread(file));
                tc.verifyGreaterThan(size_(2), 900, code{1});
            end
            tc.verifyNumElements(findall(groot, 'Type', 'figure'), before, 'the pictures leave no window behind');
        end

        function testReportAndWorkbookHoldIt(tc)
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            res = designCase('M4');
            F = gbd.failure.analysis(res, auditSample('pass'));
            for lang = tc.LANGS
                to = fullfile(folder, lang{1});
                html = fileread(gbd.report.writeHtml(res, to, lang{1}, [], [], F), 'Encoding', 'UTF-8');
                tc.verifySubstring(html, 'id="failure"');
                tc.verifySubstring(html, gbd.ui.esc(gbd.ui.str('failure_doc_note', lang{1})));
                tc.verifyTrue(isfile(fullfile(to, 'img', 'failure_tree.png')));
                % a report without the analysis takes the picture of the earlier one away
                html = fileread(gbd.report.writeHtml(res, to, lang{1}), 'Encoding', 'UTF-8');
                tc.verifyFalse(contains(html, 'id="failure"'));
                tc.verifyFalse(isfile(fullfile(to, 'img', 'failure_tree.png')));
                book = gbd.report.writeWorkbook(fullfile(to, 'w.xlsx'), res, [], lang{1}, [], [], [], F);
                name = gbd.ui.str('tool_design_failure_title', lang{1});
                tc.assertTrue(any(strcmp(sheetnames(book), name)));
                C = readcell(book, 'Sheet', name);
                tc.verifyTrue(any(strcmp(C(:, 1), F.modes(1).(['part_' lang{1}]))));
            end
        end
    end
end
