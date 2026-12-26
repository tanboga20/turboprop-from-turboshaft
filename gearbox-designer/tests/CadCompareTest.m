classdef CadCompareTest < matlab.unittest.TestCase
    %CADCOMPARETEST The comparison of what CATIA has built with the part plan
    %   (gbd.cad.readback, compare, compareTree, partBox), without CATIA.
    %
    %   The plan is one spur gear made by the part builders (oneSpurGearPlan), its stored form
    %   tests/fixtures/cad/plan_one_spur_gear.json what jsonencode makes of it. The reports
    %   rb_*.csv beside it are written by hand in the form the scripts write, none comes from
    %   a run of CATIA; their volumes are those of the plan with a chosen difference, their
    %   bounding box comes from a separate calculation of the tooth flanks.

    properties (Constant)
        BOX = '-46.114071 -46.125 0 46.114071 46.036245 40'       % of the stored reports
    end

    properties (TestParameter)
        % the plan as made, and as read back from its file
        plan = struct('made', @oneSpurGearPlan, 'readBack', @storedPlan)
    end

    methods (Test)

        % ---- the stored files
        function testStoredPlanIsWhatTheBuildersMake(tc)
            [P, Q] = deal(oneSpurGearPlan().parts, storedPlan().parts);
            for f = {'id', 'file', 'partNo', 'material', 'fill', 'kind'}
                tc.verifyEqual(Q.(f{1}), P.(f{1}), f{1});
            end
            tc.verifyEqual([Q.volume_mm3, Q.mass_kg], [P.volume_mm3, P.mass_kg], 'RelTol', 1e-9);
            for f = {'name', 'type', 'body', 'count'}
                tc.verifyEqual({Q.features.(f{1})}, {P.features.(f{1})}, f{1});
            end
            tc.verifyEqual([{Q.refs.name}; {Q.refs.type}], [{P.refs.name}; {P.refs.type}]);
        end

        function testReadsEveryRow(tc)
            RB = gbd.cad.readback(fixture('rb_complete'));
            tc.verifyEqual({RB.part, RB.partNumber}, {'RGB-01-001', 'RGB-01-001'});
            tc.verifyEqual({RB.features.name}, {'Blank', 'Space', 'Teeth'});
            tc.verifyEqual({RB.features.type}, {'Shaft', 'Pocket', 'CircPattern'});
            tc.verifyEqual([RB.features.count], [1 1 39]);
            tc.verifyEqual({RB.features.body}, {'PartBody', 'PartBody', 'PartBody'});
            tc.verifyEqual({RB.refs.name; RB.refs.type}, {'AXIS_Z', 'REF_A'; 'line', 'plane'});
            tc.verifyEqual({RB.bodies.name, RB.bodies.count}, {'PartBody', 3});
            tc.verifyEqual([RB.volume_mm3, RB.spa_mass_kg, RB.closed, RB.seconds], [161150.2 0.1611502 1 12.4]);
            tc.verifyEqual(RB.material, struct('name', 'Pyrowear 53', 'values', [7850 206e9 0.3 1.182e-5 965e6]));
            tc.verifyEqual(RB.catia_mass_kg, 1.26502907);
            tc.verifyEqual(RB.saved, struct('path', 'CAD\RGB-01-001.CATPart', 'flag', 1));
            tc.verifyTrue(RB.complete && RB.numberFormatOk);
            tc.verifyEmpty(RB.errors);
            % a message may hold the separator
            RB = gbd.cad.readback(fixture('rb_error'));
            tc.verifyEqual(RB.errors, struct('step', 'SpaceSolid', 'code', '-2147467259', ...
                'text', 'Method ''AddNewCloseSurface'' failed; no solid'));
            tc.verifyFalse(RB.complete);
            tc.verifyTrue(isnan(RB.volume_mm3) && isnan(RB.saved.flag) && isnan(RB.closed));
            % an empty file is a report that was never begun
            RB = gbd.cad.readback(written(tc, ''));
            tc.verifyFalse(RB.complete);
            tc.verifyEmpty(RB.features);
            tc.verifyError(@() gbd.cad.readback(fullfile(tempdir, 'no_such_report.csv')), 'gbd:cad:readback');
        end

        function testNumbersArePlainOrRefused(tc)
            % a comma is no decimal sign and no thousands separator
            RB = gbd.cad.readback(fixture('rb_comma'));
            tc.verifyTrue(isnan(RB.volume_mm3));
            tc.verifyFalse(RB.numberFormatOk);
            tc.verifyEqual(RB.bad, struct('item', 'volume', 'name', 'PartBody', 'text', '161150,2'));
            for s = {'1.5E+05', '-3', '0.25', '.5', '7.'; 150000, -3, 0.25, 0.5, 7}
                RB = gbd.cad.readback(written(tc, ['p;volume;;;' s{1}]));
                tc.verifyEqual(RB.volume_mm3, s{2}, s{1});
            end
            for s = {'', '1.234,5', '1,234.5', '1 234', 'NaN', '12mm'}
                RB = gbd.cad.readback(written(tc, ['p;volume;;;' s{1}]));
                tc.verifyTrue(isnan(RB.volume_mm3) && ~RB.numberFormatOk, s{1});
            end
        end

        function testOnlyTheLastRunOfAReportCounts(tc)
            lines = linesOf('rb_complete');
            half = linesOf('rb_half');
            RB = gbd.cad.readback(written(tc, [lines, half(2:end)]));
            tc.verifyFalse(RB.complete, 'whole, then cut off');
            RB = gbd.cad.readback(written(tc, [half, lines(2:end)]));
            tc.verifyTrue(RB.complete);
            tc.verifyNumElements(RB.features, 3);
        end

        % ---- the comparison
        function testCompleteReportPasses(tc, plan)
            P = plan();
            C = compared(tc, P, 'rb_complete');
            c = C.parts;
            tc.verifyEqual({c.id, c.state}, {'sun', 'pass'});
            tc.verifyEmpty(c.missing);
            tc.verifyEmpty(c.extra);
            tc.verifyEqual({c.rows.id}, {'report', 'number', 'features', 'count_Teeth', 'refs', 'volume', 'mass', ...
                'material', 'catia_mass', 'bbox', 'saved', 'closed'});
            tc.verifyEqual(unique({c.rows.state}), {'pass'});
            tc.verifyEqual(c.volume_rel, 161150.2 / P.parts.volume_mm3 - 1, 'AbsTol', 1e-12);
            tc.verifyLessThanOrEqual(abs(c.volume_rel), gbd.cad.rule('volume_tol_teeth'));
            tc.verifyEqual(c.mass_cad_kg, 161150.2 * 7.85e-6, 'RelTol', 1e-12);
            r = rowOf(c, 'count_Teeth');
            tc.verifyEqual([r.value, r.limit], [39 39]);
            tc.verifyEqual({C.summary.text_tr, C.summary.text_en, C.summary.state}, ...
                {'planlanan = oluşan: 5/5', 'planned = created: 5/5', 'pass'});
            tc.verifyEqual([c.planned, c.created], [5 5]);
            r = rowOf(c, 'bbox');
            tc.verifyEqual(r.value, [92.228142 92.161245 40], 'AbsTol', 1e-9);
            tc.verifyEqual(r.limit, r.value, 'AbsTol', 1e-5);
        end

        function testMissingFeatureIsAFinding(tc, plan)
            C = compared(tc, plan(), 'rb_missing_feature');
            tc.verifyEqual({C.parts.state, C.parts.missing}, {'finding', {'Teeth'}});
            r = rowOf(C.parts, 'features');
            tc.verifyEqual({r.state, r.value, r.limit}, {'finding', 2, 3});
            tc.verifySubstring(r.reason_tr, 'Teeth');
            tc.verifySubstring(r.reason_en, 'Teeth');
            % what was not created has no number of instances
            tc.verifyEqual(rowOf(C.parts, 'count_Teeth').state, 'not_evaluated');
            tc.verifyEqual([C.summary.created, C.summary.planned], [4 5]);
        end

        function testMissingReferenceIsAFinding(tc, plan)
            C = compared(tc, plan(), 'rb_missing_ref');
            tc.verifyEqual({C.parts.state, C.parts.missing}, {'finding', {'REF_A'}});
            r = rowOf(C.parts, 'refs');
            tc.verifyEqual({r.state, r.value, r.limit}, {'finding', 1, 2});
            tc.verifySubstring(r.reason_tr, 'REF_A');
            tc.verifySubstring(r.reason_tr, 'Montaj kısıtı');
            tc.verifySubstring(r.reason_en, 'assembly constraint');
            tc.verifyEqual(C.summary.text_tr, 'planlanan = oluşan: 4/5');
        end

        function testExtraFeatureIsAFinding(tc, plan)
            C = compared(tc, plan(), 'rb_extra_feature');
            tc.verifyEqual({C.parts.state, C.parts.missing, C.parts.extra}, {'finding', cell(1, 0), {'Pocket.2'}});
            tc.verifySubstring(rowOf(C.parts, 'features').reason_tr, 'Pocket.2');
            % the same name twice, and a reference that is not planned
            C = compared(tc, plan(), 'rb_complete', 'feature;Blank;Shaft;1', ...
                {'feature;Blank;Shaft;1', 'feature;Blank;Shaft;1'}, 'body;PartBody;;3', 'body;PartBody;;4', ...
                'ref;REF_A;plane;1', {'ref;REF_A;plane;1', 'ref;REF_B;plane;1'});
            tc.verifyEqual(C.parts.extra, {'Blank', 'REF_B'});
            tc.verifyEqual({rowOf(C.parts, 'features').state, rowOf(C.parts, 'refs').state}, {'finding', 'finding'});
        end

        function testOtherTypeIsAFinding(tc, plan)
            C = compared(tc, plan(), 'rb_complete', 'feature;Space;Pocket;1', 'feature;Space;Pad;1');
            r = rowOf(C.parts, 'features');
            tc.verifyEqual({r.state, r.value}, {'finding', 2});
            for word = {'Space', 'Pad', 'Pocket'}
                tc.verifySubstring(r.reason_tr, word{1});
            end
            C = compared(tc, plan(), 'rb_complete', 'ref;REF_A;plane;1', 'ref;REF_A;line;1');
            r = rowOf(C.parts, 'refs');
            tc.verifyEqual({r.state, r.value, C.parts.state}, {'finding', 1, 'finding'});
            tc.verifySubstring(r.reason_tr, 'Montaj kısıtı');
            tc.verifyEqual(C.summary.created, 4);
        end

        function testBodyOfAFeature(tc)
            % a helical gear: its teeth are a body of their own, taken away from the part
            G = struct('z', 31, 'mn', 2, 'alpha_n', 20, 'b', 40, 'beta', 15, 'hand', 'right');
            P = oneSpurGearPlan();
            P.parts = gbd.cad.part.gear('pinion', G, struct('bore', 30));
            P = gbd.cad.numbering(P, [], 'RGB');
            rows = {'feature;Blank;Shaft;1', 'feature;Teeth;Remove;1', 'feature;SpaceSolid;CloseSurface;1', ...
                'feature;SpacePattern;CircPattern;31', 'body;PartBody;;2', 'body;Tool;;2'};
            now = {'volume;PartBody;;161150.2', sprintf('volume;PartBody;;%.10g', P.parts.volume_mm3), ...
                ['bbox;PartBody;;' tc.BOX], ['bbox;PartBody;;' sprintf('%.10g ', gbd.cad.partBox(P.parts))], ...
                'catia_mass;PartBody;;1.26502907', sprintf('catia_mass;PartBody;;%.10g', P.parts.mass_kg)};
            spur = {'feature;Blank;Shaft;1', 'feature;Space;Pocket;1', 'feature;Teeth;CircPattern;39', 'body;PartBody;;3'};
            C = compared(tc, P, 'rb_complete', spur{2}, {}, spur{3}, {}, spur{4}, {}, spur{1}, rows, now{:});
            tc.verifyEqual(C.parts.state, 'pass');
            tc.verifyEqual(rowOf(C.parts, 'count_SpacePattern').value, 31);
            rows{5} = 'body;PartBody;;3';
            rows{6} = 'body;Tool;;1';
            C = compared(tc, P, 'rb_complete', spur{2}, {}, spur{3}, {}, spur{4}, {}, spur{1}, rows, now{:});
            r = rowOf(C.parts, 'features');
            tc.verifyEqual(r.state, 'finding');
            tc.verifySubstring(r.reason_en, 'SpaceSolid: in the body PartBody, planned Tool');
            % body rows that do not add up leave the bodies unknown
            C = compared(tc, oneSpurGearPlan(), 'rb_complete', spur{4}, 'body;PartBody;;2');
            r = rowOf(C.parts, 'features');
            tc.verifyEqual({r.state, C.parts.state}, {'not_evaluated', 'not_evaluated'});
            tc.verifyNotEmpty(r.reason_tr);
        end

        function testPatternCountMismatch(tc, plan)
            C = compared(tc, plan(), 'rb_pattern');
            r = rowOf(C.parts, 'count_Teeth');
            tc.verifyEqual({r.state, r.value, r.limit}, {'finding', 38, 39});
            tc.verifySubstring(r.reason_tr, '38');
            tc.verifyEqual(C.parts.state, 'finding');
            tc.verifyEqual(rowOf(C.parts, 'features').state, 'pass');
            tc.verifyEqual(C.summary.created, 4, 'a pattern one short is not as planned');
        end

        function testChangeOfVolumeByEachOperation(tc)
            % the parts of the part editor: a row for every feature of the main body, a finding
            % for a cut that is too shallow, not evaluated where the report has no measurement
            P = cadEditedPlan();
            p = P.parts(1);
            of = @(varargin) gbd.cad.compare(setfield(P, 'parts', p), ...
                jobWith(tc, p.file, cadPartReport(p, varargin))).parts; %#ok<SFLD>
            c = of();
            ids = strcat('change_', {p.features.name});
            tc.verifyEqual({c.state, nnz(ismember({c.rows.id}, ids))}, {'pass', numel(ids)});
            tc.verifyEqual(rowOf(c, 'change_Keyway_13').limit, p.features(2).args.dV_mm3);
            c = of('(change;Keyway_13;;).*', sprintf('$1%.10g', 0.9 * p.features(2).args.dV_mm3));
            tc.verifyEqual(states(c, ids(1:3)), {'pass', 'finding', 'pass'});
            tc.verifySubstring(rowOf(c, 'change_Keyway_13').reason_tr, '10');
            c = of('.*change;Keyway_13;.*', 'x;x;;;');
            tc.verifyEqual(states(c, ids(1:3)), {'pass', 'not_evaluated', 'pass'});
            tc.verifyNotEmpty(rowOf(c, 'change_Keyway_13').reason_en);
        end

        function testVolumeOutsideTolerance(tc, plan)
            C = compared(tc, plan(), 'rb_volume_off');            % 0.6 % too small
            tc.verifyEqual(C.parts.volume_rel, -0.006, 'AbsTol', 1e-6);
            tc.verifyEqual({rowOf(C.parts, 'volume').state, rowOf(C.parts, 'mass').state}, {'finding', 'finding'});
            tc.verifyEqual(C.parts.state, 'finding');
            tc.verifySubstring(rowOf(C.parts, 'volume').reason_tr, '%0,02');
            C = compared(tc, plan(), 'rb_volume_within');         % 0.01 %
            tc.verifyEqual(C.parts.volume_rel, -0.0001, 'AbsTol', 1e-6);
            tc.verifyEqual(C.parts.state, 'pass');
            % a part without teeth has the narrow tolerance of 0.001 %
            P = plan();
            P.parts.gear = [];
            C = compared(tc, P, 'rb_volume_within');
            tc.verifyEqual(rowOf(C.parts, 'volume').state, 'finding');
        end

        function testVolumeThatIsNotKnown(tc, plan)
            C = compared(tc, plan(), 'rb_complete', 'volume;PartBody;;161150.2', {});
            tc.verifyEqual(states(C.parts, {'volume', 'mass', 'features', 'refs'}), ...
                {'not_evaluated', 'not_evaluated', 'pass', 'pass'});
            tc.verifyEqual(C.parts.state, 'not_evaluated');
            tc.verifyTrue(isnan(C.parts.volume_rel) && isnan(C.parts.mass_cad_kg));
            % a plan without a volume or a mass, NaN as made and [] from the file
            for none = {NaN, []}
                P = plan();
                [P.parts.volume_mm3, P.parts.mass_kg] = deal(none{1});
                C = compared(tc, P, 'rb_complete');
                tc.verifyEqual(states(C.parts, {'volume', 'mass'}), {'not_evaluated', 'not_evaluated'});
                tc.verifyEqual(C.parts.mass_cad_kg, 161150.2 * 7.85e-6, 'RelTol', 1e-12);
            end
            P = plan();
            P.parts.material = 'unobtainium';
            C = compared(tc, P, 'rb_complete');
            tc.verifyEqual(states(C.parts, {'volume', 'mass'}), {'pass', 'not_evaluated'});
        end

        function testBoundingBox(tc, plan)
            row = ['bbox;PartBody;;' tc.BOX];
            % 0.005 mm off passes, 0.02 mm does not, and the row says on which side
            C = compared(tc, plan(), 'rb_complete', row, strrep(row, '46.036245', '46.041'));
            tc.verifyEqual(C.parts.state, 'pass');
            C = compared(tc, plan(), 'rb_complete', row, strrep(row, '-46.125', '-46.105'));
            r = rowOf(C.parts, 'bbox');
            tc.verifyEqual({r.state, C.parts.state}, {'finding', 'finding'});
            tc.verifySubstring(r.reason_tr, 'En büyük fark 0,02 mm, −y tarafında');
            % a part of the right size in the wrong place
            C = compared(tc, plan(), 'rb_complete', row, strrep(strrep(row, ' 40', ' 41'), ' 0 ', ' 1 '));
            r = rowOf(C.parts, 'bbox');
            tc.verifyEqual(r.value(3), 40);
            tc.verifyEqual(r.state, 'finding');
            % no row, a comma, five numbers, and a plan that gives no box
            for bad = {{}, strrep(row, '46.036245', '46,036245'), strrep(row, ' 40', '')}
                C = compared(tc, plan(), 'rb_complete', row, bad{1});
                r = rowOf(C.parts, 'bbox');
                tc.verifyEqual({r.state, C.parts.state}, {'not_evaluated', 'not_evaluated'});
                tc.verifyNotEmpty(r.reason_en);
            end
            P = plan();
            P.parts.features(1).args = [];
            C = compared(tc, P, 'rb_complete');
            tc.verifyEqual(rowOf(C.parts, 'bbox').state, 'not_evaluated');
        end

        function testNoReportIsNotEvaluatedNeverPassed(tc, plan)
            for folder = {newFolder(tc), fullfile(tempdir, 'no_such_job')}
                C = gbd.cad.compare(plan(), folder{1});
                tc.verifyEqual({C.parts.state, C.summary.state}, {'not_evaluated', 'not_evaluated'});
                tc.verifyFalse(any(strcmp({C.parts.rows.state}, 'pass')));
                tc.verifySubstring(C.parts.rows(1).reason_tr, 'Betik çalışmadı');
                tc.verifyEmpty(C.parts.missing);
                tc.verifyEqual(C.summary.text_tr, 'planlanan = oluşan: 0/5, 1 parça değerlendirilemedi');
            end
        end

        function testHalfWrittenReportNotEvaluated(tc, plan)
            C = compared(tc, plan(), 'rb_half');
            tc.verifyEqual(C.parts.state, 'not_evaluated');
            tc.verifyEqual({C.parts.rows.id}, {'report'});
            tc.verifySubstring(C.parts.rows.reason_tr, 'yarıda kaldı');
            tc.verifyEqual(C.summary.created, 0);
            % cut off in the middle of a line, and nothing written yet
            C = gbd.cad.compare(plan(), jobWith(tc, 'RGB-01-001', extractBefore(fileread(fixture('rb_complete')), 'end;')));
            tc.verifyEqual(C.parts.state, 'not_evaluated');
            C = gbd.cad.compare(plan(), jobWith(tc, 'RGB-01-001', ''));
            tc.verifyEqual(C.parts.state, 'not_evaluated');
        end

        function testScriptErrorNamesTheStep(tc, plan)
            C = compared(tc, plan(), 'rb_error');
            tc.verifyEqual(C.parts.state, 'finding');
            tc.verifyEqual(states(C.parts, {'report', 'error_1'}), {'not_evaluated', 'finding'});
            r = rowOf(C.parts, 'error_1');
            for word = {'SpaceSolid', '-2147467259', 'no solid'}
                tc.verifySubstring(r.reason_tr, word{1});
                tc.verifySubstring(r.reason_en, word{1});
            end
            % an error in a report that goes on to its end
            C = compared(tc, plan(), 'rb_complete', 'saved;CAD\RGB-01-001.CATPart;;1', ...
                {'saved;CAD\RGB-01-001.CATPart;;0', 'error;SaveAs;58;'}, 'closed;;;1', 'closed;;;0');
            tc.verifyEqual(states(C.parts, {'report', 'error_1', 'features', 'saved', 'closed'}), ...
                {'pass', 'finding', 'pass', 'finding', 'finding'});
            tc.verifySubstring(rowOf(C.parts, 'saved').reason_tr, 'CAD\RGB-01-001.CATPart');
            tc.verifySubstring(rowOf(C.parts, 'closed').reason_tr, 'açık duruyor');
        end

        function testDecimalCommaRefused(tc, plan)
            C = compared(tc, plan(), 'rb_comma');
            for id = {'volume', 'mass', 'report'}
                r = rowOf(C.parts, id{1});
                tc.verifyEqual(r.state, 'not_evaluated', id{1});
                tc.verifySubstring(r.reason_tr, 'sayı biçimi');
                tc.verifySubstring(r.reason_tr, '161150,2');
            end
            tc.verifyEqual(C.parts.state, 'not_evaluated');
            % also where the number is not one of the compared
            C = compared(tc, plan(), 'rb_complete', 'spa_mass;PartBody;;0.1611502', 'spa_mass;PartBody;;0,1611502');
            tc.verifyEqual({C.parts.state, rowOf(C.parts, 'report').state}, {'not_evaluated', 'not_evaluated'});
            % and in the number of instances
            C = compared(tc, plan(), 'rb_complete', 'feature;Teeth;CircPattern;39', 'feature;Teeth;CircPattern;39,0');
            tc.verifyEqual(rowOf(C.parts, 'count_Teeth').state, 'not_evaluated');
            tc.verifyEqual(C.summary.created, 4);
        end

        function testLeftOpenIsNotAFinding(tc, plan)
            C = compared(tc, plan(), 'rb_not_closed');
            r = rowOf(C.parts, 'closed');
            tc.verifyEqual({r.state, C.parts.state}, {'pass', 'pass'});
            tc.verifySubstring(r.reason_tr, 'açık bırakıldı');
            % closed without being saved, and rows that are not there
            C = compared(tc, plan(), 'rb_complete', 'saved;CAD\RGB-01-001.CATPart;;1', 'saved;CAD\RGB-01-001.CATPart;;0');
            tc.verifyEqual(states(C.parts, {'saved', 'closed'}), {'finding', 'finding'});
            C = compared(tc, plan(), 'rb_complete', 'saved;CAD\RGB-01-001.CATPart;;1', {});
            tc.verifyEqual(states(C.parts, {'saved', 'closed'}), {'not_evaluated', 'not_evaluated'});
            C = compared(tc, plan(), 'rb_complete', 'closed;;;1', {});
            tc.verifyEqual(states(C.parts, {'saved', 'closed'}), {'pass', 'not_evaluated'});
        end

        function testPartNumberInTheDocument(tc, plan)
            row = 'part_number;RGB-01-001;;1';
            C = compared(tc, plan(), 'rb_complete', row, 'part_number;RGB-01-01;;1');
            tc.verifyEqual({rowOf(C.parts, 'number').state, C.parts.state}, {'finding', 'finding'});
            tc.verifySubstring(rowOf(C.parts, 'number').reason_tr, 'RGB-01-01, planlanan RGB-01-001');
            C = compared(tc, plan(), 'rb_complete', row, {});
            tc.verifyEqual(C.parts.state, 'not_evaluated');
            P = plan();
            P.parts.partNo = 'Dişli-01-001';
            C = compared(tc, P, 'rb_complete', row, 'part_number;Di?li-01-001;;1');
            tc.verifyEqual(C.parts.state, 'pass');
        end

        function testReportOfAnotherPart(tc, plan)
            text = strrep(fileread(fixture('rb_complete')), 'RGB-01-001;', 'RGB-01-002;');
            C = gbd.cad.compare(plan(), jobWith(tc, 'RGB-01-001', text));
            tc.verifyEqual({C.parts.state, C.parts.rows.id}, {'not_evaluated', 'report'});
            tc.verifySubstring(C.parts.rows.reason_en, 'RGB-01-002');
        end

        function testReportHeldByAnotherProgram(tc)
            folder = jobWith(tc, 'RGB-01-001', fileread(fixture('rb_complete')));
            held = System.IO.File.Open(fullfile(folder, 'GeriOkuma', 'RGB-01-001.csv'), ...
                System.IO.FileMode.Open, System.IO.FileAccess.Read, System.IO.FileShare.None);
            closer = onCleanup(@() held.Close());
            C = gbd.cad.compare(oneSpurGearPlan(), folder);
            tc.verifyEqual(C.parts.state, 'not_evaluated');
            tc.verifySubstring(C.parts.rows.reason_en, 'another program');
        end

        function testCountsPlannedEqualsCreated(tc)
            % two parts, the second with a missing feature; the plan as made, through a file,
            % and with parts of unequal fields, which jsondecode gives back as cells
            P = oneSpurGearPlan();
            P.parts = [P.parts, P.parts];
            P.parts(2).id = 'pinion';
            P = gbd.cad.numbering(P, [], 'RGB');
            text = fileread(fixture('rb_missing_feature'));
            folder = jobWith(tc, 'RGB-01-001', fileread(fixture('rb_complete')), ...
                'RGB-01-002', strrep(text, 'RGB-01-001', 'RGB-01-002'));
            Q = jsondecode(jsonencode(P));
            tc.assertSize(Q.parts, [2 1]);
            S = P;
            S.parts = {P.parts(1), rmfield(P.parts(2), 'findings')};
            for one = {P, Q, S, jsondecode(jsonencode(S))}
                C = gbd.cad.compare(one{1}, folder);
                tc.verifyEqual({C.parts.id; C.parts.state}, {'sun', 'pinion'; 'pass', 'finding'});
                tc.verifyEqual([C.summary.created, C.summary.planned], [9 10]);
                tc.verifyEqual(C.summary.text_tr, 'planlanan = oluşan: 9/10');
                tc.verifyEqual(C.summary.state, 'finding');
            end
            % the folder of the reports itself will do; a finding outweighs what is unknown
            C = gbd.cad.compare(P, fullfile(folder, 'GeriOkuma'));
            tc.verifyEqual(C.summary.created, 9);
            delete(fullfile(folder, 'GeriOkuma', 'RGB-01-001.csv'));
            C = gbd.cad.compare(P, folder);
            tc.verifyEqual(C.summary.state, 'finding');
            tc.verifyEqual(C.summary.text_en, 'planned = created: 4/10, parts not evaluated: 1');
        end

        function testListsOfOneElement(tc)
            % jsondecode turns a list of one into a scalar and an empty one into []
            P = oneSpurGearPlan();
            P.parts.features = P.parts.features(1);
            P.parts.refs = P.parts.refs([]);
            edits = {'feature;Space;Pocket;1', {}, 'feature;Teeth;CircPattern;39', {}, 'body;PartBody;;3', ...
                'body;PartBody;;1', 'ref;AXIS_Z;line;1', {}, 'ref;REF_A;plane;1', {}, ...
                ['bbox;PartBody;;' tc.BOX], 'bbox;PartBody;;-46.125 -46.125 0 46.125 46.125 40'};
            for one = {P, jsondecode(jsonencode(P))}
                C = compared(tc, one{1}, 'rb_complete', edits{:});
                tc.verifyEqual(C.parts.state, 'pass');
                tc.verifyEqual(C.summary.text_en, 'planned = created: 1/1');
            end
        end

        % ---- the bounding box of a planned part
        function testBoxOfGearsAgainstTheirSections(tc)
            % every tooth of every section, point by point: spaces on all four sides (z 40),
            % on one (39), three teeth to a side of the helix, a tooth height of 40 mm that
            % turns the gear by less than a pitch, both hands
            for G = {struct('z', 40, 'beta', 0, 'hand', 'none', 'b', 40), struct('z', 39, 'beta', 0, 'hand', 'none', 'b', 40), ...
                    struct('z', 31, 'beta', 15, 'hand', 'right', 'b', 40), struct('z', 31, 'beta', 15, 'hand', 'right', 'b', 4), ...
                    struct('z', 31, 'beta', 15, 'hand', 'left', 'b', 4), struct('z', 34, 'beta', 8, 'hand', 'left', 'b', 9)}
                g = G{1};
                g.mn = 2;
                g.alpha_n = 20;
                p = gbd.cad.part.gear('pinion', g, struct('bore', 20));
                box = gbd.cad.partBox(p);
                tc.verifyEqual(box, sectionBox(p), 'AbsTol', 2e-4, jsonencode(g));
                tc.verifyEqual(gbd.cad.partBox(jsondecode(jsonencode(p))), box, 'AbsTol', 1e-9);
            end
        end

        function testBoxOfABentTube(tc)
            % a tube of 10 mm with three bends of 25 mm: its box touches the skin, taken at a
            % hundred points a degree, and a bend that turns through an axis reaches past its ends
            p = gbd.cad.newPart('oil_tube_a', 'tube');
            path = [0 0 0; 60 80 0; 160 60 90; 150 -70 100; 40 -90 30];
            p.features = struct('name', 'Tube', 'type', 'Rib', 'args', struct('path', path, 'r', [25 25 25], 'd', 10));
            [c, w] = bentLine(path, 25, 0.01);
            reach = 5 * sqrt(1 - w .^ 2);
            tc.verifyEqual(gbd.cad.partBox(p), [min(c - reach), max(c + reach)], 'AbsTol', 2e-7);
        end

        function testBoxOfTurnedParts(tc)
            round = @(r, z0, z1) [-r -r z0 r r z1];
            both = @(p) [gbd.cad.partBox(p); gbd.cad.partBox(jsondecode(jsonencode(p)))];
            p = gbd.cad.part.pin('planet_pin', 28, 50, 14);
            tc.verifyEqual(both(p), repmat(round(14, 0, 50), 2, 1), 'AbsTol', 1e-9);
            p = gbd.cad.part.bearing('brg_mid_roller', 50, 100, 22, 'roller');
            tc.verifyEqual(both(p), repmat(round(50, 0, 22), 2, 1), 'AbsTol', 1e-9);
            G = struct('z', 101, 'mn', 2.25, 'alpha_n', 20, 'b', 40);
            p = gbd.cad.part.ring('ring', G, 250);
            tc.verifyEqual(both(p), repmat(round(125, 0, 40), 2, 1), 'AbsTol', 1e-9);
            S = struct('d_o', 100, 'd_i', 60, 'stations', struct('z0', {20, 260}, 'z1', {60, 300}, ...
                'role', 'journal', 'D_brg', 180), 'flange', struct('d', 200, 't', 20, 'z', 330));
            p = gbd.cad.part.shaft('prop_shaft', S);
            tc.verifyEqual(both(p), repmat(round(100, 20, 350), 2, 1), 'AbsTol', 1e-9);
            % teeth cut on that shaft lie inside its flange; a long hub sticks out of a disc
            S = struct('profile', p.profile, 'z0', 150);
            G = struct('z', 60, 'mn', 2.25, 'alpha_n', 20, 'b', 40);
            p = gbd.cad.part.gear('pinion', G, [], struct('shaft', S));
            tc.verifyEqual(both(p), repmat(round(100, 20, 350), 2, 1), 'AbsTol', 1e-9);
            p = gbd.cad.part.gear('sun', G, struct('bore', 50, 'hub_len', 56));
            box = both(p);
            tc.verifyEqual(box(:, [3 6]), [-8 48; -8 48], 'AbsTol', 1e-9);
            tc.verifyLessThanOrEqual(box(:, 4), p.gear.da / 2);
        end

        function testBoxOfARingWithStraightEdges(tc)
            % the box against 0.01° steps round the outside: no edge, one towards +x, one beyond the
            % ring, two that meet inside it, three of which one takes the end of another
            for F = {zeros(0, 2), [30 60], [30 81], [10 60; 75 55], [200 50; 290 58; 245 52]}
                f = F{1};
                h.ring = struct('D_i', 90, 'D_o', 160, 't', 6, 'flats', f);
                h.screw = struct('D_bc', 105, 'hole', 5, 'angles', 0:60:300, 'n', 6, 'places', 6);
                p = gbd.cad.part.retainer('retainer_pinion', h);
                a = (0:0.01:359.99).';
                r = repmat(80, size(a));
                for k = 1:size(f, 1)        % along each ray the nearest edge
                    c = cosd(a - (f(k, 1) - f(1, 1)));
                    r(c > 0) = min(r(c > 0), f(k, 2) ./ c(c > 0));
                end
                xy = r .* [cosd(a), sind(a)];
                box = gbd.cad.partBox(p);
                tc.verifyEqual(box, [min(xy), 0, max(xy), 6], 'AbsTol', 0.02, mat2str(f));
                tc.verifyEqual(gbd.cad.partBox(jsondecode(jsonencode(p))), box, 'AbsTol', 1e-9);
            end
            for k = 1:3                    % edges over half the thickness: the other half stays round
                p.features(end + 1 - k).args.z1 = 3;
            end
            tc.verifyEqual(gbd.cad.partBox(p), [-80 -80 0 80 80 6], 'AbsTol', 1e-9);
        end

        function testBoxOfPads(tc)
            both = @(p) [gbd.cad.partBox(p); gbd.cad.partBox(jsondecode(jsonencode(p)))];
            s = struct('m', 2.25, 'b', 40, 'ds', 87.75, 'dp', 69.75, 'brg', struct('d_pin', 28));
            p = gbd.cad.part.carrier('carrier', struct('N', 5), s, struct('d', 60, 'L', 25));
            R = (87.75 + 2 * 69.75) / 2;
            z = 1.5 * 40 + 2 * gbd.cad.rule('planet_side_clearance') + 25;
            tc.verifyEqual(both(p), repmat([-R -R 0 R R z], 2, 1), 'AbsTol', 1e-9);
            % an offset housing: the flange stands out all round, along lines and arcs
            w = gbd.cad.rule('housing_flange_width');
            zone = struct('z0', 0, 'z1', 120, 'circles', [0 0 200; 0 90 120]);
            wall = struct('z', 0, 'seats', [0 0 80 20; 0 90 60 18], 'passes', zeros(0, 3));
            p = gbd.cad.part.housing('housing_rear', struct('half', 'rear', 'z0', 0, 'z1', 120, ...
                'joint', 120, 'zones', zone, 'walls', wall));
            tc.verifyEqual(both(p), repmat([-100 - w, -100 - w, 0, 100 + w, 150 + w, 120], 2, 1), 'AbsTol', 1e-9);
            % a pad alone, turned three times about the axis
            p.features = struct('name', {'Post', 'Posts'}, 'type', {'Pad', 'CircPattern'}, 'body', 'PartBody', ...
                'count', {1, 4}, 'args', {struct('outline', [], 'circles', [10 1 4], 'z0', 3, 'z1', 5), ...
                struct('of', 'Post', 'step', 90)});
            tc.verifyEqual(both(p), repmat([-12 -12 3 12 12 5], 2, 1), 'AbsTol', 1e-9);
            p.features = p.features(2);
            tc.verifyError(@() gbd.cad.partBox(p), 'gbd:cad:partBox');
        end

        % ---- the product tree
        function testTreeCountsAgainstThePartsList(tc)
            P = oneSpurGearPlan();
            P.parts = [P.parts, gbd.cad.part.pin('planet_pin', 28, 50, 14, struct('qty', 3))];
            P = gbd.cad.numbering(P, [], 'Dişli');
            tc.assertNotEqual(P.parts(1).partNo, P.parts(1).file);
            % the tree names a part by its number or, in ASCII, by its file
            tree = {P.parts(1).file, P.parts(2).partNo, P.parts(2).file, ...
                strrep(P.parts(2).partNo, 'ş', '?')};
            for one = {P, jsondecode(jsonencode(P))}
                C = gbd.cad.compareTree(one{1}, treeReport(tc, tree));
                tc.verifyEqual({C.state, C.planned, C.created}, {'pass', 2, 2});
                tc.verifyEqual({C.rows.id}, {'report', 'quantity_sun', 'quantity_planet_pin', 'others'});
                tc.verifyEqual([C.rows(3).value, C.rows(3).limit], [3 3]);
                tc.verifyEqual(C.text_tr, 'ürün ağacındaki parça = parça listesi: 2/2');
            end
            % one pin missing, and a part the list does not have
            C = gbd.cad.compareTree(P, treeReport(tc, [tree(1:3), {'RGB-09-001'}]));
            tc.verifyEqual({C.state, C.created}, {'finding', 1});
            tc.verifyEqual({C.rows.state}, {'pass', 'pass', 'finding', 'finding'});
            tc.verifySubstring(C.rows(3).reason_tr, '2 adet');
            tc.verifySubstring(C.rows(4).reason_en, 'RGB-09-001');
            % cut off, or not there: nothing is counted and nothing passes
            file = treeReport(tc, tree);
            gbd.io.writeAtomic(file, extractBefore(fileread(file), 'RGB-montaj;end'));
            for f = {file, fullfile(tempdir, 'no_such_tree.csv')}
                C = gbd.cad.compareTree(P, f{1});
                tc.verifyEqual({C.state, C.created, numel(C.rows)}, {'not_evaluated', 0, 1});
                tc.verifyNotEmpty(C.rows.reason_tr);
            end
        end

        function testInstancesRead(tc)
            RB = gbd.cad.readback(treeReport(tc, {'RGB-01-001', 'RGB-01-002'}));
            tc.verifyEqual({RB.instances.name}, {'RGB-01-001.1', 'RGB-01-002.2'});
            tc.verifyEqual({RB.instances.partNo}, {'RGB-01-001', 'RGB-01-002'});
            tc.verifyEqual(RB.instances(2).M, [1 0 0 0 1 0 0 0 1 0.5 0 -12.25]);
            tc.verifyTrue(all(isnan(RB.bbox)));
            tc.verifyTrue(RB.numberFormatOk);
        end

        % ---- texts
        function testBothLanguages(tc, plan)
            names = {'rb_complete', 'rb_missing_feature', 'rb_missing_ref', 'rb_extra_feature', 'rb_pattern', ...
                'rb_volume_off', 'rb_half', 'rb_error', 'rb_comma', 'rb_not_closed'};
            for name = names
                C = compared(tc, plan(), name{1});
                for r = C.parts.rows
                    at = [name{1} ' ' r.id];
                    tc.verifyNotEmpty(strtrim(r.label_tr), at);
                    tc.verifyNotEmpty(strtrim(r.label_en), at);
                    tc.verifyNotEqual(r.label_tr, r.label_en, at);
                    tc.verifyEqual(isempty(r.reason_tr), isempty(r.reason_en), at);
                    if ~strcmp(r.state, 'pass')
                        tc.verifyNotEmpty(strtrim(r.reason_tr), at);
                        tc.verifyNotEqual(r.reason_tr, r.reason_en, at);
                    end
                    tc.verifyFalse(contains([r.reason_tr r.reason_en], {'%s', '%d', '%%'}), at);
                end
                tc.verifyNumElements(unique({C.parts.rows.id}), numel(C.parts.rows), name{1});
            end
            T = gbd.lib.readLibrary(fullfile(fileparts(fileparts(mfilename('fullpath'))), ...
                'data', 'strings', 'cadcompare.csv'), {});
            for s = reshape([T.tr; T.en], 1, [])
                tc.verifyEmpty(notationLeaks(s), s);
            end
        end
    end
