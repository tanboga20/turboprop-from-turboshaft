classdef CadOilSumpTest < matlab.unittest.TestCase
    %CADOILSUMPTEST A housing whose oil stands too high under the gears grows until the oil runs off.
    %   gbd.cad.oil.sumpRoom finds the least growth, gbd.size.settle asks for it (the option 'LeastBore' of
    %   gbd.run), and the diameter, the mass and the texts of the design have it.

    properties (TestParameter)
        place = {'M0', 'M1', 'M2', 'M3', 'M4', 'pt6a_1971', 'M1s', 'M4s', 'pt6a_1971s', 'kept_t56_a1', 'kept_ct7_9', ...
            'kept_ct7_9_plain', 'kept_m601e', 'kept_m601e_seat', 'kept_m601e_thin', 'kept_twd10b', 'kept_study_t700'}
        engine = {'ct7_9', 'm601e', 'pt6a_1971', 'study_t700', 't56_a1', 'twd10b'}
        narrow = struct('M1', {{'M1', 18}}, 'M2', {{'M2', 50}}, 'M3', {{'M3', 50}}, 'M4', {{'M4', 40}}, ...
            'pt6a_1971', {{'pt6a_1971', 18}})                                % by so much [mm] the housing is too narrow
        code = {'M0', 'M1', 'M2', 'M3', 'M4'}
    end

    methods (Test)
        function testAStoredPlanLetsItsOilRunOff(tc, place)
            [Y, P, lube, res] = oilCase(tc, place);
            % five plans are from the time when an outlet might stand on the flange bolts. Clear of the bolts it
            % stands farther from where the oil gathers, which is so much [mm] too high there: a new
            % calculation lets their housings grow. The rear outlet of the M601E has no room at all
            old = struct('kept_ct7_9', 0.9, 'kept_ct7_9_plain', 0.9, 'kept_twd10b', 0.9, 'kept_m601e_thin', 1.7, 'kept_m601e', Inf);
            s = gbd.cad.oil.system(P, lube, struct('sump', true));
            tc.verifyEqual(fieldnames(s), {'short'});
            tc.verifyEqual(any(ismember({Y.findings.code}, {'window_none', 'window_small'})), isfield(old, place));
            if isfield(old, place)
                tc.verifyGreaterThan(s.short, 0);
                tc.verifyLessThanOrEqual(s.short, old.(place));
                P.layout.hardware(strcmp({P.layout.hardware.id}, 'joint_bolt')) = [];
                s = gbd.cad.oil.system(P, lube, struct('sump', true));       % the bolts are the only reason
            end
            tc.verifyEqual(s.short, 0);
            if ~isempty(res)
                tc.verifyEqual(gbd.cad.oil.sumpRoom(res), 0);
            end
        end

        function testAStoredResultLetsItsOilRunOff(tc, engine)
            % with its sized walls and with those of the drawing rules, which it has while its shafts are settled.
            % Two results from before the outlets kept clear of the flange bolts ask for 2 mm, until they are
            % calculated again
            most = 2 * ismember(engine, {'ct7_9', 'twd10b'});
            e = load(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'data', 'results', [engine '.mat']), 'e').e;
            res = gbd.calc.shared.oneDesign(gbd.results.unpack(e));
            tc.verifyLessThanOrEqual(gbd.cad.oil.sumpRoom(res), most);
            if isfield(res, 'detail')
                tc.verifyLessThanOrEqual(gbd.cad.oil.sumpRoom(rmfield(res, 'detail')), most);
            end
        end

        function testTheHousingGrowsByTheLeastStep(tc, narrow)
            % a housing made narrower than its gears ask for: one millimetre less than the growth is too little
            [~, ~, ~, res] = oilCase(tc, narrow{1});
            res.R.best.env.D_z = res.R.best.env.D_z - narrow{2};
            mm = gbd.cad.oil.sumpRoom(res);
            tc.assertGreaterThan(mm, 0);
            tc.verifyLessThanOrEqual(mm, narrow{2});
            tc.verifyEqual(mm, round(mm));
            tc.verifyEqual(shortWith(res, mm), 0);
            tc.verifyGreaterThan(shortWith(res, mm - 1), 0);
            tc.verifyEqual(gbd.cad.oil.sumpRoom(res, mm + 2), mm + 2);       % a growth it has is kept
        end

        function testTheGrowthHasALimit(tc)
            % where more than the limit would be needed nothing grows, and the finding says by how much it may
            [~, ~, ~, res] = oilCase(tc, 'M1');
            most = gbd.cad.oil.size('sump_growth');
            res.R.best.env.D_z = res.R.best.env.D_z - 40;
            tc.verifyEqual(gbd.cad.oil.sumpRoom(res), NaN);
            tc.verifyGreaterThan(shortWith(res, most), 0);
            P = gbd.cad.partPlan(res, struct('sweep', false, 'bearings', rmfield(gbd.maint.bearings(res), 'own')));
            f = gbd.cad.oil.system(P, gbd.cad.oil.supply(res)).findings;
            f = f(ismember({f.code}, {'window_none', 'window_small'}));
            tc.assertNotEmpty(f);
            tc.verifySubstring(f(1).msg_en, sprintf('by at most %g mm', most));
            tc.verifySubstring(f(1).msg_tr, sprintf('en çok %g mm', most));
        end

        function testSizedWallsMayAskForMore(tc)
            % a thick plate moves the outlet away from the end where the oil gathers: the sized housing grows on
            [~, ~, ~, res] = oilCase(tc, 'M1');
            res.R.best.env.D_z = res.R.best.env.D_z - 18;
            res.R.best.env.D_z = res.R.best.env.D_z + gbd.cad.oil.sumpRoom(res);
            tc.verifyEqual(gbd.cad.oil.sumpWider(res), 0);
            T = gbd.cad.plan.thickness();
            walls = [T.shell, T.rear, T.front, T.nose, T.tip, T.hub, 24, gbd.cad.rule('housing_flange_t'), ...
                gbd.cad.rule('rib_t_ratio') * T.front];
            y = gbd.calc.housingfea.withWalls(res, walls);
            mm = gbd.cad.oil.sumpWider(y);
            tc.assertGreaterThan(mm, 0);
            tc.verifyLessThanOrEqual(mm, gbd.cad.oil.size('sump_growth'));
            y.detail.wider = mm;
            tc.verifyEqual(gbd.cad.oil.sumpWider(y), mm);                    % asked again it is the same
            wide = gbd.cad.plan.widened(y);
            tc.verifyEqual(wide.R.best.env.D_z, res.R.best.env.D_z + mm);
            tc.verifyEqual(gbd.cad.plan.widened(wide), wide);                % and it counts once
            tc.verifyEqual(shortWith(y, 0), 0);                              % the part plan has it
            y.detail.wider = mm - 1;
            tc.verifyGreaterThan(shortWith(y, 0), 0);
            % a design opened again gets it back from its page, as part of the same design
            saved = struct('of', gbd.tools.cad.designMark(res), 'walls', table(walls.', 'VariableNames', {'after'}), 'wider', mm);
            back = gbd.tools.cad.withDetail(res, saved);
            tc.verifyEqual(back.detail.wider, mm);
            tc.verifyEqual(gbd.tools.cad.designMark(back), saved.of);
            back = gbd.tools.cad.withDetail(res, setfield(saved, 'wider', 0)); %#ok<SFLD>
            tc.verifyFalse(isfield(back.detail, 'wider'));
        end

        function testADesignHasItsGrowth(tc, code)
            % both without the least bores that the settling found, which only the first would have otherwise
            first = designCase(code);
            res = gbd.run(first.params, 'LeastBore', struct('arch', first.arch), 'Known', first.candidates);
            grown = gbd.run(first.params, 'LeastBore', struct('arch', first.arch, 'sump', 6), 'Known', first.candidates);
            tc.assertTrue(grown.ok, grown.message_en);
            tc.assertEqual(grown.arch, res.arch);
            [a, b] = deal(rows(res), rows(grown));
            tc.verifyFalse(isKey(a, 'ΔD_oil'));
            tc.verifyEqual(b('ΔD_oil'), 6);
            tc.verifyEqual(grown.R.sized.sump, 6);
            if isequal(res.R.best.key.ratio, grown.R.best.key.ratio) && isequal(res.R.best.env.a, grown.R.best.env.a)
                tc.verifyEqual(b('D_z') - a('D_z'), 6, 'AbsTol', 1e-9);
                more = b('m_housing') - a('m_housing');
                tc.verifyEqual(grown.R.best.mass.total - res.R.best.mass.total, ...
                    more + b('m_fasteners') - a('m_fasteners'), 'AbsTol', 1e-6);
                % the drawn parts change by the same. A wider housing may even be lighter: where a slot opens
                % between the shell and the sleeve round a ring gear, the metal that filled it is gone
                tc.verifyEqual(more, drawnHousing(grown) - drawnHousing(res), 'AbsTol', 0.05);
                tc.verifyLessThan(abs(more), 0.1 * a('m_housing'));
            end
            % the formula, its numbers and the reason in the calculation step
            e = entry(grown);
            tc.verifySubstring(e.formula_tex, '+ 30 + \Delta D_{oil}');
            tc.verifySubstring(strjoin(flat(e.guide_en.design), ' '), '+ 30 + ΔD_oil');
            tc.verifySubstring(strjoin(flat(e.guide_tr.design), ' '), '+ 30 + ΔD_oil');
            tc.verifySubstring(strjoin(flat(e.guide_en.method), ' '), 'ΔD_oil = 6 mm');
            tc.verifySubstring(strjoin(flat(e.guide_tr.method), ' '), 'ΔD_oil = 6 mm');
            % and among the sizes the app set itself
            tc.verifySubstring(strjoin(gbd.size.sentences(grown.R.sized, 'en'), ' '), 'The diameter of the housing grew by 6 mm.');
            tc.verifySubstring(strjoin(gbd.size.sentences(grown.R.sized, 'tr'), ' '), 'Gövdenin çapı 6 mm büyüdü.');
            L = gbd.size.list(grown);
            tc.verifyEqual(nnz(strcmp({L.group}, 'housing')), 1);
            L = gbd.size.list(res);
            tc.verifyFalse(any(strcmp({L.group}, 'housing')));
        end
    end
end

function mm = shortWith(res, grown)
% How much too high the oil stands with the housing wider by grown [mm].
res.R.best.env.D_z = res.R.best.env.D_z + grown;
P = gbd.cad.partPlan(res, struct('sweep', false, 'bearings', rmfield(gbd.maint.bearings(res), 'own')));
mm = gbd.cad.oil.system(P, gbd.cad.oil.supply(res), struct('sump', true)).short;
end

function m = drawnHousing(res)
% The mass of the housing in the part plan [kg].
P = gbd.cad.partPlan(res, struct('sweep', false, 'bearings', rmfield(gbd.maint.bearings(res), 'own')));
m = sum([P.parts(strcmp({P.parts.kind}, 'housing')).mass_kg]);
end

function V = rows(res)
% The values of the mass step by their names.
e = entry(res);
V = containers.Map(e.outputs.name, e.outputs.value);
end

function e = entry(res)
e = res.trace(strcmp({res.trace.id}, 'mass'));
end

function c = flat(x)
if ischar(x)
    x = {x};
end
c = cellstr(string(x));
end
