classdef BearingCatalogTest < matlab.unittest.TestCase
%BEARINGCATALOGTEST The bearing catalogue (gbd.calc.bearing.catalog) and the life
%   factor tables (gbd.calc.bearing.factors): seven kinds of bearing in bores of 20 to
%   200 mm, read from manufacturer pages, every row with its sources and read date, the
%   dimensions against ISO 15 and the factors against ISO 281 and ISO 76 (a few check
%   values only).

    methods (Test)
        function testCatalogRowsAndSeries(tc)
            T = gbd.calc.bearing.catalog();
            tc.verifyEqual(height(T), 176);
            % each group holds the bores its manufacturer publishes: 30 to 100 mm in all,
            % 20, 25 and 105 to 200 mm where the page exists; a four-point group is split
            % by its outer ring: N2 (two locating slots) or MPA (no slots)
            core = 30:5:100;
            big = [105 110 120:10:200];
            groups = {"62", "deep_groove", [20 25 core setdiff(big, [180 200])];
                "63", "deep_groove", [20 25 core setdiff(big, [190 200])];
                "NU 2 ECP", "cyl_roller", [20 25 core 105 110 120 130];
                "NU 3 ECP", "cyl_roller", [20 25 core 105 110 120 130];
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
            tables = {gbd.calc.bearing.catalog(), F.types, F.xy, F.a1, F.ec};
            names = {'catalog', 'types', 'xy', 'a1', 'ec'};
            today = datetime('today');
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
            s02 = ["62", "NU 2 ECP", "QJ 2 N2MA", "QJ 2 MPA", "72 BECBP"];
            s03 = ["63", "NU 3 ECP", "QJ 3 N2MA", "QJ 3 MPA"];
            ref = {s02, 40, [80 18], 4; s03, 40, [90 23], 3; s02, 75, [130 25], 4; s03, 75, [160 37], 3};
            for k = 1:size(ref, 1)
                R = T(ismember(T.series, ref{k, 1}) & T.d == ref{k, 2}, :);
                tc.verifyEqual(height(R), ref{k, 4});
                tc.verifyEqual([R.D R.B], repmat(ref{k, 3}, height(R), 1), ...
                    sprintf('bore %d', ref{k, 2}));
            end
        end

        function testFactorsAgreeWithIso281(tc)
            F = gbd.calc.bearing.factors();
            % ISO 281:2007, Table 3 (PDF s. 16)
            k = F.xy.f0FaC0 == 0.689;
            tc.verifyEqual([F.xy.e(k) F.xy.Y(k)], [0.26 1.71]);
            tc.verifyEqual(height(F.xy), 9);
            % ISO 281:2007, Table 12 (PDF s. 29)
            tc.verifyEqual(F.a1.a1(F.a1.reliability_pct == 96), 0.55);
            tc.verifyEqual(F.a1.a1(F.a1.reliability_pct == 90), 1);
            tc.verifyEqual(height(F.a1), 6);
            % ISO 281:2007, Table 13 (PDF s. 32)
            tc.verifyEqual(F.ec.ec_small_lo(F.ec.class == "normal"), 0.5);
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
        end

        function testColumnsAndCache(tc)
            T = gbd.calc.bearing.catalog();
            tc.verifyEqual(string(T.Properties.VariableNames), ["designation", "series", ...
                "type", "d", "D", "B", "C", "C0", "Pu", "mass", "n_ref", "n_lim", "f0", ...
                "source_url", "read_date"]);
            F = gbd.calc.bearing.factors();
            tc.verifyEqual(string(fieldnames(F))', ["types", "xy", "a1", "ec"]);
            tc.verifyEqual(string(F.types.Properties.VariableNames), ["type", "p", "e", ...
                "X1", "Y1", "X2", "Y2", "X0", "Y0", "kind", "source_url", "read_date"]);
            tc.verifyEqual(string(F.xy.Properties.VariableNames), ...
                ["f0FaC0", "e", "Y", "source_url", "read_date"]);
            tc.verifyEqual(string(F.a1.Properties.VariableNames), ...
                ["reliability_pct", "a1", "source_url", "read_date"]);
            tc.verifyEqual(string(F.ec.Properties.VariableNames), ["class", "ec_small_lo", ...
                "ec_small_hi", "ec_large_lo", "ec_large_hi", "source_url", "read_date"]);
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
