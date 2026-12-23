classdef Iso1328Test < matlab.unittest.TestCase
    %ISO1328TEST The flank tolerances of gears: against the table of the earlier project, the
    %   step between the classes, the rounding and the range.

    methods (Test)
        function testEarlierGearTable(tc)
            % the input pinion (class 4) and the ring (class 5) of the earlier project,
            % manufacturing/gear_accuracy_v1.csv: the same relations. Its rounding differs: 0.1 µm
            % for every value below 10, and its run-out is 0.9 times the rounded F_p
            names = {'f_p', 'F_p', 'f_fa', 'f_Ha', 'F_a', 'f_fb', 'f_Hb', 'F_b', 'F_r'};
            cases = {
                {64.1871231854252, 2, 52, 4}, [4.1 13 4.3 3.4 5.5 5.5 4.9 7.4 12], [4.1 13 4.3 3.4 5.5 5.5 4.9 7.5 11]
                {238, 2, 70, 5}, [6 22 6.1 5 7.9 8.8 7.7 12 20], [6 22 6 5 8 9 7.5 12 20]};
            for c = cases.'
                [t, exact] = gbd.std.iso1328.flank(c{1}{:});
                tc.verifyEqual(fieldnames(t).', names);
                tc.verifyEqual(cellfun(@(n) t.(n), names), c{3}, 'AbsTol', 1e-9);
                x = cellfun(@(n) exact.(n), names);
                old = c{2};
                x(end) = 0.9 * round(exact.F_p);
                step = 0.1 + 0.9 * (old >= 10);
                tc.verifyLessThanOrEqual(abs(x - old), step / 2 + 1e-9);
            end
        end

        function testClassStep(tc)
            % two classes are a factor of 2 before the rounding
            [~, fine] = gbd.std.iso1328.flank(74, 2, 70, 4);
            [~, coarse] = gbd.std.iso1328.flank(74, 2, 70, 6);
            for n = fieldnames(fine).'
                tc.verifyEqual(coarse.(n{1}), 2 * fine.(n{1}), 'RelTol', 1e-12, n{1});
            end
        end

        function testRounding(tc)
            % 0.1 µm below 5, 0.5 µm from 5 to 10, 1 µm above, and totals from unrounded parts
            for A = 1:11
                [t, x] = gbd.std.iso1328.flank(300, 4, 60, A);
                for n = fieldnames(t).'
                    v = x.(n{1});
                    step = 0.1 * (v < 5) + 0.5 * (v >= 5 && v <= 10) + (v > 10);
                    tc.verifyEqual(t.(n{1}), step * round(v / step), 'AbsTol', 1e-9, sprintf('%s, class %d', n{1}, A));
                end
                tc.verifyEqual(x.F_a, hypot(x.f_fa, x.f_Ha), 'RelTol', 1e-12);
            end
        end

        function testOutOfRange(tc)
            bad = {{4.9, 2, 20, 4}, {15001, 20, 200, 4}, {50, 0.4, 20, 4}, {500, 71, 200, 4}, {50, 2, 3.9, 4}, ...
                {50, 2, 1201, 4}, {50, 2, 20, 0}, {50, 2, 20, 12}, {50, 2, 20, 4.5}, {NaN, 2, 20, 4}, {50, 2, 20, []}, ...
                {-238, 2, 70, 5}};
            for c = bad
                tc.verifyError(@() gbd.std.iso1328.flank(c{1}{:}), 'gbd:iso1328:range');
            end
            gbd.std.iso1328.flank(5, 0.5, 4, 1);
            gbd.std.iso1328.flank(15000, 70, 1200, 11);
        end
    end
end
