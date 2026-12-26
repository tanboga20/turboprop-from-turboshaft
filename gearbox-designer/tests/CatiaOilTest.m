classdef CatiaOilTest < matlab.unittest.TestCase
    %CATIAOILTEST A gearbox with its oil system built by a running CATIA V5: the round bars and holes
    %   at any slant, the bent tubes, the liners and the product of the oil system. CATIA is never
    %   started: open it first, without a document. While it is closed or does not answer, every
    %   test is incomplete, none fails. No other script may drive CATIA at the same time.

    methods (TestClassSetup)
        function catiaAnswers(tc)
            c = gbd.cad.probe();
            tc.assumeEqual(c.state, 'connected', [c.msg_en ' ' c.action_en]);
        end
    end

    methods (Test)
        function testDrilledPartsBuildAndCompare(tc)
            % one part of every kind the oil system drills or brings, of the design of the study.
            % Its manifold is not among them: on 22 December 2026 Windows Defender took that script,
            % a long list of numbers, for a disguised one (Trojan:Script/ObfusScript.A!ml) and removed
            % it before it ran. The test below builds the manifold of another design
            ids = {'housing_rear', 'housing_mid', 'housing_front', 'liner_pinion_front', 'liner_prop_out', ...
                'spacer_prop', 'pinion', 'carrier', 'coupling', 'planet_pin', 'oil_tube_a', 'oil_jet_a', ...
                'oil_bore_ring', 'oil_coupling_ring', 'oil_pump'};
            P = gbd.cad.partPlan(designCase('M1'), struct('lube', true));
            sleeve = {P.parts(strcmp({P.parts.kind}, 'sleeve')).id};
            ids = [ids(ismember(ids, {P.parts.id})), sleeve];
            tc.assertGreaterThanOrEqual(numel(ids), 15);
            tc.buildAndCompare(gbd.cad.partPlan(designCase('M1'), struct('lube', true, 'include', {ids})));
        end

        function testWholeGearboxWithItsOilSystem(tc)
            % every part of an M4 with its oil system, that system as a product of its own and the
            % assembly that takes it; nothing runs into anything by CATIA's own check
            R = tc.buildAndCompare(gbd.cad.partPlan(designCase('M4'), struct('lube', true)));
            tc.verifyEqual({R.products.id}, {'assembly_oil', 'assembly', 'assembly_exploded', 'assembly_motion'});
            tc.verifyEqual(R.tree.state, 'pass');
        end
    end

    methods (Access = private)
        function R = buildAndCompare(tc, P)
            % Every part and product of a plan built by a job of its own and measured by CATIA
            % against the plan (gbd.cad.compare, compareProduct).
            f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            J = gbd.cad.writeJob(P, fullfile(f.Folder, 'Çıktı'));
            clear = onCleanup(@() gbd.cad.clearStage(J));
            R = gbd.cad.runJob(J);
            tc.assertEqual(R.stopped, '', R.reason_en);
            for k = 1:numel(P.parts)
                [c, r] = deal(R.compare.parts(k), R.report.rows(k));
                tc.log(1, sprintf('%s: %s, %.1f s, volume %+.1e', r.id, r.state, r.seconds, c.volume_rel));
                tc.verifyEqual(r.state, 'done', [r.id ': ' r.reason_en]);
            end
            for C = R.products
                r = R.report.rows(strcmp({R.report.rows.id}, C.id));
                tc.log(1, sprintf('%s: %s, %.1f s, %s', C.id, C.state, r.seconds, C.text_en));
                tc.verifyEqual(r.state, 'done', [C.id ': ' r.reason_en]);
            end
            tc.verifyEqual(R.compare.summary.created, R.compare.summary.planned);
        end
    end
end
