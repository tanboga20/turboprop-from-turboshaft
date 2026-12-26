classdef MassEstimateTest < matlab.unittest.TestCase
%MASSESTIMATETEST The estimated installed mass (gbd.arch.massEstimate), its library
%   data/gearbox_masses.csv and its texts (gbd.report.massText). The study's design is the
%   only run; the other cases change the inputs of its result.

    properties
        Study
    end

    methods (TestClassSetup)
        function runStudy(tc)
            tc.Study = designCase('M1', 'search');  % whose mass is that of the hand calculation
        end
    end

    methods (Test)
        function testStudyEstimate(tc)
            E = gbd.arch.massEstimate(tc.Study);
            tc.verifyEqual(E.core, gbd.arch.massOf(tc.Study.R.best), 'AbsTol', 1e-9);
            tc.verifyEqual(E.k, 109.720487 / 86.866580, 'AbsTol', 1e-6);
            tc.verifyEqual(E.installed, E.k * E.core, 'AbsTol', 1e-9);
            tc.verifyLessThanOrEqual(E.lo, E.installed);
            tc.verifyGreaterThanOrEqual(E.hi, E.installed);
            tc.verifyEqual(E.n_measured, 0);
            tc.verifyTrue(E.rough);
            % both gearboxes behind the factor are rated at full torque for the whole life
            tc.verifySubstring(E.note_tr, '86,87 kg');
            tc.verifySubstring(E.note_tr, 'bütün ömür tam torkta');
            tc.verifySubstring(E.note_en, 'full torque for the whole life');
            tc.verifySubstring(E.note_tr, 'çizilen parçaların kütlesidir');
            tc.verifySubstring(E.note_en, 'different tooth counts');
            tc.verifySubstring(E.note_en, 'has not been checked against a weighed gearbox');
            % what the box behind the factor leaves out
            verifySays(tc, E.note_tr, {'yağ', 'soğutucu', 'tank'});
            verifySays(tc, E.note_en, {'input', 'oil', 'cooler', 'tank'});
            % the relations take the rated power, also where a limit torque sizes the box
            verifySays(tc, E.note_en, {'rated', 'power', 'speed'});
            verifySays(tc, E.note_en, {'limit', 'torque', 'rated'});
            verifySays(tc, E.note_tr, {'anma', 'güç', 'devir'});
        end

        function testTheDifferenceIsExplained(tc)
            % why 109.72 kg and not 86.87 kg: the parts of both masses (data/mass_split.csv)
            % add up to them, the app's are those of its design, and the note gives each
            % part of the 23 kg; the card says what it means for the study's design. The app's
            % design there is that of its own search over every face width, with gears at full
            % torque for the whole life and planet bearings without tilt and clearance, as
            % those of the gearbox drawn in detail
            res = tc.Study;
            file = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'data', 'mass_split.csv');
            D = gbd.lib.readLibrary(file, {'detailed_kg', 'app_kg'});
            E = gbd.arch.massEstimate(res);
            row = E.anchors(E.calibrating, :);
            tc.verifyEqual(unique(D.gearbox), row.id);
            tc.verifyEqual([sum(D.detailed_kg), sum(D.app_kg)], [row.mass_kg, row.app_kg], 'AbsTol', 0.001);
            p = res.params;
            [p.mission_mode, p.planet_counts, p.face_width_ratio] = deal('continuous', [4 5], NaN);
            [p.planet_play_um, p.case_tilt_mrad, p.T_brg_C, p.cleanliness] = deal(0, 0, 40, 'extreme');
            same = gbd.run(p);
            M = gbd.cad.designMass(same, gbd.cad.partPlan(same));
            bolts = M.groups(strcmp({M.groups.id}, 'fasteners')).drawn;
            tc.verifyEqual(D.app_kg(D.part == ["parts"; "accessory"; "hardware"])', ...
                [M.drawn - bolts, 0, bolts], 'AbsTol', 1e-5);
            more = D.detailed_kg - D.app_kg;                    % 2.94, 10.09 and 9.83 kg
            tc.verifyEqual(more', [2.94 10.09 9.83], 'AbsTol', 0.01);
            for lang = {'tr', 'en'}
                M = gbd.report.massText(res, lang{1});
                for x = [more; row.mass_kg - row.app_kg]'
                    tc.verifySubstring(M.note, [gbd.ui.fmt(x, lang{1}, 'Decimals', 1) ' kg'], lang{1});
                end
                E = gbd.arch.massEstimate(res);
                tc.verifySubstring(M.short, [gbd.ui.fmt(E.installed - E.core, lang{1}, 'Decimals', 0) ' kg'], lang{1});
                tc.verifyLessThan(strlength(M.short), 200);
            end
            % both reasons are said on the card too
            tc.verifySubstring(M.short, 'does not draw');
            tc.verifySubstring(M.short, 'drawn in detail');
        end

        function testAnotherEngineDoesNotTakeTheFactor(tc)
            % the example's difference is told, its factor not used; the published mass of
            % the engine's own family stands beside the calculated one, above or below it
            res = tc.Study;
            res.params.engine_id = 't56_a1';
            for lang = {'tr', 'en'}
                M = gbd.report.massText(res, lang{1});
                tc.verifySubstring(M.short, gbd.ui.fmt(254.9, lang{1}, 'Decimals', 1), lang{1});
                tc.verifySubstring(M.note, gbd.ui.str('mass_note_ranked', lang{1}), lang{1});
                tc.verifySubstring(M.note, [gbd.ui.fmt(22.9, lang{1}, 'Decimals', 1) ' kg'], lang{1});
                tc.verifyFalse(contains(M.note, gbd.ui.fmt(1.263, lang{1}, 'Decimals', 3)), lang{1});
            end
        end

        function testRelationsByHand(tc)
            % 895 kW = 1200.214 hp, 22000/1700 rpm, 3708.0 lb ft: 245.35, 135.29 and
            % 162.4 lb by hand calculation
            m = gbd.arch.massEstimate(tc.Study).methods;
            tc.verifyEqual({m.id}, {'wate2', 'nnep', 'afdd00'});
            tc.verifyEqual([m.value] / 0.45359237, [245.4 135.3 162.4], 'RelTol', 2e-3);
            tc.verifyEqual([m.in_range], [true true false]);
        end

        function testRelationOutsideItsRangeIsMarked(tc)
            % below 1,000 hp no relation applies: the values stay visible, the band does not
            % use them and the text says that there is none
            res = tc.Study;
            res.params.P_rated_kW = 400;
            E = gbd.arch.massEstimate(res);
            tc.verifyFalse(any([E.methods.in_range]));
            tc.verifyTrue(all(isfinite([E.methods.value])));
            tc.verifySubstring(E.methods(1).state_en, 'not within 1,000–2,500 hp');
            tc.verifyEqual([E.lo E.hi], [E.installed E.installed]);
            verifySays(tc, E.note_en, {'none', 'range', 'input'});
            verifySays(tc, gbd.report.massText(res, 'en').row{2}, {round(E.installed), 'kg', 'none', 'range'});
            % a result without the speeds
            res.params = rmfield(res.params, 'n_prop_rpm');
            E = gbd.arch.massEstimate(res);
            tc.verifyTrue(all(isnan([E.methods.value])));
            tc.verifySubstring(gbd.report.massText(res, 'tr').methods{1}, 'hesaplanamadı');
        end

        function testEveryRowHasASource(tc)
            A = gbd.arch.massEstimate([]).anchors;
            tc.verifyGreaterThanOrEqual(height(A), 3);
            tc.verifyTrue(all(ismember(A.kind, ["measured", "published", "derived", "bound", "design"])));
            tc.verifyTrue(all(hasOpenSource(A.source_en, A.source_url, A.read_date)));
            tc.verifyTrue(all(A.source_url(A.kind ~= "design") ~= ""), 'only a design of the app has no page');
            for c = ["id", "name", "includes", "use", "source"]
                names = [c + "_tr", c + "_en"];
                if c == "id"
                    names = c;
                end
                for v = names
                    tc.verifyTrue(all(strlength(strtrim(A.(v))) > 0 & ~ismissing(A.(v))), char(v));
                end
            end
            tc.verifyNumElements(unique(A.id), height(A));
            tc.verifyTrue(all(A.mass_kg > 0));
            % the torque belongs to the power and the propeller speed
            tc.verifyEqual(A.T_out_Nm, A.P_kW * 1000 ./ (A.n_out * pi / 30), 'RelTol', 1e-3);
            m = gbd.arch.massEstimate(tc.Study).methods;
            tc.verifyTrue(all(startsWith({m.source_url}, 'https://')));
        end

        function testBoundIsNeverAnAnchor(tc)
            % only a measured gearbox or a design with the app's mass beside it gives the
            % factor; a derived mass or a bound never does and never carries that mass
            E = gbd.arch.massEstimate(tc.Study);
            weak = ismember(E.anchors.kind, ["bound", "derived"]);
            tc.verifyTrue(any(weak));
            tc.verifyFalse(any(E.calibrating & weak));
            tc.verifyTrue(all(isnan(E.anchors.app_kg(weak))));
            tc.verifyEqual(E.anchors.id(E.calibrating), "study_rgb");
        end

        function testRankingUnchanged(tc)
            % the selected design and its mass do not know the estimate; the mass entry has
            % no check
            res = tc.Study;
            gbd.arch.massEstimate(res);
            tc.verifyTrue(isequaln(res, designCase('M1', 'search')));
            tc.verifyEqual(res.candidates(strcmp({res.candidates.code}, 'M1')).mass, gbd.arch.massOf(res.R.best));
            e = entryOf(res.trace, 'mass');
            tc.verifyEmpty(e.checks);
            tc.verifyEqual(valueOf(e.outputs, 'm_total'), res.R.best.mass.total);
            tc.verifyFalse(contains(gbd.report.summaryText(res, 'en'), gbd.ui.str('mass_label_rough', 'en')));
        end

        function testNoDesign(tc)
            tc.verifyTrue(isnan(gbd.arch.massEstimate([]).installed));
            tc.verifyEmpty(gbd.report.massText([], 'tr'));
            res = tc.Study;
            res.ok = false;
            res.R = [];
            tc.verifyEmpty(gbd.report.massText(res, 'en'));
        end

        function testTextsHoldNoSourceSymbols(tc)
            for lang = {'tr', 'en'}
                M = gbd.report.massText(tc.Study, lang{1});
                tc.verifyEmpty(notationLeaks(strjoin([M.row, {M.short, M.note}, M.methods, M.anchors], newline)), lang{1});
            end
            tc.verifySubstring(M.anchors{2}, '170.5 kg (upper bound)');
            tc.verifySubstring(M.anchors{3}, '57–72 kg (derived)');
        end
    end
end
