classdef LibraryTest < matlab.unittest.TestCase
    methods (Test)
        function testEngineApplied(tc)
            reg = gbd.params.Registry();
            gbd.lib.applyEngine(reg, 'study_t700');
            tc.verifyEqual(reg.value('n_out_rpm'), 22000);
            tc.verifyEqual(reg.value('P_TO_kW'), 895);
            tc.verifyEqual(reg.value('P_MC_kW'), 895);
            tc.verifyTrue(contains(reg.source('P_TO_kW'), 'study_t700'));
            tc.verifyTrue(startsWith(reg.source('n_out_rpm'), "kütüphane: study_t700 ("));
            tc.verifyEqual(reg.value('K_transient'), 1.375);
            tc.verifyEqual(reg.value('n_cruise_pct'), 100);
        end
        function testEmptyCellsNotWritten(tc)
            reg = gbd.params.Registry();
            reg.set('T_lim_Nm', 9000);
            gbd.lib.applyEngine(reg, 'study_t700');
            tc.verifyEqual(reg.value('T_lim_Nm'), 9000);
            tc.verifyEqual(reg.source('T_lim_Nm'), 'kullanıcı');
            T = gbd.lib.engines();
            tc.verifyTrue(isnan(T.T_lim_Nm(1)));
            tc.verifyTrue(isnan(T.m_dry_kg(1)));
        end
        function testPropellerApplied(tc)
            reg = gbd.params.Registry();
            gbd.lib.applyPropeller(reg, 'study_pc12');
            tc.verifyEqual(reg.value('D_prop_m'), 2.67);
            tc.verifyEqual(reg.value('prop_mass_kg'), 76.4);
            tc.verifyEqual(reg.value('prop_Ip_kgm2'), 15);
            tc.verifyEqual(reg.value('prop_blades'), 5);
            tc.verifyTrue(contains(reg.source('D_prop_m'), 'study_pc12'));
        end
        function testDecimalDotIndependentOfLocale(tc)
            tc.verifyEqual(gbd.lib.propellers().D_m(1), 2.67);
            tc.verifyEqual(gbd.lib.engines().K_transient(1), 1.375);
        end
        function testTurkishTextReadsAsUtf8(tc)
            T = gbd.lib.engines();
            tc.verifyTrue(isstring(T.name_tr));
            c = char(T.name_tr(1));
            tc.verifyEqual(double(c(4)), 231);   % U+00E7, c with cedilla
        end
        function testUnknownId(tc)
            reg = gbd.params.Registry();
            tc.verifyError(@() gbd.lib.applyEngine(reg, 'nope'), 'gbd:lib:unknown');
            tc.verifyError(@() gbd.lib.applyPropeller(reg, 'nope'), 'gbd:lib:unknown');
            try
                gbd.lib.applyEngine(reg, 'nope');
            catch e
                tc.verifyTrue(contains(e.message, 'nope'));
            end
        end
    end
end