end

function P = storedPlan()
P = jsondecode(fileread(fullfile(fileparts(mfilename('fullpath')), 'fixtures', 'cad', ...
    'plan_one_spur_gear.json'), 'Encoding', 'UTF-8'));
end

function f = fixture(name)
f = fullfile(fileparts(mfilename('fullpath')), 'fixtures', 'cad', [name '.csv']);
end

function lines = linesOf(name)
lines = reshape(cellstr(readlines(fixture(name), 'EmptyLineRule', 'skip')), 1, []);
end

function C = compared(tc, P, name, varargin)
% The comparison of P with the stored report name, some of its lines (without the part)
% replaced: pairs of a line and what stands in its place, a text, or a cell of any number.
lines = linesOf(name);
for k = 1:2:numel(varargin)
    at = find(strcmp(lines, ['RGB-01-001;' varargin{k}]));
    tc.assertNumElements(at, 1, varargin{k});
    new = cellstr(varargin{k + 1});
    if isempty(varargin{k + 1})
        new = cell(1, 0);
    end
    lines = [lines(1:at - 1), strcat('RGB-01-001;', reshape(new, 1, [])), lines(at + 1:end)];
end
C = gbd.cad.compare(P, jobWith(tc, 'RGB-01-001', sprintf('%s\r\n', lines{:})));
end

