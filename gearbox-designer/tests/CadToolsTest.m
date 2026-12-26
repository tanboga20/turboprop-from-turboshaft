classdef CadToolsTest < matlab.unittest.TestCase
    %CADTOOLSTEST The CAD pages part models, part numbering and parts list (gbd.tools.cad), the
    %   state they share (JobState) and their place in the menu, in a hidden window with a
    %   stand-in for the shell (StubContext). CATIA is never asked: the look for it and the run
    %   of a job are stand-ins.

    properties (TestParameter)
        arch = {'M0', 'M1', 'M2', 'M3', 'M4'}
    end

    properties
        ctx
        folder
    end

    methods (TestMethodSetup)
        function open(tc)
            f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            tc.folder = f.Folder;
            tc.ctx = StubContext();
            tc.ctx.Result = designCase('M1');
            tc.ctx.OutputFolder = fullfile(tc.folder, 'Çıktı');
            mkdir(tc.ctx.OutputFolder);
        end
    end

    methods (Test)
        % ---- the menu and what is covered
        function testCatalogHasTheCadTools(tc)
            % in this order; other pages may stand between them
            ids = {'cad.parts', 'cad.partedit', 'cad.mounts', 'cad.assembly', 'cad.stages', 'cad.export', 'cad.ansys', ...
                'cad.drawings', 'cad.bom', 'cad.numbering', 'cad.link'};
            T = gbd.tools.catalog('All');
            T = T(ismember({T.id}, ids));
            tc.verifyEqual({T.id}, ids);
            for e = T
                tc.verifyEmpty(e.compute, e.id);
                tc.verifyTrue(startsWith(func2str(e.build), 'gbd.tools.cad.'), e.id);
            end
            listed = gbd.tools.catalog();
            ids = {listed.id};
            tc.verifyTrue(all(ismember({'cad.parts', 'cad.partedit', 'cad.bom', 'cad.numbering'}, ids)));
            for e = T                                                % listed when its page is there
                tc.verifyEqual(any(strcmp(ids, e.id)), ~isempty(which(func2str(e.build))), e.id);
            end
        end

        function testCoverageListsTheLimits(tc)
            K = gbd.cad.coverage();
            tc.verifyEqual(numel(unique({K.id})), numel(K));
            for k = K
                tc.verifyTrue(any(strcmp(k.state, {'supported', 'partial', 'unsupported'})), k.id);
                for s = {k.item_tr, k.item_en, k.reason_tr, k.reason_en}
                    tc.verifyNotEmpty(strtrim(s{1}), k.id);
                end
            end
            state = @(id) K(strcmp({K.id}, id)).state;
            tc.verifyEqual(state('notes3d'), 'unsupported');
            for id = {'lube', 'motion', 'material', 'assembly', 'export', 'drawings', 'edit'}
                tc.verifyNotEqual(state(id{1}), 'unsupported', id{1});   % in this version
            end
            P = parts(tc);
            tc.verifySize(rows(P.Coverage), [numel(K) 3]);
        end

        % ---- without a design, and with one that has changed
        function testNoDesignMessage(tc)
            for res = {[], struct('ok', false)}
                tc.ctx.Result = res{1};
                for P = {parts(tc), numbering(tc), bom(tc)}
                    p = P{1};
                    tc.verifyFalse(logical(p.Work.Visible));
                    tc.verifyEqual(p.StateLabel.Text, gbd.ui.str('cadpages_no_design', 'tr'));
                    tc.verifyTrue(logical(p.DesignButton.Visible));
                    tc.ctx.Opened = '';
                    press(p.DesignButton);
                    tc.verifyEqual(tc.ctx.Opened, 'design.engine');
                    relabel(p);
                end
            end
            tc.verifyEmpty(tc.ctx.Errors);
            tc.ctx.Result = designCase('M1');                        % a design arrives
            designChanged(p);
            tc.verifyTrue(logical(p.Work.Visible));
            tc.verifyFalse(logical(p.DesignButton.Visible));
        end

        function testStaleDesignWarned(tc)
            P = parts(tc);
            tc.verifyEmpty(P.StateLabel.Text);
            tc.ctx.Stale = true;
            designChanged(P);
            tc.verifyEqual(P.StateLabel.Text, gbd.ui.str('cadpages_stale', 'tr'));
            tc.verifyTrue(logical(P.Work.Visible));
            % a hidden page waits, and shows the new design when it is opened
            shown(P, false);
            tc.ctx.Stale = false;
            tc.ctx.Result = designCase('M4');
            designChanged(P);
            tc.verifyEqual(P.StateLabel.Text, gbd.ui.str('cadpages_stale', 'tr'));
            shown(P, true);
            tc.verifyEmpty(P.StateLabel.Text);
            tc.verifyEqual(size(P.PartTable.Data, 1), numel(gbd.cad.partPlan(designCase('M4'), struct('lube', true)).parts));
        end

        function testPlanThatFailsSaysWhy(tc)
            res = designCase('M1');
            res.arch = 'M9';                                         % no part plan
            tc.ctx.Result = res;
            P = parts(tc);
            tc.verifyFalse(logical(P.Work.Visible));
            tc.verifySubstring(P.StateLabel.Text, 'M9');
            tc.ctx.Lang = 'en';
            relabel(P);
            tc.verifySubstring(P.StateLabel.Text, 'has no part plan');
        end

        % ---- the parts
        function testPartsPageListsEveryPart(tc, arch)
            tc.ctx.Result = designCase(arch);
            P = parts(tc);
            plan = gbd.cad.partPlan(tc.ctx.Result, struct('lube', true));
            D = P.PartTable.Data;
            tc.verifyEqual(D(:, 2), {plan.parts.partNo}.');
            tc.verifyEqual(D(:, 3), {plan.parts.name_tr}.');
            tc.verifyEqual(D(:, 4), arrayfun(@(p) gbd.ui.fmt(p.qty, 'tr'), plan.parts, 'UniformOutput', false).');
            tc.verifyEqual(unique(D(strcmp({plan.parts.kind}, 'shaft'), 5)), {'AISI 4340, ıslah çeliği'});
            tc.verifyEqual(unique(D(strcmp({plan.parts.kind}, 'gear'), 5)), {'Pyrowear 53, sementasyon çeliği'});
            tc.verifyEqual(unique(D(strcmp({plan.parts.kind}, 'bearing'), 5)), {'AISI 52100, rulman çeliği'});
            tc.verifyEqual(unique(D(strcmp({plan.parts.kind}, 'housing'), 5)), {'A357 döküm alüminyum'});
            tc.verifyTrue(all([D{:, 1}]));
            tc.verifyEqual(unique(D(:, 8)), {'—'});                  % no job yet
            tc.verifyFalse(any(cellfun(@(s) contains(s, 'NaN'), D(:, 6:7)), 'all'));
            tc.verifySubstring(P.TotalsLabel.Text, sprintf('%d çeşit', numel(plan.parts)));
            tc.verifySubstring(P.TotalsLabel.Text, gbd.ui.fmt(plan.mass.cad_kg, 'tr', 'Significant', 3));
            tc.verifyEqual(numel(P.W) > 0, ~isempty(rows(P.Warnings)));
            tc.verifySubstring(P.Tabs.Children(3).Title, sprintf('(%d)', numel(P.W)));
            tc.verifyEmpty(tc.ctx.Errors);
        end

        function testTheOilSystemIsSwitchedOnAndOff(tc)
            % drawn from the start; off, it is gone from everything that follows from the plan
            P = parts(tc);
            S = gbd.tools.cad.JobState.of(tc.ctx);
            isOil = @() startsWith({S.Plan.parts.id}, 'oil_');
            kg = @(id) S.Plan.parts(strcmp({S.Plan.parts.id}, id)).mass_kg;
            tc.verifyTrue(P.OilBox.Value);
            tc.verifyEqual(P.OilChoice.Value, 'on');
            with = struct('parts', numel(S.Plan.parts), 'oil', nnz(isOil()), 'kg', S.Plan.mass.cad_kg, ...
                'carrier', kg('carrier'), 'front', kg('housing_front'), 'steps', numel(gbd.cad.assemblySequence(S.Plan)), 'text', P.TotalsLabel.Text);
            tc.verifyGreaterThan(with.oil, 10);
            tc.verifySubstring(with.text, 'Yağ sistemiyle birlikte');
            tc.verifyFalse(isnan(S.Plan.mass.cad_kg));
            tc.verifyEmpty(toolInputs(tc.ctx, 'cad.parts'), 'the default leaves nothing in the project');
            tc.verifyTrue(any(strcmp({P.W.code}, 'default_inputs')));
            % by the box
            P.OilBox.Value = false;
            P.OilBox.ValueChangedFcn(P.OilBox, struct('Value', false));
            tc.verifyEqual(toolInputs(tc.ctx, 'cad.parts').oil, 'off');
            tc.verifyFalse(any(isOil()));
            tc.verifyEqual(P.OilChoice.Value, 'off');
            tc.verifyEqual({S.Plan.parts.id}, {gbd.cad.partPlan(tc.ctx.Result).parts.id});
            tc.verifyEqual(size(P.PartTable.Data, 1), with.parts - with.oil);
            % the drillings take metal away, the bosses for clamps and tubes add some: the sum goes
            % either way, each part its own
            tc.verifyGreaterThan(kg('carrier'), with.carrier, 'the drillings weigh nothing any more');
            tc.verifyLessThan(kg('housing_front'), with.front, 'the bosses are gone');
            tc.verifyNotEqual(S.Plan.mass.cad_kg, with.kg);
            tc.verifyLessThan(numel(gbd.cad.assemblySequence(S.Plan)), with.steps);
            tc.verifyFalse(contains(P.TotalsLabel.Text, 'Yağ sistemi'));
            B = bom(tc);
            tc.verifyEqual(height(B.T), height(gbd.cad.bom(gbd.cad.partPlan(tc.ctx.Result), [], 'tr')));
            % a plan of the same window made anew reads the project
            setToolResult(tc.ctx, 'cad.parts', []);
            Q = parts(tc);
            tc.verifyFalse(Q.OilBox.Value);
            % and by the drawings
            pick(Q.OilChoice, 'on');
            tc.verifyTrue(Q.OilBox.Value);
            tc.verifyEmpty(toolInputs(tc.ctx, 'cad.parts'));
            tc.verifyEqual(numel(gbd.tools.cad.JobState.of(tc.ctx).Plan.parts), with.parts);
            tc.verifyEmpty(tc.ctx.Errors);
        end

        function testTheOilSystemTakesYourOwnInputs(tc)
            own = gbd.calc.defaults(gbd.calc.lube.spec());
            own.dmin_mm = 1.2;                          % no jet narrower than this
            setToolInputs(tc.ctx, 'calc.lube', own);
            setToolResult(tc.ctx, 'calc.lube', struct('any', 1));
            P = parts(tc);
            S = gbd.tools.cad.JobState.of(tc.ctx);
            tc.verifyFalse(any(strcmp({P.W.code}, 'default_inputs')));
            d = arrayfun(@(p) p.params(strcmp({p.params.name}, 'd_bore')).value, ...
                S.Plan.parts(startsWith({S.Plan.parts.id}, 'oil_jet')));
            tc.verifyGreaterThanOrEqual(min(d), 1.2);
        end

        function testAnOilSystemThatCannotBeMadeKeepsNobodyFromTheRest(tc)
            % inputs the calculation of the oil ends with: the rest is drawn
            setToolInputs(tc.ctx, 'calc.lube', struct('lube_oil', 'no such oil'));
            setToolResult(tc.ctx, 'calc.lube', struct('any', 1));
            P = parts(tc);
            S = gbd.tools.cad.JobState.of(tc.ctx);
            tc.verifyEqual({S.Plan.parts.id}, {gbd.cad.partPlan(tc.ctx.Result).parts.id});
            k = find(strcmp({P.W.code}, 'oil_failed'));
            tc.assertNumElements(k, 1);
            tc.verifyEqual(P.W(k).field, 'page.calc.lube');
            tc.verifyTrue(P.OilBox.Value, 'it is still wanted');
        end

        function testRepresentativeBearingsShownAsSuch(tc)
            P = parts(tc);
            plan = gbd.cad.partPlan(tc.ctx.Result, struct('lube', true));
            brg = startsWith({plan.parts.id}, 'brg_');
            tc.verifyEqual(unique(P.PartTable.Data(brg, 7)), {'temsili'});
            tc.verifyTrue(logical(P.BearingNote.Visible));
            press(P.Buttons.selector);
            tc.verifyEqual(tc.ctx.Opened, 'calc.bearing');
        end

        function testSelectionsOfSeveralRunsAreJoined(tc)
            % one calculation at a time in the calculator: the first one stays with its part
            sets = gbd.calc.bearing.designSets(tc.ctx.Result);
            P = parts(tc);
            n = 0;
            for k = 1:numel(sets)
                calculate(tc, sets(k));
                shown(P, true);
                now = nnz(startsWith(P.PartTable.Data(:, 7), 'katalog: '));
                tc.verifyGreaterThanOrEqual(now, n);
                n = now;
            end
            tc.verifyGreaterThan(n, 1);
            S = tc.ctx.toolInputs('cad.parts');
            plan = state(P).Plan;
            for k = 1:height(S.bearings)
                b = [plan.parts.bearing];
                name = S.bearings.position{k};                       % two alike rollers are one part
                b = b(ismember({b.position}, {name, regexprep(name, '_(in|out)$', '')}));
                tc.assertNotEmpty(b, S.bearings.position{k});
                tc.verifyEqual([b(1).d, b(1).D, b(1).B], [S.bearings.d(k), S.bearings.D(k), S.bearings.B(k)]);
                tc.verifyEqual(b(1).designation, S.bearings.designation{k});
            end
            % the project file holds them, and a new window shows them
            one = containers.Map({'cad.parts'}, {struct('inputs', S)});
            back = gbd.project.decode(gbd.project.encode(struct('tools', one)));
            other = StubContext();
            other.Result = tc.ctx.Result;
            other.setToolInputs('cad.parts', back.tools('cad.parts').inputs);
            Q = parts(tc, other);
            tc.verifyEqual(Q.PartTable.Data, P.PartTable.Data);
        end

        function testBearingsFromTheCatalogueAtOnce(tc)
            P = parts(tc);
            press(P.Buttons.bearings);
            tc.verifyEmpty(tc.ctx.Errors);
            chosen = nnz(startsWith(P.PartTable.Data(:, 7), 'katalog: '));
            tc.verifyGreaterThan(chosen, 1);
            % those of the input shaft are too fast for the shelf: the page says so, whatever bore
            % the shaft has. An aircraft roller has no limiting speed in the table
            A = gbd.arch.parts(tc.ctx.Result).bearings;
            A = A(find(startsWith({A.key}, 'inp_'), 1));
            own = state(P).Plan.parts;
            K = find(startsWith({own.id}, 'brg_pinion'));
            tc.assertNumElements(K, 2);
            for k = K
                b = own(k).bearing;
                row = gbd.calc.bearing.rowOf(b.designation);
                tc.assertNotEmpty(row, b.designation);
                tc.verifyFalse(A.n * A.in.overspeed <= row.n_lim, b.designation);
                said = 'üreticiye sor: ';
                if isnan(row.mass)
                    said = 'siparişle: ';
                end
                tc.verifyEqual(P.PartTable.Data{k, 7}, [said b.designation]);
            end
            tc.verifyNotEmpty(P.Message.Text);
            tc.verifyEqual(tc.ctx.toolInputs('calc.bearing'), []);   % the calculator stays as it is
            % for another load none of them is used, and the page says so
            res = tc.ctx.Result;
            tc.ctx.Result = designCase('M4');
            designChanged(P);
            tc.verifyFalse(any(startsWith(P.PartTable.Data(:, 7), 'katalog: ')));
            tc.verifyTrue(any(strcmp({P.W.code}, 'bearing_lost')));
            tc.ctx.Result = res;
            designChanged(P);
            tc.verifyEqual(nnz(startsWith(P.PartTable.Data(:, 7), 'katalog: ')), chosen);
            tc.verifyFalse(any(strcmp({P.W.code}, 'bearing_lost')));
        end

        function testHousingIsAnalysedWithTheBearingsItIsDrawnWith(tc)
            % the nose and the seats of the housing follow the bearings: with those of the catalogue it is another
            % housing, and what was found for the first one is not said of the second
            res = designResult(tc.ctx);
            n = numel(gbd.calc.housingfea.zoneNames());
            S = struct('of', gbd.tools.cad.designMark(res), 'walls', table(repmat(6, n, 1), repmat(7, n, 1), ...
                'VariableNames', {'before', 'after'}));
            tc.ctx.setToolInputs('cad.mounts', S);
            front = @(P) seatsOf(P.parts(strcmp({P.parts.id}, 'housing_front')));
            before = designResult(tc.ctx);
            P = parts(tc);
            tc.verifyEqual(front(gbd.calc.shared.designPlan(before)), front(state(P).Plan));
            tc.verifyFalse(any(strcmp({P.W.code}, 'housing_other_bearings')));
            press(P.Buttons.bearings);
            now = designResult(tc.ctx);
            tc.assertNotEmpty(now.detail.bearings);
            tc.verifyEqual(front(gbd.calc.shared.designPlan(now)), front(state(P).Plan));
            tc.verifyNotEqual(front(gbd.calc.shared.designPlan(now)), front(gbd.calc.shared.designPlan(before)));
            tc.verifyNotEqual(gbd.audit.designKey(now), gbd.audit.designKey(before));     % the kept analyses are of another one
            tc.verifyEqual(gbd.audit.designKey(now, false), gbd.audit.designKey(before, false));
            % the parts page and the page of the sizes say so, until it is sized with them
            tc.verifyTrue(any(strcmp({P.W.code}, 'housing_other_bearings')));
            [t, other] = gbd.tools.cad.bearingMark(now, S);
            tc.verifyTrue(other);
            S.bearings = t;
            tc.ctx.setToolInputs('cad.mounts', S);
            designChanged(P);
            tc.verifyFalse(any(strcmp({P.W.code}, 'housing_other_bearings')));
            [~, other] = gbd.tools.cad.bearingMark(before, S);                            % and the other way round
            tc.verifyTrue(other);
        end

        function testEditedPartIsShown(tc)
            plan = gbd.cad.partPlan(tc.ctx.Result);
            shaft = plan.parts(strcmp({plan.parts.id}, 'prop_shaft'));
            E = gbd.cad.edit.fromPart(shaft);
            E = gbd.cad.edit.change(E, 'step1', 'd', E.items(1).d - 2, true);
            tc.ctx.setToolInputs('cad.partedit', gbd.cad.edit.store([], E, shaft));
            P = parts(tc);
            plan = gbd.cad.partPlan(tc.ctx.Result, struct('lube', true));
            k = strcmp({plan.parts.id}, 'prop_shaft');
            tc.verifyEqual(P.PartTable.Data{k, 7}, 'senin değişikliğin');
            tc.verifyLessThan(state(P).Plan.parts(k).mass_kg, shaft.mass_kg);
            tc.verifyTrue(any(strcmp({P.W.code}, 'edited_part')));
            B = bom(tc);
            tc.verifyEqual(B.T.mass_each_kg(k), state(P).Plan.parts(k).mass_kg);
            tc.verifyEqual(B.T.mfg_id(k), "forged");                 % it still has its flange
        end

        function testAnEditedPartKeepsItsOilways(tc)
            % edited as the editor does it, in the plan without the oil system
            bare = gbd.cad.partPlan(tc.ctx.Result);
            pin = bare.parts(strcmp({bare.parts.id}, 'planet_pin'));
            E = gbd.cad.edit.fromPart(pin);
            q = E.items(find(strcmp({E.items.type}, 'chamfer'), 1));
            E = gbd.cad.edit.change(E, q.id, 'c', q.c / 2);
            tc.ctx.setToolInputs('cad.partedit', gbd.cad.edit.store([], E, pin));
            P = parts(tc);
            plan = state(P).Plan;
            made = plan.parts(strcmp({plan.parts.id}, 'planet_pin'));
            whole = gbd.cad.partPlan(tc.ctx.Result, struct('lube', true));
            own = whole.parts(strcmp({whole.parts.id}, 'planet_pin'));
            holes = @(p) nnz(startsWith({p.features.name}, 'OilHole_'));
            tc.verifyGreaterThan(holes(own), 0);
            tc.verifyEqual(holes(made), holes(own));
            tc.verifyGreaterThan(made.mass_kg, own.mass_kg);
            tc.verifyEqual(made.mass_kg - own.mass_kg, gbd.cad.edit.toPart(E, pin).mass_kg - pin.mass_kg, 'AbsTol', 1e-9);
            tc.verifyTrue(any(strcmp({P.W.code}, 'edited_part')));
            tc.verifyFalse(any(ismember({P.W.code}, {'edit_outdated', 'edit_left_out', 'oil_failed'})));
        end

        function testExcludedPartLeavesThePlan(tc)
            P = parts(tc);
            all = P.PartTable.Data;
            k = find(strcmp({state(P).All.parts.id}, 'housing_rear'));
            P.PartTable.CellEditCallback(P.PartTable, struct('Indices', [k 1], 'NewData', false));
            tc.verifyFalse(P.PartTable.Data{k, 1});
            tc.verifyEqual(P.PartTable.Data(:, 2), all(:, 2));       % every part keeps its number
            tc.verifyFalse(any(strcmp({state(P).Plan.parts.id}, 'housing_rear')));
            include(P, 'housing_rear', true);
            tc.verifyEmpty(tc.ctx.toolInputs('cad.parts'));          % nothing left for the project
            include(P, 'housing_rear', false);
            tc.verifyTrue(writeScripts(P));
            tc.verifyFalse(any(strcmp({state(P).Job.plan.parts.id}, 'housing_rear')));
            B = bom(tc);
            tc.verifyFalse(any(B.T.id == "housing_rear"));
            tc.verifyEqual(cellstr(B.T.part_no(strlength(B.T.file) > 0)), all(setdiff(1:end, k), 2));
            for id = {state(P).All.parts.id}                         % none left: nothing to write
                include(P, id{1}, false);
            end
            tc.verifyFalse(logical(P.Buttons.write.Enable));
            tc.verifyFalse(writeScripts(P));
            tc.verifyEqual(P.Message.Text, gbd.ui.str('cadpages_no_parts', 'tr'));
            tc.verifyFalse(logical(bom(tc).Buttons.csv.Enable));
            tc.verifyEmpty(tc.ctx.Errors);
        end

        function testCrownComesFromTheHousingPage(tc)
            % the planets have no crown until the page of the housing has computed the housing of
            % this design; then it is on the part and kept with the project. It goes with the design
            P = parts(tc);
            open_ = @(P) any(strcmp({P.W.code}, 'planet_crown_open'));
            tc.verifyTrue(open_(P));
            click(P.Warnings, find(strcmp({P.W.code}, 'planet_crown_open'), 1));
            tc.verifyEqual(tc.ctx.Opened, 'cad.mounts');
            sets = gbd.calc.housingfea.designSets(tc.ctx.Result);
            in = withSet(gbd.calc.housingfea.spec(), sets(1));
            in.h_mm = 32;
            tc.ctx.setToolInputs('advanced.housingfea', in);
            tc.ctx.setToolResult('advanced.housingfea', gbd.calc.housingfea.compute(in));
            designChanged(P);
            tc.verifyFalse(open_(P));
            planet = @(P) state(P).Plan.parts(strcmp({state(P).Plan.parts.id}, 'planet'));
            um = tc.ctx.toolInputs('cad.parts').crown_um;
            tc.verifyEqual(planet(P).gear.crown, um / 1000);
            tc.ctx.setToolResult('advanced.housingfea', []);         % the project opened again
            tc.ctx.setToolResult('cad.parts', []);
            tc.verifyEqual(planet(parts(tc)).gear.crown, um / 1000);
            tc.ctx.Result = designCase('M4');
            P = parts(tc);
            tc.verifyTrue(open_(P));
            tc.verifyEmpty(tc.ctx.Errors);
        end

        function testMountsOfTheDesignComeFromTheirPage(tc)
            % the page of the mounts keeps its steps with the project; the step it took is part of this design
            % everywhere, and of no other
            mark = gbd.tools.cad.designMark(tc.ctx.Result);
            text = @(id) gbd.ui.str(id, 'tr');
            steps = table([1; 4], {'spline'; 'diaphragm'}, {'straddle'; 'flexpin'}, [1.08; 1.22], [1.8; 2.3], ...
                [30; 21.5], [0; 1], [0; 1], [0; 1], [1; 1], [0; -0.4], {'spline'; ''}, [1.3; 1], [0.4; 1], 'VariableNames', ...
                {'step', 'coupling', 'mount', 'SH', 'SF', 'crown_um', 'teeth', 'parts', 'ok', 'exact', 'kg', 'why', 'width', 'share'});
            ids = {'spline'; 'core'; 'sleeve'; 'seat'; 'seat_yield'; 'join'; 'plate'; 'weld'; 'room'; 'disc'; 'buckling'; ...
                'tube'; 'flange'; 'bolts'};                          % every check a step can have
            n = numel(ids);
            checks = table([1; 4 * ones(n - 1, 1)], ids, [1.4; 300 * ones(n - 1, 1)], [1; 700 * ones(n - 1, 1)], ...
                repmat({'MPa'}, n, 1), [NaN; 0.02 * ones(n - 1, 1)], [0; ones(n - 1, 1)], ...
                'VariableNames', {'step', 'id', 'value', 'limit', 'unit', 'D', 'ok'});
            there = [1; 1; 1; 1; 1; 1; 0; 1; 1];
            walls = table(there, [5; 5; 5; 5; 5; 5; 10; 10; 6], [5; 5; 8; 9; 12; 5; 10; 10; 6], there, 2 * there, ...
                {'cast'; 'cast'; 'stress'; 'teeth'; 'stress'; 'cast'; 'none'; 'rule'; 'none'}, {''; ''; 'limit'; ''; 'life'; ''; ''; ''; ''}, ...
                {''; ''; ''; 'input'; ''; ''; ''; ''; ''}, {''; ''; ''; 'mid'; ''; ''; ''; ''; ''}, [NaN; NaN; 4; NaN; 5; NaN; NaN; NaN; NaN], ...
                'VariableNames', {'there', 'before', 'after', 'kg_before', 'kg_after', 'why', 'load', 'a', 'b', 'place'});
            limits = table({'limit'; 'coupling'; 'carrier'}, {''; ''; '1'}, {''; ''; ''}, {''; 'mrad'; '%'}, {'min'; 'max'; 'max'}, [1; 1; 100], ...
                [0.84; 1.4; 140], [1.05; 0.9; 80], [0; 0; 0], 'VariableNames', {'id', 'a', 'b', 'unit', 'sense', 'limit', 'before', 'after', 'missed'});
            runs = array2table([5 * ones(1, 9), 13, 1.4, 0; 6 * ones(1, 9), 15, 0.98, 1], 'VariableNames', [compose('t%d', 1:9), {'kg', 'use', 'fine'}]);
            helix = table({'sun'}, {'planet'}, 12, 'VariableNames', {'a', 'b', 'um'});
            carriers = table(1, 17.5, 19.5, 31, 1.4, 0.8, 24, 1, 'VariableNames', {'stage', 't0_mm', 't_mm', 'corr_um', 'part0', 'part', 'tilt_um', 'ok'});
            found = struct('coupling', 'auto', 'mount', 'auto', 'of', mark, 'held', true, 'mass', [78 80], 'took', 2, 'steps', steps, ...
                'checks', checks, 'walls', walls, 'limits', limits, 'runs', runs, 'helix', helix, 'carriers', carriers);
            tc.ctx.setToolInputs('cad.mounts', found);
            P = gbd.tools.cad.MountPage(panelOf(tc), tc.ctx);
            tc.verifyEqual(size(P.Steps.Data), [2 8]);
            tc.verifyEqual(size(P.Zones.Data), [nnz(there) + 1, 7]);
            tc.verifyEqual(size(P.Limits.Data), [3 5]);
            tc.verifyEqual(P.Steps.Data(2, 2:3), {text('ladder_diaphragm'), text('ladder_flexpin')});
            tc.verifySubstring(P.Outcome.Text, '+2');
            % a design that holds can be made lighter, until a longer search has found nothing
            tc.verifySubstring(P.Outcome.Text, text('ladder_further_offer'));
            tc.verifyTrue(logical(P.FurtherButton.Enable));
            P.StopFcn = @() true;
            lighten(P);
            tc.verifyEqual(P.Progress.Text, text('ladder_further_stopped'));
            tc.verifyEqual(tc.ctx.toolInputs('cad.mounts'), found);
            % sized with other bearings than are chosen now: the page says so and does not go on from there
            tc.ctx.setToolInputs('cad.mounts', setfield(found, 'bearings', 'prop_qj 100 150 24')); %#ok<SFLD>
            designChanged(P);
            tc.verifyEqual(P.Progress.Text, text('ladder_bearings_changed'));
            tc.verifyFalse(logical(P.FurtherButton.Enable));
            tc.ctx.setToolInputs('cad.mounts', found);
            designChanged(P);
            tc.verifyEqual(P.Progress.Text, '');
            for saved = [0.8, 0]
                tc.ctx.setToolInputs('cad.mounts', setfield(found, 'further', [1, saved])); %#ok<SFLD>
                refreshed = gbd.tools.cad.MountPage(panelOf(tc), tc.ctx);
                tc.verifyEqual(logical(refreshed.FurtherButton.Enable), saved > 0);
                tc.verifyFalse(contains(refreshed.Outcome.Text, text('ladder_further_offer')));
            end
            tc.verifySubstring(refreshed.Outcome.Text, text('ladder_further_none'));
            delete(refreshed);
            % a housing that grew with its sized walls, so that the oil runs off, says by how much
            tc.verifyFalse(contains(P.Outcome.Text, extractBefore(text('ladder_wider'), '%s')));
            tc.ctx.setToolInputs('cad.mounts', setfield(found, 'wider', 5)); %#ok<SFLD>
            refreshed = gbd.tools.cad.MountPage(panelOf(tc), tc.ctx);
            tc.verifySubstring(refreshed.Outcome.Text, sprintf(text('ladder_wider'), '5'));
            delete(refreshed);
            % sized without the PDE Toolbox: everything else holds, but nobody has sized the plates of the carrier
            tc.addTeardown(@() gbd.calc.shared.toolbox('pde', []));
            tc.ctx.setToolInputs('cad.mounts', setfield(found, 'carriers', [])); %#ok<SFLD>
            for usable = [false true]
                gbd.calc.shared.toolbox('pde', usable);
                refreshed = gbd.tools.cad.MountPage(panelOf(tc), tc.ctx);
                said = refreshed.Outcome.Text;
                tc.verifyTrue(startsWith(said, extractBefore(text('ladder_open'), '%s')));
                ids = {'ladder_open_toolbox', 'ladder_open_again'};
                tc.verifySubstring(said, text(ids{1 + usable}));
                missing = sprintf(text('advanced_toolbox_missing'), 'Partial Differential Equation Toolbox');
                tc.verifyEqual(contains(said, missing), ~usable);
                tc.verifyFalse(contains(said, text('ladder_further_offer')));
                tc.verifyFalse(logical(refreshed.FurtherButton.Enable));
                delete(refreshed);
            end
            tc.ctx.setToolInputs('cad.mounts', found);
            tc.verifyEqual(size(rows(P.Checks), 1), n);
            d = tc.ctx.designResult().detail;
            tc.verifyEqual({d.coupling, d.mount, d.crown_um}, {'diaphragm', 'flexpin', 21.5});
            tc.verifyEqual([d.walls.front, d.walls.tip, d.ribs.t, d.helix.um, d.carriers.t_mm], [8 12 6 12 19.5]);
            tc.verifyNotEmpty(P.Picture.Children);
            Q = state(parts(tc)).Plan;
            tc.verifyEqual({Q.layout.coupling.type, Q.layout.mount.kind, Q.layout.crown.um}, {'diaphragm', 'flexpin', 21.5});
            tc.verifyFalse(any(strcmp({Q.findings.code}, 'planet_crown_open')));
            % a card is a choice for the next computation; clearing brings the ordinary parts back
            choose(P, 'mount', 'straddle');
            tc.verifyEqual(tc.ctx.toolInputs('cad.mounts').mount, 'straddle');
            clear(P);
            tc.verifyEmpty(fieldnames(tc.ctx.designResult().detail));      % as gbd.run gives the design
            tc.verifyEmpty(P.Steps.Data);
            tc.verifyEqual(P.Outcome.Text, '');
            found.of = 'another design';
            tc.ctx.setToolInputs('cad.mounts', found);
            tc.verifyEmpty(fieldnames(tc.ctx.designResult().detail));
            tc.verifyEmpty(tc.ctx.Errors);
        end

        function testStoppedSizingLeavesTheDesignAsItWas(tc)
            % a stop before any housing holds: the page says so, and nothing goes into the design
            P = gbd.tools.cad.MountPage(panelOf(tc), tc.ctx);
            before = tc.ctx.toolInputs('cad.mounts');
            P.StopFcn = @() true;
            compute(P);
            tc.verifyEqual(P.Progress.Text, gbd.ui.str('ladder_stopped', 'tr'));
            tc.verifyEqual(tc.ctx.toolInputs('cad.mounts'), before);
            tc.verifyFalse(logical(P.FurtherButton.Enable));      % nothing to go on from
            tc.verifyEmpty(P.Dialog);
            tc.verifyEmpty(P.Zones.Data);
            tc.verifyEmpty(tc.ctx.Errors);
        end

        function testWarningLeadsToItsPlace(tc)
            P = parts(tc);
            k = find(strcmp({P.W.code}, 'brg_representative'), 1);
            click(P.Warnings, k);
            tc.verifyEqual(tc.ctx.Opened, 'calc.bearing');
            r = rows(P.Warnings);
            tc.verifyEqual(r{k, 4}, 'Rulman ömrü ve seçici');
            P.Tabs.SelectedTab = P.Tabs.Children(3);
            tc.verifyTrue(focusField(P, 'sun'));
            tc.verifyEqual(P.Tabs.SelectedTab, P.Tabs.Children(1));
            tc.verifyEqual(P.PartTable.Selection, find(strcmp({state(P).All.parts.id}, 'sun')));
            tc.verifyFalse(focusField(P, ''));
            order = {'error', 'warning', 'info'};                    % the worst first
            [~, rank] = ismember({P.W.severity}, order);
            tc.verifyTrue(issorted(rank));
            for w = P.W                                              % each says what to do
                tc.verifyFalse(isempty(w.action_tr) || isempty(w.action_en), w.code);
            end
            for w = P.W(strcmp({P.W.code}, 'housing_differs'))       % the mass, and where the part is
                tc.verifyEqual(w.field, 'housing_rear');
                tc.verifySubstring(w.action_tr, gbd.ui.str('cadpages_do_housing_differs', 'tr'));
                tc.verifySubstring(w.action_en, gbd.ui.str('cadpages_click_part', 'en'));
            end
        end

        % ---- CATIA and the job
        function testRunButtonFollowsTheConnection(tc)
            P = parts(tc);
            tc.verifyFalse(logical(P.Buttons.run.Enable));
            tc.verifyEqual(P.LinkLabel.Text, gbd.ui.str('cadpages_link_unknown', 'tr'));
            shown(P, true);                                          % the page opens: a quick look
            tc.verifyFalse(logical(P.Buttons.run.Enable));
            tc.verifySubstring(P.LinkLabel.Text, 'CATIA V5 açık değil');
            tc.verifyEqual(P.Buttons.run.Tooltip, P.LinkLabel.Text);
            asked = containers.Map('n', 0);
            P = parts(tc, tc.ctx, struct('probe', @(o) counted(asked)));
            shown(P, true);
            shown(P, true);
            tc.verifyEqual(asked('n'), 1);                           % once, then by the button only
            tc.verifyTrue(logical(P.Buttons.run.Enable));
            tc.verifySubstring(P.LinkLabel.Text, 'V5 R19 SP4');
            press(P.Buttons.check);
            tc.verifyEqual(asked('n'), 2);
        end

        function testWriteScriptsCreatesTheJobFolder(tc)
            P = parts(tc);
            tc.verifyFalse(logical(P.Buttons.open.Enable));
            press(P.Buttons.write);
            tc.verifyEmpty(tc.ctx.Errors);
            J = state(P).Job;
            tc.verifyTrue(startsWith(J.user, tc.ctx.OutputFolder));
            tc.verifyTrue(isfile(fullfile(J.user, 'job.json')));
            tc.verifyNumElements(dir(fullfile(J.user, 'Betikler', 'RGB-*.wsf')), numel(J.scripts));
            tc.verifySubstring(P.Message.Text, J.user);
            tc.verifyEqual(unique({state(P).Compare.parts.state}), {'not_evaluated'});
            tc.verifyEqual(unique(P.PartTable.Data(:, 8)), {'Kurulmadı'});
            tc.verifyEmpty(rows(P.Checks));                          % nothing built, nothing judged
            tc.verifyTrue(logical(P.Buttons.open.Enable));
            % the numbers change: the job is not that of the present parts any more
            tc.ctx.setToolInputs('cad.numbering', struct('template', '<proje>-<sıra>', 'project', 'T700'));
            shown(P, true);
            tc.verifyEqual(unique(P.PartTable.Data(:, 8)), {'—'});
            tc.verifySubstring(P.CompareLabel.Text, J.name);
            % another job takes its place, and its working folder goes
            press(P.Buttons.write);
            tc.verifyFalse(isfolder(J.stage));
            tc.verifyTrue(isfolder(J.user));
        end

        function testOutputFolder(tc)
            P = parts(tc);
            tc.verifyEqual(P.FolderField.Value, tc.ctx.OutputFolder);
            other = fullfile(tc.folder, 'başka');
            mkdir(other);
            setFolder(P, other);
            tc.verifyEqual(tc.ctx.toolInputs('cad.parts').root, other);
            Q = parts(tc);
            tc.verifyEqual(Q.FolderField.Value, other);
            rmdir(other);                                            % gone: that of the window again
            shown(Q, true);
            tc.verifyEqual(Q.FolderField.Value, tc.ctx.OutputFolder);
            tc.ctx.OutputFolder = '';                                % none, and the user gives none
            tc.verifyFalse(writeScripts(Q));
            tc.verifyEmpty(state(Q).Job);
        end

        function testRunShowsWhatCatiaBuilt(tc)
            % the run is a stand-in that writes the reports of a CATIA that built every part
            % but the last one
            P = parts(tc, tc.ctx, struct('probe', @(o) link('connected'), 'run', @(J, o) builtBy(J, o, 1)));
            shown(P, true);
            press(P.Buttons.run);                                    % writes the scripts first
            tc.verifyEmpty(tc.ctx.Errors);
            n = numel(state(P).All.parts);
            tc.verifyEqual(P.PartTable.Data(:, 8), [repmat({gbd.ui.str('page_state_pass', 'tr')}, n - 1, 1); {'Kurulmadı'}]);
            tc.verifySubstring(P.Message.Text, sprintf('Tasarımla aynı: %d.', n - 1));
            tc.verifyFalse(logical(P.Buttons.stop.Enable));
            tc.verifyTrue(logical(P.Buttons.run.Enable));
            % one row per part, then the checks of the part chosen in the list
            r = rows(P.Checks);
            tc.verifySize(r, [n 6]);
            P.PartTable.SelectionChangedFcn(P.PartTable, struct('Selection', 1));
            tc.verifyEqual(P.ShownPart.Value, state(P).All.parts(1).id);
            r = rows(P.Checks);
            tc.verifyTrue(all(ismember({gbd.ui.str('cadcompare_volume', 'tr'), gbd.ui.str('cadcompare_mass', 'tr')}, r(:, 1))));
            % the masses CATIA has measured are in the parts list
            B = bom(tc);
            made = strlength(B.T.file) > 0;                          % screws and pins are not modelled
            known = ~isnan(B.T.mass_each_kg);                        % pump, tank and valves: only their maker knows it
            tc.verifyEqual(nnz(isnan(B.T.mass_readback_kg(made & known))), 1);
            tc.verifyTrue(all(isnan(B.T.mass_readback_kg(made & ~known))));
            tc.verifyEqual(B.List.Data{find(made, 1, 'last'), 8}, '—');
            % every part there
            P = parts(tc, tc.ctx, struct('probe', @(o) link('connected'), 'run', @(J, o) builtBy(J, o, 0)));
            shown(P, true);
            writeScripts(P);
            press(P.Buttons.run);
            tc.verifySubstring(P.Message.Text, sprintf('%d dosya kuruldu', n));
            tc.verifyEqual(unique(P.PartTable.Data(:, 8)), {gbd.ui.str('page_state_pass', 'tr')});
            shown(B, true);
            tc.verifyFalse(isnan(B.S.readback_kg));
        end

        function testStoppedRunSaysWhy(tc)
            P = parts(tc, tc.ctx, struct('probe', @(o) link('connected'), 'run', @(J, o) stoppedJob(J)));
            shown(P, true);
            runInCatia(P);
            tc.verifyEqual(P.Message.Text, 'Neden burada.');
            tc.ctx.Lang = 'en';
            relabel(P);
            tc.verifyEqual(P.Message.Text, 'The reason is here.');
            % an error on the way leaves the buttons in order
            P = parts(tc, tc.ctx, struct('probe', @(o) link('connected'), 'run', @(J, o) broken()));
            shown(P, true);
            press(P.Buttons.run);
            tc.verifyEqual(tc.ctx.Errors{end}.identifier, 'test:run');
            tc.verifyTrue(logical(P.Buttons.run.Enable));
        end

        function testCompareFromAFolder(tc)
            P = parts(tc);
            writeScripts(P);
            J = state(P).Job;
            builtBy(J, struct(), 2);
            moved = fullfile(tc.folder, 'taşındı');                  % the folder came back elsewhere
            copyfile(J.user, moved);
            other = StubContext();
            other.Result = tc.ctx.Result;
            other.OpenFile = fullfile(moved, 'job.json');
            Q = parts(tc, other);
            press(Q.Buttons.compare);
            tc.verifyEmpty(other.Errors);
            C = gbd.cad.compare(gbd.cad.partPlan(tc.ctx.Result, struct('lube', true)), moved);
            word = containers.Map({'pass', 'finding', 'not_evaluated'}, {gbd.ui.str('page_state_pass', 'tr'), ...
                gbd.ui.str('page_state_finding', 'tr'), 'Kurulmadı'});
            tc.verifyEqual(Q.PartTable.Data(:, 8), cellfun(@(s) word(s), {C.parts.state}, 'UniformOutput', false).');
            tc.verifySubstring(Q.Message.Text, C.summary.text_tr);
            % a file that is no job is refused, the job stays
            file = fullfile(tc.folder, 'x.json');
            gbd.io.writeAtomic(file, '{"a": 1}');
            other.OpenFile = file;
            press(Q.Buttons.compare);
            tc.verifyEqual(Q.Message.Text, gbd.ui.str('cadpages_not_job', 'tr'));
            tc.verifyEqual(state(Q).Job.name, J.name);
            % the job of another design is compared and called so
            other.Result = designCase('M4');
            designChanged(Q);
            tc.verifyEqual(unique(Q.PartTable.Data(:, 8)), {'—'});
            tc.verifySubstring(Q.CompareLabel.Text, 'şimdiki parçalarla aynı değil');
        end

        function testEditedPartHasItsScript(tc)
            P = parts(tc);
            tc.verifyEmpty(notScriptable(state(P)));
            % a ring groove and a keyway of the part editor are scripted like the rest
            plan = gbd.cad.partPlan(tc.ctx.Result, struct('lube', true));
            shaft = plan.parts(strcmp({plan.parts.id}, 'mid_shaft'));
            E = gbd.cad.edit.fromPart(shaft);
            steps = E.items(strcmp({E.items.type}, 'step'));
            [~, k] = max([steps.L]);
            for type = {'groove', 'keyway'}
                F = gbd.cad.edit.add(E, type{1}, steps(k).id);
                if ~isempty(gbd.cad.edit.toPart(F, shaft))           % there is room for it on this step
                    E = F;
                end
            end
            tc.ctx.setToolInputs('cad.partedit', gbd.cad.edit.store([], E, shaft));
            shown(P, true);
            tc.verifyGreaterThan(numel(state(P).Plan.parts(strcmp({plan.parts.id}, 'mid_shaft')).features), 1);
            tc.verifyTrue(writeScripts(P));
            tc.verifyEmpty(tc.ctx.Errors);
        end

        % ---- the numbers
        function testNumberingPreview(tc)
            P = numbering(tc);
            tc.verifyEqual(P.Fields.template.Value, '<proje>-<grup>-<sıra>');
            tc.verifyEqual(P.Preview.Data{1, 1}, 'RGB-01-001');
            type(P, 'project', 'Şanlı');
            type(P, 'template', '<proje>_<sıra:4>');
            tc.verifyEqual(P.Preview.Data(1, [1 4]), {'Şanlı_0001', 'Sanli_0001'});
            tc.verifySubstring(P.Example.Text, 'Sanli_0001.CATPart');
            tc.verifyEmpty(P.W);
            % the other pages follow
            tc.verifyEqual(parts(tc).PartTable.Data{1, 2}, 'Şanlı_0001');
            tc.verifyEqual(char(bom(tc).T.part_no(1)), 'Şanlı_0001');
            press(P.Symbols(2));
            tc.verifyEqual(P.Fields.template.Value, '<proje>_<sıra:4>-<grup>');
            press(P.ResetButton);
            tc.verifyEqual({P.Fields.template.Value, P.Fields.project.Value}, {'<proje>-<grup>-<sıra>', 'RGB'});
            tc.verifyEmpty(tc.ctx.toolInputs('cad.numbering'));      % nothing left for the project
            tc.verifyEqual(P.Preview.Data{1, 1}, 'RGB-01-001');
        end

        function testNumberingWarningTakesUserToTheField(tc)
            P = numbering(tc);
            type(P, 'template', '<proje>-<grup>');
            tc.verifySize(rows(P.Warnings), [1 4]);
            tc.verifyTrue(logical(P.Warnings.Table.Visible));
            tc.verifyEqual(P.Fields.template.Value, '<proje>-<grup>');       % what was typed stays
            tc.verifyEqual(P.Preview.Data{1, 1}, 'RGB-01-001');              % the numbers too
            tc.verifyEmpty(tc.ctx.toolInputs('cad.numbering'));
            click(P.Warnings, 1);
            tc.verifyEqual(P.Fields.template.BackgroundColor, P.HIGHLIGHT_COLOR);
            tc.verifyTrue(focusField(P, 'template'));
            tc.verifyFalse(focusField(P, 'x'));
            type(P, 'template', '<sıra>');
            tc.verifyEmpty(P.W);
            tc.verifyEqual(P.Fields.template.BackgroundColor, [1 1 1]);
            tc.verifyEmpty(tc.ctx.Errors);
        end

        function testInputsSavedInTheProject(tc)
            P = numbering(tc);
            type(P, 'template', '<proje>-<sıra>');
            type(P, 'project', 'T700');
            include(parts(tc), 'housing_front', false);
            tools = containers.Map();
            for id = {'cad.numbering', 'cad.parts'}
                tools(id{1}) = struct('inputs', tc.ctx.toolInputs(id{1}));
            end
            back = gbd.project.decode(gbd.project.encode(struct('tools', tools)));
            other = StubContext();
            other.Result = tc.ctx.Result;
            [Q, N] = deal(parts(tc, other), numbering(tc, other));
            tc.verifyEqual(N.Fields.project.Value, 'RGB');
            for id = {'cad.numbering', 'cad.parts'}                  % the project opens
                other.setToolInputs(id{1}, back.tools(id{1}).inputs);
            end
            setInputs(Q, []);
            setInputs(N, []);
            tc.verifyEqual({N.Fields.template.Value, N.Fields.project.Value}, {'<proje>-<sıra>', 'T700'});
            tc.verifyEqual(N.Preview.Data{1, 1}, 'T700-001');
            tc.verifyFalse(any(strcmp({state(Q).Plan.parts.id}, 'housing_front')));
        end

        % ---- the parts list
        function testBomPage(tc)
            B = bom(tc);
            [T, S] = gbd.cad.bom(gbd.cad.partPlan(tc.ctx.Result, struct('lube', true)), [], 'tr');
            tc.verifyEqual(B.T, T);
            tc.verifyEqual(B.List.Data(:, 1), cellstr(T.part_no));
            tc.verifySubstring(B.Totals.cad.value.Text, gbd.ui.fmt(S.cad_kg, 'tr', 'Decimals', 1));
            tc.verifyEqual(B.Totals.readback.value.Text, '—');
            tc.verifyEqual(B.Totals.readback.note.Text, S.readback_reason_tr);
            tc.verifyEqual(size(B.Tree.Data, 1), height(gbd.cad.bomTree(T, S)));
            B.List.SelectionChangedFcn(B.List, struct('Selection', 1));
            tc.verifySubstring(B.Detail.Text, char(T.mfg_evidence(1)));
            selectRow(B, find(T.id == "brg_prop_qj"));
            tc.verifySubstring(B.Detail.Text, 'temsilidir');
            selectRow(B, height(T));                                 % a part that is not modelled
            tc.verifySubstring(B.Detail.Text, 'odelde çizilmez');
        end

        function testBomFilesFollowTheLanguage(tc)
            tc.ctx.Lang = 'en';
            B = bom(tc);
            tc.ctx.SaveFile = fullfile(tc.folder, 'list.csv');
            press(B.Buttons.csv);
            tc.verifyEqual(tc.ctx.SaveAsked, struct('ext', '.csv', 'name', 'RGB-parts-list.csv'));
            tc.verifySubstring(fileread(tc.ctx.SaveFile), 'Part no.');
            tc.verifySubstring(B.Message.Text, 'list.csv');
            tc.verifyEqual(tc.ctx.OutputMessage.tone, 'ok');
            press(B.Buttons.csv);                                    % the first file stays
            tc.verifySubstring(B.Message.Text, 'list-01.csv');
            tc.ctx.Lang = 'tr';
            relabel(B);
            tc.ctx.SaveFile = fullfile(tc.folder, 'liste.xlsx');
            press(B.Buttons.xlsx);
            tc.verifyEqual(tc.ctx.SaveAsked.name, 'RGB-parca-listesi.xlsx');
            tc.verifyTrue(isfile(tc.ctx.SaveFile));
            tc.verifySubstring(B.Message.Text, 'Kaydedildi');
            tc.ctx.SaveFile = '';                                    % given up
            tc.verifyEmpty(save(B, 'csv'));
            tc.verifyEmpty(tc.ctx.Errors);
        end

        % ---- the texts
        function testBothLanguagesWithoutRawIds(tc)
            pages = {parts(tc), numbering(tc), bom(tc)};
            shown(pages{1}, true);
            writeScripts(pages{1});
            press(pages{1}.Buttons.bearings);
            seen = cell(2, 3);
            langs = {'tr', 'en'};
            for j = 1:2
                tc.ctx.Lang = langs{j};
                for k = 1:3
                    shown(pages{k}, true);
                    relabel(pages{k});
                    texts = visibleTexts(pages{k}.Root);
                    texts = erase(texts, {state(pages{1}).Job.name, state(pages{1}).Job.user, tc.ctx.OutputFolder});
                    for s = texts
                        tc.verifyEmpty(notationLeaks(s{1}), s{1});
                        tc.verifyEmpty(regexp(s{1}, 'cadpages|cad\.|NaN|%s', 'match'), s{1});
                    end
                    seen{j, k} = setdiff(texts, {'—', 'RGB', 'CSV'});
                end
            end
            for k = 1:3                                              % no Turkish sentence stays
                same = intersect(seen{1, k}, seen{2, k});
                tc.verifyFalse(any(contains(same, {'ğ', 'ı ', 'ş', ' ve '})), strjoin(same, ' | '));
            end
        end

        function testDictionary(tc)
            % every row in both languages with the same places for values, "sen" and no ";"
            T = gbd.lib.readLibrary(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'data', 'strings', 'cadpages.csv'), {});
            for k = 1:height(T)
                id = char(T.id(k));
                tc.verifyTrue(startsWith(id, 'cadpages_'), id);
                tc.verifyEqual(count(T.tr(k), "%s"), count(T.en(k), "%s"), id);
                for s = [T.tr(k), T.en(k)]
                    tc.verifyFalse(contains(s, ";"), id);
                    tc.verifyEmpty(notationLeaks(char(s)), id);
                end
                tc.verifyEmpty(regexp(char(T.tr(k)), '\w+(ınız|iniz|unuz|ünüz|ayın|leyin)\>', 'match'), id);
            end
        end
    end
end

% ================================================================ helpers

function P = parts(tc, ctx, opts)
% The page of the part models, with stand-ins for CATIA: not open unless opts says so.
O = struct('probe', @(o) link('not_running'), 'staging', fullfile(tc.folder, 'ara'));
if nargin < 2
    ctx = tc.ctx;
end
if nargin > 2
    for f = fieldnames(opts).'
        O.(f{1}) = opts.(f{1});
    end
end
P = gbd.tools.cad.PartsPage(panelOf(tc), ctx, O);
end

function P = numbering(tc, ctx)
if nargin < 2
    ctx = tc.ctx;
end
P = gbd.tools.cad.NumberingPage(panelOf(tc), ctx);
end

function P = bom(tc)
P = gbd.tools.cad.BomPage(panelOf(tc), tc.ctx);
end

function s = seatsOf(half)
% The diameters a housing half is drawn with: its outlines, its seats and their widths.
use = startsWith({half.params.name}, {'outline_d_', 'seat_d_', 'seat_b_'});
s = [half.params(use).value];
end

function p = panelOf(tc)
f = uifigure('Visible', 'off', 'Position', [50 50 1200 760]);
tc.addTeardown(@() delete(f));
p = uipanel(uigridlayout(f, [1 1], 'Padding', [0 0 0 0]), 'BorderType', 'none');
end

function press(b)
b.ButtonPushedFcn(b, []);
end

function type(P, field, text)
P.Fields.(field).ValueChangedFcn(P.Fields.(field), struct('Value', text));
end

function c = link(state)
% What gbd.cad.probe says, without a look for CATIA.
if strcmp(state, 'connected')
    msg = gbd.calc.shared.say('cadlink_connected', 'V5 R19 SP4');
    action = {'', ''};
else
    msg = gbd.calc.shared.say(['cadlink_' state]);
    action = gbd.calc.shared.say(['cadlink_' state '_action']);
end
c = struct('state', state, 'version', '', 'msg_tr', msg{1}, 'msg_en', msg{2}, 'action_tr', action{1}, 'action_en', action{2});
end

function c = counted(n)
n('n') = n('n') + 1;
c = link('connected');
end

function calculate(tc, set)
% The calculator of the bearings run with an input set of the design.
in = gbd.calc.defaults(gbd.calc.bearing.spec());
for f = fieldnames(set.values).'
    in.(f{1}) = set.values.(f{1});
end
tc.ctx.setToolInputs('calc.bearing', in);
tc.ctx.setToolResult('calc.bearing', gbd.calc.bearing.compute(in));
end

function R = builtBy(J, opts, left)
% The result of gbd.cad.runJob for a CATIA that built every part but the last left ones: the
% reports are made from the plan.
parts = J.plan.parts;
runs = [];
for k = 1:numel(parts) - left
    if isfield(opts, 'progress')
        opts.progress(k, numel(parts), J.scripts(k).file);
        assert(~opts.cancel());
    end
    p = parts(k);
    for folder = {J.stage, J.user}
        gbd.io.writeAtomic(fullfile(folder{1}, 'GeriOkuma', [p.file '.csv']), cadPartReport(p));
    end
    runs = [runs, struct('status', 'ok', 'exitCode', 0, 'pid', 1, 'seconds', 1, 'stdout', '', ...
        'stderr', '', 'killed', false, 'step', '', 'stepNo', NaN)]; %#ok<AGROW>
end
C = gbd.cad.compare(J.plan, J.stage);
own = J.scripts(strcmp({J.scripts.kind}, 'part'));               % the page asks for the parts alone
R = struct('job', J, 'compare', C, 'report', gbd.cad.batchReport(J.plan, own, runs, C), ...
    'reason_tr', '', 'reason_en', '');
end

function R = broken()
R = [];
error('test:run', 'broken');
end

function R = stoppedJob(J)
R = builtBy(J, struct(), numel(J.plan.parts));
[R.reason_tr, R.reason_en] = deal('Neden burada.', 'The reason is here.');
end
