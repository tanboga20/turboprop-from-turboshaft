classdef DiffTextTest < matlab.unittest.TestCase
%DIFFTEXTTEST What a comparison of two results tells a reader: the one sentence, the way in
%   short, the steps (gbd.diff.sentences), the tables (gbd.diff.tables), the report
%   (gbd.diff.document), the drawings and the data sets (gbd.diff.datasets).

    properties (Constant)
        % pairs of every outcome: heavier, lighter, the same, other margins, another
        % arrangement, no design and a design found, many inputs, another planet bearing
        CHANGES = {{'P_TO_kW', 1300, 'P_MC_kW', 1300}, {'SH_min', 1.1}, {'MTOW_kg', 6000}, {'SF_min', 1.6}, ...
            {'axis_layout', 'offset'}, {'P_TO_kW', 12000}, {'planet_bearing', 'plain'}, ...
            {'P_TO_kW', 1300, 'P_MC_kW', 1300, 'SH_min', 1.3, 'n_prop_rpm', 1300, 'L10_req_h', 9000}, {}}
    end

    methods (Test)
        function testSummaryIsOneSentence(tc)
            verdicts = {};
            for X = everyPair()
                T = X{1}.T;
                verdicts{end + 1} = X{1}.D.verdict; %#ok<AGROW>
                for s = {T.summary_tr, T.summary_en}
                    tc.verifyEmpty(regexp(s{1}, '[.!?]\s+\S', 'once'), s{1});
                    tc.verifyTrue(endsWith(s{1}, '.'), s{1});
                    tc.verifyLessThanOrEqual(numel(strsplit(s{1}, ' ')), 26, s{1});
                end
            end
            tc.verifyEqual(unique(verdicts), {'architecture', 'design', 'failed', 'identical', 'margins'});
        end

        function testDirectionWords(tc)
            % heavier reads as a rise with its sign, lighter as a fall, in every place
            a = diffCase('M4');
            for c = {{'SH_min', 1.3}, 'arttı', 'rose', '+'; {'SH_min', 1.1}, 'azaldı', 'fell', '−'}'
                b = diffCase('M4', c{1}{:});
                X = gbd.diff.explain(a, b);
                delta = gbd.arch.massOf(b.R.best) - gbd.arch.massOf(a.R.best);
                tc.assertEqual(delta > 0, strcmp(c{4}, '+'));
                tc.verifySubstring(X.T.summary_tr, c{2});
                tc.verifySubstring(X.T.summary_en, c{3});
                tc.verifySubstring(X.T.flow(end).text_tr, [c{4} gbd.ui.fmt(abs(delta), 'tr', 'Significant', 3) ' kg']);
                T = tableOf(X, 'masses');
                tc.verifyTrue(startsWith(T.data{end, 4}{1}, c{4}));
                tc.verifyEqual(sign(T.bar(end)), sign(delta));
            end
        end

        function testSameResultSaysWhyNothingChanged(tc)
            % the same gearbox: the input that does nothing is named, or that the old design
            % still passes and which check came how near to its limit
            a = diffCase('M4');
            T = gbd.diff.explain(a, diffCase('M4', 'prop_config', 'tractor')).T;
            tc.verifySubstring(T.summary_tr, 'sonuç aynı kaldı');
            tc.verifySubstring(strjoin([T.steps.text_tr], ' '), 'hiçbir adımında kullanılmaz');
            T = gbd.diff.explain(a, diffCase('M4', 'SF_min', 1.6)).T;
            tc.verifySubstring(T.summary_tr, 'Dişli kutusu aynı kaldı');
            tc.verifyEqual({T.steps(ismember({T.steps.id}, {'choice', 'limit'})).title_tr}, ...
                {'Neden aynı tasarım kaldı?', 'Hangi değer sınırına en yakın?'});
            % a power under the certified limit: the checks stay as they were, and only what the
            % runs show is said to change
            X = gbd.diff.explain(diffCase('M4', 'T_lim_Nm', 1200), diffCase('M4', 'T_lim_Nm', 1200, 'P_MC_kW', 450));
            tc.verifyEqual(X.D.verdict, 'margins');
            tc.verifySubstring(X.T.summary_tr, 'yalnız verimi değişti');
            % a trace of a per cent of efficiency is no change
            b = diffCase('M4', 'SF_min', 1.6);
            X.D = gbd.diff.compare(gbd.diff.digest(a), gbd.diff.digest(b));
            [X.D.eta.b, X.D.eta.delta] = deal(X.D.eta.a + 1e-5, 1e-5);
            T = gbd.diff.sentences(X);
            tc.verifyEqual(T.tiles(2).change{1}, 'aynı');
            tc.verifyEqual(T.tiles(2).old, T.tiles(2).new);
            T = gbd.diff.explain(a, a).T;
            tc.verifySubstring(T.summary_tr, 'Hiçbir girdi değişmedi');
        end

        function testEveryNumberIsOfTheRuns(tc)
            % the numbers of the tables, the tiles and the summary found again from the results
            [a, b] = deal(diffCase('M4'), diffCase('M4', 'P_TO_kW', 1300, 'P_MC_kW', 1300));
            X = gbd.diff.explain(a, b);
            two = @(x) gbd.ui.fmt(x, 'en', 'Decimals', 2);
            T = tableOf(X, 'masses');
            for k = 1:size(T.data, 1)
                [u, v] = deal(gbd.ui.parseNum(T.data{k, 2}{2}, 'en'), gbd.ui.parseNum(T.data{k, 3}{2}, 'en'));
                m = X.D.masses(strcmp(arrayfun(@(m) two(m.a), X.D.masses, 'UniformOutput', false), T.data{k, 2}{2}));
                tc.verifyTrue(any(abs([m.b] - v) < 0.006), T.data{k, 1}{2});
                tc.verifyLessThanOrEqual(abs(u), gbd.arch.massOf(a.R.best) + 0.01);
            end
            tc.verifyEqual(T.data{end, 2}{2}, two(gbd.arch.massOf(a.R.best)));
            tc.verifyEqual(T.data{end, 3}{2}, two(gbd.arch.massOf(b.R.best)));
            tc.verifyEqual(sum([X.D.masses(1:end - 1).delta]), X.D.masses(end).delta, 'AbsTol', 1e-9);
            tc.verifySubstring(X.T.summary_en, [gbd.ui.fmt(gbd.arch.massOf(b.R.best), 'en', 'Decimals', 1) ' kg']);
            tc.verifyEqual(X.T.tiles(1).new{2}, [gbd.ui.fmt(gbd.arch.massOf(b.R.best), 'en', 'Decimals', 1) ' kg']);
            tc.verifyEqual(X.T.tiles(3).old{2}, [gbd.ui.fmt(a.params.T_design_Nm, 'en', 'Significant', 3) ' N·m']);
            T = tableOf(X, 'design');
            row = T.data(cellfun(@(x) strcmp(x{2}, 'Tooth counts'), T.data(:, 2)), :);
            t = b.R.best.t;
            tc.verifyEqual(row{4}{2}, sprintf('%d/%d/%d', t.zs, t.zp, t.zr));
            % the check nearest to its limit in the new result stands first
            T = tableOf(X, 'checks');
            g = X.D.governing.b;
            [~, en] = gbd.diff.quantity(g.name, g.step, 1);
            tc.verifyEqual(T.data{1, 1}{2}, gbd.ui.upperFirst(en, 'en'));
            tc.verifyLessThanOrEqual(size(T.data, 1), 10);
            T = tableOf(X, 'loads');
            tc.verifyTrue(any(cellfun(@(x) strcmp(x{2}, '+45.3%'), T.data(:, 4))));
        end

        function testArrangementsSideBySide(tc)
            % another arrangement: each shaft once, by what it does; the reason of each
            % arrangement that is out, for the calculation it is out in; the parts that became
            % heavier and the carrier that went
            X = gbd.diff.explain(diffCase('M4'), diffCase('M4', 'axis_layout', 'offset'));
            T = tableOf(X, 'design');
            parts = cellfun(@(x) x{1}, T.data(:, 1), 'UniformOutput', false);
            outer = cellfun(@(x) strcmp(x{1}, 'Dış çap'), T.data(:, 2));
            tc.verifyEqual(sort(parts(outer))', {'Ara mil', 'Giriş mili', 'Pervane mili'});
            in = T.data(outer & strcmp(parts, 'Giriş mili'), :);
            tc.verifyFalse(any(strcmp({in{3}{1}, in{4}{1}}, '—')));
            T = tableOf(X, 'candidates');
            why = T.data(cellfun(@(x) startsWith(x{1}, 'M4'), T.data(:, 1)), 4);
            tc.verifySubstring(why{1}{1}, 'Nedeni: ');
            why = T.data(cellfun(@(x) startsWith(x{1}, 'M2'), T.data(:, 1)), 4);
            tc.verifySubstring(why{1}{2}, 'Reason in the old calculation: ');
            text = strjoin([X.T.steps.text_tr], ' ');
            tc.verifySubstring(text, 'En çok ağırlaşan parçalar: dişliler');
            tc.verifySubstring(text, 'En çok hafifleyen parçalar: taşıyıcı');
        end

        function testSharesTableAddsUp(tc)
            % the largest share first, the rest and the total last; a share that is not known is
            % a dash with its reason
            [a, b] = deal(diffCase('M4'), diffCase('M4', 'P_TO_kW', 1300, 'P_MC_kW', 1300, 'SH_min', 1.3, ...
                'n_prop_rpm', 1300, 'MTOW_kg', 6000));
            X = gbd.diff.explain(a, b);
            tc.verifyEmpty(tableOf(X, 'shares'));               % nothing calculated yet
            tc.verifySubstring(X.T.open_tr{end}, 'payları');
            X = gbd.diff.explain(X, gbd.diff.shares(a, b, struct('MaxRuns', 1)));
            T = tableOf(X, 'shares');
            tc.verifyEqual(nnz(cellfun(@(x) strcmp(x{1}, '—'), T.data(:, 2))), 2);
            tc.verifyFalse(any(cellfun(@(x) contains(x{1}, 'Toplam'), T.data(:, 1))));
            S = gbd.diff.shares(a, b);
            X = gbd.diff.explain(X, S);
            tc.verifyEmpty(X.T.open_tr);
            T = tableOf(X, 'shares');
            v = cellfun(@(x) gbd.ui.parseNum(strrep(strrep(strrep(x{2}, ' kg', ''), '−', '-'), '+', ''), 'en'), T.data(:, 2));
            tc.verifyEqual(sum(v(1:end - 1)), v(end), 'AbsTol', 0.005 * numel(v) + 1e-9);   % two decimals a row
            tc.verifyTrue(issorted(abs(v(1:end - 2)), 'descend'));
            tc.verifySubstring(T.data{end, 1}{1}, 'Toplam fark');
            tc.verifySubstring(strjoin([X.T.steps.text_tr], ' '), 'Her girdinin kütledeki payı');
        end

        function testBothLanguages(tc)
            % every text of every pair in both languages, each in its own words, readable: no
            % raw symbol or id, no unfilled place, no double space
            defs = gbd.params.definitions();
            ids = {defs(contains({defs.id}, '_')).id};
            for X = everyPair()
                [tr, en] = textsOf(X{1});
                tc.assertEqual(numel(tr), numel(en));
                for s = [tr, en]
                    tc.verifyEmpty(notationLeaks(s{1}), s{1});
                    tc.verifyFalse(contains(s{1}, ids), s{1});
                    tc.verifyEmpty(regexp(s{1}, '%[sd]|  |NaN|\.\.|</?[a-z]', 'once'), s{1});
                end
                for s = en
                    tc.verifyEmpty(regexp(s{1}, '[ığşİĞŞ]', 'once'), s{1});
                end
                T = X{1}.T;
                tc.verifyNotEmpty(T.steps);
                tc.verifyNotEmpty(T.flow);
                for x = T.steps
                    tc.verifyTrue(endsWith(x.title_tr, '?') && endsWith(x.title_en, '?'), x.title_tr);
                    tc.verifyNotEmpty(x.proof_tr);
                    tc.verifyNotEqual(x.title_tr, x.title_en);
                end
            end
        end

        function testFlowTellsWhatHappened(tc)
            % the way agrees with the verdict: a pass of the old design is not shown where the
            % reason lies elsewhere, idle inputs are left out beside others
            a = diffCase('M4');
            state = @(X) {X.T.flow.state};
            tc.verifyEqual(state(gbd.diff.explain(a, diffCase('M4', 'P_TO_kW', 1300, 'P_MC_kW', 1300))), ...
                {'input', 'load', 'finding', 'design', 'result'});
            X = gbd.diff.explain(a, diffCase('M4', 'axis_layout', 'offset'));
            tc.verifySubstring(strjoin({X.T.flow.text_tr}, '|'), 'M4 düzeni yeni girdilere uymuyor');
            tc.assertEqual(X.D.verdict, 'architecture');
            tc.verifySubstring(strjoin({X.T.flow.text_tr}, '|'), ['Düzen M4 yerine ' X.D.arch{2}]);
            tc.verifySubstring(strjoin({X.T.flow.text_en}, '|'), ['From arrangement M4 to ' X.D.arch{2}]);
            tc.verifyFalse(any(strcmp(state(X), 'pass')));
            X = gbd.diff.explain(a, diffCase('M4', 'M_tip_max', 0.6));
            tc.verifyFalse(any(strcmp(state(X), 'pass')));
            tc.verifySubstring(X.T.flow(end).text_tr, 'Tasarım bulunamadı');
        end

        function testRecordsAloneClaimNoTrial(tc)
            % from the digests alone: what the numbers show, and that a part is missing
            [a, b] = deal(diffCase('M4'), diffCase('M4', 'P_TO_kW', 1300, 'P_MC_kW', 1300));
            X = gbd.diff.explain(gbd.diff.digest(a), gbd.diff.digest(b));
            tc.verifyFalse(X.full);
            tc.verifyFalse(any(ismember({X.K.proof}, {'trial', 'search', 'runs'})));
            tc.verifySubstring(X.T.open_tr{1}, 'denenmedi');
            tc.verifyEqual(X.T.summary_tr, gbd.diff.explain(a, b).T.summary_tr);
            gbd.report.doc.validate(gbd.diff.document(X));
        end

        function testTemperatureLimitOfThePlainBearing(tc)
            % a temperature is told by its two values, not by a share of its degrees, and the
            % labels of the plain bearing hold no comma that a list would take for the next input
            [a, b] = deal(diffCase('M4', 'planet_bearing', 'plain'), diffCase('M4', 'planet_bearing', 'plain', ...
                'T_oil_out_C', 115));
            X = gbd.diff.explain(a, b);
            tc.verifyTrue(isnan(X.D.inputs(strcmp({X.D.inputs.id}, 'T_oil_out_C')).change));
            s = X.T.steps(strcmp({X.T.steps.id}, 'inputs'));
            tc.verifySubstring(s.text_tr{1}, 'Kaymalı yataktan çıkan yağın sıcaklık sınırı değişti: 100 °C yerine 115 °C');
            tc.verifyFalse(contains(s.text_tr{1}, '%'), s.text_tr{1});
            t = gbd.diff.tables(X);
            t = t(strcmp({t.id}, 'inputs'));
            tc.verifyEqual(t.data{1, 1}{1}, 'Kaymalı yataktan çıkan yağın sıcaklık sınırı');
            for id = {'p_plain_MPa', 'T_oil_in_C', 'T_oil_out_C'}
                for lang = {'tr', 'en'}
                    tc.verifyFalse(contains(gbd.ui.str(['diffwords_label_' id{1}], lang{1}), ','));
                end
            end
        end

        function testEachArrangementHasItsLine(tc)
            % a run that finds nothing in any arrangement: the message a line each, the term
            % explained on a line of its own
            [a, b] = deal(diffCase('M4', 'P_TO_kW', 12000, 'architecture', 'auto'), diffCase('M4'));
            tc.assertFalse(a.ok);
            X = gbd.diff.explain(a, b);
            s = X.T.steps(strcmp({X.T.steps.id}, 'choice'));    % no word on why it was chosen
            tc.verifyEqual(s.title_tr, 'Yeni tasarım eski koşullarda kullanılabilir miydi?');
            s = X.T.steps(strcmp({X.T.steps.id}, 'none'));
            for lang = {'tr', 'en'}
                lines = s.(['text_' lang{1}]);
                own = lines(startsWith(lines, gbd.ui.str('diffwords_term_valid', lang{1})));
                tc.verifyLessThanOrEqual(numel(own), 1);
                about = lines(~cellfun(@isempty, regexp(lines, '^M\d: ', 'once')));
                tc.verifyGreaterThan(numel(about), 1);
                for term = {'valid', 'short', 'plain'}
                    tc.verifyFalse(any(contains(about, gbd.ui.str(['diffwords_term_' term{1}], lang{1}))), term{1});
                end
            end
        end

        function testDocumentIsWhole(tc)
            % the report of every pair: its nine sections, both languages, every answer of the
            % steps and every table in it, each drawing drawn
            for X = everyPair()
                B = gbd.diff.document(X{1}, {{'ilk', 'first'}, {'ikinci', 'second'}});
                gbd.report.doc.validate(B);
                for lang = {'tr', 'en'}
                    page = gbd.report.doc.html(B, lang{1});
                    text = textOf(page);
                    tc.verifySubstring(text, textOf(gbd.ui.prose(X{1}.T.(['summary_' lang{1}]), 'html')));
                    tc.verifyEqual(numel(strfind(page, '<img')), numel(B.sections(5).blocks));
                    tc.verifyFalse(contains(text, 'could not be drawn') || contains(text, 'çizilemedi'));
                    tc.verifyEmpty(notationLeaks(text));
                end
                for t = gbd.diff.tables(X{1})
                    tc.verifySubstring(page, gbd.ui.prose(t.title_en, 'html'));
                end
            end
        end

        function testDrawingsShowTheTables(tc)
            [a, b] = deal(diffCase('M4'), diffCase('M4', 'P_TO_kW', 1300, 'P_MC_kW', 1300, 'SH_min', 1.3));
            X = gbd.diff.explain(a, b);
            X = gbd.diff.explain(X, gbd.diff.shares(a, b));
            fig = figure('Visible', 'off');
            tc.addTeardown(@close, fig);
            ax = axes(fig);
            tc.verifyEqual(gbd.diff.massChart(ax, X, 'tr'), ax.Title.String);
            last = findobj(ax, 'Tag', sprintf('bar%d', numel(X.D.masses)));
            tc.verifyEqual(last.YData, X.D.masses(end).delta);
            tc.verifyEqual(ax.YTickLabel{end}, 'Toplam');
            gbd.diff.shareChart(ax, X, 'en');
            tc.verifyEqual(ax.YTickLabel(end - 1:end), {'What the inputs do together'; 'Total difference'});
            S = X.S;
            v = arrayfun(@(k) valueAt(ax, k), 1:numel(ax.YTickLabel));
            tc.verifyEqual(v(end), S.total.mass);
            tc.verifyEqual(sum(v(1:end - 1)), S.total.mass, 'AbsTol', 1e-9);
        end

        function testDatasetsHoldTheWholeNumbers(tc)
            folder = char(tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder);
            pairs = everyPair();
            for k = 1:numel(pairs)
                X = pairs{k};
                d = gbd.diff.datasets(X);
                gbd.report.validateDataset(d);
                if k == 1 || k == 6                     % a design and none
                    for lang = {'tr', 'en'}
                        r = gbd.report.writeData(folder, d, lang{1}, 'Name', sprintf('n%d%s', k, lang{1}), 'Csv', false);
                        [~, diff] = gbd.report.readData(r.file, lang{1}, d);
                        tc.verifyEmpty(diff);
                    end
                end
            end
            X = pairs{1};
            d = gbd.diff.datasets(X);
            T = d(strcmp({d.id}, 'compare_masses')).T;
            tc.verifyEqual(T.(4)(end), X.D.masses(end).delta);
            T = d(strcmp({d.id}, 'compare_checks')).T;
            tc.verifyEqual(height(T), nnz(~startsWith({X.D.checks.name}, 'pass,')));
            T = d(strcmp({d.id}, 'compare_steps')).T;
            tc.verifyEqual(height(T), numel(X.D.rows));
        end
    end
end

function P = everyPair()
% The comparisons of the pairs of CHANGES, and one the other way round, made once.
persistent kept
if isempty(kept)
    a = diffCase('M4');
    kept = cellfun(@(c) gbd.diff.explain(a, diffCase('M4', c{:})), DiffTextTest.CHANGES, 'UniformOutput', false);
    kept{end + 1} = gbd.diff.explain(diffCase('M4', 'P_TO_kW', 12000), a);
end
P = kept;
end

function [tr, en] = textsOf(X)
% Every text of a comparison, in both languages.
T = X.T;
tr = [{T.summary_tr}, {T.flow.text_tr}, {T.steps.title_tr}, [T.steps.text_tr], {T.steps.proof_tr}, T.open_tr];
en = [{T.summary_en}, {T.flow.text_en}, {T.steps.title_en}, [T.steps.text_en], {T.steps.proof_en}, T.open_en];
for t = gbd.diff.tables(X)
    cells = reshape(t.data, 1, []);
    tr = [tr, {t.title_tr, t.note_tr}, {t.W.label_tr}, cellfun(@(x) x{1}, cells, 'UniformOutput', false)]; %#ok<AGROW>
    en = [en, {t.title_en, t.note_en}, {t.W.label_en}, cellfun(@(x) x{2}, cells, 'UniformOutput', false)]; %#ok<AGROW>
end
end

function t = tableOf(X, id)
T = gbd.diff.tables(X);
t = T(strcmp({T.id}, id));
end

function v = valueAt(ax, k)
h = findobj(ax, 'Tag', sprintf('bar%d', k));
v = 0;
if ~isempty(h)
    v = h.YData;
end
end
