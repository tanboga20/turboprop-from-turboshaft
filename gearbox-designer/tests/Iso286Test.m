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
            % each row is one size step of ISO 286-1: a main step (the standard tolerances,
            % up to 3150 mm) or, for a deviation, a main or an intermediate step up to 500 mm
            main = [0 3 6 10 18 30 50 80 120 180 250 315 400 500 630 800 1000 1250 1600 2000 2500 3150];
            inter = [0 3 6 10 14 18 24 30 40 50 65 80 100 120 140 160 180 200 225 250 280 315 355 400 450 500];
            onMain = ismember(num(:, 3:4), [main(1:end - 1).' main(2:end).'], 'rows');
            onInter = ismember(num(:, 3:4), [inter(1:end - 1).' inter(2:end).'], 'rows');
            notStep = find(~(onMain | (kind == "fd" & onInter & num(:, 4) <= 500))) + 1;
            tc.verifyEmpty(notStep, sprintf('file lines whose sizes are no step: %s', mat2str(notStep.')));
            % no cell twice: two rows of one kind and letter never share a grade and a size
            key = kind + ":" + letter;
            same = key == key.' & num(:, 1) <= num(:, 2).' & num(:, 1).' <= num(:, 2) ...
                & num(:, 3) < num(:, 4).' & num(:, 3).' < num(:, 4);
            [a, b] = find(triu(same, 1));
            tc.verifyEmpty([a b] + 1, sprintf('file lines that hold the same cell: %s', mat2str([a b].' + 1)));
        end

        function testOutOfScopeCombinationsThrowNotComputed(tc)
            notComputed = {
                10,   't6'      % t and T up to 24 mm, v and V up to 14 mm, y and Y up to 18 mm
                10,   'T7'      % (BS EN 20286-1:1993, Table 9 and B.2)
                10,   'v6'
                18,   'Y7'
                0.5,  'a11'     % a, b, A, B and N above IT8 up to 1 mm (ISO 286-1:2010, Tables 2 to 5)
                0.5,  'B11'
                0.5,  'N9'
                20,   'K9'      % K above IT8 above 3 mm (ISO 286-2:2010, Table 8, footnote b; B.2)
                4,    'K18'
                0.5,  'H14'     % IT14 to IT18 up to 1 mm (BS EN 20286-1:1993, Table 1, footnote c; B.2)
                1,    'js18'
                20,   'j8'      % j only in the grades and sizes of ISO 286-2:2010, Table 24
                20,   'j9'
                20,   'J5'      % J only J6 to J8 (ISO 286-2:2010, Table 8), J9 and above as JS
                60,   'cd8'     % cd, ef, fg only up to 50 mm (ISO 286-1:2010, Table 4)
                20,   'P1'      % holes with Δ in grades 1 and 2 above 3 mm: Δ is given from IT3
                20,   'P2'      % (ISO 286-1:2010, Table 3; BS EN 20286-1:1993, Table 3, footnote c)
                20,   'K2'
                50,   'M1'
                50,   'N2'
                };
            for k = 1:size(notComputed, 1)
                [D, cls] = notComputed{k, :};
                tc.verifyError(@() gbd.std.iso286.limits(D, cls), 'gbd:iso286:notComputed', ...
                    sprintf('%s at %g mm', cls, D));
            end
            tc.verifyError(@() gbd.std.iso286.limits(50, 'j6', 'exceptions', false), 'gbd:iso286:notComputed');
            % the cells next to them are computed
            tc.verifyEqual(callLimits(2, 'K9'), [0 -25]);       % ISO 286-2:2010, Table 8 (IT9 25)
            tc.verifyEqual(callLimits(1.5, 'H14'), [250 0]);    % ISO 286-1:2010, Table 1 (IT14 250)
            tc.verifyEqual(callLimits(2, 'j8'), [8 -6]);        % ISO 286-1:2010, Table 4 (ei -6)
            tc.verifyEqual(callLimits(20, 'P3'), [-20.5 -24.5]); % ISO 286-1:2010, Table 3 (Δ 1.5)
            tc.verifyEqual(callLimits(2, 'P2'), [-6 -7.2]);     % up to 3 mm without Δ
            tc.verifyEqual(callLimits(30, 't6'), [54 41]);      % ISO 286-2:2010, Table 29
            tc.verifyWarningFree(@() gbd.std.iso286.limits(50, 's6'));
            tc.verifyWarningFree(@() gbd.std.iso286.limits(50, 'j6'));
            tc.verifyWarningFree(@() gbd.std.iso286.limits(28, 'P9'));
            % it gives the tolerance of a grade alone: IT14 is listed for the whole step up
            % to 3 mm (ISO 286-1:2010, Table 1)
            tc.verifyEqual(gbd.std.iso286.it(0.5, 'IT14'), 250);
        end

        function testJAboveIT8IsSymmetricalAsJS(tc)
            % ISO 286-2:2010, Table 8, footnote a: J9, J10 and above are symmetrical about
            % the zero line, with the limits of JS (Table 7); +-IT/2
            [u, l, info] = gbd.std.iso286.limits(20, 'J9');
            tc.verifyEqual([u l], [26 -26]);                   % IT9 52 at 18-30 mm
            tc.verifyEqual([info.fd info.delta], [26 0]);
            tc.verifyEqual(callLimits(20, 'J9'), callLimits(20, 'JS9'));
            tc.verifyEqual(callLimits(50, 'J10'), [50 -50]);   % IT10 100 at 30-50 mm
            tc.verifyEqual(callLimits(400, 'J18'), callLimits(400, 'JS18'));
            % J6 to J8 come from Table 8
            tc.verifyEqual(callLimits(50, 'J8'), [24 -15]);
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
            tc.verifyEqual(nargout('gbd.std.iso286.it'), 1);    % t = it(D, grade) only
        end
    end
end

function v = callLimits(D, cls)
% The two limits of a class, [upper lower].
[u, l] = gbd.std.iso286.limits(D, cls);
v = [u l];
end
