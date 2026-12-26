classdef CutPlanTest < matlab.unittest.TestCase
    %CUTPLANTEST The bar cutting plan (gbd.calc.cutplan): the lower bound, the layout against
    %   an exhaustive count of small random lists, the kerf, the end trim, the diameters, the
    %   faults of the table, the scrap, the texts on how good the plan is and the drawing.

    methods (Test)

        function testBasics(tc)
            S = gbd.calc.cutplan.spec();
            half = blanks([60 400 NaN]);
            bad = struct('field', {'Lbar_mm', 'Lbar_mm', 'trim_mm', 'kerf_mm', 'blanks', 'blanks'}, ...
                'value', {[], 50, -1, NaN, [], half});
            verifyCalcBasics(tc, S, @gbd.calc.cutplan.compute, bad);
        end

        function testKerf(tc)
            % 2 x 1488.5 + 3 = 2980 = 3000 - 20: one bar; 2 x 1489 + 3 = 2981: two
            in = inputs([60 1488.5 2], 3000, 20, 3);
            tc.verifyEqual(gbd.calc.cutplan.compute(in).headline.value, 1);
            in = inputs([60 1489 2], 3000, 20, 3);
            tc.verifyEqual(gbd.calc.cutplan.compute(in).headline.value, 2);
            % the kerf alone decides, and a hundredth of a millimetre too
            in = inputs([60 1488.51 2], 3000, 20, 3);
            tc.verifyEqual(gbd.calc.cutplan.compute(in).headline.value, 2);
        end

        function testSecondBoundIsStronger(tc)
            tc.verifyEqual(gbd.calc.cutplan.lowerBound([600 600 600], 1000), 3);
            % 2410 / 1000 gives 3; no 310 goes to a 700, so L2 gives 4
            tc.verifyEqual(gbd.calc.cutplan.lowerBound([700 700 700 310], 1000), 4);
            % five 400, two on a bar: 2000 / 1000 and L2 give 2, the count 3
            tc.verifyEqual(gbd.calc.cutplan.lowerBound(repmat(400, 1, 5), 1000), 3);
            % 2000 / 1000, L2 and the count give 2. At most two of the pieces go on one bar,
            % so with a worth of 1 each, five pieces need 5/2 bars
            tc.verifyEqual(gbd.calc.cutplan.lowerBound([450 450 450 400 250], 1000), 3);
            tc.verifyEqual(gbd.calc.cutplan.lowerBound([], 1000), 0);
            tc.verifyEqual(gbd.calc.cutplan.lowerBound(1000, 1000), 1);
            tc.verifyError(@() gbd.calc.cutplan.lowerBound(1001, 1000), 'gbd:calc:cutplan');
        end

        function testSearchBeatsTheFirstFit(tc)
            % the longest first: 500 + 400, 350 + 300 + 250, 150; better 500 + 350 + 150 and
            % 400 + 300 + 250
            w = [500 400 350 300 250 150];
            n = gbd.calc.cutplan.lowerBound(w, 1000);
            tc.verifyEqual([firstFit(w, 1000), n], [3 2]);
            [bars, complete] = gbd.calc.cutplan.pack(w, 1000, n);
            verifyPlan(tc, bars, w, 1000);
            tc.verifyNumElements(bars, 2);
            tc.verifyTrue(complete);
            out = gbd.calc.cutplan.compute(inputs([40 * ones(6, 1), w.', ones(6, 1)], 1000, 0, 0));
            tc.verifyEqual(out.headline.value, 2);
            tc.verifyEqual(checkOf(out, 'minimum').state, 'pass');
            tc.verifySubstring(out.summary_tr, 'Minimum doğrulandı');
            tc.verifySubstring(out.summary_en, 'Minimum proven');
        end

        function testGapIsNotCalledProven(tc)
            % 3330 mm on bars of 840: four bars would do by every bound, but no division of
            % the pieces fits on them
            w = repelem([400 280 210 80], [3 3 5 3]);
            n = gbd.calc.cutplan.lowerBound(w, 840);
            tc.verifyEqual([n, fewest(w, 840)], [4 5]);
            [bars, complete] = gbd.calc.cutplan.pack(w, 840, n);
            verifyPlan(tc, bars, w, 840);
            tc.verifyNumElements(bars, 5);
            tc.verifyTrue(complete, 'the search itself rules four bars out');
            in = inputs([50 400 3; 50 280 3; 50 210 5; 50 80 3], 840, 0, 0);
            out = gbd.calc.cutplan.compute(in);
            gbd.calc.validateOut(out, gbd.calc.cutplan.spec());
            tc.verifyEqual([rowValue(out, 'bars'), rowValue(out, 'lower')], [5 4]);
            tc.verifyEqual(checkOf(out, 'minimum').state, 'not_evaluated');
            tc.verifyEqual(out.headline.state, 'not_evaluated');
            tc.verifyEqual({out.warnings.code}, {'cutplan_gap'});
            [tr, en] = textsOf(out);
            tc.verifyFalse(contains(lower(tr), 'minimum doğrulandı'));
            tc.verifyFalse(contains(lower(en), 'minimum proven'));
            tc.verifySubstring(out.summary_tr, 'minimum doğrulanmadı, çünkü alt sınır 4 çubuk');
            tc.verifySubstring(out.summary_en, 'not proven, because the lower bound is 4 bars');
        end

        function testAgainstAnIndependentOracle(tc)
            % the fewest bars by counting every way to divide up to seven pieces
            s = RandStream('mt19937ar', 'Seed', 0);
            [found, bound, least, sure] = deal(zeros(1, 300));
            for k = 1:300
                C = randi(s, [20 200]);
                w = randi(s, [1, randi(s, [ceil(C / 4), C])], 1, randi(s, 7));
                bound(k) = gbd.calc.cutplan.lowerBound(w, C);
                [bars, sure(k)] = gbd.calc.cutplan.pack(w, C, bound(k));
                verifyPlan(tc, bars, w, C);
                found(k) = numel(bars);
                least(k) = fewest(w, C);
            end
            tc.verifyEqual(found, least);
            tc.verifyLessThanOrEqual(bound, least);
            tc.verifyTrue(all(sure == 1), 'so few pieces are always searched to the end');
            tc.verifyGreaterThan(nnz(least > 2), 50);
        end

        function testBoundNeverExceedsTheMinimum(tc)
            % a bound proves a minimum only if it is never above it: 2000 lists of up to nine
            % pieces, half of them with the sizes the page works in (0.01 mm)
            s = RandStream('mt19937ar', 'Seed', 4);
            [bound, least] = deal(zeros(1, 2000));
            for k = 1:2000
                C = randi(s, [20 200]);
                if mod(k, 2) == 0
                    C = 592800;
                end
                w = randi(s, [ceil(C / 15), randi(s, [ceil(C / 4), C])], 1, randi(s, 9));
                bound(k) = gbd.calc.cutplan.lowerBound(w, C);
                least(k) = fewest(w, C);
            end
            tc.verifyLessThanOrEqual(bound, least);
            % and it is a good one: it reaches the minimum of nearly every short list
            tc.verifyGreaterThan(nnz(bound == least), 1980);
            tc.verifyGreaterThan(nnz(least > 2), 500);
        end

        function testSearchWithoutTheBound(tc)
            % a bound that says nothing changes neither the plan nor what is claimed of it
            s = RandStream('mt19937ar', 'Seed', 1);
            for k = 1:100
                C = randi(s, [20 200]);
                w = randi(s, [1, randi(s, [ceil(C / 4), C])], 1, randi(s, 7));
                [bars, complete] = gbd.calc.cutplan.pack(w, C, 0);
                tc.verifyEqual(numel(bars), fewest(w, C));
                tc.verifyTrue(complete);
            end
        end

        function testEveryPieceOnce(tc)
            % some hundred pieces: each cut once, no bar too full, the same plan every time
            s = RandStream('mt19937ar', 'Seed', 2);
            for k = 1:10
                l = 10 * randi(s, [3000 30000], 1, 12);
                w = repelem(l, randi(s, 40, 1, 12)) + 300;
                w = w(randperm(s, numel(w)));
                n = gbd.calc.cutplan.lowerBound(w, 592800);
                [bars, complete] = gbd.calc.cutplan.pack(w, 592800, n);
                verifyPlan(tc, bars, w, 592800);
                tc.verifyLessThanOrEqual(numel(bars), firstFit(w, 592800));
                tc.verifyTrue(complete, 'twelve lengths are searched to the end');
                tc.verifyEqual(gbd.calc.cutplan.pack(w, 592800, n), bars);
            end
            [bars, complete] = gbd.calc.cutplan.pack([], 1000, 0);
            tc.verifyEmpty(bars);
            tc.verifyTrue(complete);
        end

        function testSearchThatStopsSaysSo(tc)
            % a list whose best plan takes a search, stopped after ten steps: a whole plan,
            % and no claim that it is the best
            w = [500 400 350 300 250 150];
            w = [w, w + 7, w - 11];
            [bars, complete] = gbd.calc.cutplan.pack(w, 1000, 0, 10);
            verifyPlan(tc, bars, w, 1000);
            tc.verifyFalse(complete);
            % sixty lengths, several of each, are too many layouts for the search: the page
            % says that a better plan may exist whenever the bound is not reached
            s = RandStream('mt19937ar', 'Seed', 3);
            stopped = false;
            for k = 1:3
                t = [60 * ones(60, 1), randi(s, [300 3000], 60, 1), randi(s, 20, 60, 1)];
                out = gbd.calc.cutplan.compute(inputs(t, 6000, 75, 3));
                gbd.calc.validateOut(out, gbd.calc.cutplan.spec());
                gap = rowValue(out, 'bars') > rowValue(out, 'lower');
                tc.verifyEqual(~isempty(out.warnings), gap);
                tc.verifyEqual(strcmp(out.headline.state, 'pass'), ~gap);
                if gap
                    stopped = true;
                    tc.verifySubstring(out.summary_en, 'A plan with fewer bars may exist');
                    tc.verifySubstring(out.warnings.action_tr, 'arama yarıda durdu');
                end
            end
            tc.verifyTrue(stopped);
        end

        function testPieceLongerThanTheBar(tc)
            S = gbd.calc.cutplan.spec();
            in = inputs([60 400 3; NaN NaN NaN; 60 5950 1], 6000, 75, 3);
            out = gbd.calc.cutplan.compute(in);
            gbd.calc.validateOut(out, S);
            tc.verifyEqual(checkOf(out, 'fit').state, 'finding');
            tc.verifyEqual([checkOf(out, 'fit').value, checkOf(out, 'fit').limit], [5950 5925]);
            tc.verifyEqual(checkOf(out, 'minimum').state, 'not_evaluated');
            tc.verifyEqual(out.headline.state, 'finding');
            tc.verifyTrue(isnan(out.headline.value), 'no plan without the blank');
            tc.verifyEmpty(out.figures);
            w = warningsOn(out, 'blanks');
            tc.verifyEqual({w.code}, {'cutplan_too_long'});
            tc.verifySubstring(w.msg_tr, '3. satırdaki');
            % the bar the action names is long enough
            x = regexp(w.action_en, '([\d.,]+) mm', 'tokens', 'once');
            in.Lbar_mm = gbd.ui.parseNum(x{1}, 'en');
            tc.verifyEqual(in.Lbar_mm, 6025);
            tc.verifyEqual(checkOf(gbd.calc.cutplan.compute(in), 'fit').state, 'pass');
            % no bar of the page is long enough: only the blank can change
            out = gbd.calc.cutplan.compute(inputs([60 25000 1], 6000, 75, 3));
            w = warningsOn(out, 'blanks');
            tc.verifySubstring(w.action_en, '5,925 mm');
            % a trim longer than the bar leaves nothing to cut
            out = gbd.calc.cutplan.compute(inputs([60 10 1], 500, 600, 3));
            gbd.calc.validateOut(out, S);
            tc.verifyEqual(checkOf(out, 'fit').limit, 0);
        end

        function testDiametersAreNotMixed(tc)
            out = gbd.calc.cutplan.compute(inputs([60 400 1; 60 400 1], 1000, 0, 0));
            tc.verifyEqual(out.headline.value, 1);
            out = gbd.calc.cutplan.compute(inputs([60 400 1; 60.5 400 1], 1000, 0, 0));
            tc.verifyEqual(out.headline.value, 2);
            tc.verifyEqual([rowValue(out, 'buy_1'), rowValue(out, 'buy_2')], [1 1]);
            tc.verifyNumElements(out.figures, 2);
        end

        function testTableFaults(tc)
            S = gbd.calc.cutplan.spec();
            cases = {zeros(0, 3), 'cutplan_table_empty'; NaN(4, 3), 'cutplan_table_empty'; ...
                [60 400 0], 'cutplan_table_empty'; [60 NaN 2], 'cutplan_table_cell'; ...
                [60 400 1.5], 'cutplan_table_cell'; [60 400 -1], 'cutplan_table_cell'; ...
                [0 400 1], 'cutplan_table_cell'; [60 0 1], 'cutplan_table_cell'; ...
                [60 Inf 1], 'cutplan_table_cell'; [60 400 1500; 80 300 501], 'cutplan_table_many'};
            for k = 1:size(cases, 1)
                out = gbd.calc.cutplan.compute(inputs(cases{k, 1}, 6000, 75, 3));
                gbd.calc.validateOut(out, S);
                w = warningsOn(out, 'blanks');
                tc.verifyEqual({w.code}, cases(k, 2));
                tc.verifyEqual({out.checks.state}, {'not_evaluated', 'not_evaluated'});
                tc.verifyEmpty(out.figures);
            end
            % blank rows and rows with the quantity 0 between the others are skipped
            out = gbd.calc.cutplan.compute(inputs([NaN NaN NaN; 60 400 2; 70 9999 0; 60 500 1], 6000, 75, 3));
            tc.verifyEqual(rowValue(out, 'pieces'), 3);
            tc.verifyEqual(out.headline.state, 'pass');
            % 2000 blanks are planned
            out = gbd.calc.cutplan.compute(inputs([60 400 1500; 80 300 500], 6000, 75, 3));
            tc.verifyEqual(out.headline.state, 'pass');
        end

        function testScrapAndCuts(tc)
            % by hand: bar 1000, trim 50, kerf 5. Ø40: 3 x 300 + 2 x 5 = 910 of 950, 40 free:
            % one more cut, 35 left over. Ø20: 470 + 5 + 473 = 948, 2 free, all chips
            out = gbd.calc.cutplan.compute(inputs([40 300 3; 20 470 1; 20 473 1], 1000, 50, 5));
            V = (1600 + 400) * 1000;
            tc.verifyEqual(rowValue(out, 'scrap_saw'), 100 * (1600 * 15 + 400 * 7) / V, 'AbsTol', 1e-9);
            tc.verifyEqual(rowValue(out, 'scrap_trim'), 5, 'AbsTol', 1e-9);
            tc.verifyEqual(rowValue(out, 'scrap_rest'), 100 * 1600 * 35 / V, 'AbsTol', 1e-9);
            tc.verifyEqual(rowValue(out, 'scrap'), 100 * (1 - (1600 * 900 + 400 * 943) / V), 'AbsTol', 1e-9);
            tc.verifyEqual([rowValue(out, 'cut_1'), rowValue(out, 'cut_2')], [35 0]);
            cuts = out.rows(startsWith({out.rows.id}, 'cut_'));
            tc.verifySubstring(cuts(1).method_tr, '3 × 300 mm');
            tc.verifySubstring(cuts(2).method_en, '473 + 470 mm');

            % the lengths to cut of the defaults are the table, bar by bar
            S = gbd.calc.cutplan.spec();
            in = gbd.calc.defaults(S);
            out = gbd.calc.cutplan.compute(in);
            cuts = out.rows(startsWith({out.rows.id}, 'cut_'));
            seen = zeros(0, 2);
            for c = cuts
                x = str2double(regexp(c.label_en, '[\d.]+', 'match'));   % first and last bar, diameter
                times = x(end - 1) - x(1) + 1;
                for p = strsplit(regexprep(c.method_en, '^.*: | mm$', ''), ' + ')
                    q = [1, str2double(strsplit(strrep(p{1}, ',', ''), ' × '))];
                    seen = [seen; repmat([x(end), q(end)], times * q(end - 1), 1)]; %#ok<AGROW>
                end
            end
            t = in.blanks{1:5, :};
            tc.verifyEqual(sortrows(seen), sortrows([repelem(t(:, 1), t(:, 3)), repelem(t(:, 2), t(:, 3))]));
        end

        function testDrawings(tc)
            % ten lengths above half a bar give ten strips on two drawings of eight and two;
            % the ninth length and the tenth share a color
            t = [60 * ones(10, 1), (600:20:780).', ones(10, 1)];
            out = gbd.calc.cutplan.compute(inputs(t, 1000, 50, 3));
            tc.verifyNumElements(out.figures, 2);
            f = figure('Visible', 'off');
            tc.addTeardown(@() close(f));
            ax = axes(f);
            tc.verifyEqual(out.figures{1}(ax, 'tr'), 'Çubuklar, Ø60 mm (1/2)');
            tc.verifyNumElements(ax.YTick, 8);
            tc.verifyEqual(ax.YTickLabel{1}, 'Çubuk 1');
            shown = get(findobj(ax, 'Type', 'text'), 'String');
            tc.verifyTrue(all(ismember({'780', '640'}, shown)), 'the lengths stand in the blanks');
            clf(f);
            ax = axes(f);
            tc.verifyEqual(out.figures{2}(ax, 'en'), 'Bars, Ø60 mm (2/2)');
            names = f.Children(arrayfun(@(h) isa(h, 'matlab.graphics.illustration.Legend'), f.Children)).String;
            tc.verifyEqual(names, {'Other lengths', 'Left over', 'Uncut end'});
            % bars cut alike are one strip that says how many
            out = gbd.calc.cutplan.compute(inputs([60 600 12], 1000, 50, 3));
            tc.verifyNumElements(out.figures, 1);
            clf(f);
            ax = axes(f);
            tc.verifyEqual(out.figures{1}(ax, 'en'), 'Bars, Ø60 mm');
            tc.verifyEqual(ax.YTickLabel, {'Bars 1–12 (12 pcs)'});
        end

        function testOnThePageInTheFileAndTheSheet(tc)
            % the page of the catalog: blank rows, the drawings of each diameter, the
            % formulas, both languages, the project file and the exported sheet
            S = gbd.calc.cutplan.spec();
            C = gbd.tools.catalog();
            entry = C(strcmp({C.id}, 'production.cutplan'));
            fig = uifigure('Visible', 'off', 'Position', [60 60 1280 860]);
            tc.addTeardown(@() delete(fig));
            ctx = StubContext();
            page = gbd.tools.CalcPage(uipanel(fig), ctx, entry);
            tc.verifyEqual(page.Fields.blanks.Data(6, :), {'', '', ''});
            compute(page);
            tc.verifyEqual(page.Out.headline.value, 5);
            tc.verifyEqual({page.FigureTabs.Children.Title}, {'Çubuklar, Ø60 mm', 'Çubuklar, Ø90 mm'});
            togglePanel(page, 'formulas');
            for lang = {'tr', 'en'}
                ctx.Lang = lang{1};
                relabel(page);
                for t = visibleTexts(fig)
                    tc.verifyEmpty(notationLeaks(t{1}), t{1});
                end
            end
            tc.verifyEmpty(ctx.Errors);
            t = page.In.blanks;
            t{6, :} = [120 700 2];
            setInput(page, 'blanks', t);
            compute(page);
            tc.verifyEqual(page.Out.headline.value, 6);

            in = page.In;
            P = struct('language', 'tr', 'tools', containers.Map({'production.cutplan'}, {struct('inputs', in)}));
            Q = gbd.project.decode(gbd.project.encode(P));
            tc.verifyEqual(gbd.calc.cutplan.compute(Q.tools('production.cutplan').inputs).rows, page.Out.rows);
            X = gbd.report.calcSheet(entry, S, in, page.Out, 'tr');
            words = X(cellfun(@ischar, X));
            tc.verifyTrue(any(contains(words, 'Kesim: 2 × 700 mm')), 'the list for the workshop');
        end

        function testTextsAreCleanInEveryState(tc)
            sets = {inputs([60 400 3], 6000, 75, 3), inputs([50 400 3; 50 280 3; 50 210 5; 50 80 3], 840, 0, 0), ...
                inputs([60 9000 1], 6000, 75, 3), inputs([60 NaN 1], 6000, 75, 3), inputs([60 400 9999], 6000, 75, 3), ...
                inputs([60 400 1], NaN, 75, 3)};
            for k = 1:numel(sets)
                out = gbd.calc.cutplan.compute(sets{k});
                [tr, en] = textsOf(out);
                tc.verifyEmpty(notationLeaks(tr), tr);
                tc.verifyEmpty(notationLeaks(en), en);
                tc.verifyFalse(contains(en, {'1 bars', '1 blanks'}), en);
                tc.verifyFalse(contains([tr en], {'NaN', '%s', '%%', ';', 'gbd.'}), [tr en]);
            end
        end
    end
end

function in = inputs(rows, L, trim, kerf)
% The inputs of the page: the blanks as rows [D L qty] (any number), the bar and the saw.
in = struct('Lbar_mm', L, 'trim_mm', trim, 'kerf_mm', kerf, 'blanks', blanks(rows));
end

function t = blanks(rows)
% A table of blanks with the columns, labels and units of the page.
S = gbd.calc.cutplan.spec();
t = S.inputs(strcmp({S.inputs.id}, 'blanks')).default;
n = size(rows, 1);
t = t(min(1:n, height(t)), :);
t{:, :} = rows;
end

function verifyPlan(tc, bars, w, C)
% Every piece in one bar, no bar above its capacity, none empty.
tc.verifyEqual(sort([bars{:}]), 1:numel(w));
loads = cellfun(@(b) sum(w(b)), bars);
tc.verifyLessThanOrEqual(loads, C);
tc.verifyGreaterThan(loads, 0);
end

function n = firstFit(w, C)
% The bars of the plan that puts each piece, the longest first, in the first bar with room.
rest = zeros(1, 0);
for x = sort(w, 'descend')
    k = find(rest >= x, 1);
    if isempty(k)
        rest(end + 1) = C; %#ok<AGROW>
        k = numel(rest);
    end
    rest(k) = rest(k) - x;
end
n = numel(rest);
end

function n = fewest(w, C)
% The fewest bars for the pieces w, by trying every division of them into groups: each piece
% joins one of the groups so far or opens the next. A division is dropped once a group is
% too heavy for a bar or there are as many groups as in the best division so far.
n = numel(w);
place(1, zeros(1, 0));

    function place(k, loads)
        if numel(loads) >= n
            return
        elseif k > numel(w)
            n = numel(loads);
            return
        end
        for g = find(loads + w(k) <= C)
            more = loads;
            more(g) = more(g) + w(k);
            place(k + 1, more);
        end
        place(k + 1, [loads, w(k)]);
    end
end

function [tr, en] = textsOf(out)
% Every text of an output in one line, by language.
pick = @(lang) strjoin([{out.(['summary_' lang]), out.headline.(['label_' lang])}, {out.rows.(['label_' lang])}, ...
    {out.rows.(['method_' lang])}, {out.checks.(['label_' lang])}, {out.checks.(['reason_' lang])}, ...
    {out.warnings.(['msg_' lang])}, {out.warnings.(['action_' lang])}], ' | ');
tr = pick('tr');
en = pick('en');
end
