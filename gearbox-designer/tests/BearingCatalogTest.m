classdef BearingCatalogTest < matlab.unittest.TestCase
%BEARINGCATALOGTEST The bearing catalogue (gbd.calc.bearing.catalog), the aircraft
%   rollers (gbd.calc.bearing.aero), the speed rule with its cage limits
%   (gbd.calc.bearing.speed) and the life factor tables (gbd.calc.bearing.factors): twelve
%   kinds of bearing in bores of 10 to 200 mm, read from manufacturer pages, every row with its sources and read date, the
%   dimensions against ISO 15 and the factors against ISO 281 and ISO 76 (a few check
%   values only).

    methods (Test)
        function testCatalogRowsAndSeries(tc)
            T = gbd.calc.bearing.catalog();
            tc.verifyEqual(height(T), 213);
            % each group holds the bores its manufacturer publishes: 30 to 100 mm in all,
            % 20, 25 and 105 to 200 mm where the page exists, and in the small bores of the
            % accessory shafts ball and roller bearings only; a four-point group is split
            % by its outer ring: N2 (two locating slots) or MPA (no slots)
            core = 30:5:100;
            big = [105 110 120:10:200];
            small = [10 12 15 17];
            groups = {"60", "deep_groove", small;
                "62", "deep_groove", [small 20 25 core setdiff(big, [180 200])];
                "63", "deep_groove", [small 20 25 core setdiff(big, [190 200])];
                "NU 2 ECP", "cyl_roller", [15 17 20 25 core 105 110 120 130];
                "NU 3 ECP", "cyl_roller", [17 20 25 core 105 110 120 130];
                "NU 10 XL M1", "cyl_roller", 40:5:60;       % brass cage, the fastest rollers
                "NU 2 ECML", "cyl_roller", [40 45 50 60];   % brass cage
                "NU 2 ECM", "cyl_roller", 140:10:200;       % the bores that ECP does not have
                "NU 3 ECM", "cyl_roller", 140:10:190;
                ["QJ 2 N2MA", "QJ 2 MPA"], "four_point", [25 core big];
                ["QJ 3 N2MA", "QJ 3 MPA"], "four_point", [20 25 core setdiff(big, 105)];
                ["72 BECBP", "72 BCBM"], "angular_40", [20 25 core big]};
            tc.verifyEqual(sort(unique(T.series))', sort([groups{:, 1}]));
            for k = 1:size(groups, 1)
                S = T(ismember(T.series, groups{k, 1}), :);
                name = strjoin(groups{k, 1}, ' + ');
                % name the missing and the extra bores, not only the count
                missing = setdiff(groups{k, 3}, S.d);
                tc.verifyEmpty(missing, sprintf('series %s lacks bores %s mm', ...
                    name, mat2str(missing)));
                extra = setdiff(S.d, groups{k, 3});
                tc.verifyEmpty(extra, sprintf('series %s has extra bores %s mm', ...
                    name, mat2str(extra)));
                tc.verifyEqual(height(S), numel(groups{k, 3}), sprintf('series %s', name));
                tc.verifyEqual(unique(S.type), groups{k, 2}, sprintf('series %s', name));
            end
            % the series label says what the designation is: slotted or not
            qj = T.type == "four_point";
            tc.verifyEqual(contains(T.designation(qj), "-N2-"), endsWith(T.series(qj), "N2MA"), ...
                'a four-point series label disagrees with its designation');
            tc.verifyEqual(numel(unique(T.designation)), height(T), 'designations repeat');
            tc.verifyTrue(all(T.D > T.d), 'D > d');
            tc.verifyTrue(all(T.B > 0 & T.C > 0 & T.C0 > 0), 'B, C, C0 > 0');
            tc.verifyTrue(all(T.Pu > 0 & T.Pu < T.C0), '0 < Pu < C0');
            tc.verifyTrue(all(T.n_ref > 0 & T.n_lim > 0), 'speeds > 0');
            tc.verifyTrue(all(T.mass > 0), 'mass > 0');
            dg = T.type == "deep_groove";
            tc.verifyTrue(all(T.f0(dg) > 0), 'f0 > 0 for deep groove bearings');
            tc.verifyTrue(all(isnan(T.f0(~dg))), 'f0 is NaN for the other types');
        end

        function testEveryRowHasASource(tc)
            % a row drawn from several pages lists them all, separated by " | "
            F = gbd.calc.bearing.factors();
            cages = gbd.lib.readLibrary(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'data', ...
                'bearing_cages.csv'), {'DN_max', 'page'});
            tables = {gbd.calc.bearing.catalog(), F.types, F.xy, F.a1, F.ec, gbd.calc.bearing.aero(), cages, F.axial};
            names = {'catalog', 'types', 'xy', 'a1', 'ec', 'aero', 'cages', 'axial'};
            % the read dates are written in Turkish time, a test machine may run in another
            today = datetime('today', 'TimeZone', 'Europe/Istanbul');
            today.TimeZone = '';
            for k = 1:numel(tables)
                T = tables{k};
                for r = 1:height(T)
                    parts = strsplit(T.source_url(r), " | ");
                    tc.verifyTrue(all(startsWith(parts, "https://")) && ~any(contains(parts, " ")), ...
                        sprintf('%s row %d: %s', names{k}, r, T.source_url(r)));
                end
                d = datetime(T.read_date, 'InputFormat', 'yyyy-MM-dd');
                tc.verifyFalse(any(isnat(d)), names{k});
                tc.verifyTrue(all(d <= today), names{k});
            end
            % the types rows that draw on several pages
            tc.verifyEqual(numel(strsplit(F.types.source_url(F.types.type == "angular_40"), " | ")), 4);
        end

        function testDimensionsAgreeWithIso15(tc)
            % ISO 15:2017, Table 6 (diameter series 2, PDF s. 23) and Table 7 (diameter
            % series 3, PDF s. 25-26), dimension series 02 and 03; one bearing of each
            % kind per bore
            T = gbd.calc.bearing.catalog();
            s02 = ["62", "NU 2 ECP", "NU 2 ECML", "QJ 2 N2MA", "QJ 2 MPA", "72 BECBP"];
            s03 = ["63", "NU 3 ECP", "QJ 3 N2MA", "QJ 3 MPA"];
            ref = {s02, 40, [80 18], 5; s03, 40, [90 23], 3; s02, 75, [130 25], 4; s03, 75, [160 37], 3};
            for k = 1:size(ref, 1)
                R = T(ismember(T.series, ref{k, 1}) & T.d == ref{k, 2}, :);
                tc.verifyEqual(height(R), ref{k, 4});
                tc.verifyEqual([R.D R.B], repmat(ref{k, 3}, height(R), 1), ...
                    sprintf('bore %d', ref{k, 2}));
            end
        end

        function testAircraftRollers(tc)
            % the roller table of the Timken Aerospace Design Guide, pages 17 to 21: the
            % rows read by eye on the pages, the boundary dimensions of ISO 15 (diameter
            % series 2 and 3) against the catalogue's bearings of the same bore, and what the
            % guide does not give is not known, never zero
            A = gbd.calc.bearing.aero();
            tc.verifyEqual(height(A), 141);
            tc.verifyEqual(numel(unique(A.designation)), 141);
            ref = {'RU 308', [40 90 23 85600 77900 1.5 18]; 'RU 409', [45 120 29 120000 118000 2 18]
                'RU 412', [60 150 35 178000 182000 2 19]; 'RU 000', [10 22 6 4790 3480 0.3 17]
                'RU 226', [130 230 40 392000 477000 2.5 21]};
            for r = ref.'
                a = A(A.designation == r{1}, :);
                tc.verifyEqual([a.d a.D a.B a.C a.C0 a.r_max a.page], r{2}, r{1});
            end
            T = gbd.calc.bearing.catalog();
            for s = {"NU 2 ECP", 'RU 2'; "NU 3 ECP", 'RU 3'; "NU 2 ECM", 'RU 2'; "NU 3 ECM", 'RU 3'}.'
                sizes = A.d(startsWith(A.designation, s{2}));   % series 2 up to 160 mm, 3 up to 140 mm
                N = T(T.series == s{1} & ismember(T.d, sizes) & T.d >= 20, :);
                for k = 1:height(N)
                    a = A(A.d == N.d(k) & startsWith(A.designation, s{2}), :);
                    tc.verifyEqual([a.D a.B], [N.D(k) N.B(k)], char(N.designation(k)));
                    tc.verifyEqual(a.C / N.C(k), 1, 'AbsTol', 0.25, char(N.designation(k)));
                end
            end
            for f = {'mass', 'Pu', 'n_ref', 'n_lim', 'f0'}
                tc.verifyTrue(all(isnan(A.(f{1}))), f{1});
            end
            tc.verifyTrue(all(startsWith(A.source_url, "https://www.timken.com/")));
            tc.verifyTrue(all(A.type == "cyl_roller"));
        end

        function testRowByDesignation(tc)
            % a catalogue bearing by its name, an aircraft roller by its part number with the
            % letter of its cage, nothing for a name neither table has
            tc.verifyEqual(gbd.calc.bearing.rowOf('NU 308 ECP').C, 93000);
            for name = {'RUB 308', 'RUZ 308', 'RUH 308'}
                r = gbd.calc.bearing.rowOf(name{1});
                tc.verifyEqual({char(r.designation), r.C, r.D}, {name{1}, 85600, 90});
                tc.verifyEqual(r.Properties.VariableNames, gbd.calc.bearing.catalog().Properties.VariableNames);
            end
            for name = {'RU 308', 'RUB 999', 'RUX 308', '', 'NU 308'}
                tc.verifyEmpty(gbd.calc.bearing.rowOf(name{1}), name{1});
            end
        end

        function testSpeedByCage(tc)
            % Timken, Aerospace Design Guide: the DN limits of brass, silicon-iron bronze and
            % silver-plated steel cages, in millions: 1.0, 1.5, 3.0 for rollers (page 15),
            % 1.5, 2.0, 3.0 for ball bearings with one-piece cages (page 24), 1.0, 1.5, 2.0
            % for deep groove bearings (page 23)
            of = {'cyl_roller', [1 1.5 3]; 'four_point', [1.5 2 3]; 'angular_40', [1.5 2 3]
                'deep_groove', [1 1.5 2]};
            cages = {'brass', 'bronze', 'steel'};
            codes = 'BZH';
            for k = 1:size(of, 1)
                [type, limit] = of{k, :};
                limit = 1e6 * limit;
                for j = 1:3
                    s = gbd.calc.bearing.speed(type, 40, limit(j) / 40, 1000);
                    tc.verifyEqual({s.state, s.cage, s.code}, {'order', cages{j}, codes(j)}, type);
                    tc.verifyEqual([s.DN, s.DN_max, s.DN_best, s.n_best], [limit([j j 3]), limit(3) / 40], 'RelTol', 1e-12);
                end
                s = gbd.calc.bearing.speed(type, 40, limit(3) / 40 + 1, 1000);
                tc.verifyEqual({s.state, s.cage}, {'no', 'steel'}, type);
            end
            % within the catalogue's speed the bearing is a standard one, at the limit too
            tc.verifyEqual(gbd.calc.bearing.speed('cyl_roller', 40, 9500, 9500).state, 'standard');
            tc.verifyEqual(gbd.calc.bearing.speed('cyl_roller', 40, 9501, 9500).state, 'order');
            % without a catalogue speed never a standard one; without a speed no judgement
            tc.verifyEqual(gbd.calc.bearing.speed('cyl_roller', 40, 100, NaN).state, 'order');
            tc.verifyEqual(gbd.calc.bearing.speed('cyl_roller', 40, NaN, 9500).state, '');
            tc.verifyEqual([gbd.calc.bearing.speed('cyl_roller', 40, 5e4, NaN).special, ...
                gbd.calc.bearing.speed('cyl_roller', 40, 5.1e4, NaN).special], [false, true]);
        end

        function testFactorsAgreeWithIso281(tc)
            F = gbd.calc.bearing.factors();
            % four points of ISO 281:2007, Table 3 (PDF s. 16): the formula of
            % gbd.std.iso281.axialFactors gives a life within 2 % of it, for a pure axial load
            % (the largest share of Y) and for Fa = Fr
            tc.verifyEqual(height(F.xy), 9);
            for c = [0.345 0.22 1.99; 0.689 0.26 1.71; 1.38 0.30 1.45; 3.45 0.38 1.15]'
                e = interp1(F.xy.f0FaC0, F.xy.e, c(1));
                Y = interp1(F.xy.f0FaC0, F.xy.Y, c(1));
                tc.verifyEqual(e, c(2), 'AbsTol', 5e-3);
                tc.verifyEqual([(c(3) / Y)^3, ((0.56 + c(3)) / (0.56 + Y))^3], [1 1], 'AbsTol', 0.02);
            end
            [e, Y, X] = gbd.std.iso281.axialFactors([1e-6 0.5 50]);
            tc.verifyEqual(X, 0.56);
            tc.verifyTrue(issorted(e) && issorted(Y, 'descend'));
            tc.verifyEqual(e(1), 1.05 * tand(5), 'RelTol', 0.05, 'Hardly any load: the angle of 5 degrees.');
            tc.verifyEqual(Y(3), 1, 'AbsTol', 1e-9, 'Y falls no further than 1.');
            % ISO 281:2007, Table 12 (PDF s. 29)
            tc.verifyEqual(F.a1.a1(F.a1.reliability_pct == 96), 0.55);
            tc.verifyEqual(F.a1.a1(F.a1.reliability_pct == 90), 1);
            tc.verifyEqual(height(F.a1), 6);
            % three classes of ISO 281:2007, Table 13 (PDF s. 32), the lower values
            ec = @(name) [F.ec.ec_small_lo(F.ec.class == name), F.ec.ec_large_lo(F.ec.class == name)];
            tc.verifyEqual([ec("normal"); ec("slight"); ec("extreme")], [0.5 0.6; 0.3 0.4; 1 1], 'AbsTol', 1e-12);
            tc.verifyEqual(ec("very_severe"), [0 0]);
            tc.verifyEqual(height(F.ec), 7);
            % types: one row per bearing type
            tc.verifyEqual(sort(F.types.type)', ...
                sort(["deep_groove", "cyl_roller", "angular_40", "four_point"]));
            t = @(name) F.types(F.types.type == name, :);
            tc.verifyEqual(t("angular_40").e, 1.14);
            tc.verifyEqual(t("cyl_roller").p, 10/3, 'AbsTol', 1e-12);
            tc.verifyEqual([t("deep_groove").p t("angular_40").p t("four_point").p], [3 3 3]);
            % BS ISO 76:2006+A1:2017, 5.2.1 Table 2 (PDF s. 15): radial contact ball
            % bearings 0,6 / 0,5; single-row 40 deg 0,5 / 0,26; a four-point bearing as a
            % double-row 35 deg bearing 1 / 0,58. 7.2.1 Formula (15) (PDF s. 18): a roller
            % bearing with alpha = 0 takes P0r = Fr.
            tc.verifyEqual([t("four_point").X0 t("four_point").Y0], [1 0.58]);
            tc.verifyEqual([t("deep_groove").X0 t("deep_groove").Y0], [0.6 0.5]);
            tc.verifyEqual([t("angular_40").X0 t("angular_40").Y0], [0.5 0.26]);
            tc.verifyEqual([t("cyl_roller").X0 t("cyl_roller").Y0], [1 0]);
            % the axial load of each type, SKF's pages on loads: four-point 1.27 F_r (series
            % QJ 2 and QJ 3), deep groove 0.5 C0 (0.25 for small and light ones), NU none
            tc.verifyEqual(sort(F.axial.type), sort(F.types.type));
            x = @(name) F.axial{F.axial.type == name, {'Fa_Fr_min', 'Fa_C0_max', 'Fa_C0_light'}};
            tc.verifyEqual([x("four_point"); x("deep_groove"); x("cyl_roller")], ...
                [1.27 NaN NaN; NaN 0.5 0.25; NaN 0 0]);
            tc.verifyEqual(x("angular_40"), [t("angular_40").e NaN NaN]);
        end

        function testColumnsAndCache(tc)
            T = gbd.calc.bearing.catalog();
            tc.verifyEqual(string(T.Properties.VariableNames), ["designation", "series", ...
                "type", "d", "D", "B", "C", "C0", "Pu", "mass", "n_ref", "n_lim", "f0", ...
                "source_url", "read_date"]);
            F = gbd.calc.bearing.factors();
            tc.verifyEqual(string(fieldnames(F))', ["types", "xy", "a1", "ec", "axial", ...
                "types_of", "axial_of", "ec_of"]);
            tc.verifyEqual(string(F.types.Properties.VariableNames), ["type", "p", "e", ...
                "X1", "Y1", "X2", "Y2", "X0", "Y0", "kind", "source_url", "read_date"]);
            tc.verifyEqual(string(F.xy.Properties.VariableNames), ...
                ["f0FaC0", "e", "Y", "source_url", "read_date"]);
            tc.verifyEqual(string(F.a1.Properties.VariableNames), ...
                ["reliability_pct", "a1", "source_url", "read_date"]);
            tc.verifyEqual(string(F.ec.Properties.VariableNames), ["class", "ec_small_lo", ...
                "ec_large_lo", "source_url", "read_date"]);
            % text columns are string, numbers double
            text = {T, ["designation", "series", "type", "source_url", "read_date"];
                F.types, ["type", "kind", "source_url", "read_date"];
                F.xy, ["source_url", "read_date"]; F.a1, ["source_url", "read_date"];
                F.ec, ["class", "source_url", "read_date"]};
            numeric = ["C", "p", "f0FaC0", "a1", "ec_small_lo"];
            for k = 1:size(text, 1)
                for v = text{k, 2}
                    tc.verifyClass(text{k, 1}.(v), 'string', v);
                end
                tc.verifyClass(text{k, 1}.(numeric(k)), 'double', numeric(k));
            end
            % the second call gives the same tables without reading the files again
            % (isequaln: f0 and e hold NaN)
            tc.verifyTrue(isequaln(gbd.calc.bearing.catalog(), T));
            tc.verifyTrue(isequaln(gbd.calc.bearing.factors(), F));
            root = fileparts(fileparts(mfilename('fullpath')));
            file = fullfile(root, 'data', 'bearings.csv');
            moved = [file '.away'];
            tc.assertEqual(movefile(file, moved), true);
            tc.addTeardown(@movefile, moved, file);
            tc.verifyTrue(isequaln(gbd.calc.bearing.catalog(), T));
        end
    end
end
