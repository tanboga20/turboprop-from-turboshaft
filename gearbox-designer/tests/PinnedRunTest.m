classdef PinnedRunTest < matlab.unittest.TestCase
%PINNEDRUNTEST The comparison of a pinned result on another processor (verifyPinned): the
%   numbers taken from a result and what is left of it (numbersOf), and how far two numbers
%   are apart (relativeGap).

    methods (Test)
        function testNumbersAndTheirPlaces(tc)
            [v, where, rest] = numbersOf(sample(), 'x');
            tc.verifyEqual(v, [3; 0.1; 0.2; NaN; 7; 1.5; 2.5; 4; 11; 12]);
            tc.verifyEqual(where, {'x.a'; 'x.b(1).c(1)'; 'x.b(1).c(2)'; 'x.b(2).c'; 'x.cells{2}'; ...
                'x.t.value(1)'; 'x.t.value(2)'; 'x.t.any{1}'; 'x.designs(1)'; 'x.designs(2)'});
            y = sample();
            [y.a, y.b(1).c(2), y.t.value(1)] = deal(5, -1, 0);
            [~, ~, same] = numbersOf(y, 'x');
            tc.verifyEqual(same, rest);
        end

        function testEverythingElseStaysExact(tc)
            % a text, a logical, a size, a field, an integer, a text of a table and the name
            % of its column: not one of them may differ
            [~, ~, rest] = numbersOf(sample(), 'x');
            y = repmat({sample()}, 1, 7);
            y{1}.cells{1} = 'Text';
            y{2}.ok = false;
            y{3}.b(1).c = [0.1; 0.2];
            y{4}.more = 1;
            y{5}.n = int32(5);
            y{6}.t.name(2) = "c";
            y{7}.t.Properties.VariableNames{1} = 'size';
            for k = 1:numel(y)
                [~, ~, other] = numbersOf(y{k}, 'x');
                tc.verifyNotEqual(other, rest, sprintf('%d', k));
            end
        end

        function testRelativeGap(tc)
            a = [1, 0, NaN, Inf, -Inf, 2, 1e-30, 0, NaN, Inf, 1];
            b = [1, 0, NaN, Inf, Inf, 2 * (1 + 1e-9), 2e-30, 1e-300, 1, 5, -1];
            tc.verifyEqual(relativeGap(a, b), [0 0 0 0 Inf 1e-9 0.5 1 Inf Inf 2], 'AbsTol', 1e-15);
            tc.verifyLessThan(relativeGap(0.1 + 0.2, 0.3), 1e-15);
            tc.verifyGreaterThan(relativeGap(0.1 + 0.2, 0.3), 0);
        end
    end
end

function x = sample()
design = @(m) struct('mass', struct('total', m), 'other', m + 1);
x = struct('a', 3, 'b', struct('c', {[0.1 0.2], NaN}), 'ok', true, 'n', int32(4));
x.cells = {'text', 7};
x.t = table([1.5; 2.5], ["a"; "b"], {4; 'four'}, 'VariableNames', {'value', 'name', 'any'});
x.designs = [design(11), design(12)];
end