function folder = jobWith(tc, varargin)
% A job folder with reports: pairs of a file name and its text.
folder = newFolder(tc);
mkdir(folder, 'GeriOkuma');
for k = 1:2:numel(varargin)
    gbd.io.writeAtomic(fullfile(folder, 'GeriOkuma', [varargin{k} '.csv']), varargin{k + 1});
end
end

function file = treeReport(tc, numbers)
% The report of an assembly with one instance per part number.
lines = {'part;item;name;type;value', 'RGB-montaj;start;;;2026-12-22T03:00:00'};
for k = 1:numel(numbers)
    lines{end + 1} = sprintf('RGB-montaj;instance;%s.%d;%s;1 0 0 0 1 0 0 0 1 0.5 0 -12.25', ...
        numbers{k}, k, numbers{k}); %#ok<AGROW>
end
lines{end + 1} = 'RGB-montaj;end;;;4.1';
file = fullfile(newFolder(tc), 'RGB-montaj.csv');
gbd.io.writeAtomic(file, strjoin(lines, newline));
end

function box = sectionBox(p)
% The bounding box of a gear from the points of its outline: both flanks and the tip of
% every tooth, in 400 sections along the teeth.
G = p.gear;
g = gbd.cad.gearData(G.z, G.mn, G.beta, G.alpha_n, G.x, false, G.da);
flank = gbd.cad.toothSpace(g, G.z, 2000).flank;
r = [hypot(flank(:, 1), flank(:, 2)); repmat(g.ra, 501, 1)];
phi = atan2(flank(:, 1), flank(:, 2));
phi = [phi; linspace(phi(end), pi / G.z, 501).'];
a = pi / 2 + [phi; -phi] + 2 * pi * (0:G.z - 1) / G.z;
turn = tand(G.beta) / g.r * linspace(0, G.b, 400) * (1 - 2 * strcmp(G.hand, 'left'));
if G.beta == 0
    turn = 0;
end
[x, y] = deal([Inf -Inf]);
for t = turn
    X = [r; r] .* cos(a + t);
    Y = [r; r] .* sin(a + t);
    x = [min(x(1), min(X(:))), max(x(2), max(X(:)))];
    y = [min(y(1), min(Y(:))), max(y(2), max(Y(:)))];
end
box = [x(1), y(1), 0, x(2), y(2), G.b];
end

function f = written(tc, lines)
% A report of these lines.
f = fullfile(newFolder(tc), 'report.csv');
gbd.io.writeAtomic(f, strjoin(cellstr(lines), newline));
end

function f = newFolder(tc)
f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
end

function r = rowOf(part, id)
r = part.rows(strcmp({part.rows.id}, id));
end

function s = states(part, ids)
s = cellfun(@(id) rowOf(part, id).state, ids, 'UniformOutput', false);
end

function [c, w] = bentLine(P, r, step)
% The points and unit directions of the line through the rows of P with round corners of the radius r,
% step degrees apart in the bends.
[c, w] = deal(P(1, :), (P(2, :) - P(1, :)) / norm(P(2, :) - P(1, :)));
for k = 2:size(P, 1) - 1
    u = (P(k, :) - P(k - 1, :)) / norm(P(k, :) - P(k - 1, :));
    v = (P(k + 1, :) - P(k, :)) / norm(P(k + 1, :) - P(k, :));
    turn = acosd(u * v.');
    n = (v - (v * u.') * u) / sind(turn);
    a = [0:step:turn, turn].';
    c = [c; P(k, :) - r * tand(turn / 2) * u + r * (sind(a) .* u + (1 - cosd(a)) .* n)]; %#ok<AGROW>
    w = [w; cosd(a) .* u + sind(a) .* n]; %#ok<AGROW>
end
[c, w] = deal([c; P(end, :)], [w; v]);
end
