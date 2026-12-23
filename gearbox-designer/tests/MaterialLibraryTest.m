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

        function testValuesOfTodayAreUnchanged(tc)
            % {file, its columns, property, user}: each number of the files the app reads
            % today stands in the library as the app's value, bit for bit, and an empty cell
            % has no row that names that user
            files = {
                'production/grades.csv', {'C_pct', 'C'; 'Rm_MPa', 'Rm'; 'Rp02_MPa', 'Rp02'; 'E_MPa', 'E'
                    'rho_kg_mm3', 'rho'; 'case_HV', 'case_HV'; 'case_HRC_lo', 'case_HRC_lo'; 'case_HRC_hi', 'case_HRC_hi'
                    'core_HRC_lo', 'core_HRC_lo'; 'core_HRC_hi', 'core_HRC_hi'; 'Tmax_C', 'Tmax'}, 'production'
                'cad/grades.csv', {'E_MPa', 'E'; 'nu', 'nu'; 'alpha_1_K', 'alpha'; 'Rp02_MPa', 'Rp02'; 'Rm_MPa', 'Rm'}, 'cad'
                'cad/materials.csv', {'rho_kg_mm3', 'rho'}, 'mass'
                'thermal/materials.csv', {'k_WmK', 'k'; 'cp_JkgK', 'cp'; 'alpha_1K', 'alpha'}, 'thermal'
                'thermal/elastic.csv', {'E_MPa', 'E'; 'nu', 'nu'; 'limit_MPa', 'limit'}, 'elastic'};
            same = struct('a357', 'A357', 'stainless', '321', 'al6061', '6061');
            V = gbd.mat.data('values');
            total = 0;
            for f = files.'
                [file, columns, user] = f{:};
                T = gbd.lib.readLibrary(fullfile(root(), 'data', file), columns(:, 1).');
                for k = 1:height(T)
                    id = char(T.id(k));
                    if isfield(same, id)
                        id = same.(id);
                    end
                    for c = columns.'
                        row = V.grade == id & V.property == c{2} & V.role == "app" & contains(V.used, user);
                        x = T.(c{1})(k);
                        if isnan(x)
                            tc.verifyFalse(any(row), [file ' ' id ' ' c{1}]);
                        else
                            tc.verifyEqual(V.value(row), x, [file ' ' id ' ' c{1}]);
                            total = total + 1;
                        end
                    end
                end
            end
            tc.verifyEqual(total, sum(count(V.used(V.used ~= ""), ",") + 1));   % and nothing else claims a user
        end

        function testNamesOfTodayAreUnchanged(tc)
            P = gbd.prod.grade();
            for k = 1:height(P)
                g = gbd.mat.grade(P.id(k));
                old = gbd.prod.grade(P.id(k));
                tc.verifyEqual({g.name_en, g.treatment, g.wnr, g.uns, g.ams, g.en}, ...
                    {old.name, old.heat_class, old.wnr, old.uns, old.ams, old.en}, old.id);
            end
            C = gbd.mat.data('components');
            D = gbd.prod.data('default_grades');
            for k = 1:height(D)
                tc.verifyEqual(C.today(C.id == D.kind(k)), D.grade(k), char(D.kind(k)));
            end
        end

        function testConvertedValuesAgreeWithTheirSource(tc)
            f = containers.Map({'ksi', 'GPa', 'Msi', 'kg/m³', 'lb/in³', '1/°F', 'Btu/(h·ft·°F)', ...
                'Btu·in/(h·ft²·°F)', 'Btu/(lb·°F)', 'ksi√in'}, ...
                {6.894757, 1e3, 6894.757, 1e-9, 0.45359237 / 25.4^3, 1.8, 1.730735, 1.730735 / 12, 4186.8, 1.098843});
            V = gbd.mat.data('values');
            V = V(V.given ~= "", :);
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
            for url = strtrim(split(join(S.source_url, " | "), "|")).'
                tc.verifyTrue(startsWith(url, "https://") && ~contains(url, " "), char(url));
            end
            tc.verifyTrue(all(~cellfun(@isempty, regexp(cellstr(S.read_date), '^\d{4}-\d{2}-\d{2}$', 'once'))));
            named = [gbd.mat.data('values').source; gbd.mat.data('uses').source; gbd.mat.data('grades').source; ...
                gbd.mat.data('treatments').source];
            named = strtrim(split(join(named, ","), ","));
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
            tc.verifyTrue(isnan(gbd.mat.value('9310', 'E', 20)));      % nobody gives it
        end

        function testABrokenTableIsRefused(tc)
            folder = tempname();
            copyfile(fullfile(root(), 'data', 'materials'), folder);
            tc.addTeardown(@() rmdir(folder, 's'));
            text = fileread(fullfile(folder, 'uses.csv'), 'Encoding', 'UTF-8');
            for c = {'gear;9310;flown', 'gear;9311;flown', 'column grade'; 'gear;9310;flown', 'gear;9310;flew', 'column status'
                    'gear;P53;flown', 'gear;9310;flown', 'used twice'}.'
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
