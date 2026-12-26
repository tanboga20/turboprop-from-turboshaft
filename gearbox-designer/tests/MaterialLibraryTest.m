classdef MaterialLibraryTest < matlab.unittest.TestCase
    %MATERIALLIBRARYTEST The material library (gbd.mat.data, grade, value): every table reads,
    %   the materials of today keep their values, converted numbers agree with their source,
    %   and every part of a gearbox has a material with its evidence.

    methods (Test)

        function testEveryTableReads(tc)
            files = dir(fullfile(root(), 'data', 'materials', '*.csv'));
            tc.verifyNumElements(files, 8);
            for f = {files.name}
                tc.verifyNotEmpty(gbd.mat.data(erase(f{1}, '.csv')), f{1});
            end
            tc.verifyError(@() gbd.mat.data('prices'), 'gbd:mat:data');
            tc.verifyError(@() gbd.mat.grade('unobtainium'), 'gbd:mat:grade');
        end

        function testTheReadersGiveTheEarlierValues(tc)
            % each number of the tables the app read before the library (tests/fixtures/
            % materials_before.csv) comes from its reader bit for bit, an empty cell as NaN
            F = gbd.lib.readLibrary(fullfile(root(), 'tests', 'fixtures', 'materials_before.csv'), {'value'});
            tc.verifyGreaterThan(height(F), 180);
            for k = 1:height(F)
                if all([F.id(k), F.property(k)] == ["a357", "k"])
                    continue        % 138 was that of a forged cover, 152.3 is the alloy's own (23 Dec 2026)
                end
                if isnan(F.value(k)) && F.user(k) == "cad" && F.property(k) == "nu"
                    continue        % nobody gave Poisson's ratio of 6061, 321 and 304 before 25 Dec 2026
                end
                x = gbd.mat.takes(F.id(k), F.user(k));
                tc.verifyEqual(x.(F.property(k)), F.value(k), char(strjoin([F.user(k), F.id(k), F.property(k)])));
            end
            g = gbd.prod.grade('9310');
            tc.verifyEqual([g.Rm_MPa, g.Rp02_MPa, g.E_MPa, g.rho_kg_mm3, g.C_pct, g.Tmax_C], [1207 1069 NaN 7.85e-6 0.1 150]);
            g = gbd.cad.grade('N13');
            tc.verifyEqual([g.E_MPa, g.nu, g.alpha_1_K, g.alpha_lo_C, g.alpha_hi_C, g.Rm_MPa, g.Rp02_MPa], ...
                [206000 0.3 1.18e-5 20 100 1250 1060]);
            m = gbd.therm.material('a357');
            e = gbd.therm.elastic('a357');
            tc.verifyEqual([m.k, m.cp, m.alpha, m.rho, e.E, e.nu, e.limit], [152.3 900 21.5e-6 2680 72000 0.33 192], ...
                'RelTol', 1e-12);
        end

        function testANewGradeHasTheValuesOfTheLibrary(tc)
            % a grade no page used before: its value near room temperature, NaN when nobody gives it
            [x, s] = gbd.mat.takes('TI64', 'cad');
            tc.verifyEqual([x.E, x.Rm, x.alpha_lo, x.alpha_hi], [1.165e5 896.3 21 93]);
            tc.verifyNotEmpty(s.source_tr);
            tc.verifyTrue(startsWith(s.source_url, 'https://'));
            tc.verifyEqual(gbd.cad.material('ZE41').rho, 1.84e-6);
            tc.verifyEqual(gbd.cad.material('ZE41').name_en, 'ZE41A-T5 (RZ5), magnesium alloy');
            tc.verifyTrue(isnan(gbd.cad.grade('C61').E_MPa));
            tc.verifyError(@() gbd.mat.takes('unobtainium', 'mass'), 'gbd:mat:grade');
        end

        function testGradesOfToday(tc)
            % the material of every kind of part before anybody chooses, and nothing for a bought one
            want = struct('gear', 'P53', 'ring', 'N13', 'pin', 'M50NiL', 'shaft', '4340', 'carrier', '4340', ...
                'housing', 'A357', 'bearing', '52100', 'liner', '4340', 'spacer', '4340', 'retainer', '4340', ...
                'sleeve', '4340', 'tube', '321', 'nozzle', '321', 'plug', '321', 'block', '6061', 'equipment', '');
            for kind = fieldnames(want).'
                tc.verifyEqual(gbd.mat.today(kind{1}), want.(kind{1}), kind{1});
            end
        end

        function testTheCardNamesTheMeasuredModulus(tc)
            % the app takes the modulus of ISO 6336-2; the card names the one NASA measured
            V = gbd.mat.data('values');
            E = V(V.grade == "P53" & V.property == "E", :);
            tc.verifyEqual(sortrows([E.value, E.role == "app"]), [195800 0; 206000 1]);
            G = gbd.mat.data('grades');
            note = G(G.id == "P53", :);
            verifySays(tc, {char(note.note_tr), char(note.note_en)}, {206000, 195800, 'CR-191057'});
        end

        function testTheClampsOfTheOilTubesHaveTheirSteel(tc)
            % a bought part (MS21919) of a named steel: AZoM, Grade 304, Tables 2 and 3
            m = gbd.cad.material('steel_304');
            tc.verifyEqual(m.rho, 8.0e-6);
            tc.verifySubstring(m.source_en, 'Grade 304 Stainless Steel');
            g = gbd.cad.grade('304');
            tc.verifyEqual([g.E_MPa, g.alpha_1_K, g.alpha_lo_C, g.alpha_hi_C, g.Rp02_MPa, g.Rm_MPa], [193000 1.72e-5 0 100 205 515]);
            tc.verifyEqual(g.nu, 0.27);                  % MIL-HDBK-5J, Table 2.7.1.0(b): 301 and its relatives
            P = gbd.cad.partPlan(designCase('M1'), struct('lube', true));     % with its oil system
            c = P.parts(strcmp({P.parts.material}, 'steel_304'));
            tc.verifyNotEmpty(c);
            tc.verifyEqual(unique({c.grade}), {'304'});
        end

        function testEveryGradeOfAPartHasItsElasticity(tc)
            % ANSYS reads a material without Poisson's ratio, but calculates no stress with it
            for id = {'P53', '9310', 'N13', 'M50NiL', '4340', 'M50', 'A357', '6061', '321', '304'}
                g = gbd.cad.grade(id{1});
                tc.verifyTrue(g.E_MPa > 6e4 && g.nu >= 0.27 && g.nu <= 0.33, id{1});
            end
        end

        function testConvertedValuesAgreeWithTheirSource(tc)
            f = containers.Map({'ksi', 'GPa', 'Msi', 'kg/m³', 'lb/in³', '1/°F', 'Btu/(h·ft·°F)', ...
                'Btu·in/(h·ft²·°F)', 'Btu/(lb·°F)', 'ksi√in'}, ...
                {6.894757, 1e3, 6894.757, 1e-9, 0.45359237 / 25.4^3, 1.8, 1.730735, 1.730735 / 12, 4186.8, 1.098843});
            V = gbd.mat.data('values');
            V = V(V.given ~= "" & ~ismember(V.property, ["fretting", "fretting_start", "fretting_cured", ...
                "mean_slope", "fatigue_left"]), :);                   % these: testDerivedFatigueValues
            tc.verifyGreaterThan(height(V), 150);
            for k = 1:height(V)
                [n, unit] = strtok(char(V.given(k)));
                n = str2double(n);
                unit = strtrim(unit);
                what = strjoin([V.grade(k), V.property(k), V.given(k)]);
                if strcmp(unit, '°F')
                    tc.verifyEqual(V.value(k), (n - 32) / 1.8, 'AbsTol', 0.51, what);
                else
                    tc.verifyEqual(V.value(k), n * f(unit), 'RelTol', 1e-3, what);
                end
            end
        end

        function testDerivedFatigueValues(tc)
            % The papers give the highest stress of a cycle that goes from a tenth of it to it (R = 0.1), the
            % app takes the amplitude: 0.45 of it. mean_slope is what a mean stress takes from the amplitude.
            ksi = 6.894757;
            at = @(id, property) gbd.mat.value(id, property, 20);
            tc.verifyEqual(at('4340', 'fretting'), 0.45 * 620, 'RelTol', 5e-3);
            tc.verifyEqual(at('4340', 'fretting_start'), 0.45 * 870, 'RelTol', 5e-3);
            tc.verifyEqual(at('TI64', 'fretting'), 0.45 * 35 * ksi, 'RelTol', 5e-3);
            tc.verifyEqual(at('TI64', 'fretting_start'), 0.45 * 70 * ksi, 'RelTol', 5e-3);
            % 4340: 64.6 ksi without a mean stress, 50.2 ksi from zero up; Ti-6Al-4V: 41.0 ksi, and 29.6 at 70 ksi
            tc.verifyEqual(at('4340', 'mean_slope'), (64.6 - 50.2) / 50.2, 'RelTol', 5e-3);
            M = (41.0 - 29.6) / 70;
            tc.verifyEqual(at('TI64', 'mean_slope'), M, 'RelTol', 5e-3);
            % Betts: 40 ksi about a mean of 20 ksi, less the 40 percent of the wear, taken to R = 0.1; the app
            % rounds down
            x = (0.6 * 40 + M * 20) / (1 + M * 1.1 / 0.9) * ksi;
            tc.verifyLessThanOrEqual(at('TI64', 'fretting_cured'), x);
            tc.verifyEqual(at('TI64', 'fretting_cured'), x, 'RelTol', 0.02);
            % the share left when hot stands at the temperature of its curve
            V = gbd.mat.data('values');
            V = V(V.property == "fatigue_left" & V.given ~= "", :);
            tc.verifyEqual(V.T_C, (str2double(extractBefore(V.given, " ")) - 32) / 1.8, 'AbsTol', 0.51);
            tc.verifyTrue(all(V.value > 0.5 & V.value <= 1));
        end

        function testValuesMakeSense(tc)
            % units as the properties say, one value of the app at a temperature, and the
            % order of size: a slip of a digit or of a unit falls out
            V = gbd.mat.data('values');
            P = gbd.mat.data('properties');
            [~, at] = ismember(V.property, P.id);
            tc.verifyEqual(V.unit, P.unit(at));
            A = V(V.role == "app", :);
            key = A.grade + "/" + A.property + "/" + fillmissing(string(A.T_C), 'constant', "");
            tc.verifyEqual(numel(unique(key)), numel(key));
            range = {'rho', 1.7e-6, 9e-6; 'E', 4e4, 3.3e5; 'nu', 0.25, 0.36; 'alpha', 8e-6, 2.9e-5; 'k', 7, 170
                'cp', 370, 1100; 'Rm', 80, 2400; 'Rp02', 80, 2100; 'K1c', 13, 200; 'Tmax', 120, 700; 'fatigue', 100, 650};
            for r = range.'
                x = V.value(V.property == r{1});
                tc.verifyTrue(all(x >= r{2} & x <= r{3}), r{1});
            end
            for id = reshape(cellstr(unique(V.grade)), 1, [])
                g = gbd.mat.grade(id{1});
                tc.verifyFalse(g.Rp02 >= g.Rm, id{1});
                tc.verifyFalse(g.case_HRC_lo > g.case_HRC_hi || g.core_HRC_lo > g.core_HRC_hi, id{1});
            end
        end

        function testEveryPartHasAMaterialToChoose(tc)
            C = gbd.mat.data('components');
            U = gbd.mat.data('uses');
            tc.verifyTrue(all(ismember(U.choose, [0 1])));
            for id = C.id.'
                mine = U(U.component == id, :);
                tc.verifyTrue(any(mine.choose == 1), char(id));
                today = C.today(C.id == id);
                tc.verifyTrue(today == "" || any(mine.grade == today & mine.choose == 1), char(id));
            end
            % the automatic choice takes no gear, shaft, carrier or housing that only a data
            % sheet or a specimen speaks for; the ring and the pin of today are the exceptions
            main = ismember(U.component, ["gear", "ring", "pin", "shaft", "carrier", "housing"]) & U.choose == 1;
            weak = U(main & ~ismember(U.status, ["flown", "tested", "designed"]), :);
            tc.verifyEqual(sort(weak.component + " " + weak.grade), ["pin M50NiL"; "ring N13"]);
            % and it can calculate what it takes: density, stiffness and strength are known
            for k = find(main & ismember(U.component, ["shaft", "carrier", "housing"])).'
                g = gbd.mat.grade(U.grade(k));
                known = ~isnan([g.rho, g.Rm, g.Rp02]);
                tc.verifyTrue(all(known), char(U.component(k) + " " + U.grade(k)));
            end
        end

        function testSourcesCanBeOpened(tc)
            S = gbd.mat.data('sources');
            ok = hasOpenSource(S.source_en, S.source_url, S.read_date);
            tc.verifyEmpty(S.id(~ok));
            named = [gbd.mat.data('values').source; gbd.mat.data('uses').source; gbd.mat.data('grades').source; ...
                gbd.mat.data('treatments').source];
            named = strtrim(split(join(named, ","), ","));
            % the notch factors of the carrier belong to no grade: its row names their source
            code = fileread(fullfile(fileparts(fileparts(mfilename('fullpath'))), '+gbd', '+mat', 'rows.m'));
            named = [named; string(regexp(code, 'src_\w+', 'match')).'];
            tc.verifyEmpty(setdiff(S.id, named));                      % a source nobody uses is a leftover
        end

        function testValueAtATemperature(tc)
            % Pyrowear 53, mean expansion from 24 °C: 11.62e-6 to 149 °C, 11.82e-6 to 204 °C
            [x, inside] = gbd.mat.value('P53', 'alpha', (149 + 204) / 2);
            tc.verifyEqual(x, (11.62e-6 + 11.82e-6) / 2, 'RelTol', 1e-6);
            tc.verifyTrue(inside);
            [x, inside] = gbd.mat.value('P53', 'alpha', 400);          % not extrapolated
            tc.verifyEqual(x, 12.25e-6, 'RelTol', 1e-6);
            tc.verifyFalse(inside);
            [x, inside] = gbd.mat.value('A357', 'Rm', 120);            % room temperature only
            tc.verifyEqual(x, 310);
            tc.verifyFalse(inside);
            tc.verifyTrue(isnan(gbd.mat.value('C61', 'E', 20)));       % nobody gives it
        end

        function testABrokenTableIsRefused(tc)
            folder = tempname();
            copyfile(fullfile(root(), 'data', 'materials'), folder);
            tc.addTeardown(@() rmdir(folder, 's'));
            text = fileread(fullfile(folder, 'uses.csv'), 'Encoding', 'UTF-8');
            for c = {'gear;9310;flown', 'gear;9311;flown', 'column grade'; 'gear;9310;flown', 'gear;9310;flew', 'column status'
                    'gear;P53;flown', 'gear;9310;flown', 'used twice'
                    'A titanium carrier has flown (UH-60A), but the source does not name the alloy. The app assumes Ti-6Al-4V.', '', ...
                    'column proof_en'}.'
                write(fullfile(folder, 'uses.csv'), replace(text, c{1}, c{2}));
                try
                    gbd.mat.data('uses', folder);
                    tc.verifyFail(c{2});
                catch err
                    tc.verifyEqual(err.identifier, 'gbd:mat:data');
                    tc.verifySubstring(err.message, c{3});
                end
            end
        end

        function testOnlyAnAssumptionHasNoAddress(tc)
            folder = tempname();
            copyfile(fullfile(root(), 'data', 'materials'), folder);
            tc.addTeardown(@() rmdir(folder, 's'));
            S = gbd.mat.data('sources');
            bare = S.source_url == "";
            tc.verifyTrue(all(startsWith(S.source_en(bare), 'assumption of the app:')));
            tc.verifyTrue(all(S.read_date(bare) == ""));
            k = find(~bare, 1);
            text = fileread(fullfile(folder, 'sources.csv'), 'Encoding', 'UTF-8');
            pair = char(S.source_url(k) + ";" + S.read_date(k));
            for c = {';', 'column source_url'; [';' char(S.read_date(k))], 'column source_url'
                    [char(S.source_url(k)) ';'], 'column read_date'}.'
                write(fullfile(folder, 'sources.csv'), replace(text, pair, c{1}));
                try
                    gbd.mat.data('sources', folder);
                    tc.verifyFail(c{1});
                catch err
                    tc.verifyEqual(err.identifier, 'gbd:mat:data');
                    tc.verifySubstring(err.message, c{2});
                end
            end
        end
    end
end

function write(file, text)
fid = fopen(file, 'w');
fwrite(fid, unicode2native(text, 'UTF-8'));
fclose(fid);
end

function r = root()
r = fileparts(fileparts(mfilename('fullpath')));
end
