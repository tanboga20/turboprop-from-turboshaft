classdef Iso286Test < matlab.unittest.TestCase
%ISO286TEST The ISO 286 tolerance classes (gbd.std.iso286): standard tolerances,
%   fundamental deviations and the limits of a class from the relations of the
%   standard with its exceptions file. The values are those of BS EN ISO 286-1:2010
%   and 286-2:2010 (document and clause or table); no table is copied.

    methods (Test)
        function testIso286Part1WorkedExamples(tc)
            tc.verifyEqual(gbd.std.iso286.it(90, 'IT7'), 35);                              % 4.3.2.2 Example 1
            [u, l] = gbd.std.iso286.limits(90, 'F7');
            tc.verifyEqual([u l], [71 36]);                                                % 4.3.2.4 Example 1
            [u, l] = gbd.std.iso286.limits(90, 'f7');
            tc.verifyEqual([u l], [-36 -71]);                                              % 4.3.2.4 Example 2
            [u, l, info] = gbd.std.iso286.limits(20, 'K7');
            tc.verifyEqual([u l], [6 -15]);                                                % 4.3.2.5 Example 1
            tc.verifyEqual(info.delta, 8);
            [u, l, info] = gbd.std.iso286.limits(40, 'U6');
            tc.verifyEqual([u l], [-55 -71]);                                              % 4.3.2.5 Example 2
            tc.verifyEqual(info.delta, 5);
            tc.verifyEqual(fieldnames(info).', {'isHole', 'letter', 'grade', 'IT', 'fd', 'delta', 'fromException'});
            tc.verifyEqual({info.isHole, info.letter, info.grade, info.IT, info.fd}, {true, 'U', 6, 16, -55});
        end

        function testIso286Part1AnnexBFits(tc)
            % ISO 286-1:2010 Annex B, Example 1: Ø36 H8/f7, largest clearance ES - ei 89 µm,
            % smallest clearance EI - es 25 µm
            [ES, EI] = gbd.std.iso286.limits(36, 'H8');
            [es, ei] = gbd.std.iso286.limits(36, 'f7');
            tc.verifyEqual([ES - ei, EI - es], [89 25]);
            % Example 2: Ø36 H7/n6, largest clearance 8 µm, largest interference 33 µm
            [ES, EI] = gbd.std.iso286.limits(36, 'H7');
            [es, ei] = gbd.std.iso286.limits(36, 'n6');
            tc.verifyEqual([ES - ei, es - EI], [8 33]);
        end

        function testIso286Part2Values(tc)
            % ISO 286-2:2010 ([upper lower])
            limit = @(D, cls) callLimits(D, cls);
            tc.verifyEqual(limit(50, 'H7'), [25 0]);       % Table 6
            tc.verifyEqual(limit(50, 'u6'), [86 70]);      % Table 29
            tc.verifyEqual(limit(40, 'u6'), [76 60]);      % Table 29, intermediate step 30-40
            tc.verifyEqual(limit(50, 'js6'), [8 -8]);      % Table 23
            tc.verifyEqual(limit(36, 'f7'), [-25 -50]);    % Table 20
            tc.verifyEqual(limit(36, 'n6'), [33 17]);      % Table 25
        end

        function testRangeBoundaries(tc)
            % a size step holds its upper end, not its lower one
            tc.verifyEqual(gbd.std.iso286.it(50, 'IT7'), 25);
            tc.verifyEqual(gbd.std.iso286.it(50.001, 'IT7'), 30);
            tc.verifyEqual(callLimits(40.001, 'u6'), [86 70]);
            % above 500 mm, by the relation of I (ISO 286-1:2010, Table 1)
            tc.verifyEqual(gbd.std.iso286.it(600, 'IT7'), 70);
        end

        function testExceptionCells(tc)
            [u, l, info] = gbd.std.iso286.limits(50, 's6');      % ISO 286-2:2010, Table 28
            tc.verifyEqual([u l], [59 43]);
            tc.verifyTrue(info.fromException);
            [u, l, info] = gbd.std.iso286.limits(28, 'P9');      % ISO 286-1:2010, 4.3.2.4 Example 3
            tc.verifyEqual([u l], [-22 -74]);
            tc.verifyTrue(info.fromException);
            [u, l, info] = gbd.std.iso286.limits(50, 'j6');      % ISO 286-2:2010, Table 24
            tc.verifyEqual([u l], [11 -5]);
            tc.verifyTrue(info.fromException);
            tc.verifyEqual(gbd.std.iso286.it(2, 'IT7'), 10);     % ISO 286-1:2010, Table 1, row up to 3 mm
            % ISO 286-1:2010 Annex B, Example 3: Ø36 H7/s6, largest interference 59 µm,
            % smallest 18 µm
            [ES, EI] = gbd.std.iso286.limits(36, 'H7');
            [es, ei] = gbd.std.iso286.limits(36, 's6');
            tc.verifyEqual([es - EI, ei - ES], [59 18]);
            % cells the relations give
            [~, ~, info] = gbd.std.iso286.limits(50, 'H7');
            tc.verifyFalse(info.fromException);
            [~, ~, info] = gbd.std.iso286.limits(50, 'u6');
            tc.verifyFalse(info.fromException);
            % without the exceptions file the relation alone
            [~, ~, info] = gbd.std.iso286.limits(50, 's6', 'exceptions', false);
            tc.verifyFalse(info.fromException);
            tc.verifyNotEqual(info.fd, 43);
            tc.verifyNotEqual(gbd.std.iso286.it(2, 'IT7', 'exceptions', false), 10);
        end

        function testExceptionsFileCarriesSources(tc)
            file = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'data', 'std', 'iso286_exceptions.csv');
            lines = readlines(file, 'Encoding', 'UTF-8');
            lines = lines(strlength(lines) > 0);
            tc.verifyEqual(char(lines(1)), 'kind;letter;grade_lo;grade_hi;d_lo;d_hi;value_um;source');
            rows = split(lines(2:end), ';', 2);
            tc.verifySize(rows, [244 8]);       % the rows the comparison with the tables left
            kind = rows(:, 1);
            letter = rows(:, 2);
            num = str2double(rows(:, 3:7));
            tc.verifyTrue(all(ismember(kind, ["it", "fd"])));
            tc.verifyFalse(any(isnan(num(:))));
            tc.verifyTrue(all(letter(kind == "it") == ""));
            tc.verifyTrue(all(num(kind == "it", 1) == num(kind == "it", 2)));
            tc.verifyTrue(all(letter(kind == "fd") ~= ""));
            tc.verifyTrue(all(num(:, 1) <= num(:, 2) & num(:, 1) >= 1 & num(:, 2) <= 18));
            tc.verifyTrue(all(num(:, 3) < num(:, 4)));
            tc.verifyTrue(all(~cellfun(@isempty, regexp(cellstr(rows(:, 8)), ...
                '^ISO 286-[12]:2010, Tablo \d+, s\. \d+$', 'once'))));
            % no cell twice: two rows of one kind and letter never share a grade and a size
            for a = 1:size(rows, 1)
                for b = a + 1:size(rows, 1)
                    same = kind(a) == kind(b) && letter(a) == letter(b) ...
                        && num(a, 1) <= num(b, 2) && num(b, 1) <= num(a, 2) ...
                        && num(a, 3) < num(b, 4) && num(b, 3) < num(a, 4);
                    tc.verifyFalse(same, sprintf('rows %d and %d hold the same cell', a + 1, b + 1));
                end
            end
        end

        function testOutOfScopeCombinationsThrowNotComputed(tc)
            tc.verifyError(@() gbd.std.iso286.limits(10, 't6'), 'gbd:iso286:notComputed');
            tc.verifyError(@() gbd.std.iso286.limits(10, 'T7'), 'gbd:iso286:notComputed');
            tc.verifyError(@() gbd.std.iso286.limits(0.5, 'a11'), 'gbd:iso286:notComputed');
            tc.verifyError(@() gbd.std.iso286.limits(0.5, 'B11'), 'gbd:iso286:notComputed');
            tc.verifyError(@() gbd.std.iso286.limits(0.5, 'N9'), 'gbd:iso286:notComputed');
            tc.verifyError(@() gbd.std.iso286.limits(10, 'v6'), 'gbd:iso286:notComputed');
            tc.verifyError(@() gbd.std.iso286.limits(18, 'Y7'), 'gbd:iso286:notComputed');
            tc.verifyError(@() gbd.std.iso286.limits(20, 'j8'), 'gbd:iso286:notComputed');
            tc.verifyError(@() gbd.std.iso286.limits(20, 'J9'), 'gbd:iso286:notComputed');
            tc.verifyError(@() gbd.std.iso286.limits(60, 'cd8'), 'gbd:iso286:notComputed');
            tc.verifyError(@() gbd.std.iso286.limits(20, 'P1'), 'gbd:iso286:notComputed');
            tc.verifyError(@() gbd.std.iso286.limits(50, 'j6', 'exceptions', false), 'gbd:iso286:notComputed');
            tc.verifyWarningFree(@() gbd.std.iso286.limits(50, 's6'));
            tc.verifyWarningFree(@() gbd.std.iso286.limits(50, 'j6'));
            tc.verifyWarningFree(@() gbd.std.iso286.limits(28, 'P9'));
            tc.verifyWarningFree(@() gbd.std.iso286.limits(30, 't6'));
            tc.verifyWarningFree(@() gbd.std.iso286.limits(2, 'j8'));
        end

        function testBadInputThrowsTheContractIds(tc)
            c = gbd.std.iso286.parseClass('H7');
            tc.verifyEqual({c.isHole, c.letter, c.grade}, {true, 'H', 7});
            tc.verifyEqual(fieldnames(c).', {'letter', 'grade', 'isHole'});
            c = gbd.std.iso286.parseClass('js6');
            tc.verifyEqual({c.isHole, c.letter, c.grade}, {false, 'js', 6});
            c = gbd.std.iso286.parseClass('ZC10');
            tc.verifyEqual({c.isHole, c.letter, c.grade}, {true, 'ZC', 10});
            for bad = {'Q7', 'H0', 'H19', '', 7, 'H01', 'Js6', 'h', 'I7', 'H7 '}
                tc.verifyError(@() gbd.std.iso286.parseClass(bad{1}), 'gbd:iso286:class');
            end
            for D = {0, -1, NaN, 5000, Inf, 'a', [10 20]}
                tc.verifyError(@() gbd.std.iso286.it(D{1}, 'IT6'), 'gbd:iso286:range');
            end
            for g = {'IT19', 'IT0', 'IT01', 'it6', 6}
                tc.verifyError(@() gbd.std.iso286.it(50, g{1}), 'gbd:iso286:range');
            end
            tc.verifyError(@() gbd.std.iso286.it(50, 'IT6', 'exceptions', 'no'), 'gbd:iso286:range');
            tc.verifyError(@() gbd.std.iso286.it(50, 'IT6', 'tables', false), 'gbd:iso286:range');
            tc.verifyError(@() gbd.std.iso286.limits(600, 'H7'), 'gbd:iso286:range');
            tc.verifyError(@() gbd.std.iso286.limits(0, 'H7'), 'gbd:iso286:range');
            tc.verifyError(@() gbd.std.iso286.limits(50, 'Q7'), 'gbd:iso286:class');
            tc.verifyEqual(gbd.std.iso286.it(3150, 'IT18'), 33000);
        end
    end
end

function v = callLimits(D, cls)
% The two limits of a class, [upper lower].
[u, l] = gbd.std.iso286.limits(D, cls);
v = [u l];
end
