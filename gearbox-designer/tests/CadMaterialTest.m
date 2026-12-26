classdef CadMaterialTest < matlab.unittest.TestCase
    %CADMATERIALTEST The materials of the CAD parts: the grades (gbd.cad.grade,
    %   gbd.mat.data), the material of a part (gbd.cad.partMaterial, planMaterials), the
    %   library of CATIA (gbd.cad.vbs.materialList and the material steps of catlib.vbs, run
    %   with stand-ins for CATIA's objects), its comparison (gbd.cad.compare) and the files for
    %   ANSYS (gbd.cad.writeMaterials, writeMatml, readMatml and malzeme-ata.py, run with
    %   stand-ins for those of Mechanical). That CATIA itself takes them is CatiaCadTest's.

    properties (TestParameter)
        % cadKindsPlan, a part of every kind, and the designs of the architectures
        plan = {'kinds', 'M0', 'M1', 'M2', 'M3', 'M4'}
    end

    properties (Constant)
        FIELDS = {'rho', 'E', 'nu', 'alpha', 'T0', 'Rp02', 'Rm'}
        % where ANSYS 2023 R1 puts its sample materials
        SAMPLE = 'C:\Program Files\ANSYS Inc\v231\Addins\EngineeringData\Samples\General_Materials.xml'
    end

    properties
        Root
    end

    methods (TestMethodSetup)
        function makeRoot(tc)
            f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            tc.Root = f.Folder;
        end
    end

    methods (Test)

        % ---- the data
        function testGradesAreWholeAndSourced(tc)
            C = gbd.mat.data('components');
            made = unique(C.today(~ismember(C.today, ["", "321", "6061"]))).';    % the oil parts have no Poisson's ratio
            tc.verifyNumElements(made, 6);
            for id = made
                g = gbd.cad.grade(id);
                tc.verifyTrue(all(g.name >= ' ' & g.name <= '~'), g.name);
                % a metal: stiffness, Poisson's ratio and expansion in the range of all steels
                % and aluminium alloys, yield below tensile strength
                tc.verifyTrue(g.E_MPa >= 6e4 && g.E_MPa <= 2.2e5, g.name);
                tc.verifyTrue(g.nu >= 0.25 && g.nu <= 0.35, g.name);
                tc.verifyTrue(g.alpha_1_K >= 1e-5 && g.alpha_1_K <= 2.5e-5, g.name);
                tc.verifyLessThan(g.alpha_lo_C, g.alpha_hi_C, g.name);
                tc.verifyTrue(g.Rp02_MPa > 0 && g.Rp02_MPa < g.Rm_MPa, g.name);
                for f = {'state_tr', 'state_en', 'source_tr', 'source_en'}
                    tc.verifyNotEmpty(g.(f{1}), [g.name ' ' f{1}]);
                end
                tc.verifyTrue(hasOpenSource(g.source_en, g.source_url, g.read_date), g.name);
            end
            tc.verifyError(@() gbd.cad.grade('tin'), 'gbd:cad:grade');
        end

        function testSameValuesAsTheProductionCatalogue(tc)
            % drawings and production pages name a grade alike and give it the same numbers
            for id = gbd.prod.grade().id.'
                [g, h] = deal(gbd.cad.grade(id), gbd.prod.grade(id));
                tc.verifyEqual(g.name, h.name);
                for c = {'E_MPa', 'Rp02_MPa', 'Rm_MPa'}
                    if ~any(isnan([g.(c{1}), h.(c{1})]))
                        tc.verifyEqual(g.(c{1}), h.(c{1}), [char(id) ' ' c{1}]);
                    end
                end
            end
        end

        % ---- the material of a part
        function testEveryKindHasItsGrade(tc)
            want = struct('gear', 'Pyrowear 53', 'ring', '32CrMoV13', 'pin', 'M50NiL', 'shaft', 'AISI 4340', ...
                'carrier', 'AISI 4340', 'housing', 'A357-T6', 'bearing', 'AISI 52100 envelope RGB-09-001');
            P = cadKindsPlan();
            tc.verifyEqual(sort(unique({P.parts.kind})), sort(fieldnames(want)).');
            for p = P.parts
                M = gbd.cad.partMaterial(p);
                if strcmp(p.kind, 'bearing')
                    tc.verifyEqual(M.name, ['AISI 52100 envelope ' p.file]);
                else
                    tc.verifyEqual(M.name, want.(p.kind), p.id);
                end
                tc.verifyEqual(M.envelope, strcmp(p.kind, 'bearing'));
                % the texts give the density, the range of the expansion and the sources
                g = gbd.cad.grade(M.grade);
                for lang = {'tr', 'en'}
                    text = M.(['text_' lang{1}]);
                    tc.verifySubstring(text, [gbd.ui.fmt(M.rho, lang{1}) ' kg/m³']);
                    tc.verifySubstring(text, g.(['source_' lang{1}]));
                    tc.verifySubstring(text, g.(['state_' lang{1}]));
                    tc.verifyFalse(contains(text, '%'));
                end
                tc.verifyEqual(contains(M.text_en, 'stands for a whole bearing'), M.envelope);
            end
        end

        function testChosenGradeOfAPart(tc)
            P = cadKindsPlan();
            p = P.parts(strcmp({P.parts.id}, 'gear'));
            p.grade = 'N13';
            M = gbd.cad.partMaterial(p);
            tc.verifyEqual({M.name, M.Rp02}, {'32CrMoV13', 1060});
            % a plan of an older job has no such field
            tc.verifyEqual(gbd.cad.partMaterial(rmfield(p, 'grade')).name, 'Pyrowear 53');
            p.grade = 'tin';
            tc.verifyError(@() gbd.cad.partMaterial(p), 'gbd:cad:grade');
            p.grade = '';
            p.kind = 'cover';
            tc.verifyError(@() gbd.cad.partMaterial(p), 'gbd:cad:grade');
        end

        function testVolumeTimesDensityIsTheMassOfTheApp(tc, plan)
            P = tc.planOf(plan);
            [M, of] = gbd.cad.planMaterials(P);
            tc.verifyEqual(numel(of), numel(P.parts));
            tc.verifyEqual(sort(unique(of)), 1:numel(M));
            tc.verifyEqual(numel(unique({M.name})), numel(M));
            for k = 1:numel(P.parts)
                p = P.parts(k);
                m = M(of(k));
                tc.verifyEqual(m, gbd.cad.partMaterial(p), p.id);
                tc.verifyEqual(p.volume_mm3 * 1e-9 * m.rho, p.mass_kg, 'RelTol', 1e-12, p.id);
                % only an envelope is lighter than its steel
                full = 1e9 * gbd.cad.material(p.material).rho;
                tc.verifyEqual(m.rho < full * (1 - 1e-9), m.envelope, p.id);
            end
            % the same from job.json
            Q = jsondecode(jsonencode(P));
            tc.verifyEqual(gbd.cad.planMaterials(Q), M);
        end

        function testSolidsFilledInPartHaveTheirOwnMaterial(tc)
            % the clamps of the oil tubes are steel and rubber, two sizes of them two densities.
            % CATIA looks a material up by its name, so each needs a name of its own
            [~, ~, ~, res] = oilCase(tc, 'M3');
            P = gbd.cad.partPlan(res, struct('lube', true));
            [M, of] = gbd.cad.planMaterials(P);
            clamp = find(startsWith({P.parts.id}, 'oil_clamp'));
            tc.assertGreaterThan(numel(clamp), 1);
            tc.verifyGreaterThan(abs(diff([P.parts(clamp(1:2)).fill])), 1e-3);
            row = cadTable(gbd.cad.vbs.materialList(M));
            tc.verifyNumElements(unique(row(:, 1)), size(row, 1));
            for k = find(of > 0)
                p = P.parts(k);
                tc.verifyEqual(M(of(k)), gbd.cad.partMaterial(p), p.id);
                rho = str2double(row{strcmp(row(:, 1), M(of(k)).name), 2});
                tc.verifyEqual(p.volume_mm3 * 1e-9 * rho, p.mass_kg, 'RelTol', 1e-6, p.id);
            end
            for k = clamp
                m = M(of(k));
                tc.verifyEqual({m.name, m.envelope}, {['AISI 304 envelope ' P.parts(k).file], true});
                tc.verifySubstring(m.text_en, 'Only a part of this solid');
                tc.verifyFalse(contains(m.text_en, 'bearing'));
            end
        end

        % ---- CATIA
        function testListForCatia(tc)
            M = gbd.cad.planMaterials(cadKindsPlan());
            M(2).Rp02 = NaN;
            [row, head] = cadTable(gbd.cad.vbs.materialList(M));
            tc.verifyEqual(head, {'material', 'density [kg/m3]', 'Young''s modulus [MPa]', 'Poisson''s ratio [-]', ...
                'thermal expansion [1/K]', 'yield strength [MPa]'});
            tc.verifyEqual(row(1, :), {'Pyrowear 53', '7850', '206000', '0.3', '1.182e-05', '965'});
            tc.verifyEqual(row{2, 6}, '');
            tc.verifyEqual(row(:, 1).', {M.name});
            tc.verifyEqual(str2double(row(:, 2)).', [M.rho], 'RelTol', 1e-9);
        end

        function testScriptPutsTheMaterialOn(tc, plan)
            % the library first, before there is a document of the part, and the material after
            % everything that is measured without one, just before the part is saved
            P = tc.planOf(plan);
            for p = P.parts
                line = strsplit(gbd.cad.vbs.partScript(p), sprintf('\r\n'));
                at = @(text) find(startsWith(line, text));
                use = find(strcmp(line, ['UseMaterial "' gbd.cad.partMaterial(p).name '"']));
                tc.assertNumElements(use, 1, p.id);
                tc.assertNumElements(at('NeedMaterials'), 1, p.id);
                tc.verifyTrue(at('Connect') < at('NeedMaterials') && at('NeedMaterials') < at('NewPart'), p.id);
                tc.verifyTrue(at('MeasureBody') < use && at('ListRefs') < use && use < at('SavePart'), p.id);
            end
        end

        function testLibraryAndCopyWithStandIns(tc)
            [r, report] = tc.runMaterialSteps('AISI 4340');
            tc.assertEqual({r.status, r.exitCode}, {'ok', 0}, [r.stdout r.stderr]);
            out = strsplit(r.stdout, sprintf('\r\n'));
            % one library, made once; the first material takes the empty place in it
            tc.verifyEqual(out(1:7), {'new;CATMaterial', 'data;Pyrowear 53;SAMIsotropicMaterial', ...
                'put;SAMDensity;7850kg_m3', 'put;SAMYoungModulus;206000MPa', 'put;SAMPoissonRatio;0.3', ...
                'put;SAMThermalExpansion;1.182e-05_Kdeg', 'put;SAMShearModulus;965MPa'});
            tc.verifyEqual(nnz(startsWith(out, 'new;')), 1);
            M = gbd.cad.planMaterials(cadKindsPlan());
            tc.verifyEqual(out(startsWith(out, 'data;')), strcat('data;', {M.name}, ';SAMIsotropicMaterial'));
            tc.verifyEqual(nnz(startsWith(out, 'put;')), 5 * numel(M));
            % saved and closed, then read for the part, copied without a link and closed again
            k = find(startsWith(out, 'SaveAs;'));
            tc.verifyEqual(out(k:k + 5), {'SaveAs;malzemeler.CATMaterial', 'Close', 'read;malzemeler.CATMaterial', ...
                'apply;AISI 4340;0', 'update', 'Close'});
            RB = gbd.cad.readback(report);
            tc.verifyTrue(RB.complete && RB.numberFormatOk);
            tc.verifyEqual(RB.material.name, 'AISI 4340');
            tc.verifyEqual(RB.material.values, [7850 205e9 0.29 1.23e-5 1080e6], 'RelTol', 1e-12);
            tc.verifyEqual(RB.catia_mass_kg, 1.25);
        end

        function testMaterialThatIsNotInTheLibrary(tc)
            [r, report] = tc.runMaterialSteps('tin');
            tc.verifyEqual({r.status, r.exitCode, r.step}, {'script_error', 3, 'Material'});
            RB = gbd.cad.readback(report);
            tc.verifyFalse(RB.complete);
            tc.verifyEqual(RB.errors.step, 'Material');
        end

        % ---- the comparison
        function testComparisonOfTheMaterial(tc)
            row = 'material;Pyrowear 53;copy;7850 206000000000 0.3 0.00001182 965000000';
            mass = 'catia_mass;PartBody;;1.26502907';
            [m, w] = tc.compared(row, row);
            tc.verifyEqual({m.state, w.state}, {'pass', 'pass'});
            tc.verifyEqual([w.value, w.limit], [1.26502907, oneSpurGearPlan().parts.mass_kg]);
            tc.verifyMatches(w.reason_en, '^Difference 0(\.\d{1,5})? %, tolerance 0\.02 %\.$');   % readable
            m = tc.compared(row, strrep(row, 'Pyrowear 53', 'Steel'));
            tc.verifyEqual(m.state, 'finding');
            tc.verifySubstring(m.reason_en, 'is Steel, planned Pyrowear 53');
            m = tc.compared(row, strrep(strrep(row, '206000000000', '200000000000'), '965000000', '0'));
            tc.verifyEqual(m.state, 'finding');
            tc.verifySubstring(m.reason_tr, 'elastisite modülü, akma dayanımı');
            tc.verifySubstring(m.reason_en, 'Young''s modulus, yield strength');
            m = tc.compared(row, {});              % a report without the row never passes
            tc.verifyEqual(m.state, 'not_evaluated');
            [~, w] = tc.compared(mass, 'catia_mass;PartBody;;0.1611502');      % still water
            tc.verifyEqual(w.state, 'finding');
            [~, w] = tc.compared(mass, {});
            tc.verifyEqual(w.state, 'not_evaluated');
        end

        % ---- ANSYS: the materials
        function testMatmlRoundTrip(tc, plan)
            M = gbd.cad.planMaterials(tc.planOf(plan));
            M(1).Rp02 = NaN;
            file = fullfile(tc.Root, 'malzemeler.xml');
            for lang = {'tr', 'en'}
                gbd.cad.writeMatml(M, file, lang{1});
                R = gbd.cad.readMatml(file);
                tc.assertNumElements(R, numel(M));
                tc.verifyEqual({R.name}, {M.name});
                tc.verifyEqual({R.text}, {M.(['text_' lang{1}])});        % & and Turkish letters too
                for f = tc.FIELDS
                    tc.verifyEqual([R.(f{1})], [M.(f{1})], 'RelTol', 1e-13, f{1});
                end
            end
        end

        function testMatmlRefusesOtherFilesAndUnits(tc)
            file = fullfile(tc.Root, 'a.xml');
            gbd.cad.writeMatml(gbd.cad.planMaterials(oneSpurGearPlan()), file, 'en');
            txt = fileread(file, 'Encoding', 'UTF-8');
            gbd.io.writeAtomic(file, strrep(txt, '<Name>Pa</Name>', '<Name>psi</Name>'));
            tc.verifyError(@() gbd.cad.readMatml(file), 'gbd:cad:matml');
            gbd.io.writeAtomic(file, '<a></a>');
            tc.verifyError(@() gbd.cad.readMatml(file), 'gbd:cad:matml');
            gbd.io.writeAtomic(file, 'no xml');
            tc.verifyError(@() gbd.cad.readMatml(file), 'gbd:cad:matml');
        end

        function testMatmlPropertiesHaveTheirMetadata(tc)
            % MatML ties a value to its meaning by ids: each one used is defined once
            S = shapeOf(tc.written());
            tc.verifyEqual(sort(fieldnames(S)).', sort({'Density', 'CoefficientOfThermalExpansion', ...
                'Zero_Thermal_StrainReferenceTemperature', 'Elasticity', 'TensileYieldStrength', ...
                'TensileUltimateStrength'}));
            tc.verifyTrue(isfield(S.Elasticity.parameters, 'BulkModulus'));
            doc = xmlread(tc.written());
            for tag = {'PropertyDetails', 'PropertyData', 'property'; 'ParameterDetails', 'ParameterValue', 'parameter'}.'
                ids = attributes(doc, tag{1}, 'id');
                tc.verifyEqual(numel(unique(ids)), numel(ids));
                tc.verifyEqual(sort(ids), unique(attributes(doc, tag{2}, tag{3})));
            end
            % the moduli of an isotropic material belong together
            txt = fileread(tc.written(), 'Encoding', 'UTF-8');
            tc.verifySubstring(txt, sprintf('<Data>%.15g</Data>', 206e9 / (3 * 0.4)));
            tc.verifySubstring(txt, sprintf('<Data>%.15g</Data>', 206e9 / 2.6));
        end

        function testSameShapeAsTheSamplesOfAnsys(tc)
            % on a computer with ANSYS 2023 R1: every property has the parameters, qualifiers and
            % units it has in ANSYS's own file of sample materials
            tc.assumeTrue(isfile(tc.SAMPLE), 'ANSYS 2023 R1 is not installed here.');
            R = gbd.cad.readMatml(tc.SAMPLE);
            steel = R(strcmp({R.name}, 'Structural Steel'));
            tc.verifyEqual([steel.rho, steel.E, steel.nu, steel.alpha, steel.T0, steel.Rp02, steel.Rm], ...
                [7850 2e5 0.3 1.2e-5 22 250 460], 'RelTol', 1e-12);
            [ours, theirs] = deal(shapeOf(tc.written()), shapeOf(tc.SAMPLE));
            for f = fieldnames(ours).'
                tc.verifyEqual(ours.(f{1}), theirs.(f{1}), f{1});
            end
        end

        % ---- ANSYS: the parts
        function testFilesOfAJob(tc)
            J = gbd.cad.writeJob(cadKindsPlan(), fullfile(tc.Root, 'Çıktı'), ...
                struct('staging', fullfile(tc.Root, 's')));
            for f = {'malzemeler.xml', 'malzeme-ata.py', 'parca-malzeme.csv', 'ANSYS_NASIL_ACILIR.txt'}
                tc.verifyTrue(isfile(fullfile(J.user, 'ANSYS', f{1})), f{1});
            end
            % the list for CATIA lies beside the scripts, in both folders
            for folder = {J.user, J.stage}
                tc.verifyEqual(cadTable(fileread(fullfile(folder{1}, 'Betikler', 'malzemeler.csv'), 'Encoding', 'UTF-8')), ...
                    cadTable(gbd.cad.vbs.materialList(gbd.cad.planMaterials(J.plan))));
            end
            txt = fileread(fullfile(J.user, 'ANSYS', 'ANSYS_NASIL_ACILIR.txt'), 'Encoding', 'UTF-8');
            for s = {'Engineering Data Sources', 'Import Geometry', 'Run Macro', 'malzeme-ata.py', ...
                    'malzemeler.xml', 'Material Properties', '2023 R1''de', 'were tried in ANSYS 2023 R1'}
                tc.verifySubstring(txt, s{1});
            end
        end

        function testPartsListReadsBack(tc)
            P = cadKindsPlan();
            [M, of] = gbd.cad.planMaterials(P);
            for lang = {'tr', ','; 'en', '.'}.'
                gbd.cad.writeMaterials(P, tc.Root, lang{1});
                line = readlines(fullfile(tc.Root, 'ANSYS', 'parca-malzeme.csv'), 'EmptyLineRule', 'skip');
                tc.assertNumElements(line, numel(P.parts) + 1);
                for k = 1:numel(P.parts)
                    [p, m] = deal(P.parts(k), M(of(k)));
                    c = cellstr(split(line(k + 1), ";"));
                    tc.assertNumElements(c, 13);
                    tc.verifyEqual(c([1 2 4 13]).', {p.partNo, p.(['name_' lang{1}]), m.name, m.(['text_' lang{1}])});
                    x = str2double(strrep(c([3 5:12]), lang{2}, '.')).';
                    tc.verifyEqual(x, [p.qty, m.rho, m.E, m.nu, m.alpha, m.Rp02, m.Rm, p.volume_mm3, p.mass_kg], ...
                        'RelTol', 1e-9);
                end
            end
        end

        function testBoughtPartsStandInTheList(tc)
            % the pump, the tank and the other bought parts of the oil system: named, without a
            % material, with what to do about them. The script for ANSYS names the same ones
            [~, ~, ~, res] = oilCase(tc, 'M3');
            P = gbd.cad.partPlan(res, struct('lube', true));
            [~, of] = gbd.cad.planMaterials(P);
            bought = P.parts(of == 0);
            tc.assertGreaterThan(numel(bought), 5);
            tc.verifyTrue(all(startsWith({bought.id}, 'oil_')));
            gbd.cad.writeMaterials(P, tc.Root, 'en');
            line = readlines(fullfile(tc.Root, 'ANSYS', 'parca-malzeme.csv'), 'EmptyLineRule', 'skip');
            tc.assertNumElements(line, numel(P.parts) + 1);
            script = fileread(fullfile(tc.Root, 'ANSYS', 'malzeme-ata.py'));
            script = extractBetween(script, 'BOUGHT = [', ']');
            for p = bought
                c = cellstr(split(line(startsWith(line, [p.partNo ';'])), ";")).';
                tc.verifyEqual(c([1 2 13]), {p.partNo, p.name_en, gbd.ui.str('cadmaterial_bought_note', 'en')});
                tc.verifyEqual(c([4:10 12]), repmat({''}, 1, 8), p.id);
                tc.verifySubstring(script{1}, ['"' p.partNo '"']);
            end
        end

        function testScriptForMechanicalIsAscii(tc)
            P = gbd.cad.numbering(cadKindsPlan(), [], 'Dişli Kutusu');
            gbd.cad.writeMaterials(P, tc.Root, 'tr');
            txt = fileread(fullfile(tc.Root, 'ANSYS', 'malzeme-ata.py'));
            tc.verifyTrue(all(txt < 128));
            tc.verifyFalse(contains(txt, {'@PARTS@', '@BOUGHT@', '@TEXT@'}));
            row = regexp(txt, '\n    \(u"((?:[^"\\]|\\.)*)", u"([^"]*)", u"([^"]*)", ([\d.e+]+)\),', 'tokens');
            tc.assertNumElements(row, numel(P.parts));
            tc.verifySubstring(row{1}{1}, 'Di\u015fli');
            for k = 1:numel(row)
                tc.verifyEqual(row{k}(2:3), {P.parts(k).file, gbd.cad.partMaterial(P.parts(k)).name});
                tc.verifyEqual(str2double(row{k}{4}), P.parts(k).volume_mm3, 'RelTol', 1e-9);
            end
        end

        function testScriptForMechanicalWithStandIns(tc)
            python = pythonCommand();
            tc.assumeNotEmpty(python, 'No Python on this computer.');
            P = cadKindsPlan();
            gbd.cad.writeMaterials(P, tc.Root, 'tr');
            file = fullfile(tc.Root, 'ANSYS', 'malzeme-ata.py');            % with a bought part beside the others
            txt = fileread(file);
            tc.assertSubstring(txt, sprintf('BOUGHT = [\r\n\r\n]'));           % this plan has none
            gbd.io.writeAtomic(file, strrep(txt, sprintf('BOUGHT = [\r\n'), ...
                sprintf('BOUGHT = [\r\n    (u"X-05-060", u"RGB-05-060"),')));
            [M, of] = gbd.cad.planMaterials(P);
            id = @(name) find(strcmp({P.parts.id}, name));
            no = @(name) P.parts(id(name)).partNo;
            V = @(name) P.parts(id(name)).volume_mm3;
            body = {no('sun'), 'x', 1, 'mm^3', M(of(id('sun'))).name                  % by its name
                'PartBody', [no('ring') '.1'], 1, 'mm^3', M(of(id('ring'))).name      % by that of its part
                strrep(no('mid_shaft'), '-', '_'), 'x', 1, 'mm^3', M(of(id('mid_shaft'))).name
                'Solid', 'Geom', V('housing_rear') * 1e-9, 'm^3', 'A357-T6'           % by its volume
                [no('sun') '9'], 'Geom', 1, 'mm^3', 'Structural Steel'                % another number
                'PartBody', 'RGB-05-060.1', 1, 'mm^3', 'Structural Steel'             % a bought part
                'refuses', no('planet_pin'), 1, 'mm^3', 'Structural Steel'};          % not in the project
            lines = cellfun(@(a, b, c, d) sprintf('%s|%s|%.12g|%s', a, b, c, d), body(:, 1), body(:, 2), ...
                body(:, 3), body(:, 4), 'UniformOutput', false);
            list = fullfile(tc.Root, 'bodies.txt');
            gbd.io.writeAtomic(list, strjoin(lines, newline));
            [code, out] = system(sprintf('%s "%s" "%s" "%s" 2>&1', python, ...
                fullfile(fileparts(mfilename('fullpath')), 'fixtures', 'cad', 'run_malzeme_ata.py'), ...
                fullfile(tc.Root, 'ANSYS', 'malzeme-ata.py'), list));
            tc.assertEqual(code, 0, out);
            out = strsplit(strtrim(strrep(out, sprintf('\r'), '')), newline);
            tc.verifyEqual(out(startsWith(out, 'body;')), strcat('body;', body(:, 5)).');
            said = out(startsWith(out, 'message;'));
            tc.assertNumElements(said, 5);
            tc.verifyMatches(said{1}, '^message;Info;7 .* 4 ');
            tc.verifySubstring(said{2}, 'message;Info;');
            tc.verifySubstring(said{2}, 'Solid');
            tc.verifyMatches(said{3}, '^message;Info;.*PartBody.*Suppress');
            tc.verifySubstring(said{4}, 'message;Warning;');
            tc.verifySubstring(said{4}, [no('sun') '9']);
            tc.verifySubstring(said{5}, 'message;Error;');
            tc.verifySubstring(said{5}, 'M50NiL');
        end
    end

    methods (Access = private)
        function P = planOf(~, plan)
            if strcmp(plan, 'kinds')
                P = cadKindsPlan();
            else
                P = gbd.cad.partPlan(designCase(plan));
            end
        end

        function file = written(tc)
            file = fullfile(tc.Root, 'written.xml');
            if ~isfile(file)
                gbd.cad.writeMatml(gbd.cad.planMaterials(cadKindsPlan()), file, 'en');
            end
        end

        function [r, report] = runMaterialSteps(tc, name)
            % The material steps of catlib.vbs with fixtures/cad/material_part.vbs, for the
            % materials of cadKindsPlan and the material name.
            folder = fullfile(tc.Root, 'job');
            mkdir(fullfile(folder, 'Betikler'));
            here = fileparts(mfilename('fullpath'));
            copyfile(fullfile(fileparts(here), 'cad_templates', 'catlib.vbs'), fullfile(folder, 'Betikler'));
            gbd.io.writeAtomic(fullfile(folder, 'Betikler', 'malzemeler.csv'), ...
                gbd.cad.vbs.materialList(gbd.cad.planMaterials(cadKindsPlan())));
            gbd.io.writeAtomic(fullfile(folder, 'Betikler', 'a.vbs'), sprintf('SetLocale 1033\nDim useName\nuseName = "%s"\n%s', ...
                name, fileread(fullfile(here, 'fixtures', 'cad', 'material_part.vbs'))));
            r = gbd.cad.runScript(fullfile(folder, 'Betikler', 'a.vbs'), 30);
            report = fullfile(folder, 'GeriOkuma', 'a.csv');
        end

        function [material, mass] = compared(tc, line, new)
            % The two rows of the comparison of oneSpurGearPlan with rb_complete.csv, one of its
            % lines (without the part) replaced.
            lines = cellstr(readlines(fullfile(fileparts(mfilename('fullpath')), 'fixtures', 'cad', ...
                'rb_complete.csv'), 'EmptyLineRule', 'skip')).';
            at = find(strcmp(lines, ['RGB-01-001;' line]));
            tc.assertNumElements(at, 1);
            new = cellstr(new);
            lines = [lines(1:at - 1), strcat('RGB-01-001;', reshape(new(~cellfun(@isempty, new)), 1, [])), ...
                lines(at + 1:end)];
            gbd.io.writeAtomic(fullfile(tc.Root, 'RGB-01-001.csv'), strjoin(lines, newline));
            C = gbd.cad.compare(oneSpurGearPlan(), tc.Root);
            rows = C.parts.rows;
            material = rows(strcmp({rows.id}, 'material'));
            mass = rows(strcmp({rows.id}, 'catia_mass'));
        end
    end
end

function command = pythonCommand()
% A Python 3 of this computer, '' without one.
command = '';
for c = {'python', 'py -3'}
    [code, out] = system([c{1} ' --version']);
    if code == 0 && startsWith(strtrim(out), 'Python 3')
        command = c{1};
        return
    end
end
end

function S = shapeOf(file)
% What a MatML file says about each property, by its name: qualifiers, and for each parameter
% its format, unit and qualifiers. Of a property used several times the first use counts.
doc = xmlread(file);
name = containers.Map();
unit = containers.Map();
for tag = {'PropertyDetails', 'ParameterDetails'}
    for d = nodes(doc, tag{1})
        id = char(d{1}.getAttribute('id'));
        n = nodes(d{1}, 'Name');
        name(id) = field(strrep(char(n{1}.getTextContent()), '-', '_'));
        u = nodes(d{1}, 'Units');
        unit(id) = '';
        if ~isempty(u)
            unit(id) = [char(u{1}.getAttribute('name')) regexprep(char(u{1}.getTextContent()), '\s+', ' ')];
        end
    end
end
S = struct();
for p = nodes(doc, 'PropertyData')
    property = name(char(p{1}.getAttribute('property')));
    if isfield(S, property)
        continue
    end
    s = struct('qualifiers', struct(), 'parameters', struct());
    for q = nodes(p{1}, 'Qualifier')
        if q{1}.getParentNode().isSameNode(p{1})
            s.qualifiers.(field(q{1}.getAttribute('name'))) = char(q{1}.getTextContent());
        end
    end
    for v = nodes(p{1}, 'ParameterValue')
        id = char(v{1}.getAttribute('parameter'));
        t = struct('format', char(v{1}.getAttribute('format')), 'unit', unit(id), 'qualifiers', struct());
        for q = nodes(v{1}, 'Qualifier')
            t.qualifiers.(field(q{1}.getAttribute('name'))) = char(q{1}.getTextContent());
        end
        s.parameters.(name(id)) = t;
    end
    s.qualifiers = orderfields(s.qualifiers);
    s.parameters = orderfields(s.parameters);
    S.(property) = s;
end
end

function s = field(text)
s = matlab.lang.makeValidName(char(text));
end

function ids = attributes(doc, tag, attribute)
ids = cellfun(@(n) char(n.getAttribute(attribute)), nodes(doc, tag), 'UniformOutput', false);
end

function c = nodes(node, tag)
list = node.getElementsByTagName(tag);
c = cell(1, list.getLength());
for k = 1:numel(c)
    c{k} = list.item(k - 1);
end
end
