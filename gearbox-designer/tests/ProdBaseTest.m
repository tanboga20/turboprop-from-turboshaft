classdef ProdBaseTest < matlab.unittest.TestCase
    %PRODBASETEST The base of the production tools: the data files and their checks, the
    %   conditions of the rules, the facts, sizes and blanks of the parts, parts entered by
    %   hand, the tables of a plan and the plan the other tests start from (prodFixture).

    properties (Constant)
        % every operation the routes may name
        OPS = strsplit(['forge ring_roll bar_cut cast buy normalize quench_temper heat_t6 stress_relieve ' ...
            'rough_turn finish_turn rough_mill finish_mill gun_drill hob shape deburr spline_cut line_bore ' ...
            'carburize harden subzero temper nitride shot_peen bore_grind cyl_grind gear_grind hone ' ...
            'temper_etch magnetic penetrant ultrasonic xray superfinish liner_fit pressure_test plate coat hard_coat ' ...
            'paint balance gear_inspect incoming mark tube_bend tube_join jet_drill flow_test flush'])
    end

    methods (Test)
        % ---- the data files
        function testDataFilesFollowTheirSchema(tc)
            % every file of the folder is read by gbd.prod.data; its texts come in both
            % languages and show no raw symbol or id
            list = dir(fullfile(dataFolder(), '*.csv'));
            tc.verifyTrue(all(ismember({'operations.csv', 'machines.csv', 'allowances.csv', 'hobs.csv', ...
                'facts.csv'}, {list.name})));
            for f = {list.name}
                T = gbd.prod.data(erase(f{1}, '.csv'));
                tc.verifyGreaterThan(height(T), 0, f{1});
                tc.verifyEqual(T.Properties.VariableNames(end - 3:end), ...
                    {'source_tr', 'source_en', 'source_url', 'read_date'}, f{1});
                for c = T.Properties.VariableNames(endsWith(T.Properties.VariableNames, '_tr'))
                    other = strrep(c{1}, '_tr', '_en');
                    tc.verifyEqual(T.(c{1}) == "", T.(other) == "", [f{1} ': ' c{1} ' and ' other]);
                    for s = [T.(c{1}); T.(other)].'
                        tc.verifyEmpty(notationLeaks(s), [f{1} ': ' char(s)]);
                    end
                    tc.verifyEmpty(regexp(strjoin(erase(T.(other), "“" + wildcardPattern + "”")), ...
                        '[ığşİĞŞ]', 'once'), [f{1} ': ' other ' in English']);
                end
            end
            tc.verifyError(@() gbd.prod.data('no_such_table'), 'gbd:prod:data');
        end

        function testBrokenRowNamesItsPlace(tc)
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            A = readlines(fullfile(dataFolder(), 'allowances.csv'), 'EmptyLineRule', 'skip');
            bar = A(startsWith(A, 'bar;'));
            rest = A(startsWith(A, 'casting;'));
            tail = extractAfter(bar, 'bar;4;2;4;');
            web = ';https://example.com/a;2026-12-22';
            plain = 'bar;4;2;4;Kaynak;Source';
            cases = {                      % the third row of the file, the column named
                "bar;4,5;2;4;" + tail, 'radial_mm'
                "bar;4;;4;" + tail, 'axial_mm'
                "wood;4;2;4;" + tail, 'mfg'
                "forged;4;2;4;" + tail, 'mfg'
                plain + ";https://example.com/a;", 'read_date'
                plain + ";;", 'source_url'
                plain + ";http://example.com/a;2026-12-22", 'source_url'
                plain + ";https://example.com/a;22.12.2026", 'read_date'
                "bar;4;2;4;;Source" + web, 'source_tr'
                "bar;4;2;4;uygulamanın varsayımı: neden;assumed;;", 'source_en'
                "bar;4;2;4;uygulamanın varsayımı: neden;;;", 'source_en'
                plain + "; more" + web, 'read_date'};
            for k = 1:size(cases, 1)
                broken(tc, folder, 'allowances', [A(1:2); cases{k, 1}; rest], 3, cases{k, 2});
            end
            broken(tc, folder, 'allowances', [strrep(A(1), 'axial', 'axis'); A(2:end)], 1, 'axial_mm');
            % the words of other files and the conditions
            O = readlines(fullfile(dataFolder(), 'operations.csv'), 'EmptyLineRule', 'skip');
            broken(tc, folder, 'operations', [O(1:4); strrep(O(5), ';foundry;', ';oven;')], 5, 'machine');
            R = "id;version;kind;seq;when;op;action;why_tr;why_en;gate_tr;gate_en;spec;" + ...
                "source_tr;source_en;source_url;read_date";
            good = "g1;1;gear;10;heat=carburize;hob;do;neden;reason;;;;Kaynak;Source" + web;
            broken(tc, folder, 'routes', [R; good; replace(good, ["g1", "carburize"], ["g2", "carburise"])], 3, 'when');
            broken(tc, folder, 'routes', [R; good; replace(good, ["g1", "hob"], ["g2", "hobb"])], 3, 'op');
            broken(tc, folder, 'routes', [R; good; replace(good, ["g1", ";do;"], ["g2", ";maybe;"])], 3, 'action');
            write(folder, 'routes', [R; good]);
            T = gbd.prod.data('routes', folder);
            tc.verifyEqual({T.seq, T.gate_tr, T.when}, {10, "", "heat=carburize"});
            % a price nobody publishes stays empty
            write(folder, 'rates', ["item;kind;name_tr;name_en;unit;price;source_tr;source_en;source_url;read_date"
                "steel;material;Çelik;Steel;kg;;eksik: kamuya açık fiyat yok;missing: no public price;;"]);
            T = gbd.prod.data('rates', folder);
            tc.verifyEqual(T.price, NaN);
            tc.verifyEqual(gbd.prod.basis(T.source_tr), 'missing');
        end

        function testBasisOfASource(tc)
            tc.verifyEqual(gbd.prod.basis('Uygulamanın varsayımı: neden'), 'assumption');
            tc.verifyEqual(gbd.prod.basis("Katalog, s. 3; alında 2 mm uygulamanın varsayımı: neden"), 'assumption');
            tc.verifyEqual(gbd.prod.basis(["Katalog, s. 3"; "eksik: fiyat yok"]), {'source'; 'missing'});
        end

        function testEveryOperationHasAMachine(tc)
            T = gbd.prod.data('operations');
            M = gbd.prod.data('machines');
            tc.verifyEqual(sort(cellstr(T.op)), sort(tc.OPS(:)));
            tc.verifyTrue(all(ismember(T.machine, M.id)));
            tc.verifyTrue(all(ismember(M.id, T.machine)), 'no machine without an operation');
            tc.verifyEqual(numel(unique(T.name_tr)), height(T));
            tc.verifyEqual(numel(unique(T.name_en)), height(T));
        end

        function testHobRangesFollowEachOther(tc)
            T = gbd.prod.data('hobs');
            tc.verifyEqual(T.mn_hi(1:end - 1), T.mn_lo(2:end));
            tc.verifyGreaterThan(diff(T.D_mm), 0);
            tc.verifyEqual(T.D_mm(T.mn_lo <= 2 & T.mn_hi > 2), 63);
        end

        % ---- conditions and facts
        function testConditions(tc)
            F = struct('kind', 'shaft', 'make', 'make', 'mfg', 'forged', 'heat', 'carburize', 'teeth', 'none', ...
                'helical', false, 'deep_bore', true, 'flange', false, 'hob_clear', true, ...
                'metal', 'titanium', 'magnetizable', false, 'surfaces', {{'bearing_seat_shaft', 'spline_seat'}});
            cases = {
                '', true
                'heat=carburize, has:spline_seat', true
                'heat=carburize,has:raceway', false
                'mfg!=bar', true
                'mfg != forged', false
                'deep_bore', true
                'flange', false
                '!flange, !has:raceway', true
                '!hob_clear', false
                'metal!=magnesium, !magnetizable', true
                'metal=steel', false
                'heat=nitride, deep_bore', false};
            for k = 1:size(cases, 1)
                tc.verifyEqual(gbd.prod.matches(cases{k, 1}, F), cases{k, 2}, cases{k, 1});
                tc.verifyTrue(gbd.prod.matches(string(cases{k, 1})), 'read without a part');
            end
            for wrong = {'foo=1', 'foo', 'heat=carburise', 'has:thread', 'heat', 'flange=true', 'heat>3', 'flange,,helical'}
                tc.verifyError(@() gbd.prod.matches(wrong{1}, F), 'gbd:prod:when', wrong{1});
                tc.verifyError(@() gbd.prod.matches(wrong{1}), 'gbd:prod:when', wrong{1});
            end
        end

        function testFactsOfEveryFixturePart(tc)
            Q = prodFixture();
            % id, kind, make, mfg, heat, teeth, helical, deep_bore, flange, a surface it has
            expected = {
                'planet', 'gear', 'make', 'forged', 'carburize', 'external', false, false, false, 'raceway'
                'ring', 'ring', 'make', 'forged', 'nitride', 'internal', false, false, false, 'outer_seat'
                'pinion', 'gear', 'make', 'bar', 'carburize', 'external', true, false, false, 'bearing_seat_shaft'
                'planet_pin', 'pin', 'make', 'bar', 'carburize', 'none', false, true, false, 'pin_seat'
                'prop_shaft', 'shaft', 'make', 'forged', 'through', 'none', false, true, true, 'spline_seat'
                'carrier', 'carrier', 'make', 'forged', 'through', 'none', false, false, false, 'pin_bore'
                'housing_rear', 'housing', 'make', 'casting', 't6', 'none', false, false, true, 'joint_face'
                'brg_prop_roller', 'bearing', 'buy', 'bought', 'none', 'none', false, false, false, ''};
            tc.assertEqual(arrayfun(@(i) i.part.id, Q.items, 'UniformOutput', false), expected(:, 1).');
            for k = 1:numel(Q.items)
                it = Q.items(k);
                F = gbd.prod.facts(it.part, it.heat, it.mfg);
                tc.verifyEqual({F.kind, F.make, F.mfg, F.heat, F.teeth, F.helical, F.deep_bore, F.flange}, ...
                    expected(k, 2:9), it.part.id);
                tc.verifyTrue(isempty(expected{k, 10}) || ismember(expected{k, 10}, F.surfaces), it.part.id);
                tc.verifyTrue(F.hob_clear);
                tc.verifyTrue(all(cellfun(@(t) gbd.prod.matches(['has:' t], F), F.surfaces)), 'known types');
            end
            it = Q.items(1);
            F = gbd.prod.facts(it.part, it.heat, 'forged', struct('hob_clear', false));
            tc.verifyFalse(F.hob_clear);
            tc.verifyError(@() gbd.prod.facts(it.part, [], 'bought'), 'gbd:prod:mfg');
            tc.verifyError(@() gbd.prod.facts(it.part, [], 'welded'), 'gbd:prod:mfg');
            tc.verifyError(@() gbd.prod.facts(Q.items(8).part, [], 'bar'), 'gbd:prod:mfg');
        end

        function testDeepBoreStartsAboveThreeDiameters(tc)
            for c = {150, false; 151, true}.'
                p = gbd.prod.manualPart('shaft', struct('d_o', 80, 'd_i', 50, 'L', c{1}));
                tc.verifyEqual(gbd.prod.facts(p, [], 'bar').deep_bore, c{2});
            end
        end

        % ---- sizes and blanks
        function testEnvelopeOfEveryFixturePart(tc)
            Q = prodFixture();
            expected = [78 70 57; 257 70 234; 0 132 0; 43 105 21.5; 160 300 50; 238 127 0; 316 160 0; 140 26 80];
            expected(3, 1) = 2 * (31 / cosd(15) + 2);
            for k = 1:numel(Q.items)
                E = gbd.prod.envelope(Q.items(k).part);
                tc.verifyEqual([E.D E.L E.d], expected(k, :), 'AbsTol', 1e-9, Q.items(k).part.id);
            end
            % two axes: the box around the belt of the outline
            zones = struct('z0', 0, 'z1', 200, 'circles', [0 0 300; 0 140 240]);
            p = gbd.cad.part.housing('housing_front', struct('half', 'front', 'z0', 0, 'z1', 200, 'joint', 0, ...
                'zones', zones, 'walls', struct('z', 200, 'seats', [0 0 150 30], 'passes', [])));
            tc.verifyEqual(gbd.prod.envelope(p).D, 150 + 140 + 120 + 2 * 18, 'AbsTol', 1e-9);
        end

        function testBlankVolume(tc)
            % a shaft of 100 x 50 mm with 3 mm all round and 2 mm at each end: 106 x 54 mm
            p = gbd.prod.manualPart('shaft', struct('d_o', 100, 'L', 50));
            B = gbd.prod.blank(p, 'forged', struct('radial_mm', 3, 'axial_mm', 2, 'bore_mm', 3));
            tc.verifyEqual({B.shape, B.D, B.d, B.L}, {'cylinder', 106, 0, 54});
            tc.verifyEqual(B.V_blank, 476535.6, 'RelTol', 1e-6);
            tc.verifyEqual(B.V_chip, B.V_blank - p.volume_mm3, 'RelTol', 1e-12);
            tc.verifyEqual(B.mass_kg, B.V_blank * 7.85e-6, 'RelTol', 1e-12);
            % a tube for the ring, and the allowances of the file with their source
            Q = prodFixture();
            B = Q.items(2).blank;
            A = gbd.prod.data('allowances');
            A = A(A.mfg == "rolled", :);
            tc.verifyEqual({B.shape, B.D, B.d, B.L}, {'tube', 257 + 2 * A.radial_mm, 234 - 2 * A.bore_mm, ...
                70 + 2 * A.axial_mm});
            tc.verifyEqual(B.source_tr, char(A.source_tr));
            for it = Q.items(1:7)
                B = it.blank;
                tc.verifyEqual(fieldnames(B), fieldnames(gbd.prod.shape('blank')));
                tc.verifyGreaterThan(B.V_chip, 0, it.part.id);
                tc.verifyEqual(B.V_part + B.V_teeth + B.V_chip, B.V_blank, 'RelTol', 1e-12);
            end
        end

        function testGearWithALargeBoreIsRolled(tc)
            % 204 mm outside, a bore of 110 mm: more than half of it. A ring with 5 mm all round
            Q = prodFixture();
            heat = Q.items(1).heat;
            p = gbd.prod.manualPart('gear', struct('z', 100, 'mn', 2, 'b', 30, 'bore', 110));
            tc.verifyTrue(gbd.prod.facts(p, [], 'forged').ring_blank);
            B = gbd.prod.blank(p, 'forged');
            tc.verifyEqual({B.shape, B.D, B.d, B.L}, {'tube', 214, 100, 40});
            tc.verifyEqual(B.V_blank, pi / 4 * (214^2 - 100^2) * 40, 'RelTol', 1e-12);
            tc.verifyEqual(gbd.prod.route(p, heat, 'forged').ops(1).op, 'ring_roll');
            % the limits: half the outside, 150 mm; a bar is no ring
            tc.verifyFalse(gbd.prod.facts(p, [], 'bar').ring_blank);
            p = gbd.prod.manualPart('gear', struct('z', 100, 'mn', 2, 'b', 30, 'bore', 100));
            tc.verifyFalse(gbd.prod.facts(p, [], 'forged').ring_blank);
            tc.verifyEqual(gbd.prod.route(p, heat, 'forged').ops(1).op, 'forge');
            p = gbd.prod.manualPart('gear', struct('z', 70, 'mn', 2, 'b', 30, 'bore', 80));
            tc.verifyFalse(gbd.prod.facts(p, [], 'forged').ring_blank);
        end

        function testDieForgingByHand(tc)
            % a gear without a web, 300 x 40 mm with a bore of 100 mm, 3 mm all round: a ring from 94 to
            % 306 mm, 46 mm thick. The side faces lean by 7° to the plane between the two halves:
            % a triangle 23 tan 7° = 2.824 mm wide outside and in the bore
            p = fullGear(100);
            A = struct('radial_mm', 3, 'axial_mm', 3, 'bore_mm', 3);
            B = gbd.prod.blank(p, 'forged', A);
            w = 23 * tand(7);
            V = pi * (153^2 - 47^2) * 46 + 2 * pi * 23 * w * ((153 + w / 3) + (47 - w / 3));
            tc.verifyEqual({B.shape, B.steps}, {'die', []});
            tc.verifyEqual(B.V_blank, V, 'RelTol', 3e-3);
            tc.verifyEqual([B.D, B.d, B.L], [306 + 2 * w, 94 - 2 * w, 46], 'AbsTol', 0.25);
            tc.verifyTrue(inpolygon(43, 100, B.section(:, 1), B.section(:, 2)));
            % a bore of 45 mm would stay 33 mm open: it is forged solid
            p = fullGear(45);
            B = gbd.prod.blank(p, 'forged', A);
            tc.verifyEqual(B.d, 0);
            tc.verifyEqual(B.V_blank, pi * 153^2 * 46 + 2 * pi * 23 * w * (153 + w / 3), 'RelTol', 3e-3);
            tc.verifyEqual(B.source_tr, '', 'allowances of the caller');
            tc.verifySubstring(gbd.prod.blank(p, 'forged').source_en, 'form hub, web and rim');
        end

        function testDieFormsTheWeb(tc)
            % a gear with a web: the blank holds every corner of its section with the allowance and
            % is much lighter than a solid disc, and no side face is steeper than 7°
            G = struct('z', 116, 'mn', 3.5, 'alpha_n', 20, 'b', 104);
            p = gbd.cad.part.gear('gear', G, struct('bore', 70));
            tc.assertGreaterThan(numel(p.profile), 8, 'it has a web');
            B = gbd.prod.blank(p, 'forged');
            [z, r] = deal(B.section(:, 1), B.section(:, 2));
            for s = p.profile
                for q = s.p.'
                    in = inpolygon(q(2) + [-2.9 2.9 0 0], q(1) + [0 0 2.9 -2.9], z, r);
                    tc.verifyTrue(all(in), mat2str(q.', 5));
                end
            end
            solid = pi / 4 * (gbd.prod.envelope(p).D + 6)^2 * 110;
            tc.verifyLessThan(B.V_blank, 0.7 * solid);
            [dz, dr] = deal(abs(diff(z)), abs(diff(r)));
            tc.verifyLessThanOrEqual(max(dz(dr > 0) ./ dr(dr > 0)), 1.001 / tand(7));
        end

        function testCastingHasMetalOnItsMachinedFaces(tc)
            % seats of 140 x 26 and 180 x 40 mm and the joint, a ring from 270 to 316 mm
            p = prodFixture().items(7).part;
            B = gbd.prod.blank(p, 'casting', struct('radial_mm', 9, 'axial_mm', 2, 'bore_mm', 3));
            ring = @(D, d) pi / 4 * (D^2 - d^2);
            tc.verifyEqual(B.shape, 'casting');
            tc.verifyEqual(B.V_chip, ring(140, 134) * 26 + ring(180, 174) * 40 + 2 * ring(316, 270), 'RelTol', 1e-9);
            p = gbd.prod.manualPart('housing', struct('D', 200, 'L', 100, 'wall', 5));
            B = gbd.prod.blank(p, 'casting', struct('radial_mm', 9, 'axial_mm', 2, 'bore_mm', 3));
            tc.verifyEqual(B.V_chip, 2 * ring(200, 190), 'RelTol', 1e-9);
        end

        function testTeethVolumeOfTheGear(tc)
            Q = prodFixture();
            % the planet is a plain tube less its tooth spaces; the ring too
            tc.verifyEqual(Q.items(1).blank.V_teeth, ...
                pi / 4 * (78^2 - 57^2) * 70 - Q.items(1).part.volume_mm3, 'RelTol', 1e-9);
            tc.verifyEqual(Q.items(2).blank.V_teeth, ...
                pi / 4 * (257^2 - 234^2) * 70 - Q.items(2).part.volume_mm3, 'RelTol', 1e-9);
            % the helical pinion against the outline of one space
            q = Q.items(3).part.gear;
            S = gbd.cad.toothSpace(gbd.cad.gearData(q.z, q.mn, q.beta, q.alpha_n, q.x, false), q.z);
            tc.verifyEqual(Q.items(3).blank.V_teeth, 31 * 52 * polyarea(S.space(:, 1), S.space(:, 2)), 'RelTol', 1e-4);
            tc.verifyEqual(Q.items(5).blank.V_teeth, 0);
        end

        function testBoughtPartHasNoBlank(tc)
            Q = prodFixture();
            B = gbd.prod.blank(Q.items(8).part, 'bought');
            tc.verifyEqual([B.V_blank B.V_part B.V_teeth B.V_chip B.mass_kg], NaN(1, 5));
            tc.verifyEqual({B.shape, B.D, B.d, B.L}, {'', 140, 80, 26});
            tc.verifyError(@() gbd.prod.blank(Q.items(8).part, 'forged'), 'gbd:prod:mfg');
        end

        % ---- parts entered by hand
        function testManualGearIsTheBuildersGear(tc)
            v = struct('z', 37, 'mn', 2, 'b', 70, 'bore', 40);
            G = struct('z', 37, 'mn', 2, 'alpha_n', 20, 'b', 70);
            p = gbd.prod.manualPart('gear', v);
            q = gbd.cad.part.gear('planet', G, struct('bore', 40));
            tc.verifyEqual(p.volume_mm3, q.volume_mm3, 'RelTol', 1e-9);
            tc.verifyEqual({p.name_tr, p.name_en, p.id, p.qty}, {'Dişli', 'Gear', 'manual_gear', 1});
            % a row of a table with the columns of every kind
            T = gbd.prod.manualPart();
            row = array2table(NaN(1, numel(unique(T.field))), 'VariableNames', unique(T.field));
            for f = fieldnames(v)'
                row.(f{1}) = v.(f{1});
            end
            row.beta = 15;
            row.name = "Çark";
            row.id = "wheel";
            row.qty = 3;
            p = gbd.prod.manualPart('gear', row);
            G.beta = 15;
            G.hand = 'right';
            q = gbd.cad.part.gear('planet', G, struct('bore', 40));
            tc.verifyEqual(p.volume_mm3, q.volume_mm3, 'RelTol', 1e-9);
            tc.verifyEqual({p.name_tr, p.name_en, p.id, p.qty}, {'Çark', 'Çark', 'wheel', 3});
        end

        function testManualPartOfEveryKind(tc)
            sizes = struct('ring', struct('z', 119, 'mn', 2, 'b', 70), 'pin', struct('d', 43, 'L', 105), ...
                'shaft', struct('d_o', 80, 'd_i', 50, 'L', 300), 'carrier', struct('D', 238, 'L', 105, 'wall', 17.5), ...
                'housing', struct('D', 280, 'L', 160, 'wall', 5, 'volume_mm3', 2e6));
            volume = struct('ring', gbd.cad.part.ring('ring', struct('z', 119, 'mn', 2, 'alpha_n', 20, 'b', 70), ...
                257).volume_mm3, 'pin', gbd.cad.part.pin('planet_pin', 43, 105, 21.5).volume_mm3, ...
                'shaft', pi / 4 * (80^2 - 50^2) * 300 - 2 * pi * (39 + 2 / 3) * 2 / 2, ...
                'carrier', pi / 4 * 238^2 * 35, 'housing', 2e6);
            shape = fieldnames(gbd.cad.newPart('sun', 'gear'));
            for kind = fieldnames(sizes)'
                p = gbd.prod.manualPart(kind{1}, sizes.(kind{1}));
                tc.verifyEqual(fieldnames(p), shape, kind{1});
                tc.verifyEqual(p.volume_mm3, volume.(kind{1}), 'RelTol', 1e-9, kind{1});
                tc.verifyEqual({p.kind, p.make_buy, p.name_tr}, {kind{1}, 'make', ...
                    gbd.ui.str(['production_kind_' kind{1}], 'tr')});
                tc.verifyGreaterThan(p.mass_kg, 0, kind{1});
                mfg = 'forged';
                if strcmp(kind{1}, 'housing')
                    mfg = 'casting';
                end
                tc.verifyGreaterThan(gbd.prod.blank(p, mfg).V_chip, 0, kind{1});
                tc.verifyTrue(all(startsWith({p.params.source}, {'input:', 'rule:'})), kind{1});
            end
            % a volume taken from a plain shape says so
            p = gbd.prod.manualPart('carrier', sizes.carrier);
            tc.verifyEqual({p.findings.code}, {'manual_volume'});
            tc.verifyEmpty(gbd.prod.manualPart('housing', sizes.housing).findings);
        end

        function testManualPartNamesTheBadSize(tc)
            cases = {
                'gear', struct('z', 37, 'mn', 2, 'b', 70), 'bore'
                'gear', struct('z', 37.5, 'mn', 2, 'b', 70, 'bore', 40), 'z'
                'gear', struct('z', 37, 'mn', NaN, 'b', 70, 'bore', 40), 'mn'
                'shaft', struct('d_o', -80, 'L', 300), 'd_o'
                'shaft', struct('d_o', 80, 'L', Inf), 'L'
                'carrier', struct('D', 200, 'L', 30, 'wall', 20), 'wall'
                'housing', struct('D', 200, 'L', 30, 'wall', 5, 'volume_mm3', 1e9), 'volume_mm3'
                'bearing', struct('d', 20), 'bearing'};
            for c = cases.'
                err = caught(@() gbd.prod.manualPart(c{1:2}));
                tc.verifyEqual(err.identifier, 'gbd:prod:manual', c{3});
                tc.verifyNotEmpty(regexp(err.message, ['\<' c{3} '\>'], 'once'), err.message);
            end
        end

        % ---- the plan and its tables
        function testFixtureHasEveryField(tc)
            Q = prodFixture();
            same = @(s, name) tc.verifyEqual(sort(fieldnames(s)), sort(fieldnames(gbd.prod.shape(name))), name);
            same(Q, 'plan');
            same(Q.total, 'total');
            same(Q.settings, 'settings');
            same(Q.versions, 'versions');
            same(Q.uncovered, 'uncovered');
            tc.verifyEqual(fieldnames(Q.total.missing), [{'part'}; fieldnames(gbd.prod.shape('missing'))]);
            ops = gbd.prod.data('operations').op;
            for it = Q.items
                same(it, 'item');
                same(it.blank, 'blank');
                same(it.route, 'route');
                same(it.cost, 'cost');
                for list = {it.route.ops, 'ops'; it.route.skipped, 'skipped'; it.dfm, 'dfm'; ...
                        it.inspection, 'inspection'; it.cost.lines, 'lines'; it.cost.missing, 'missing'}.'
                    same(list{:});
                end
                tc.verifyTrue(all(ismember({it.route.ops.op}, ops)));
                tc.verifyEqual([it.route.ops.no], 10 * (1:numel(it.route.ops)));
                tc.verifyTrue(all(ismember({it.inspection.after_op}, {it.route.ops.op})), it.part.id);
                tc.verifyEqual(strcmp(it.part.make_buy, 'buy'), isempty(it.heat));
                if ~isempty(it.heat)
                    same(it.heat, 'heat');
                    tc.verifyTrue(isKey(Q.settings.proposals, it.part.id));
                end
            end
            tc.verifyError(@() gbd.prod.shape('none'), 'gbd:prod:shape');
            % a map of its own for every caller
            remove(Q.settings.proposals, 'planet');
            tc.verifyTrue(isKey(prodFixture().settings.proposals, 'planet'));
        end

        function testRowsFillTheColumnsOfEveryTable(tc)
            Q = prodFixture();
            sheets = gbd.prod.columns();
            tc.verifyEqual({sheets.id}, {'summary', 'materials', 'heat', 'route', 'dfm', 'inspection', 'cost', ...
                'missing', 'sources'});
            for name = {sheets.id}
                W = gbd.prod.columns(name{1});
                tc.verifyEqual({W(1:2).id}, {'part_no', 'name'});
                for lang = {'tr', 'en'}
                    labels = {W.(['label_' lang{1}])};
                    tc.verifyEqual(numel(unique(labels)), numel(W), [name{1} ': every label once']);
                    C = gbd.prod.rows(Q, name{1}, lang{1});
                    tc.verifySize(C, [size(C, 1), numel(W)], name{1});
                    tc.verifyGreaterThan(size(C, 1), 0, name{1});
                    for k = 1:numel(W)
                        what = [name{1} ' ' W(k).id];
                        x = C(:, k);
                        if strcmp(W(k).type, 'number')
                            tc.verifyTrue(all(cellfun(@(v) isnumeric(v) && isscalar(v), x)), what);
                            continue
                        end
                        tc.verifyTrue(all(cellfun(@(v) ischar(v) && (isrow(v) || isempty(v)), x)), what);
                        if strcmp(W(k).type, 'state')
                            for s = unique(x).'
                                tc.verifyNotEmpty(gbd.ui.str(['production_state_' s{1}], lang{1}));
                            end
                        elseif ~strcmp(W(k).id, 'formula')
                            tc.verifyEmpty(notationLeaks(strjoin(x, ' | ')), what);
                        end
                    end
                end
            end
            tc.verifyError(@() gbd.prod.columns('none'), 'gbd:prod:columns');
        end

        function testRowsKeepWhatIsMissing(tc)
            Q = prodFixture();
            S = gbd.prod.rows(Q, 'summary', 'tr');
            tc.verifySize(S, [9 18]);
            tc.verifyEqual(S(end, 1:3), {'', 'Toplam', 14});
            tc.verifyTrue(all(isnan([S{:, 14}])), 'no total cost without every price');
            tc.verifyEqual(S{end, 11}, Q.total.time_min);
            tc.verifyEqual(columnOf(S, 'summary', 'state').', {'not_evaluated', 'finding', 'not_evaluated', 'finding', ...
                'not_evaluated', 'not_evaluated', 'not_evaluated', 'pass', 'finding'});
            C = gbd.prod.rows(Q, 'cost', 'en');
            gone = strcmp(columnOf(C, 'cost', 'state'), 'missing');
            tc.verifyEqual(cellfun(@isnan, columnOf(C, 'cost', 'price')), gone);
            M = gbd.prod.rows(Q, 'missing', 'en');
            tc.verifySize(M, [nnz(gone), 4]);
            tc.verifyEqual(unique(columnOf(M, 'missing', 'unit')).', {'kg', 'piece'});
            tc.verifyTrue(ismember('adet', columnOf(gbd.prod.rows(Q, 'missing', 'tr'), 'missing', 'unit')));
            R = gbd.prod.rows(Q, 'route', 'tr');
            tc.verifyEqual(nnz(strcmp(columnOf(R, 'route', 'state'), 'skipped')), 2);
            tc.verifyEqual(nnz(strcmp(columnOf(R, 'route', 'origin'), 'kullanıcı')), 1);
            % the findings of the heat treatment stand beside those of the part
            D = gbd.prod.rows(Q, 'dfm', 'tr');
            tc.verifyTrue(any(strcmp(columnOf(D, 'dfm', 'group'), 'Isıl işlem') & strcmp(columnOf(D, 'dfm', 'state'), 'finding')));
        end

        function testNoFunctionCalledByName(tc)
            list = dir(fullfile(fileparts(fileparts(dataFolder())), '+gbd', '+prod', '**', '*.m'));
            tc.assertNotEmpty(list);
            for f = list.'
                tc.verifyEmpty(regexp(fileread(fullfile(f.folder, f.name)), ...
                    '(?<![\w.])(str2func|feval|eval|evalin|evalc)(?!\w)', 'match'), f.name);
            end
        end
    end
end

function c = columnOf(C, name, id)
% The cells of the column id of the rows of a table.
W = gbd.prod.columns(name);
c = C(:, strcmp({W.id}, id));
end

function folder = dataFolder()
folder = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'data', 'production');
end

function write(folder, name, lines)
fid = fopen(fullfile(folder, [name '.csv']), 'w', 'n', 'UTF-8');
fprintf(fid, '%s\n', lines);
fclose(fid);
end

function broken(tc, folder, name, lines, row, column)
% The table with these lines is refused, at the row and the column.
write(folder, name, lines);
err = caught(@() gbd.prod.data(name, folder));
tc.verifyEqual(err.identifier, 'gbd:prod:data', char(lines(row)));
tc.verifySubstring(err.message, sprintf('%s.csv, row %d, column %s:', name, row, column));
delete(fullfile(folder, [name '.csv']));
end

function err = caught(fcn)
err = MException('none:none', 'no error');
try
    fcn();
catch err
end
end

function p = fullGear(bore)
% A gear of 300 x 40 mm whose section is a rectangle, without the web the app would give it.
p = gbd.prod.manualPart('gear', struct('z', 73, 'mn', 4, 'b', 40, 'bore', bore));
rz = [bore / 2, 0; 150, 0; 150, 40; bore / 2, 40; bore / 2, 0];
p.profile = struct('type', 'line', 'p', {rz(1:2, :), rz(2:3, :), rz(3:4, :), rz(4:5, :)}, 'c', [], 'ccw', false);
end
