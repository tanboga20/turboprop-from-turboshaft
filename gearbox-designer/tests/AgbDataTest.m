classdef AgbDataTest < matlab.unittest.TestCase
    %AGBDATATEST The data of the accessory gearbox: the tables of data/agb and their checks,
    %   the standard drive pads and the accessory lists of the engines against the values their
    %   documents print (lb·in, hp and lb there, N·m, kW and kg here).

    properties (Constant)
        TABLES = {'kinds', 'accessories', 'pads', 'rules', 'faces', 'splines', 'seals'}
        ENGINES = {'study_t700', 'pt6a_1971', 't56_a1', 'ct7_9'}
        LBIN = 0.1129848290276167      % N·m
        HP = 0.7456998715822702        % kW
        LB = 0.45359237                % kg
    end

    methods (Test)
        function testTheDistanceOfABoxSaysWhatItBrings(tc)
            % the source text of the distance carries the moment of the box and the value before
            tc.verifyEqual(gbd.agb.readFromBox('elle girildi').is, false);
            b = gbd.agb.readFromBox(gbd.agb.fromBox());
            tc.verifyEqual({b.is, b.push, b.before}, {true, [0 0], {NaN, ''}});
            s = gbd.agb.fromBox([11.2 39.5], {62.5, 'kütüphane: x (SAE 1, s. 2 (PDF))'});
            b = gbd.agb.readFromBox(s);
            tc.verifyEqual({b.is, b.push, b.before}, {true, [12 40], {62.5, 'kütüphane: x (SAE 1, s. 2 (PDF))'}});
            b = gbd.agb.readFromBox(gbd.agb.fromBox([0 0], {250, ''}));
            tc.verifyEqual({b.push, b.before}, {[0 0], {250, ''}});
            en = gbd.report.sourceText(gbd.agb.fromBox([12 40], {60, gbd.ui.str('src_user', 'tr')}), 'en');
            tc.verifyEqual(en, ['from the accessory gearbox, 12 N·m more moment on the shaft (40 N·m at limit load), ' ...
                'value before 60 mm: ' gbd.ui.str('src_user', 'en')]);
        end

        function testEveryRowHasASource(tc)
            for name = tc.TABLES
                T = gbd.agb.data(name{1});
                tc.verifyGreaterThan(height(T), 0, name{1});
                bare = T.source_url == "";
                tc.verifyTrue(all(startsWith(T.source_url(~bare), 'https://')), name{1});
                tc.verifyTrue(all(strlength(T.read_date(~bare)) == 10), name{1});
                own = gbd.lib.ownChoice(T.source_tr, T.source_en);
                tc.verifyTrue(all(own(bare)), name{1});
                texts = T.Properties.VariableNames(endsWith(T.Properties.VariableNames, '_tr'));
                for c = texts
                    other = strrep(c{1}, '_tr', '_en');
                    tc.verifyEqual(T.(c{1}) == "", T.(other) == "", [name{1} ': ' c{1}]);
                    tc.verifyEmpty(regexp(strjoin(T.(other)), '[ığşİĞŞ]', 'once'), [name{1} ': ' other]);
                    if ~startsWith(c{1}, 'source')
                        for s = [T.(c{1}); T.(other)].'
                            tc.verifyEmpty(notationLeaks(s), [name{1} ': ' char(s)]);
                        end
                    end
                end
            end
            % the numbers of accessories and pads are read ones, never assumptions
            for name = {'accessories', 'pads'}
                T = gbd.agb.data(name{1});
                tc.verifyFalse(any(contains(T.source_tr, 'uygulamanın varsayımı')), name{1});
            end
        end

        function testPadInMetricUnits(tc)
            p = gbd.agb.pads('AND20002-XII-K');
            tc.verifyEqual([p.T_Nm, p.T_over_Nm, p.T_static_Nm, p.M_over_Nm], ...
                [112.985, 169.477, 497.133, 45.194], 'AbsTol', 1e-3);
            tc.verifyEqual([p.n_lo, p.n_rpm, p.n_hi, p.studs], [3250, 3500, 3750, 6]);
            tc.verifyEqual([p.bolt_circle_mm, p.pilot_mm, p.outline_mm], [127, 104.775, 152.4], 'AbsTol', 1e-3);
            tc.verifyEqual(p.m_max_kg, 50 * tc.LB, 'RelTol', 1e-5);
            p = gbd.agb.pads('AND20010-XX-A');
            tc.verifyEqual([p.T_Nm, p.T_over_Nm, p.T_static_Nm], [14.123, 21.241, 93.212], 'AbsTol', 1e-3);
            tc.verifyEqual([p.M_over_Nm, p.m_max_kg, p.bolt_circle_mm], [NaN NaN NaN], 'the document gives none');
            % a pad rated by its power: the torque at its own speed
            p = gbd.agb.pads('MS3326-2');
            tc.verifyEqual(p.T_Nm, NaN);
            tc.verifyEqual(p.P_kW, 12 * tc.HP, 'RelTol', 1e-5);
            tc.verifyEqual(p.T, 12 * tc.HP * 1000 / (12000 * pi / 30), 'RelTol', 1e-5);
            tc.verifyEqual([p.n_lo, p.n_hi], [11400, 12600]);
            % five times the rated torque, twice on the pad of a starter
            tc.verifyEqual(gbd.agb.pads('MS3326-3').T_static_Nm, 5 * 600 * tc.LBIN, 'RelTol', 1e-5);
            tc.verifyEqual(gbd.agb.pads('MS3326-6S').T_static_Nm, 2 * 1500 * tc.LBIN, 'RelTol', 1e-5);
            % the chart MS3336: 40 pads in five sizes, each rated by its torque or its power
            T = gbd.agb.pads();
            M = T(startsWith(T.standard, "MS33"), :);
            sizes = ["MS3325", "MS3326", "MS3327", "MS3328", "MS3329"];
            tc.verifyEqual(arrayfun(@(s) sum(M.standard == s), sizes), [2 6 9 11 12]);
            tc.verifyTrue(all(xor(isnan(M.T_Nm), isnan(M.P_kW))));
            circle = [2.653 5 5 8 10];
            studs = [4 4 6 8 12];
            for k = 1:5
                S = M(M.standard == sizes(k), :);
                tc.verifyEqual(S.bolt_circle_mm, repmat(25.4 * circle(k), height(S), 1), 'RelTol', 1e-5);
                tc.verifyEqual(S.studs, repmat(studs(k), height(S), 1));
            end
            tc.verifyTrue(all(T.pilot_mm(~isnan(T.pilot_mm)) < T.outline_mm(~isnan(T.pilot_mm))));
            tc.verifyTrue(all(M.status == "active") && all(T.status(startsWith(T.standard, "AND")) ~= "active"));
            tc.verifyError(@() gbd.agb.pads('MS3326-99'), 'gbd:agb:pad');
        end

        function testHydraulicPadOfTheT56Family(tc)
            % the certificate names no pad: its three values are those of type XII-K
            a = rowOf('t56_a1', 'hydraulic_pump');
            tc.verifyEqual(a.pad, "AND20002-XII-K");
            p = gbd.agb.pads(a.pad);
            tc.verifyEqual([a.T_cont_Nm, a.T_static_Nm, a.M_over_Nm], [p.T_Nm, p.T_static_Nm, p.M_over_Nm]);
            tc.verifyEqual([a.T_cont_Nm, a.T_static_Nm, a.M_over_Nm], [113.0, 497.1, 45.2], 'AbsTol', 0.05);
            tc.verifyTrue(contains(a.source_tr, 'pedin adını yazmaz') && contains(a.source_en, 'does not name the pad'));
        end

        function testPumpPadOfTheCt79(tc)
            % 123 lb·in at 0.27932 of 22,000 rpm is the 12 hp of the pad the sheet names
            a = rowOf('ct7_9', 'hydraulic_pump');
            n = a.ratio * 22000;
            P = a.T_cont_Nm * n * pi / 30;
            tc.verifyEqual([a.T_cont_Nm, n], [13.897, 6145.0], 'RelTol', 1e-4);
            tc.verifyEqual(P, 8942.9, 'RelTol', 1e-4);
            p = gbd.agb.pads(a.pad);
            tc.verifyEqual(p.id, 'MS3326-2');
            tc.verifyEqual(p.P_kW * 1000, 8948.4, 'RelTol', 1e-4);
            tc.verifyEqual(P, p.P_kW * 1000, 'RelTol', 1e-3);
            tc.verifyLessThan(P, p.P_kW * 1000);
        end

        function testSplineDiameters(tc)
            % the pitch diameters of MS3335 [in] with their teeth
            want = {'AND20010-XX-A', 12, 0.6; 'AND20002-XII-K', 24, 1.2; 'MS3325-1', 11, 0.4583
                'MS3326-3', 16, 0.8; 'MS3328-8', 26, 1.625; 'MS3329-12', 32, 2.0};
            for k = 1:size(want, 1)
                p = gbd.agb.pads(want{k, 1});
                tc.verifyEqual(p.spline_z, want{k, 2}, want{k, 1});
                tc.verifyEqual(p.spline_d_mm, 25.4 * want{k, 3}, 'AbsTol', 2e-3, want{k, 1});
            end
            tc.verifyEqual(gbd.agb.pads('AND20010-XX-A').spline_d_mm, 15.240, 'AbsTol', 1e-9);
            tc.verifyEqual(gbd.agb.pads('AND20002-XII-K').spline_d_mm, 30.480, 'AbsTol', 1e-9);
            tc.verifyEqual(gbd.agb.pads('AND20005-XV-B').spline_z, NaN, 'a square end, no spline');
        end

        function testSpeedsFromTheRatios(tc)
            speed = @(engine, id, n) rowOf(engine, id).ratio * n;
            tc.verifyEqual([speed('t56_a1', 'starter', 13820), speed('t56_a1', 'alternator', 13820), ...
                speed('t56_a1', 'supercharger', 13820), speed('t56_a1', 'hydraulic_pump', 13820), ...
                speed('t56_a1', 'tachometer_1', 13820), speed('t56_a1', 'tachometer_2', 13820)], ...
                [14234.6, 5970.2, 3689.9, 3689.9, 4201.3, 4201.3], 'AbsTol', 0.06);
            tc.verifyEqual(speed('pt6a_1971', 'prop_governor', 2200 / 0.0663), 4194.3, 'AbsTol', 0.06);
            tc.verifyEqual([speed('ct7_9', 'generator', 22000), speed('ct7_9', 'overspeed_governor', 22000), ...
                speed('ct7_9', 'prop_control', 22000)], [12023, 8380.0, 1384.0], 'AbsTol', 0.06);
        end

        function testListsAgreeWithTheirDocuments(tc)
            % torque, static torque and overhung moment in lb·in as printed
            want = {'t56_a1', 'starter', [3600 4800 625]
                't56_a1', 'alternator', [1500 6600 1475]
                't56_a1', 'supercharger', [1385 4400 625]
                't56_a1', 'hydraulic_pump', [1000 4400 400]
                't56_a1', 'tachometer_1', [25 NaN NaN]
                't56_a1', 'tachometer_2', [25 NaN NaN]
                'pt6a_1971', 'prop_governor', [50 850 25]
                'pt6a_1971', 'overspeed_governor', [50 850 25]
                'pt6a_1971', 'tachometer', [7 100 10]
                'pt6a_1971', 'engine_starter_generator', [170 1600 150]
                'ct7_9', 'generator', [370 NaN NaN]
                'ct7_9', 'hydraulic_pump', [123 615 NaN]
                'ct7_9', 'overspeed_governor', [10 50 NaN]
                'ct7_9', 'prop_control', [16 80 NaN]};
            for k = 1:size(want, 1)
                a = rowOf(want{k, 1}, want{k, 2});
                tc.verifyEqual([a.T_cont_Nm, a.T_static_Nm, a.M_over_Nm], want{k, 3} * tc.LBIN, ...
                    'RelTol', 1e-5, [want{k, 1} ' ' want{k, 2}]);
                tc.verifyEqual(a.rotation, "cw", 'clockwise, facing the pad');
            end
            tc.verifyEqual(rowOf('ct7_9', 'generator').T_over_Nm, 46.89, 'AbsTol', 2e-3);
            % the values of the T700 example
            a = rowOf('study_t700', 'generator');
            tc.verifyEqual([a.T_cont_Nm, a.T_over_Nm, a.D_mm, a.L_mm, a.m_kg, a.cg_mm, a.J_kgm2], ...
                [41.8 46.89 200 300 16 140 0.012]);
            tc.verifyEqual(rowOf('study_t700', 'overspeed_governor').T_cont_Nm, 1.13);
            tc.verifyEqual(rowOf('study_t700', 'prop_control').T_cont_Nm, 1.81);
            a = rowOf('study_t700', 'oil_pump');
            tc.verifyEqual([a.T_cont_Nm, a.n_lo, a.n_hi, a.D_mm, a.L_mm], [3.69 6200 6200 84 40]);
        end

        function testListOfEveryEngine(tc)
            E = gbd.lib.engines('benchmark');
            tc.verifyEqual(sort(cellstr(E.id)), sort(tc.ENGINES'), 'every benchmark engine has a list');
            rgb = {{'generator', 'overspeed_governor', 'prop_control', 'oil_pump'}
                {'prop_governor', 'overspeed_governor', 'tachometer'}
                {'starter', 'alternator', 'supercharger', 'hydraulic_pump', 'tachometer_1', 'tachometer_2', ...
                'oil_pump', 'scavenge_pump', 'nose_scavenge_pump', 'prop_brake', 'prop_alternator'}
                {'generator', 'hydraulic_pump', 'overspeed_governor', 'prop_control'}};
            for k = 1:4
                L = gbd.agb.engineList(tc.ENGINES{k});
                tc.verifyEqual(cellstr(L.rgb.id).', rgb{k}, tc.ENGINES{k});
                tc.verifyTrue(all(L.rgb.engine == tc.ENGINES{k}) && all(L.own.engine == tc.ENGINES{k}));
                tc.verifyTrue(any(L.own.kind == "oil_pump") && any(L.own.kind == "fuel_pump" | L.own.kind == "fuel_control"));
                % the one-shaft T56 starts through the reduction gearbox, the others do not
                one = strcmp(tc.ENGINES{k}, 't56_a1');
                tc.verifyEqual(L.free_turbine, double(~one));
                tc.verifyEqual(any(ismember(L.rgb.kind, ["starter", "starter_generator"])), one);
            end
            % the model each value was published for
            tc.verifyEqual(unique(gbd.agb.engineList('t56_a1').rgb.applies_to), "501-D13");
            tc.verifyEqual(unique(gbd.agb.engineList('t56_a1').rgb.relation), "family");
            tc.verifyEqual(unique(gbd.agb.engineList('ct7_9').rgb.relation), "own");
            for id = {'custom', '', 'no_engine'}
                L = gbd.agb.engineList(id{1});
                tc.verifyEqual([height(L.rgb), height(L.own)], [0 0]);
                tc.verifyEqual(L.free_turbine, NaN);
                tc.verifyEqual(L.rgb.Properties.VariableNames, gbd.agb.data('accessories').Properties.VariableNames);
            end
        end

        function testOtherEnginesIgnoreTheStudysList(tc)
            % the numbers of the T700 example changed in a copy: the other lists stay as they are
            folder = copyOf(tc);
            file = fullfile(folder, 'accessories.csv');
            A = readlines(file, 'EmptyLineRule', 'skip');
            mine = startsWith(A, 'study_t700;');
            A(mine) = replace(A(mine), [";41.8;", ";1.13;", ";1.81;", ";3.69;"], ";999;");
            write(file, A);
            old = gbd.agb.data('accessories');
            new = gbd.agb.data('accessories', folder);
            other = old.engine ~= "study_t700";
            tc.verifyTrue(isequaln(old(other, :), new(other, :)));
            tc.verifyEqual(sum(new.T_cont_Nm == 999), 4);
            tc.verifyFalse(any(contains(old.source_tr(other), 'örnek için')));
            tc.verifyFalse(any(old.origin(other) == "study"));
            tc.verifyTrue(all(old.origin(~other & old.on == "rgb") == "study"));
        end

        function testUnpublishedValuesStayEmpty(tc)
            % the oil pumps, the brake and the propeller alternator of the 501-D13 are named, no
            % number of theirs is published
            for id = {'oil_pump', 'scavenge_pump', 'nose_scavenge_pump', 'prop_brake', 'prop_alternator'}
                a = rowOf('t56_a1', id{1});
                tc.verifyTrue(all(isnan([a.ratio, a.n_lo, a.n_hi, a.T_cont_Nm, a.T_static_Nm, a.M_over_Nm])), id{1});
                tc.verifyEqual(a.pad, "");
            end
            T = gbd.agb.data('accessories');
            p = T(T.origin == "published", :);
            tc.verifyTrue(all(isnan([p.D_mm; p.L_mm; p.m_kg; p.cg_mm])), 'no document gives sizes or masses');
            tc.verifyEqual(rowOf('ct7_9', 'prop_control').pad, "");
            p = gbd.agb.pads('AS963A-12V');              % only the title of the document is public
            tc.verifyEqual(p.bolt_circle_mm, 127);
            tc.verifyTrue(all(isnan([p.T, p.T_Nm, p.P_kW, p.M_over_Nm, p.outline_mm, p.pilot_mm, p.spline_z])));
        end

        function testBrokenRowNamesItsPlace(tc)
            folder = copyOf(tc);
            file = fullfile(folder, 'accessories.csv');
            A = readlines(file, 'EmptyLineRule', 'skip');
            k = find(startsWith(A, 'ct7_9;generator;'));
            cases = {'ct7_9;generator;generator', 'ct7_9;generator;dynamo', 'kind'
                ';0.54650;', ';0,54650;', 'ratio'
                ';0.54650;', ';-0.5;', 'ratio'
                ';rgb;', ';gearbox;', 'on'
                ';cw;', ';right;', 'rotation'
                'AS963A-12V;;', 'AS963B;;', 'pad'
                'ct7_9;generator;generator', 'ct7_9;hydraulic_pump;generator', 'id'
                ';own;', ';;', 'relation'
                'https://', 'http://', 'source_url'
                ';2026-12-22', ';22.12.2026', 'read_date'};
            for c = cases.'
                B = A;
                B(k) = replaceFirst(B(k), c{1}, c{2});
                row = k;
                if strcmp(c{3}, 'id')
                    row = k + 1;                          % the second row with the key
                end
                write(file, B);
                err = errorOf(@() gbd.agb.data('accessories', folder));
                tc.verifyEqual(err.identifier, 'gbd:agb:data', c{2});
                tc.verifyTrue(startsWith(err.message, sprintf('accessories.csv, row %d, column %s:', row, c{3})), err.message);
            end
            write(file, [strrep(A(1), ';ratio;', ';quota;'); A(2:end)]);
            err = errorOf(@() gbd.agb.data('accessories', folder));
            tc.verifyTrue(startsWith(err.message, 'accessories.csv, row 1, column ratio:'), err.message);
            tc.verifyError(@() gbd.agb.data('no_such_table'), 'gbd:agb:data');
        end

        function testRulesAndKinds(tc)
            R = gbd.agb.data('rules');
            value = @(id) R.value(R.id == id);
            tc.verifyEqual([value('speed_tol'), value('gap_tip'), value('gap_unit'), value('gap_tunnel')], [1 3 5 10]);
            in = exampleInputs();                             % the walls are those of the mass model
            tc.verifyEqual([value('wall'), value('housing_factor')], [in.housing_wall, in.housing_factor]);
            K = gbd.agb.data('kinds');
            tc.verifyEqual(sort(cellstr(K.kind(K.vital == 1))).', {'oil_pump', 'overspeed_governor', ...
                'prop_control', 'prop_governor', 'scavenge_pump'});
            tc.verifyEqual(K.kind(K.drive == "electric"), "feather_pump");
            tc.verifyEqual(numel(unique(K.name_tr)), height(K));
            tc.verifyEqual(numel(unique(K.name_en)), height(K));
        end
    end
end

function a = rowOf(engine, id)
% One row of the accessory table.
T = gbd.agb.data('accessories');
a = T(T.engine == engine & T.id == id, :);
end

function folder = copyOf(tc)
% The data of the accessories in a folder of its own.
folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
copyfile(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'data', 'agb', '*.csv'), folder);
end

function s = replaceFirst(s, old, new)
k = strfind(char(s), old);
t = char(s);
s = string([t(1:k(1) - 1), new, t(k(1) + strlength(old):end)]);
end

function write(file, lines)
fid = fopen(file, 'w', 'n', 'UTF-8');
fprintf(fid, '%s\n', lines);
fclose(fid);
end

function err = errorOf(f)
err = MException('AgbDataTest:none', 'no error');
try
    f();
catch err
end
end
