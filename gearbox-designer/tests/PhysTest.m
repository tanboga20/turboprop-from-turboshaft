classdef PhysTest < matlab.unittest.TestCase
    methods (Test)
        function testSpeedOfSound(tc)
            tc.verifyEqual(gbd.phys.isa(0), 340.294, 'AbsTol', 1e-3);
            tc.verifyEqual(gbd.phys.isa(6000), 316.428, 'AbsTol', 1e-3);
            tc.verifyEqual(gbd.phys.isa(11000), 295.069, 'AbsTol', 1e-3);
        end
        function testTemperatureDensity(tc)
            [~, T, rho] = gbd.phys.isa(0);
            tc.verifyEqual([T rho], [288.15 1.225], 'AbsTol', 1e-3);
            [~, T] = gbd.phys.isa(6000);
            tc.verifyEqual(T, 249.15, 'AbsTol', 1e-9);
        end
        function testOutOfRange(tc)
            tc.verifyError(@() gbd.phys.isa(12000), 'gbd:isa:range');
            tc.verifyError(@() gbd.phys.isa(-1), 'gbd:isa:range');
        end
        function testRpm2Rads(tc)
            tc.verifyEqual(gbd.phys.rpm2rads(60), 2*pi, 'AbsTol', 1e-12);
        end
    end
end
