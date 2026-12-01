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
        function testEmptyCellsResetTheirParameter(tc)
            % an empty cell of the library resets its parameter, so no value of an earlier
            % choice stays in force: an optional input is not given, one with a default
            % takes it again with the source 'varsayılan'
            reg = gbd.params.Registry();
            reg.set('T_lim_Nm', 9000);
            gbd.lib.applyEngine(reg, 'study_t700');           % its T_lim_Nm cell is empty
            tc.verifyTrue(isnan(reg.value('T_lim_Nm')));
            tc.verifyEqual(reg.source('T_lim_Nm'), '');
            T = gbd.lib.engines();
            tc.verifyTrue(isnan(T.T_lim_Nm(1)));
            tc.verifyTrue(isnan(T.m_dry_kg(1)));
            % an entry without K_transient and n_cruise_pct: their definition defaults
            T.K_transient(1) = NaN;
            T.n_cruise_pct(1) = NaN;
            reg.set('K_transient', 1.6);
            reg.set('n_cruise_pct', 90);
            gbd.lib.applyEngine(reg, 'study_t700', T);
            tc.verifyEqual(reg.value('K_transient'), 1.375);
            tc.verifyEqual(reg.source('K_transient'), 'varsayılan');
            tc.verifyEqual(reg.value('n_cruise_pct'), 100);
            tc.verifyEqual(reg.source('n_cruise_pct'), 'varsayılan');
            tc.verifyTrue(startsWith(reg.source('P_TO_kW'), "kütüphane: study_t700 ("));
        end

        function testDifferenceFromTheStudy(tc)
            % the T700 study's fixed assumptions hold for its own values only: an engine
            % other than study_t700, a value the library fills that differs from the
            % study's engine or propeller entry, or a propeller speed or thrust other than
            % the study's (its 1P moment and spans are those of 1700 rpm and 20 kN) leaves
            % the study
            S = studyRegistry().toStruct();
            tc.verifyFalse(gbd.lib.differsFromStudy(S));
            tc.verifyFalse(gbd.lib.differsFromStudy(gbd.lib.studyCase()));
            tc.verifyFalse(gbd.lib.differsFromStudy(struct()));      % no values known
            changes = {'engine_id', 'custom'; 'P_TO_kW', 1000; 'n_out_rpm', 21000; ...
                'T_lim_Nm', 450; 'K_transient', 1.5; 'n_cruise_pct', 95; 'D_prop_m', 2.5; ...
                'prop_mass_kg', 80; 'prop_Ip_kgm2', 20; 'prop_blades', 4; 'n_prop_rpm', 1650; ...
                'thrust_N', 15000};
            for j = 1:size(changes, 1)
                C = S;
                C.(changes{j, 1}) = changes{j, 2};
                tc.verifyTrue(gbd.lib.differsFromStudy(C), changes{j, 1});
            end
            C = S;
            C.n_prop_rpm = 1700;                                      % the study's own value
            tc.verifyFalse(gbd.lib.differsFromStudy(C));
            C.m_max_kg = 120;                                         % no assumption of the study
            C.MTOW_kg = 6000;
            tc.verifyFalse(gbd.lib.differsFromStudy(C));
            % the study's assumptions are those of its layout, M1: another architecture
            % leaves the study with the study's values too; none named leaves nothing
            tc.verifyFalse(gbd.lib.differsFromStudy(S, 'M1'));
            tc.verifyFalse(gbd.lib.differsFromStudy(S, ''));
            tc.verifyTrue(gbd.lib.differsFromStudy(S, 'M3'));
            tc.verifyTrue(gbd.lib.differsFromStudy(C, "M3"));
            C.engine_id = 'custom';
            tc.verifyTrue(gbd.lib.differsFromStudy(C, 'M1'));
        end

        function testStudyNotice(tc)
            % the notice the views show: none while the case keeps the study; the
            % dictionary text otherwise, and above the 8,618 kg of CS 23 the sentence on
            % its gyroscopic manoeuvre with the MTOW in the format of the language, after
            % that text or alone when every other input is the study's
            S = studyRegistry().toStruct();
            for lang = {'tr', 'en'}
                L = lang{1};
                T = gbd.ui.str(L);
                tc.verifyEqual(gbd.lib.studyNotice(S, 'M1', L), '', L);
                tc.verifyEqual(gbd.lib.studyNotice(struct(), '', L), '', L);
                C = S;
                C.MTOW_kg = 56000;                                    % the study's values else: the sentence alone
                tc.verifyEqual(gbd.lib.studyNotice(C, 'M1', L), sprintf(T.note_study_mtow, gbd.ui.fmt(56000, L)), L);
                tc.verifyEqual(gbd.lib.studyNotice(C, '', L), sprintf(T.note_study_mtow, gbd.ui.fmt(56000, L)), L);
                tc.verifyEqual(gbd.lib.studyNotice(S, 'M4', L), T.note_study_fixed, L);
                C.n_prop_rpm = 1104;
                tc.verifyEqual(gbd.lib.studyNotice(C, 'M1', L), ...
                    [T.note_study_fixed ' ' sprintf(T.note_study_mtow, gbd.ui.fmt(56000, L))], L);
                C.MTOW_kg = 8618;                                     % at the limit of CS 23: no sentence
                tc.verifyEqual(gbd.lib.studyNotice(C, 'M1', L), T.note_study_fixed, L);
                C.MTOW_kg = 8618.5;
                tc.verifySubstring(gbd.lib.studyNotice(C, 'M1', L), sprintf(T.note_study_mtow, gbd.ui.fmt(8618.5, L)), L);
            end
            C.MTOW_kg = 56000;
            tc.verifySubstring(gbd.lib.studyNotice(C, 'M1', 'tr'), 'MTOW = 56.000 kg bu sınırın üstünde.');
            tc.verifySubstring(gbd.lib.studyNotice(C, 'M1', 'en'), 'MTOW = 56,000 kg is above this limit.');
            tc.verifyError(@() gbd.lib.studyNotice(C, 'M1', 'de'), 'gbd:ui:lang');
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
        function testEmptyPropellerCellsResetTheirParameter(tc)
            % as for an engine: an empty cell leaves no value of an earlier choice in
            % force; the propeller inputs have no default, so it becomes unfilled
            T = gbd.lib.propellers(); T.Ip_kgm2(T.id == "study_pc12") = NaN;
            reg = studyRegistry(); gbd.lib.applyPropeller(reg, 'study_pc12', T);
            tc.verifyEmpty(reg.value('prop_Ip_kgm2')); tc.verifyEqual(reg.source('prop_Ip_kgm2'), '');
            tc.verifyTrue(startsWith(reg.source('D_prop_m'), 'kütüphane: study_pc12'));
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

        function testLabelsReadAndUnknownCodeIsExperimental(tc)
            % data/labels.csv holds one row for each of M0 to M4, every one experimental
            % until validated against a real example; a code without a row is
            % experimental too and raises no error
            root = fileparts(fileparts(mfilename('fullpath')));
            T = gbd.lib.readLibrary(fullfile(root, 'data', 'labels.csv'), {});
            tc.verifyEqual(T.Properties.VariableNames, {'arch', 'label', 'basis_tr', 'basis_en'});
            tc.verifyEqual(cellstr(T.arch)', {'M0', 'M1', 'M2', 'M3', 'M4'});
            tc.verifyTrue(all(T.label == "experimental"));
            for code = cellstr(T.arch)'
                L = gbd.arch.label(code{1});
                tc.verifyEqual(fieldnames(L)', {'label', 'basis_tr', 'basis_en'}, code{1});
                tc.verifyEqual(L.label, 'experimental', code{1});
                tc.verifyEqual(L.basis_tr, 'Henüz gerçek bir örnekle doğrulanmadı', code{1});
                tc.verifyEqual(L.basis_en, 'Not yet validated against a real example', code{1});
            end
            L = gbd.arch.label('S1');
            tc.verifyEqual(L.label, 'experimental');
            tc.verifyEqual(L.basis_tr, 'Etiket kaydı yok');
            tc.verifyEqual(L.basis_en, 'No label record');
            tc.verifyEqual(gbd.arch.label("M1"), gbd.arch.label('M1'));     % a string reads as char
            % the words shown for a label
            tc.verifyEqual(gbd.ui.str('arch_label_validated', 'tr'), 'doğrulanmış');
            tc.verifyEqual(gbd.ui.str('arch_label_validated', 'en'), 'validated');
            tc.verifyEqual(gbd.ui.str('arch_label_experimental', 'tr'), 'deneysel');
            tc.verifyEqual(gbd.ui.str('arch_label_experimental', 'en'), 'experimental');
        end
    end
end
