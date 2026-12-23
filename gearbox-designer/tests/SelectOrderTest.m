classdef SelectOrderTest < matlab.unittest.TestCase
%SELECTORDERTEST The order of designs by their keys (gbd.arch.select.order).
%   Two tooth sets with the same overall ratio give ratio errors that can differ in the
%   last bits of a double (the ratio is computed along different roundings); such a
%   difference is no difference in ratio and must not decide a tie of equally light
%   designs: the mass decides. A real difference in ratio still decides first.

    methods (Test)
        function testRoundingNoiseDoesNotDecideATie(tc)
            % two designs within the mass band, both hunting, with ratio errors one ulp
            % apart: the lighter comes first
            e = abs((112 / 31) * 3.58 / 12.9 - 1);
            keys = [key(10.0, e), key(9.9, e + eps(e))];
            tc.assertNotEqual(keys(1).ratio_err, keys(2).ratio_err);
            idx = gbd.arch.select.order(keys, 0.5);
            tc.verifyEqual(idx, [2 1]);
        end

        function testRatioKeyRoundsTheNoiseOnly(tc)
            % the key the order compares: noise in the last bits gone, 1e-6 kept
            e = 0.0013;
            tc.verifyEqual(gbd.arch.select.ratioKey(e + eps(e)), gbd.arch.select.ratioKey(e));
            tc.verifyNotEqual(gbd.arch.select.ratioKey(e + 1e-6), gbd.arch.select.ratioKey(e));
        end

        function testARealRatioDifferenceStillDecides(tc)
            % ratio errors 1e-6 apart (far above the rounding): the smaller error comes
            % first, the lighter design second (the Phase 1 rule)
            keys = [key(10.0, 1e-4), key(9.9, 1e-4 + 1e-6)];
            idx = gbd.arch.select.order(keys, 0.5);
            tc.verifyEqual(idx, [1 2]);
        end
    end
end

function k = key(mass, err)
% A design key with the fields the order reads.
k = struct('mass', mass, 'hunt', true, 'ratio_err', err);
end
