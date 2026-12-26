classdef SelectOrderTest < matlab.unittest.TestCase
%SELECTORDERTEST The order of designs by their keys (gbd.arch.select.order).
%   The lightest comes first, whatever its teeth, its number of planets and its ratio. Only
%   two designs of the same mass are told apart by more: the smaller ratio error comes first.
%   Hunting teeth count nothing.
%   Two tooth sets with the same overall ratio give ratio errors that can differ in the last
%   bits of a double; such a difference is no difference in ratio.

    methods (Test)
        function testTheLightestComesFirst(tc)
            % a hair lighter is enough, against hunting teeth and an exact ratio
            keys = [key(10.0, 0, true), key(9.999, 0.004, false), key(9.99, 0.02, false)];
            tc.verifyEqual(gbd.arch.select.order(keys), [3 2 1]);
            tc.verifyEqual(gbd.arch.select.order(keys([])), zeros(1, 0));
        end

        function testTheSameMassIsToldApart(tc)
            % the smaller ratio error first, then the order given; hunting teeth change nothing
            keys = [key(10, 0, false), key(10, 0.004, true), key(10, 0.003, true), key(10, 0.003, true)];
            tc.verifyEqual(gbd.arch.select.order(keys), [1 3 4 2]);
        end

        function testRoundingNoiseIsNoDifferenceInRatio(tc)
            % ratio errors one ulp apart: the two are equal and keep their order
            e = abs((112 / 31) * 3.58 / 12.9 - 1);
            keys = [key(10, e + eps(e), true), key(10, e, true)];
            tc.assertNotEqual(keys(1).ratio_err, keys(2).ratio_err);
            tc.verifyEqual(gbd.arch.select.order(keys), [1 2]);
        end

        function testRatioKeyRoundsTheNoiseOnly(tc)
            % the key the order compares: noise in the last bits gone, 1e-6 kept
            e = 0.0013;
            tc.verifyEqual(gbd.arch.select.ratioKey(e + eps(e)), gbd.arch.select.ratioKey(e));
            tc.verifyNotEqual(gbd.arch.select.ratioKey(e + 1e-6), gbd.arch.select.ratioKey(e));
        end
    end
end

function k = key(mass, err, hunt)
% A design key with the fields the order reads.
k = struct('mass', mass, 'hunt', hunt, 'ratio_err', err);
end
