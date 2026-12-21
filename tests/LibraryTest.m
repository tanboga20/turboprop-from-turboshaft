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
            % data/labels.csv holds one row for each of M0 to M4, its label validated or
            % experimental with its basis in both languages (the validation writes them:
            % ValidationTest checks the rule); a code without a row is experimental too
            % and raises no error
            root = fileparts(fileparts(mfilename('fullpath')));
            T = gbd.lib.readLibrary(fullfile(root, 'data', 'labels.csv'), {});
            tc.verifyEqual(T.Properties.VariableNames, {'arch', 'label', 'basis_tr', 'basis_en'});
            tc.verifyEqual(cellstr(T.arch)', {'M0', 'M1', 'M2', 'M3', 'M4'});
            for code = cellstr(T.arch)'
                L = gbd.arch.label(code{1});
                tc.verifyEqual(fieldnames(L)', {'label', 'basis_tr', 'basis_en'}, code{1});
                tc.verifyTrue(any(strcmp(L.label, {'validated', 'experimental'})), code{1});
                tc.verifyEqual(L.label, char(T.label(T.arch == code{1})), code{1});
                tc.verifyNotEmpty(L.basis_tr, code{1});
                tc.verifyNotEmpty(L.basis_en, code{1});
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

        % ---- the examples (data/examples.csv, data/gearboxes.csv)
        function testExamplesFillEveryInputWithItsSource(tc)
            % an example fills every input of the three steps without a conflict; each
            % input comes from exactly one row of the example (its engine's, its
            % propeller's or its own in examples.csv) and carries that row's source
            defs = gbd.params.definitions();
            inputs = defs(~strcmp({defs.kind}, 'derived'));
            E = gbd.lib.engines();
            P = gbd.lib.propellers();
            X = gbd.lib.examples();
            engineColumns = {'P_TO_kW', 'P_MC_kW', 'n_out_rpm', 'T_lim_Nm', 'K_transient', 'n_cruise_pct', ...
                'T_corner_C'};
            propellerColumns = {'D_prop_m', 'D_m'; 'prop_mass_kg', 'mass_kg'; 'prop_Ip_kgm2', 'Ip_kgm2'; ...
                'prop_blades', 'blades'};
            for id = ["pt6a_1971" "t56_a1" "ct7_9" "study_t700"]
                reg = gbd.params.Registry(); gbd.lib.applyExample(reg, id);
                tc.verifyEmpty(reg.conflicts(), id);
                tc.verifyTrue(all(arrayfun(@(k) reg.stepComplete(k), 1:3)), id);
                for d = inputs                  % filled with a source, or optional and not given
                    v = reg.value(d.id);
                    tc.verifyTrue(~isempty(v) && (~isempty(reg.source(d.id)) || all(isnan(v))), [char(id) ' ' d.id]);
                end
                own = X(X.example == id & ~ismember(X.param, ["name_tr" "name_en" "propeller_id"]), :);
                tc.verifyTrue(all(ismember(own.param, {inputs.id})), char(id));
                e = E(E.id == string(own.typed{own.param == "engine_id"}), :);
                p = P(P.id == string(X.typed{X.example == id & X.param == "propeller_id"}), :);
                tc.assertEqual([height(e) height(p)], [1 1], char(id));
                fromEngine = engineColumns(cellfun(@(c) ~isnan(e.(c)), engineColumns));
                fromPropeller = propellerColumns(cellfun(@(c) ~isnan(p.(c)), propellerColumns(:, 2)), 1)';
                ids = [fromEngine, fromPropeller, cellstr(own.param)'];
                tc.verifyEqual(sort(ids), sort({inputs.id}), [char(id) ': every input from exactly one row']);
                for c = fromEngine
                    tc.verifyEqual(reg.source(c{1}), sprintf('kütüphane: %s (%s)', e.id, e.source), [char(id) ' ' c{1}]);
                end
                for c = fromPropeller
                    tc.verifyEqual(reg.source(c{1}), sprintf('kütüphane: %s (%s)', p.id, p.source), [char(id) ' ' c{1}]);
                end
                for k = 1:height(own)
                    param = char(own.param(k));
                    if ~(isnumeric(own.typed{k}) && all(isnan(own.typed{k})))
                        tc.verifyTrue(isequal(reg.value(param), own.typed{k}), [char(id) ' ' param]);
                        tc.verifyEqual(reg.source(param), sprintf('örnek: %s (%s)', id, own.source(k)), ...
                            [char(id) ' ' param]);
                    else                        % an optional input the example does not give
                        tc.verifyTrue(isnan(reg.value(param)), [char(id) ' ' param]);
                    end
                end
            end
            reg = applied("t56_a1");
            tc.verifyEqual(reg.value('T_lim_Nm'), 2322.0, 'AbsTol', 0.05);
            tc.verifyEqual(reg.value('stage1_tooth'), 'spur'); tc.verifyEqual(reg.value('prop_Ip_kgm2'), 203.4);
            reg = applied("ct7_9"); tc.verifyEqual(reg.value('K_transient'), 1.1763, 'AbsTol', 1e-4);
            tc.verifyEqual(reg.value('n_prop_max_rpm'), 1595.90, 'AbsTol', 0.01);
            reg = applied("pt6a_1971"); tc.verifyEqual(reg.value('n_prop_max_rpm'), 2265.47, 'AbsTol', 0.01);
        end

        function testStudyExampleEqualsStudyCase(tc)
            % the example study_t700 is the study: the values of gbd.lib.studyCase, the
            % engine and the propeller from the library; the values the study does not
            % give say that they are chosen
            reg = applied("study_t700");
            S = gbd.lib.studyCase();
            for id = reshape(fieldnames(S), 1, [])
                tc.verifyTrue(isequaln(reg.value(id{1}), S.(id{1})), id{1});
            end
            tc.verifyFalse(gbd.lib.differsFromStudy(reg.toStruct(), 'M1'));
            tc.verifyTrue(startsWith(reg.source('P_TO_kW'), 'kütüphane: study_t700 ('));
            tc.verifyTrue(startsWith(reg.source('D_prop_m'), 'kütüphane: study_pc12 ('));
            for id = {'engine_id', 'M_tip_max', 'V_cruise_kmh', 'h_cruise_m', 'MTOW_kg', 'prop_rotation', ...
                    'prop_config', 'objective'}
                tc.verifyEqual(reg.source(id{1}), 'örnek: study_t700 (seçilen değer (çalışma vermez))', id{1});
            end
        end

        function testSourcesNamePagesOrAssumptions(tc)
            % every value of an example has a source in both languages: a published one
            % names its page ("PDF s. N", in English "PDF p. N"), any other says it is an
            % assumption or a default; a value of the study names a document of the study
            % or says it is chosen. The library rows of the examples hold published values
            % only, and so does gearboxes.csv. One Turkish source has one English source,
            % and no English source holds a Turkish letter or Turkish page.
            X = gbd.lib.examples();
            X = X(~ismember(X.param, ["name_tr" "name_en"]), :);
            study = X.example == "study_t700";
            published = {'PDF s\. \d', 'PDF p\. \d'};
            assumed = {'PDF s\. \d|varsayım|varsayılan', 'PDF p\. \d|assumption|default'};
            chosen = {'turboprop-from-turboshaft|seçilen değer', 'turboprop-from-turboshaft|chosen value'};
            E = gbd.lib.engines();
            P = gbd.lib.propellers();
            G = gbd.lib.gearboxes();
            sets = {X(~study, :), assumed; X(study, :), chosen; E(E.id ~= "study_t700", :), published; ...
                P(P.id ~= "study_pc12", :), published; G, published};
            for j = 1:size(sets, 1)
                [T, rule] = sets{j, :};
                tc.assertNotEmpty(T, sprintf('set %d', j));
                for k = 1:height(T)
                    what = sprintf('set %d row %d: %s', j, k, T.source(k));
                    tc.verifyNotEmpty(regexp(T.source(k), rule{1}, 'once'), what);
                    tc.verifyNotEmpty(regexp(T.source_en(k), rule{2}, 'once'), [what ' | ' char(T.source_en(k))]);
                    tc.verifyEmpty(regexp(T.source_en(k), '[ığşçöüİĞŞÇÖÜ]|PDF s\.|Tablo|Şekil', 'once'), ...
                        [what ' | ' char(T.source_en(k))]);
                end
            end
            [u, ~, g] = unique(X.source);
            for m = 1:numel(u)
                tc.verifyNumElements(unique(X.source_en(g == m)), 1, u(m));
            end
        end

        function testGearboxesHoldOnlyTheNeededNumbers(tc)
            % the published gearboxes hold only the numbers a comparison needs (teeth,
            % ratios, planet and path counts, module, pressure angle, face width, helix
            % angle), each example its one architecture; the counts are whole, the teeth
            % of a planetary stage close (z_r = z_s + 2 z_p) and give its ratio 1 +
            % z_r/z_s, and the stage ratios give the overall ratio
            G = gbd.lib.gearboxes();
            tc.verifyEqual(G.Properties.VariableNames, ...
                {'example', 'arch', 'stage', 'quantity', 'value', 'unit', 'source', 'source_en'});
            needed = ["ratio" "ratio_total" "planets" "paths" "z_s" "z_p" "z_r" "module" "pressure_angle" ...
                "face_width" "helix_angle"];
            tc.verifyTrue(all(ismember(G.quantity, needed)), strjoin(G.quantity(~ismember(G.quantity, needed)), ', '));
            arch = struct('pt6a_1971', "M2", 't56_a1', "M1", 'ct7_9', "M3", 'pt6_ts1', "M4");
            tc.verifyEqual(sort(unique(G.example))', sort(string(fieldnames(arch))'));
            for id = reshape(fieldnames(arch), 1, [])
                tc.verifyTrue(all(G.arch(G.example == id{1}) == arch.(id{1})), id{1});
            end
            whole = ismember(G.quantity, ["planets" "paths" "z_s" "z_p" "z_r"]);
            tc.verifyEqual(G.value(whole), round(G.value(whole)));
            tc.verifyTrue(all(isnan(G.stage) == ismember(G.quantity, ["ratio_total" "paths"])));
            for id = reshape(fieldnames(arch), 1, [])
                R = G(G.example == id{1}, :);
                [~, unq] = unique(R.quantity + "|" + string(R.stage));
                tc.verifyNumElements(unq, height(R), [id{1} ': a quantity once per stage']);
                q = @(name, s) R.value(R.quantity == name & R.stage == s);
                stages = unique(R.stage(~isnan(R.stage)))';
                for s = stages
                    if ~isempty(q("z_s", s))
                        tc.verifyEqual(q("z_r", s), q("z_s", s) + 2 * q("z_p", s), sprintf('%s %d', id{1}, s));
                        tc.verifyEqual(q("ratio", s), 1 + q("z_r", s) / q("z_s", s), 'RelTol', 1e-9, ...
                            sprintf('%s %d', id{1}, s));
                    end
                end
                total = R.value(R.quantity == "ratio_total");
                ratios = arrayfun(@(s) q("ratio", s), stages, 'UniformOutput', false);
                if ~isempty(total) && ~isempty(stages) && ~any(cellfun(@isempty, ratios))
                    tc.verifyEqual(prod([ratios{:}]), total, 'RelTol', 1e-9, id{1});
                end
            end
            % the published numbers
            v = @(id, s, name) G.value(G.example == id & G.stage == s & G.quantity == name);
            tc.verifyEqual([v("pt6a_1971", 1, "z_s") v("pt6a_1971", 1, "z_p") v("pt6a_1971", 1, "z_r")], [27 45 117]);
            tc.verifyEqual([v("pt6a_1971", 2, "z_s") v("pt6a_1971", 2, "z_p") v("pt6a_1971", 2, "z_r")], [46 19 84]);
            tc.verifyEqual([v("pt6a_1971", 1, "planets") v("pt6a_1971", 2, "planets")], [3 5]);
            tc.verifyEqual([v("pt6a_1971", 1, "module") v("pt6a_1971", 2, "module")], [25.4 / 19.2, 2.54], 'RelTol', 1e-9);
            tc.verifyEqual([v("pt6a_1971", 1, "face_width") v("pt6a_1971", 2, "face_width")], [1.170 0.890] * 25.4, ...
                'RelTol', 1e-9);
            tc.verifyEqual([v("pt6a_1971", 1, "pressure_angle") v("pt6a_1971", 2, "pressure_angle")], [22.5 25]);
            tc.verifyEqual(G.value(G.example == "pt6a_1971" & G.quantity == "ratio_total"), 15.0725, 'AbsTol', 1e-4);
            tc.verifyEqual([v("t56_a1", 1, "ratio") v("t56_a1", 2, "ratio") v("t56_a1", 2, "planets")], [3.125 4 5]);
            tc.verifyEqual(v("t56_a1", 1, "helix_angle"), 0);
            tc.verifyEqual(G.value(G.example == "ct7_9" & G.quantity == "paths"), 2);
            tc.verifyEqual(G.value(G.example == "ct7_9" & G.quantity == "ratio_total"), 1 / 0.06291, 'RelTol', 1e-9);
            tc.verifyEmpty(G.value(G.example == "ct7_9" & G.quantity == "ratio" & ~isnan(G.stage)));   % not published
            tc.verifyEqual([v("pt6_ts1", 1, "z_s") v("pt6_ts1", 1, "z_p") v("pt6_ts1", 1, "z_r")], [17 28 73]);
            tc.verifyEqual([v("pt6_ts1", 1, "planets") v("pt6_ts1", 1, "module") v("pt6_ts1", 1, "pressure_angle") ...
                v("pt6_ts1", 1, "face_width")], [3, 25.4 / 12, 25, 1.170 * 25.4], 'RelTol', 1e-9);
        end

        function testExamplesReadIndependentOfLocale(tc)
            % the values of examples.csv are read as written, '2.362' and '3 4 5' with a
            % decimal point and spaces whatever the locale of Windows, and take the type
            % of their input's definition: a number, a row of numbers, a choice (text)
            X = gbd.lib.examples();
            row = X(X.example == "t56_a1" & X.param == "D_prop_m", :);
            tc.verifyEqual(row.value, "4.035");
            tc.verifyEqual(row.typed{1}, 4.035);
            row = X(X.example == "pt6a_1971" & X.param == "planet_counts", :);
            tc.verifyEqual(row.value, "3 4 5");
            tc.verifyEqual(row.typed{1}, [3 4 5]);
            row = X(X.example == "pt6a_1971" & X.param == "M_tip_static_max", :);
            tc.verifyEqual(row.value, "NaN");
            tc.verifyTrue(isnan(row.typed{1}));
            row = X(X.example == "t56_a1" & X.param == "stage1_tooth", :);
            tc.verifyEqual(row.typed{1}, 'spur');
            P = gbd.lib.propellers();
            tc.verifyEqual(P.D_m(P.id == "hc_d4n3_d9290"), 2.362);
            reg = applied("pt6a_1971");
            tc.verifyEqual(reg.value('D_prop_m'), 2.362);
            tc.verifyEqual(reg.value('planet_counts'), [3 4 5]);
        end

        function testChangedLibraryFileIsReadAgain(tc)
            % a table is kept while its file is unchanged; a change is seen at once, one of
            % the same length too, and the number columns asked for are part of the question
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            file = fullfile(folder, 'x.csv');
            writelines(["id;v"; "a;1.5"], file);
            T = gbd.lib.readLibrary(file, {'v'});
            tc.verifyEqual(T.v, 1.5);
            tc.verifyEqual(gbd.lib.readLibrary(file, {'v'}), T);
            tc.verifyEqual(gbd.lib.readLibrary(file, {}).v, "1.5");
            pause(0.05);                                % the file system's clock moves on
            writelines(["id;v"; "a;2.5"], file);
            tc.verifyEqual(gbd.lib.readLibrary(file, {'v'}).v, 2.5);
            delete(file);
            tc.verifyError(@() gbd.lib.readLibrary(file, {'v'}), ?MException);
        end

        function testExampleThenEditKeepsSources(tc)
            % a value the user changes after an example takes the user's source; the
            % others keep theirs
            reg = applied("ct7_9"); reg.set('n_prop_rpm', 1300);
            tc.verifyEqual(reg.source('n_prop_rpm'), 'kullanıcı');
            tc.verifyTrue(startsWith(reg.source('D_prop_m'), 'kütüphane: hc_e5b5_e12902'));
            tc.verifyTrue(startsWith(reg.source('axis_layout'), 'örnek: ct7_9 ('));
        end

        function testSecondExampleLeavesNoValueOfTheFirst(tc)
            % a second example writes every input again: nothing of the first stays
            reg = applied("t56_a1"); gbd.lib.applyExample(reg, "pt6a_1971");
            tc.verifyTrue(isnan(reg.value('T_lim_Nm'))); tc.verifyEqual(reg.value('stage1_tooth'), 'helical');
            tc.verifyEqual(reg.value('prop_Ip_kgm2'), 9.48);
            tc.verifyEqual(reg.value('D_prop_m'), 2.362);
            tc.verifyEqual(reg.value('axis_layout'), 'coaxial');
            S = reg.toStruct();
            T = applied("pt6a_1971");
            for id = reshape(fieldnames(S), 1, [])
                tc.verifyTrue(isequaln(S.(id{1}), T.value(id{1})), id{1});
                tc.verifyEqual(reg.source(id{1}), T.source(id{1}), id{1});
            end
        end

        function testStageCaseIsNoExample(tc)
            % the examples of the list are those with a name; the stage-level case
            % pt6_ts1 has none, so it is not applied (gbd.validate.run reads its rows);
            % an id without rows is unknown
            X = gbd.lib.examples();
            tc.verifyEqual(X.example(X.param == "name_tr")', ["study_t700" "pt6a_1971" "t56_a1" "ct7_9"]);
            tc.verifyEqual(X.example(X.param == "name_en")', ["study_t700" "pt6a_1971" "t56_a1" "ct7_9"]);
            tc.verifyEqual(sort(X.param(X.example == "pt6_ts1"))', ["P_MC_kW" "P_TO_kW" "n_out_rpm" "n_prop_rpm"]);
            reg = gbd.params.Registry();
            tc.verifyError(@() gbd.lib.applyExample(reg, "pt6_ts1"), 'gbd:lib:example');
            tc.verifyError(@() gbd.lib.applyExample(reg, 'nope'), 'gbd:lib:unknown');
            tc.verifyEqual(reg.revision(), 0);                  % nothing written
        end

        function testNoUncrewedAircraftAnywhere(tc)
            % the app designs a gearbox for a turboprop engine, for no aircraft in
            % particular: no row of the data files names an uncrewed aircraft, and the
            % parameter model has no aircraft type
            root = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'data');
            files = [dir(fullfile(root, '*.csv')); dir(fullfile(root, 'strings', '*.csv'))];
            tc.assertNotEmpty(files);
            for f = reshape(files, 1, [])
                lines = readlines(fullfile(f.folder, f.name), 'Encoding', 'UTF-8');
                hit = ~cellfun(@isempty, regexp(cellstr(lines), ...
                    '(?i)\<uav\>|\<uncrewed\>|\<aircraft_type\>|İHA|insansız|İnsansız', 'once'));
                tc.verifyFalse(any(hit), sprintf('%s: %s', f.name, strjoin(lines(hit), ' | ')));
            end
            defs = gbd.params.definitions();
            tc.verifyFalse(any(strcmp({defs.id}, 'aircraft_type')));
        end
    end
end

function reg = applied(id)
% A new registry with the example id applied (gbd.lib.applyExample).
reg = gbd.params.Registry();
gbd.lib.applyExample(reg, id);
end
