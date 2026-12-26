classdef CadBomTest < matlab.unittest.TestCase
    %CADBOMTEST The bill of materials of a part plan (gbd.cad.bom), the manufacturing type of
    %   a part (gbd.cad.manufacturingType, data/cad/manufacturing_rules.csv), the product
    %   tree (gbd.cad.bomTree) and the files (gbd.cad.writeBom), read back by the app
    %   (gbd.cad.readBom) and by a plain table import. The plan is that of the study design
    %   (cadPlanCase).

    properties
        Plan
    end

    properties (TestParameter)
        arch = {'M0', 'M1', 'M2', 'M3', 'M4'}
    end

    methods (TestClassSetup)
        function makePlan(tc)
            tc.Plan = cadPlanCase();
        end
    end

    methods (Test)

        % ---- manufacturing type
        function testEveryPartGetsATypeWithEvidence(tc)
            T = gbd.cad.bom(tc.Plan, [], 'tr');
            n = numel(tc.Plan.parts);                                % then the small parts
            tc.verifyEqual(height(T), n + numel(tc.Plan.layout.hardware));
            tc.verifyTrue(all(T.mfg_id(n + 1:end) == "bought" & T.make_buy_id(n + 1:end) == "buy"));
            T = T(1:n, :);
            want = struct('pinion', 'bar', 'gear', 'forged', 'sun', 'bar', 'planet', 'bar', 'ring', 'forged', ...
                'carrier', 'forged', 'planet_pin', 'bar', 'mid_shaft', 'bar', 'prop_shaft', 'forged', ...
                'housing_rear', 'casting', 'housing_front', 'casting', 'planet_rollers', 'bought');
            for id = fieldnames(want).'
                tc.verifyEqual(T.mfg_id(T.id == id{1}), string(want.(id{1})), id{1});
            end
            tc.verifyTrue(all(T.mfg_id(startsWith(T.id, 'brg_')) == "bought"));
            words = struct('bar', 'çubuktan işleme', 'forged', 'dövme', 'casting', 'döküm', 'bought', 'satın alınan');
            for k = 1:height(T)
                tc.verifyEqual(char(T.mfg_type(k)), words.(T.mfg_id(k)), char(T.id(k)));
                tc.verifySubstring(T.mfg_evidence(k), 'Kural: ');
            end
            % the value of the part, the limit and the source of the rule
            da = gbd.ui.fmt(partOf(tc, 'gear').gear.da, 'tr');
            tc.verifyTrue(startsWith(T.mfg_evidence(T.id == "gear"), ['Diş ucu çapı Ø' da ' mm > Ø120 mm. Kural: ' ...
                'uygulamanın varsayımı: ']));
            d = gbd.ui.fmt(designCase('M1').R.best.mid.sh.d_o, 'tr');
            tc.verifyTrue(startsWith(T.mfg_evidence(T.id == "mid_shaft"), ['Mil çapı Ø' d ' mm ≤ Ø80 mm. ']));
            tc.verifyTrue(startsWith(T.mfg_evidence(T.id == "prop_shaft"), 'Flanş çapı Ø'));
            tc.verifyTrue(startsWith(T.mfg_evidence(T.id == "ring"), 'Parça türü halka dişli. '));
            % the grade of each kind of part, that of a bearing without what the CAD solid is called
            grade = struct('gear', 'Pyrowear 53', 'ring', '32CrMoV13', 'pin', 'M50NiL', 'shaft', 'AISI 4340', ...
                'carrier', 'AISI 4340', 'housing', 'A357-T6', 'bearing', 'AISI 52100', 'liner', 'AISI 4340', 'spacer', 'AISI 4340', ...
                'retainer', 'AISI 4340');
            for k = 1:height(T)
                tc.verifyEqual(char(T.material(k)), grade.(tc.Plan.parts(k).kind), char(T.id(k)));
            end
            % bought parts, and only these, are a kind of their own in every column
            bought = T.mfg_id == "bought";
            tc.verifyEqual(T.make_buy_id == "buy", bought);
            tc.verifyEqual(T.make_buy == "satın alma", bought);
            tc.verifyEqual(strlength(T.source) > 0, bought);
        end

        function testThePartsListHoldsTheOilSystem(tc, arch)
            % a rule for every kind of part of the oil system, in both languages and in a file
            P = gbd.cad.numbering(gbd.cad.partPlan(designCase(arch), struct('lube', true)));
            % M3 has no shaft with a drilled end, so it needs no plug
            kinds = {'nozzle', 'tube', 'block', 'equipment'};
            tc.assertTrue(all(ismember(kinds, {P.parts.kind})), strjoin(setdiff(kinds, {P.parts.kind}), ' '));
            of = struct('nozzle', "bar", 'tube', "bar", 'block', "bar", 'plug', "bar", 'equipment', "bought");
            word = struct('tr', "hazır borudan", 'en', "from ready tube");
            for lang = {'tr', 'en'}
                [T, S] = gbd.cad.bom(P, [], lang{1});
                n = numel(P.parts);
                tc.verifyEqual(height(T), n + numel(P.layout.hardware));
                for k = 1:n
                    p = P.parts(k);
                    if isfield(of, p.kind)
                        tc.verifyEqual(T.mfg_id(k), of.(p.kind), p.id);
                    elseif strcmp(p.kind, 'sleeve')
                        d = p.params(strcmp({p.params.name}, 'd_out')).value;
                        want = ["bar", "forged"];
                        tc.verifyEqual(T.mfg_id(k), want(1 + (d > 120)), p.id);
                    end
                    tc.verifyEqual(T.mfg_type(k) == word.(lang{1}), strcmp(p.kind, 'tube'), p.id);
                end
                tc.verifyEqual(T.make_buy_id == "buy", T.mfg_id == "bought");
                tc.verifyTrue(all(strlength(T.source(T.mfg_id(1:n) == "bought")) > 0));
                % the total: what is on the gearbox and has a known mass, the rest is named
                q = P.layout.hardware;
                tc.verifyEqual(S.cad_kg, P.mass.cad_kg + P.mass.oil_kg + sum([q.qty] .* [q.mass_kg]), 'RelTol', 1e-9);
                tc.verifyEmpty(S.(['cad_reason_' lang{1}]));
                tank = P.parts(strcmp({P.parts.id}, 'oil_tank'));
                tc.verifySubstring(S.(['note_' lang{1}]), tank.(['name_' lang{1}]));
                F = gbd.cad.writeBom(T, S, newFolder(tc), 'bom', lang{1});
                R = gbd.cad.readBom(F.csv);
                tc.verifyEqual(R.mfg_id, T.mfg_id);
            end
        end

        function testThresholdEdges(tc)
            g = partOf(tc, 'sun');
            typeAt = @(p) gbd.cad.manufacturingType(p);
            g.gear.da = 120;
            tc.verifyEqual({typeAt(g).type, typeAt(g).ruleId}, {'bar', 'gear_bar'});
            g.gear.da = 120 * (1 + eps);
            tc.verifyEqual(typeAt(g).type, 'bar');                  % the limit but for rounding
            g.gear.da = 120.001;
            m = typeAt(g);
            tc.verifyEqual({m.type, m.ruleId, m.value, m.limit}, {'forged', 'gear_forged', 120.001, 120});
            tc.verifySubstring(m.evidence_tr, 'Ø120,001 mm > Ø120 mm');  % told apart from the limit
            tc.verifySubstring(m.evidence_en, 'Ø120.001 mm > Ø120 mm');

            s = partOf(tc, 'mid_shaft');
            d = strcmp({s.params.name}, 'd_o');
            s.params(d).value = 80;
            tc.verifyEqual({typeAt(s).type, typeAt(s).ruleId}, {'bar', 'shaft_bar'});
            s.params(d).value = 80.5;
            tc.verifyEqual({typeAt(s).type, typeAt(s).ruleId}, {'forged', 'shaft_forged'});
            s.params(d).value = 50;
            s.params(end + 1) = struct('name', 'flange_d', 'value', 100, 'unit', 'mm', 'source', 'test');
            tc.verifyEqual({typeAt(s).type, typeAt(s).ruleId}, {'forged', 'shaft_flange_forged'});

            s.params = s.params([]);                                 % a shaft without a diameter
            tc.verifyError(@() typeAt(s), 'gbd:cad:manufacturing');
        end

        function testAssumedRulesLabelled(tc)
            R = gbd.cad.manufacturingType();
            tc.verifyEqual(numel(unique(R.id)), height(R));
            tc.verifyEqual(startsWith(R.source_tr, 'uygulamanın varsayımı: '), startsWith(R.source_en, 'app assumption: '));
            tc.verifyTrue(all(ismember(R.type, ["forged", "bar", "casting", "bought"])));
            for k = 1:height(R)
                assumed = startsWith(R.source_tr(k), 'uygulamanın varsayımı: ');
                given = strlength(R.source_url(k)) > 0;
                tc.verifyTrue(assumed || given, R.id(k));            % a document has its address
                tc.verifyEqual(given, strlength(R.read_date(k)) > 0, R.id(k));
                if given
                    tc.verifyTrue(startsWith(R.source_url(k), 'https://'), R.id(k));
                end
                tc.verifyEmpty(notationLeaks(R.source_tr(k)), R.id(k));
                tc.verifyEmpty(notationLeaks(R.source_en(k)), R.id(k));
            end
            T = gbd.cad.bom(tc.Plan, [], 'tr');
            E = gbd.cad.bom(tc.Plan, [], 'en');
            for k = 1:numel(tc.Plan.parts)
                assumed = startsWith(R.source_tr(R.id == T.mfg_rule(k)), 'uygulamanın varsayımı');
                tc.verifyEqual(T.mfg_basis(k) == "varsayım", assumed);
                tc.verifyEqual(T.mfg_basis(k) == "kural", ~assumed);
                tc.verifyEqual(E.mfg_basis(k) == "assumption", assumed);
                tc.verifyEqual(contains(T.mfg_evidence(k), 'uygulamanın varsayımı'), assumed);
            end
            tc.verifyEqual(T.mfg_basis(T.id == "housing_rear"), "kural");
            tc.verifyEqual(T.mfg_basis(T.id == "ring"), "varsayım");
        end

        % ---- quantities and masses
        function testQuantitiesCountInstances(tc)
            [T, S] = gbd.cad.bom(tc.Plan, [], 'tr');
            N = designCase('M1').R.best.t.N;
            tc.verifyEqual(T.qty(ismember(T.id, ["planet", "planet_pin", "planet_rollers"])), N * [1; 1; 1]);
            tc.verifyEqual(T.mass_total_kg, T.qty .* T.mass_each_kg);
            H = tc.Plan.layout.hardware;
            tc.verifyEqual(T.mass_each_kg, [tc.Plan.parts.mass_kg, H.mass_kg].');
            tc.verifyEqual(S.pieces, sum([tc.Plan.parts.qty, H.qty]));
            tc.verifyEqual(T.part_no(1), "RGB-01-001");
            tc.verifyEqual(T.sira, (1:height(T)).');
        end

        function testSmallPartsAreRowsWithTheirMass(tc)
            % the bolts, nuts, washers and dowels of the joint and what holds the ring gear: their
            % quantities follow from the parts, their masses by hand. An M8 bolt through 30 mm:
            % 30 + 2 x 1.6 + 6.8 + 2.5 = 42.5 mm, so the next length, 45; head 13 mm across flats
            % and 5.3 mm high, thread 7.188 mm on average: 775.7 + 1826.1 mm³ = 20.4 g
            P = tc.Plan;
            T = gbd.cad.bom(P, [], 'tr');
            E = gbd.cad.bom(P, [], 'en');
            row = @(id) T(T.id == id, :);
            rear = partOf(tc, 'housing_rear');
            n = size(rear.features(strcmp({rear.features.name}, 'FlangeHoles')).args.circles, 1);
            tc.verifyEqual([row('joint_bolt').qty, row('joint_nut').qty, row('joint_washer').qty, ...
                row('joint_dowel').qty, row('ring_pin').qty, row('ring_snap').qty], [n, n, 2 * n, 2, 12, 1]);
            tc.verifyEqual(row('joint_bolt').part_no, "ISO 4017 M8 x 45 - 10.9");
            tc.verifyEqual(row('joint_bolt').mass_each_kg, 7.85e-6 * (sqrt(3) / 2 * 169 * 5.3 + pi / 4 * (8 - 0.6495 * 1.25)^2 * 45), 'RelTol', 1e-9);
            tc.verifyEqual(row('joint_dowel').mass_each_kg, 7.85e-6 * pi / 4 * 36 * 30, 'RelTol', 1e-9);
            tc.verifyEqual(row('ring_pin').part_no, "ISO 8734 4 x 40 mm");
            small = T.group == 9 & T.mfg_rule == "";
            tc.verifyTrue(all(T.mass_each_kg(small) > 0));
            tc.verifyTrue(all(isnan(T.mass_readback_kg(small)) & T.file(small) == ""));
            tc.verifyTrue(all(startsWith(T.mfg_evidence(small), 'Hazır satın alınır.')));
            tc.verifyTrue(all(startsWith(E.mfg_evidence(small), 'It is bought ready made.')));
            % the classes of nut and washer go with that of the bolt, in words with their source
            ring = startsWith(T.id, "hold_");                       % the screws of the liner rings
            pin = startsWith(T.id, "slot_pin");                     % the pins of the bearings in the liners
            tc.verifyTrue(any(pin));
            tc.verifyEqual(unique(T.material(pin)), "Çelik, A tipi, 550–650 HV30");
            tc.verifyEqual(T.material(small & ~ring & ~pin).', ["Çelik, sınıf 10.9 (ISO 898-1)", "Çelik, sınıf 10 (ISO 898-2)", ...
                "Çelik, sertlik 300 HV", "Çelik, A tipi, 550–650 HV30", "Çelik, A tipi, 550–650 HV30", ...
                "Çelik (alaşımı ve sertliği seçilmedi)"]);
            tc.verifyTrue(any(ring));
            screw = startsWith(T.id, "hold_screw");
            tc.verifyEqual(T.material(screw), compose("Çelik, sınıf %s (ISO 898-1)", extractAfter(T.part_no(screw), " - ")));
            tc.verifyEqual(unique(T.material(ring & ~screw)), "Çelik (sınıfı seçilmedi)");
            tc.verifyTrue(all(contains(T.mfg_evidence(small), 'Malzemenin kaynağı: ')));
            tc.verifyTrue(all(E.material(small) ~= T.material(small)));
            % a plan of some parts without the housing has none of them
            Q = gbd.cad.partPlan(designCase('M1'), struct('include', {{'sun', 'ring'}}));
            tc.verifyEqual(height(gbd.cad.bom(Q, [], 'tr')), 2);
        end

        function testTotalsBesideTheMassModel(tc)
            [T, S] = gbd.cad.bom(tc.Plan, [], 'tr');
            tc.verifyEqual(S.cad_kg, sum(T.mass_total_kg));
            tc.verifyEqual(S.model_kg, designCase('M1').R.best.mass.total);
            tc.verifyEqual(S.difference_kg, S.cad_kg - S.model_kg);
            tc.verifyNotEmpty(S.note_tr);
            tc.verifyNotEmpty(S.note_en);
            tc.verifyNotEqual(S.note_tr, S.note_en);
            tc.verifyEmpty([S.cad_reason_tr, S.cad_reason_en, S.model_reason_tr, S.difference_reason_tr]);
        end

        function testReadbackMassEmptyWhenNotEvaluated(tc)
            % without CATIA no part has one; with a comparison all but those not evaluated
            [T, S] = gbd.cad.bom(tc.Plan, [], 'tr');
            tc.verifyTrue(all(isnan(T.mass_readback_kg)));
            tc.verifyEqual([S.readback_kg, S.readback_missing], [NaN, numel(tc.Plan.parts)]);
            tc.verifySubstring(S.readback_reason_tr, 'geri okunmadı');

            C = comparison(tc.Plan, 1.001);
            [T, S] = gbd.cad.bom(tc.Plan, C, 'tr');
            n = numel(tc.Plan.parts);                                % the small parts are not in CATIA
            tc.verifyEqual(T.mass_readback_kg(1:n), 1.001 * T.mass_each_kg(1:n), 'RelTol', 1e-12);
            tc.verifyEqual(S.readback_kg, 1.001 * sum(T.mass_total_kg(1:n)) + sum(T.mass_total_kg(n + 1:end)), 'RelTol', 1e-12);
            tc.verifyEqual({S.readback_missing, S.readback_reason_tr}, {0, ''});

            C.parts(2).state = 'not_evaluated';                      % its mass does not count
            C.parts(5) = [];                                         % not in the comparison
            [T, S] = gbd.cad.bom(tc.Plan, C, 'en');
            tc.verifyEqual(find(isnan(T.mass_readback_kg(1:n))), [2; 5]);
            tc.verifyEqual([S.readback_kg, S.readback_missing], [NaN, 2]);
            tc.verifySubstring(S.readback_reason_en, ['items without a mass read back (2): ' ...
                tc.Plan.parts(2).name_en ', ' tc.Plan.parts(5).name_en]);
            tc.verifyEqual(S.cad_kg, sum(T.mass_total_kg));          % the calculated total stays
        end

        function testTotalOnlyWithEveryMass(tc)
            P = tc.Plan;
            k = find(strcmp({P.parts.id}, 'mid_shaft'));
            P.parts(k).mass_kg = NaN;
            P.mass.model_kg = NaN;
            [T, S] = gbd.cad.bom(P, [], 'tr');
            tc.verifyEqual([S.cad_kg, S.model_kg, S.difference_kg], [NaN NaN NaN]);
            tc.verifySubstring(S.cad_reason_tr, ['1 kalem var: ' P.parts(k).name_tr '.']);
            tc.verifySubstring(S.cad_reason_en, P.parts(k).name_en);
            tc.verifyNotEmpty(S.model_reason_tr);
            tc.verifyNotEmpty(S.difference_reason_en);
            N = gbd.cad.bomTree(T, S);
            without = ["1"; "1.3"; N.position(N.part_no == string(P.parts(k).partNo))];
            tc.verifyEqual(N.position(isnan(N.mass_total_kg)), without);
            tc.verifyEqual(N.position(strlength(N.note) > 0), without);
            F = gbd.cad.writeBom(T, S, newFolder(tc), 'bom', 'tr');
            [~, Q, M] = gbd.cad.readBom(F.xlsx);
            tc.verifyEqual([Q.cad_kg, Q.model_kg, Q.difference_kg], [NaN NaN NaN]);
            tc.verifyEqual(Q.cad_note, S.cad_reason_tr);
            tc.verifyEqual(M.note, N.note);
        end

        function testRepresentativeBearingsLabelled(tc)
            word = @(lang) gbd.ui.str('cad_representative', lang);
            for lang = {'tr', 'en'}
                T = gbd.cad.bom(tc.Plan, [], lang{1});
                T = T(1:numel(tc.Plan.parts), :);
                bearing = T.group == 9;
                tc.verifyEqual(nnz(bearing), 7);
                tc.verifyTrue(all(startsWith(T.source(bearing), [word(lang{1}) ' ('])), lang{1});
                tc.verifyTrue(all(T.source(~bearing) == ""), lang{1});
            end
            tc.verifySubstring(T.source(T.id == "brg_prop_qj"), 'mass model');
            tc.verifySubstring(T.source(T.id == "planet_rollers"), 'planet bearing of the design');
            sel = struct('position', 'prop_roller', 'designation', 'NU 1010', 'd', 50, 'D', 80, 'B', 16, ...
                'catalog_ref', 'row 12, maker');
            T = gbd.cad.bom(cadPlanCase(sel), [], 'tr');
            tc.verifyEqual(T.source(T.id == "brg_prop_roller"), "katalog: NU 1010, row 12, maker; " ...
                + "doğruluk sınıfı P5, iç boşluk CN, uçları profilli makaralar");
            tc.verifyTrue(all(startsWith(T.source(startsWith(T.id, ["brg_", "planet_rollers"]) ...
                & T.id ~= "brg_prop_roller"), 'temsili')));
        end

        function testPlanFromAJobFile(tc)
            % a plan read back from JSON, where NaN has become []
            P = jsondecode(jsonencode(tc.Plan));
            [T, S] = gbd.cad.bom(P, [], 'en');
            [U, R] = gbd.cad.bom(tc.Plan, [], 'en');
            tc.verifyEqual(T, U, 'RelTol', 1e-12);
            tc.verifyEqual(S, R, 'RelTol', 1e-12);
        end

        % ---- product tree
        function testProductTree(tc)
            [T, S] = gbd.cad.bom(tc.Plan, [], 'tr');
            N = gbd.cad.bomTree(T, S);
            tc.verifyEqual(N.position(1:4), ["1"; "1.1"; "1.1.1"; "1.1.2"]);
            tc.verifyEqual(N.level, count(N.position, '.') + 1);
            tc.verifyEqual(numel(unique(N.position)), height(N));
            tc.verifyEqual(N.name(1), "RGB dişli kutusu (M1)");
            tc.verifyEqual(N.name(N.level == 2), ["Birinci kademe"; "İkinci kademe"; "Miller"; "Gövde"; ...
                "Satın alınan parçalar"]);
            % every part once, and each level holds the sum of the one below
            part = N.level == 3;
            tc.verifyEqual(sort(N.part_no(part)), sort(T.part_no));
            tc.verifyTrue(all(N.part_no(~part) == "") && all(N.note == ""));
            for level = 1:3
                tc.verifyEqual(sum(N.qty(N.level == level)), S.pieces);
                tc.verifyEqual(sum(N.mass_total_kg(N.level == level)), S.cad_kg, 'RelTol', 1e-12);
            end
            in = startsWith(N.position, '1.2.');
            tc.verifyEqual(N.name(in), T.name(T.group == 2));
            tc.verifyEqual(N.qty(N.position == "1.2"), sum(T.qty(T.group == 2)));

            % one gear stage has no number; an absent group leaves no gap
            P = tc.Plan;
            P.parts = P.parts(ismember([P.parts.group], [1 4]));
            P.layout.hardware = P.layout.hardware([]);
            [T, S] = gbd.cad.bom(P, [], 'en');
            N = gbd.cad.bomTree(T, S);
            tc.verifyEqual(N.name(N.level == 2), ["Gear stage"; "Housing"]);
            tc.verifyEqual(N.position(N.level == 2), ["1.1"; "1.2"]);
        end

        % ---- files
        function testCsvFollowsTheInterfaceLanguage(tc)
            folder = newFolder(tc);
            marks = struct('tr', ',', 'en', '.');
            for lang = {'tr', 'en'}
                [T, S] = gbd.cad.bom(tc.Plan, comparison(tc.Plan, 0.999), lang{1});
                F = gbd.cad.writeBom(T, S, folder, ['bom ' lang{1}], lang{1}, {'csv'});
                tc.verifyEqual(fieldnames(F), {'csv'});
                fid = fopen(F.csv);
                bytes = fread(fid, 3).';
                fclose(fid);
                tc.verifyEqual(bytes, [239 187 191]);
                % as any program with the settings of the language reads it
                opts = delimitedTextImportOptions('NumVariables', 14, 'Delimiter', ';', 'DataLines', 2, ...
                    'Encoding', 'UTF-8');
                opts = setvartype(opts, [1 4 7 8 9], 'double');
                opts = setvartype(opts, [2 3 5 6 10:14], 'string');
                opts = setvaropts(opts, [1 4 7 8 9], 'DecimalSeparator', marks.(lang{1}), 'ThousandsSeparator', '');
                R = readtable(F.csv, opts);
                tc.verifyEqual(height(R), height(T));
                tc.verifyEqual(R{:, [1 4 7 8 9]}, T{:, {'sira', 'qty', 'mass_each_kg', 'mass_readback_kg', ...
                    'mass_total_kg'}}, 'RelTol', 1e-9);
                tc.verifyEqual(R{:, [2 3 5]}, T{:, {'part_no', 'name', 'material'}});
                first = split(string(fgetlOf(F.csv)), ';');
                tc.verifyEqual(numel(first), 14);
                tc.verifyEqual(erase(first(1), char(65279)), string(gbd.ui.str('cadbom_list_sira', lang{1})));
            end
        end

        function testRoundTrip(tc)
            % the app finds in its own files what it wrote, in both languages, with masses not
            % known, quotes and separators in a text
            folder = newFolder(tc);
            P = tc.Plan;
            P.parts(3).name_tr = 'Güneş "A"; özel';
            P.parts(3).name_en = 'Sun "A"; special';
            C = comparison(P, 1.0004);
            C.parts(4).state = 'not_evaluated';
            for lang = {'tr', 'en'}
                [T, S] = gbd.cad.bom(P, C, lang{1});
                F = gbd.cad.writeBom(T, S, folder, ['bom ' lang{1}], lang{1});
                names = T.Properties.VariableNames(1:14);
                for kind = {'csv', 'xlsx'}
                    [R, Q, N] = gbd.cad.readBom(F.(kind{1}));
                    tc.verifyEqual(R(:, [names, {'make_buy_id', 'mfg_id'}]), T(:, [names, {'make_buy_id', 'mfg_id'}]), ...
                        'RelTol', 1e-9);
                    tc.verifyEqual(Q.lang, lang{1});
                end
                for f = {'pieces', 'cad_kg', 'readback_kg', 'model_kg', 'difference_kg'}
                    tc.verifyEqual(Q.(f{1}), S.(f{1}), 'RelTol', 1e-12, f{1});
                end
                tc.verifyEqual(Q.readback_note, S.(['readback_reason_' lang{1}]));
                tc.verifyEqual(Q.difference_note, S.(['note_' lang{1}]));
                tree = gbd.cad.bomTree(T, S);
                tree.Properties = N.Properties;                      % the headings
                tc.verifyEqual(N, tree, 'RelTol', 1e-12);
            end
            file = fullfile(folder, 'other.csv');
            gbd.io.writeCsv(file, {'a', 'b'; 1, 2}, 'tr');
            tc.verifyError(@() gbd.cad.readBom(file), 'gbd:cad:bomFile');
            file = fullfile(folder, 'other.xlsx');
            writecell({'a', 'b'; 1, 2}, file, 'UseExcel', false);
            tc.verifyError(@() gbd.cad.readBom(file), 'gbd:cad:bomFile');
        end

        function testWorkbookSheets(tc)
            folder = newFolder(tc);
            sheets = struct('tr', {{'Parça listesi', 'Ürün ağacı'}}, 'en', {{'Parts list', 'Product tree'}});
            for lang = {'tr', 'en'}
                [T, S] = gbd.cad.bom(tc.Plan, [], lang{1});
                F = gbd.cad.writeBom(T, S, folder, lang{1}, lang{1}, {'xlsx'});
                tc.verifyEqual(cellstr(sheetnames(F.xlsx)).', sheets.(lang{1}));
                X = readcell(F.xlsx, 'Sheet', 1);
                tc.verifyClass(X{2, 7}, 'double');                   % numbers are number cells
                tc.verifyTrue(ismissing(X{2, 8}));                   % not known: an empty cell
                % the rules that decided a part, each with its source
                at = find(cellfun(@(c) isequal(c, gbd.ui.str('cadbom_rules', lang{1})), X(:, 1)));
                rules = X(at + 2:end, 1:7);
                tc.verifySize(rules, [numel(setdiff(T.mfg_rule, "")), 7]);
                tc.verifyTrue(all(cellfun(@ischar, rules(:, 1:5)), 'all'));
                R = gbd.cad.manufacturingType();
                R = R(ismember(R.id, T.mfg_rule), :);
                tc.verifyEqual(string(rules(:, 5)), R.("source_" + lang{1}));
                % no raw id in any cell but the addresses
                Y = readcell(F.xlsx, 'Sheet', 2);
                text = [X(cellfun(@ischar, X)); Y(cellfun(@ischar, Y))];
                for c = reshape(text, 1, [])
                    tc.verifyEmpty(notationLeaks(c{1}), c{1});
                end
            end
        end

        function testNeverOverwrites(tc)
            folder = newFolder(tc);
            [T, S] = gbd.cad.bom(tc.Plan, [], 'tr');
            F = gbd.cad.writeBom(T, S, folder, 'bom', 'tr', {'xlsx'});
            before = dir(F.xlsx);
            G = gbd.cad.writeBom(T, S, folder, 'bom', 'tr');         % one name taken: both numbered
            tc.verifyEqual(struct2cell(G), {fullfile(folder, 'bom-01.csv'); fullfile(folder, 'bom-01.xlsx')});
            H = gbd.cad.writeBom(T, S, folder, 'bom', 'tr');
            tc.verifyEqual(H.csv, fullfile(folder, 'bom-02.csv'));
            tc.verifyEqual(dir(F.xlsx), before);
            tc.verifyEmpty(dir(fullfile(folder, '*.tmp-*')));
            tc.verifyError(@() gbd.cad.writeBom(T, S, folder, 'bom', 'en'), 'gbd:cad:bomLang');
            tc.verifyError(@() gbd.cad.writeBom(T, S, fullfile(folder, 'none'), 'bom', 'tr'), 'gbd:io:write');
        end

        function testTextsInBothLanguages(tc)
            [T, S] = gbd.cad.bom(tc.Plan, [], 'tr');
            [E, R] = gbd.cad.bom(tc.Plan, [], 'en');
            n = numel(tc.Plan.parts);
            tc.verifyEqual(T.material(1:n), E.material(1:n));        % a grade has one name
            for f = {'name', 'make_buy', 'mfg_type', 'mfg_evidence', 'mfg_basis'}
                tc.verifyTrue(all(T.(f{1}) ~= E.(f{1})), f{1});
                for s = [T.(f{1}); E.(f{1})].'
                    tc.verifyEmpty(notationLeaks(s), char(s));
                end
            end
            ids = {'id', 'group', 'make_buy_id', 'mfg_id', 'mfg_rule'};
            tc.verifyEqual(T(:, ids), E(:, ids));
            tc.verifyEqual(rmfield(S, 'lang'), rmfield(R, 'lang'));
            tc.verifyError(@() gbd.cad.bom(tc.Plan, [], 'de'), 'gbd:ui:lang');
            file = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'data', 'strings', 'cadbom.csv');
            for id = cellstr(gbd.lib.readLibrary(file, {}).id).'
                for lang = {'tr', 'en'}
                    tc.verifyEmpty(notationLeaks(gbd.ui.str(id{1}, lang{1})), id{1});
                end
            end
        end
    end
end

function p = partOf(tc, id)
p = tc.Plan.parts(strcmp({tc.Plan.parts.id}, id));
end

function C = comparison(P, factor)
% The comparison (gbd.cad.compare) of parts whose mass read back is factor times the planned.
C.parts = struct('id', {P.parts.id}, 'state', 'pass', 'mass_cad_kg', num2cell(factor * [P.parts.mass_kg]));
end

function folder = newFolder(tc)
f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
folder = f.Folder;
end

function s = fgetlOf(file)
% The first line of a file.
fid = fopen(file, 'r', 'n', 'UTF-8');
s = fgetl(fid);
fclose(fid);
end
