classdef ProdGradeTest < matlab.unittest.TestCase
    %PRODGRADETEST The material catalogue (gbd.prod.grade, findGrade, defaultGrade,
    %   gradeChecks): names, sources and values of the grades, the material of every part of
    %   the designs and the warnings of a material that does not suit its part.

    methods (Test)

        function testAliasFindsTheGrade(tc)
            cases = {'17crnimo6', '18CrNiMo7-6'; '1.6587', '18CrNiMo7-6'; 'AMS 6265', '9310'
                'ams-6260', '9310'; 'pyrowear53', 'P53'; 'AMS6308', 'P53'; 'K71040', 'P53'
                '32cdv13', 'N13'; 'gkh', 'N13'; '1.7765', 'N13'; 'CBS 50 NiL', 'M50NiL'
                'm50', 'M50'; '1.3551', 'M50'; '100cr6', '52100'; 'a357', 'A357'; 'AISI 4340', '4340'};
            for k = 1:size(cases, 1)
                [ids, near] = gbd.prod.findGrade(cases{k, 1});
                tc.verifyEqual(ids, cases(k, 2), cases{k, 1});
                tc.verifyFalse(near, cases{k, 1});
            end
            % a close steel is found, and marked as close
            [ids, near] = gbd.prod.findGrade('1.8523');
            tc.verifyEqual(ids, {'N13'});
            tc.verifyTrue(near);
            % a part of a name, from three characters on
            tc.verifyEqual(gbd.prod.findGrade('pyro'), {'P53'});
            tc.verifyEqual(sort(gbd.prod.findGrade("AMS 64")), {'4340', '52100', 'M50', 'N13'});
        end

        function testUnknownNameFindsNothing(tc)
            for name = {'316L', 'xyz', '', ' - ', '53'}
                [ids, near] = gbd.prod.findGrade(name{1});
                tc.verifyEmpty(ids, name{1});
                tc.verifyEmpty(near, name{1});
            end
            tc.verifyError(@() gbd.prod.grade('316L'), 'gbd:prod:grade');
        end

        function testEveryValueHasItsSource(tc)
            T = gbd.prod.grade();
            tc.verifyEqual(sort(T.id).', sort(["18CrNiMo7-6", "9310", "P53", "M50NiL", "N13", "4340", ...
                "52100", "M50", "A357"]));
            for id = reshape(cellstr(T.id), 1, [])
                g = gbd.prod.grade(id{1});
                % a grade with a value the app assumes says so; it names a document for the others
                assumed = any(strcmp(id{1}, {'P53', 'M50NiL', '4340', 'A357'}));
                tc.verifyEqual(strcmp(gbd.prod.basis(g.source_tr), 'assumption'), assumed, id{1});
                tc.verifyFalse(startsWith(g.source_tr, 'uygulamanın varsayımı'), id{1});
                for url = strtrim(strsplit(g.source_url, '|'))
                    tc.verifyTrue(startsWith(url{1}, 'https://') && ~contains(url{1}, ' '), [id{1} ': ' url{1}]);
                end
                texts = {g.name, g.condition_tr, g.condition_en, g.note_tr, g.note_en};
                tc.verifyFalse(any(cellfun(@isempty, texts)), id{1});
                tc.verifyTrue(iscellstr(g.aliases) && ~isempty(g.aliases), id{1}); %#ok<ISCLSTR>
                % values in their order of size, in the units of the names
                tc.verifyFalse(g.Rp02_MPa >= g.Rm_MPa, id{1});
                tc.verifyFalse(g.case_HRC_lo > g.case_HRC_hi || g.core_HRC_lo > g.core_HRC_hi, id{1});
                tc.verifyTrue(g.rho_kg_mm3 > 2.6e-6 && g.rho_kg_mm3 < 8.1e-6, id{1});
                tc.verifyFalse(g.E_MPa < 7e4 || g.E_MPa > 2.2e5, id{1});
            end
        end

        function testValuesAsTheMakersGiveThem(tc)
            % converted from the units of the data sheets
            ksi = 6.894757;
            g = gbd.prod.grade('9310');                 % SSA: 175 and 155 ksi, 0.2836 lb/in³
            tc.verifyEqual([g.Rm_MPa, g.Rp02_MPa], [175, 155] * ksi, 'AbsTol', 1);
            tc.verifyEqual(g.rho_kg_mm3, 0.2836 * 0.45359237 / 25.4^3, 'RelTol', 1e-3);
            tc.verifyEqual([g.core_HRC_lo, g.core_HRC_hi], [35, 39]);           % 331 to 363 HB
            g = gbd.prod.grade('M50');                  % Carpenter: 0.2880 lb/in³, 29.5e3 ksi, 700 °F
            tc.verifyEqual([g.rho_kg_mm3, g.E_MPa], [0.2880 * 0.45359237 / 25.4^3, 29.5e3 * ksi], 'RelTol', 3e-3);
            tc.verifyEqual(g.Tmax_C, (700 - 32) / 1.8, 'AbsTol', 0.5);
            g = gbd.prod.grade('P53');                  % Carpenter: 170 and 140 ksi
            tc.verifyEqual([g.Rm_MPa, g.Rp02_MPa], [170, 140] * ksi, 'AbsTol', 1);
        end

        function testDefaultsOfTheExample(tc)
            want = struct('gear', 'P53', 'ring', 'N13', 'pin', 'M50NiL', 'shaft', '4340', 'carrier', '4340', ...
                'housing', 'A357');
            for it = prodFixture().items
                id = gbd.prod.defaultGrade(it.part);
                if strcmp(it.part.make_buy, 'buy')
                    tc.verifyEmpty(id, it.part.id);
                else
                    tc.verifyEqual(id, want.(it.part.kind), it.part.id);
                end
            end
        end

        function testEveryPartOfEveryDesign(tc)
            % the default material of each made part suits it and the strength of its design
            for arch = {'M0', 'M1', 'M2', 'M4'}
                res = designCase(arch{1});
                for p = gbd.cad.partPlan(res).parts
                    if ~strcmp(p.make_buy, 'buy')
                        g = gbd.prod.grade(gbd.prod.defaultGrade(p));
                        W = gbd.prod.gradeChecks(p, g, res);
                        tc.verifyEmpty(W, strjoin([arch, {p.id}, {W.msg_en}]));
                    end
                end
            end
        end

        function testGradeThatDoesNotSuitThePart(tc)
            gear = gbd.prod.manualPart('gear', struct('z', 37, 'mn', 2, 'b', 70, 'bore', 57));
            ring = gbd.prod.manualPart('ring', struct('z', 119, 'mn', 2, 'b', 70));
            pin = gbd.prod.manualPart('pin', struct('d', 43, 'L', 105));
            shaft = gbd.prod.manualPart('shaft', struct('d_o', 45, 'L', 130));
            housing = gbd.prod.manualPart('housing', struct('D', 300, 'L', 160, 'wall', 5));
            cases = {
                gear, 'N13', 'materials_class_gear', {'32CrMoV13', '1,500 MPa'}, 'AISI 9310'
                gear, '4340', 'materials_class_gear', {'no hard layer'}, 'Pyrowear 53'
                ring, '4340', 'materials_class_ring', {'1,250 MPa', '420 MPa'}, '32CrMoV13'
                pin, '4340', 'materials_class_pin', {'58 HRC'}, 'M50NiL'
                shaft, '52100', 'materials_class_shaft', {'bearing steel'}, 'AISI 4340'
                housing, '9310', 'materials_class_housing', {'carburizing steel', 'heavier'}, 'A357-T6'};
            for k = 1:size(cases, 1)
                [p, id, code, words, better] = cases{k, :};
                W = gbd.prod.gradeChecks(p, gbd.prod.grade(id));
                tc.assertNumElements(W, 1, [p.id ' ' id]);
                tc.verifyEqual({W.code, W.field, W.severity}, {code, 'grade', 'warning'});
                for w = words
                    tc.verifySubstring(W.msg_en, w{1});
                end
                tc.verifySubstring(W.action_en, better);
                for text = {W.msg_tr, W.msg_en, W.action_tr, W.action_en}
                    tc.verifyEmpty(notationLeaks(text{1}));
                end
            end
            % a pin of bearing steel, a shaft with a hard surface and any bought part are fine
            tc.verifyEmpty(gbd.prod.gradeChecks(pin, gbd.prod.grade('M50')));
            tc.verifyEmpty(gbd.prod.gradeChecks(shaft, gbd.prod.grade('9310')));
            % nor is a carburized ring, a titanium shaft or a magnesium housing a mistake
            for it = {ring, 'P53'; shaft, 'TI64'; housing, 'WE43'; housing, 'ZE41'; housing, 'C355'}.'
                tc.verifyEmpty(gbd.prod.gradeChecks(it{1}, gbd.prod.grade(it{2})), it{2});
            end
            W = gbd.prod.gradeChecks(gear, gbd.prod.grade('TI64'));
            tc.verifyEqual({W.code}, {'materials_class_gear'});
            % the design took another one: only the production plan changes
            shaft.grade = '4340';
            W = gbd.prod.gradeChecks(shaft, gbd.prod.grade('9310'));
            tc.verifyEqual({W.code, W.severity}, {'materials_other', 'info'});
            tc.verifySubstring(W.msg_en, 'AISI 4340');
            bought = prodFixture().items(end).part;
            tc.verifyEmpty(gbd.prod.gradeChecks(bought, gbd.prod.grade('A357')));
        end

        function testShaftWeakerThanTheDesign(tc)
            res = designCase('M1');
            P = gbd.cad.partPlan(res).parts;
            shaft = P(strcmp({P.id}, 'mid_shaft'));
            W = gbd.prod.gradeChecks(shaft, gbd.prod.grade('P53'), res);
            tc.assertEqual({W.code}, {'materials_weak'});
            tc.verifySubstring(W.msg_en, '1,172 MPa');
            tc.verifySubstring(W.msg_tr, '1.240 MPa');
            W = gbd.prod.gradeChecks(shaft, setfield(gbd.prod.grade('P53'), 'Rm_MPa', NaN), res); %#ok<SFLD>
            tc.verifyEqual({W.code}, {'materials_unknown'});
        end

        function testMissingValuesStayEmpty(tc)
            % what the makers do not publish is NaN, never a guess
            tc.verifyTrue(isnan(gbd.prod.grade('52100').Rm_MPa));
            tc.verifyTrue(isnan(gbd.prod.grade('M50').Rp02_MPa));
            tc.verifyTrue(isnan(gbd.prod.grade('9310').E_MPa));
            tc.verifyTrue(isnan(gbd.prod.grade('A357').case_HRC_lo));
            tc.verifyEqual(gbd.prod.grade('A357').wnr, '');
            tc.verifyTrue(isnan(gbd.prod.grade('4340').case_HV));
        end
    end
end
