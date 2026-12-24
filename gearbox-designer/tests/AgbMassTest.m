classdef AgbMassTest < matlab.uitest.TestCase
    %AGBMASSTEST The mass of the accessory gearbox: that of its drawn parts, the same everywhere.
    %   The search weighs its trains with a short model. The box it chose is drawn, and the mass
    %   of these parts (gbd.agb.drawn) stands on the page, in the steps, on the parts page, in the
    %   reports and in the comparison, beside the estimate of the search. Independent check: the
    %   parts of the plan added up here.

    properties
        res                                 % the T700 example with its accessory gearbox
        P                                   % its part plan
    end

    methods (TestClassSetup)
        function study(tc)
            [tc.res, tc.P] = agbDesign('study_t700');
        end
    end

    methods (Test)

        function testItIsTheSumOfTheDrawnParts(tc)
            D = tc.res.agb.drawn;
            tc.verifyTrue(D.known);
            parts = tc.P.parts([tc.P.parts.group] == 6 & ~startsWith({tc.P.parts.id}, 'agb_unit_'));
            alone = gbd.cad.partPlan(rmfield(tc.res, 'agb'));
            H = tc.P.layout.hardware;
            H = H(numel(alone.layout.hardware) + 1:end);
            longer = tc.P.mass.cad_kg - alone.mass.cad_kg;
            own = sum([parts.qty] .* [parts.mass_kg], 'omitnan') + sum([H.qty] .* [H.mass_kg]) + longer;
            tc.verifyEqual(D.total, own, 'RelTol', 1e-9);
            tc.verifyEqual(D.longer_kg, longer, 'AbsTol', 1e-9);
            % the estimate stays what the search compared; the mass of the reducer is that of its
            % drawn parts, which holds nothing for accessory drives
            tc.verifyEqual(tc.res.agb.mass.reducer, gbd.arch.massOf(tc.res.R.best), 'RelTol', 1e-12);
            tc.verifyEqual(D.estimate, tc.res.agb.mass.total);
            tc.verifyEqual(D.both, tc.res.agb.mass.reducer + own, 'RelTol', 1e-9);
            tc.verifyEqual(D.delta, own - D.estimate, 'AbsTol', 1e-9);
        end

        function testTheStepWorksItOut(tc)
            E = tc.res.agb.trace;
            e = E(strcmp({E.id}, 'agb.mass'));
            value = @(name) e.outputs.value{strcmp(e.outputs.name, name)};
            tc.verifyEqual(value('m_AGB'), tc.res.agb.mass.total);
            tc.verifyEqual(value('m_box'), tc.res.agb.drawn.total);
            tc.verifyEqual(value('m_both'), tc.res.agb.drawn.both);
        end

        function testEveryOutputShowsTheSameMass(tc)
            D = tc.res.agb.drawn;
            kg = {[gbd.ui.fmt(D.total, 'tr', 'Decimals', 2) ' kg'], [gbd.ui.fmt(D.total, 'en', 'Decimals', 2) ' kg']};
            guess = [gbd.ui.fmt(D.estimate, 'en', 'Decimals', 2) ' kg'];
            fix = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            langs = {'tr', 'en'};
            for j = 1:2
                file = gbd.report.writeHtml(tc.res, fullfile(fix.Folder, langs{j}), langs{j});
                text = extractBetween(string(fileread(file)), 'id="accessory-mass"', '</section>');
                tc.assertNumElements(text, 1);
                tc.verifySubstring(char(text), kg{j});
            end
            tc.verifySubstring(char(text), guess);
            book = fullfile(fix.Folder, 'r.xlsx');
            gbd.report.writeWorkbook(book, tc.res, [], 'en');
            cells = readcell(book, 'Sheet', 1);
            cells = strjoin(cellfun(@char, cells(cellfun(@ischar, cells)), 'UniformOutput', false), newline);
            tc.verifySubstring(cells, ['Accessory gearbox, parts as drawn: ' kg{2}]);
            tc.verifySubstring(cells, ['Search estimate: ' guess]);
            [~, sets] = gbd.report.pages.result(tc.res);
            T = sets(strcmp({sets.id}, 'accessory_mass'));
            tc.assertNumElements(T, 1);
            tc.verifyTrue(contains(jsonencode(T), kg{2}));
            % the parts page sums the plan with its bolts and the longer shaft
            x = tc.P.layout.agb.mass;
            tc.verifyEqual(tc.P.mass.agb_kg + x.hardware_kg + x.longer_kg, D.total, 'RelTol', 1e-12);
        end

        function testAFailingBoxNamesTheWayOut(tc)
            % the report and the full check say what the page says: why it fails and what to do
            r = tc.res;
            r.agb.ok = false;
            [r.agb.msg_tr, r.agb.msg_en] = deal('Nedeni ve yolu.', 'The reason and the way.');
            at = find(strcmp({r.agb.checks.id}, 'reducer'), 1);
            r.agb.checks(at).state = 'fail';
            [~, note] = gbd.agb.massRows(r);
            tc.verifyTrue(startsWith(note{1}, 'Nedeni ve yolu. ') && startsWith(note{2}, 'The reason and the way. '));
            A = gbd.audit.run(r, struct('tier', 'final', 'only', {{'accessory_running'}}));
            tc.verifyTrue(contains(jsonencode(A.rows), 'The reason and the way.'));
        end

        function testAResultWithoutABoxHasNoRows(tc)
            alone = rmfield(tc.res, 'agb');
            tc.verifySize(gbd.agb.massRows(alone), [0 2]);
            tc.verifyEmpty(gbd.diff.boxOf(alone));
            alone.agb = gbd.agb.run([], []);
            tc.verifySize(gbd.agb.massRows(alone), [0 2]);
            tc.verifyEmpty(gbd.diff.boxOf(alone));
        end

        function testPartsThatCannotBeDrawnLeaveTheEstimate(tc)
            % a plan refused by the CAD: the estimate stands for the mass, and the rows say so
            bad = tc.res;
            bad.R.best = rmfield(bad.R.best, 'env');
            tc.verifyError(@() gbd.agb.drawn(bad, tc.res.agb), ?MException);     % a fault of the app is not hidden
            r = tc.res;
            r.agb.drawn = struct('known', false, 'total', 14, 'estimate', 14, 'both', 86, 'longer_kg', NaN, 'delta', 0, 'pct', 0);
            [C, note] = gbd.agb.massRows(r);
            tc.verifyEqual(cellfun(@(c) c{2}, C(:, 2), 'UniformOutput', false), {'14.00 kg'; '86.00 kg'});
            tc.verifySubstring(note{2}, 'could not be drawn');
            tc.verifySubstring(strjoin(gbd.agb.facts(r.agb, 'en')), 'could not be drawn');
        end

        function testTheComparisonShowsIt(tc)
            alone = rmfield(tc.res, 'agb');
            D = tc.res.agb.drawn;
            X = gbd.diff.explain(gbd.diff.digest(alone), gbd.diff.digest(tc.res));
            tc.verifyEqual([X.D.box.b], [D.total D.estimate D.both]);
            tc.verifyTrue(all(isnan([X.D.box.a])));
            tc.verifyEqual(X.D.masses(end).b, gbd.arch.massOf(tc.res.R.best));  % the total stays that of the reducer
            tc.verifyEqual(X.D.verdict, 'identical');
            T = gbd.diff.tables(X);
            T = T(strcmp({T.id}, 'masses'));
            rows = T.data(end - 2:end, :);
            tc.verifyEqual(rows{1, 1}{2}, 'Accessory gearbox');
            tc.verifyEqual(rows{1, 2}{2}, 'not calculated');
            tc.verifyEqual(rows{1, 3}{2}, gbd.ui.fmt(D.total, 'en', 'Decimals', 2));
            sets = gbd.diff.datasets(X);
            k = strcmp({sets.id}, 'compare_masses');
            tc.assertTrue(any(k));
            tc.verifyEqual(height(sets(k).T), numel(X.D.masses) + 3);
            % a digest of an earlier version has no field for it
            old = rmfield(gbd.diff.digest(alone), 'box');
            X = gbd.diff.explain(old, gbd.diff.digest(alone));
            tc.verifyEmpty(X.D.box);
        end

        function testTheHistoryKeepsIt(tc)
            app = GearboxDesigner('Visible', 'off');
            tc.addTeardown(@delete, app);
            enterStudy(app);
            r = rmfield(tc.res, 'agb');
            app.RunFcn = @(reg) setfield(r, 'revision', reg.revision()); %#ok<SFLD>
            compute(app);
            tc.assertTrue(app.Result.ok);
            tc.verifyEmpty(app.History(1).digest.box);
            app.setAccessoryGearbox(tc.res.agb);
            tc.verifyEqual(app.History(1).digest.box.mass, tc.res.agb.drawn.total);
            tc.verifyEqual(gbd.diff.boxOf(app.History(1).result).mass, tc.res.agb.drawn.total);
        end
    end
end
