classdef GuideTest < matlab.unittest.TestCase
%GUIDETEST The guide of each calculation trace step: purpose, method, numbers, meaning, next step, assumptions.
%   The class setup runs the study (gbd.run(gbd.lib.studyCase()), a forced M1 run), the
%   coaxial case of M4 (archCase('M4', 9000, 1500)) and the study as an automatic run
%   over two stand-in architectures, for the entry arch.select. The tests check that
%   every entry of the two traces has the six parts of its guide in both languages, its
%   numbers those of the entry and its next step a later one (verifyGuide), and every
%   relation of its part 'design' (none left out as not computing its row); the
%   substituted tangential force of the study's first stage; the limit K_Hβ,lim of the
%   face load factor of each mesh; the assumptions each step states, the sentences they
%   supersede gone from the notes; the guide shown above the tables with its symbols
%   typeset; and the source and texts of the gear steel grade.

    properties
        Study   % gbd.run(gbd.lib.studyCase()): the study, a forced M1 run
        Coax    % gbd.run(archCase('M4', 9000, 1500)): the coaxial case, a forced M4 run
        Auto    % the study as an automatic run over two stand-in architectures
    end

    methods (TestClassSetup)
        function runTheCases(tc)
            tc.Study = gbd.run(gbd.lib.studyCase());
            tc.Coax = gbd.run(archCase('M4', 9000, 1500));
            S = gbd.lib.studyCase();
            S.architecture = 'auto';
            tc.Auto = gbd.run(S, 'Catalog', stubCatalog(struct('code', {'S1', 'S2'}, 'mass', {52, 50})));
        end
    end

    methods (Test)
        function testEveryEntryHasTheSixParts(tc)
            % every entry of the study's trace and of the coaxial trace: the six parts in
            % both languages, none empty, the numbers of the part 'design' those of the
            % entry, the next step a later entry (or the last step), no raw id
            shared = {'derived.torque', 'derived.ratio', 'derived.tip', 'arch.screen'};
            cases = {tc.Study, [shared, {'teeth.rules', 'stage1', 'stage2', 'layout.shafts', ...
                'layout.bearings', 'layout.critical', 'mass', 'select'}]
                tc.Coax, [shared, {'teeth.rules', 'stage1', 'layout.shafts', 'layout.bearings', ...
                'layout.critical', 'mass', 'select'}]};
            for j = 1:size(cases, 1)
                [res, ids] = cases{j, :};
                tc.assertTrue(res.ok, res.message_en);
                tc.verifyEqual({res.trace.id}, ids);
                verifyGuide(tc, res.trace);
                verifyTraceTexts(tc, res.trace);
            end
        end

        function testEveryRelationIsShown(tc)
            % the relations of the part 'design' of each entry, by the symbol each one
            % finds: a relation whose numbers do not give its row's value is left out
            % (gbd.trace.guideCalc), so one written wrong shows here as missing
            cases = {tc.Study, {
                'derived.torque', ['ω_out | ω_prop | T_TO | T_design | P_design | T_prop,design | T_tr | ' ...
                    'T_prop,tr']
                'derived.ratio', ['i_target | i_low | i_high']
                'derived.tip', ['M_tip | M_tip,0 | n_prop,max | i_min']
                'arch.screen', ['n_pass']
                'teeth.rules', ['i_low | i_high | n_gap']
                'stage1', ['d_1 | d_2 | a_1 | b_1 | v_1 | F_t1 | F_r1 | F_a1 | σ_H | S_H | ' ...
                    'K_Hβ,lim | h | N_F | K_Fβ | σ_F,1 | σ_F,2 | S_F,1 | S_F,2 | S_H,st | ' ...
                    'S_F,1,st | S_F,2,st']
                'stage2', ['T_s | n_s | d_s | d_p | d_r | b_2 | g_post | n_c | n_p,rel | v_sp | ' ...
                    'F_t2 | σ_H,sp | S_H,sp | K_Hβ,lim,sp | h | N_F | K_Fβ,sp | σ_F,1,sp | ' ...
                    'σ_F,2,sp | S_F,1,sp | S_F,2,sp | σ_H,pr | S_H,pr | K_Hβ,lim,pr | ' ...
                    'K_Fβ,pr | σ_F,1,pr | σ_F,2,pr | S_F,1,pr | S_F,2,pr | S_H,sp,st | ' ...
                    'S_F,1,sp,st | S_F,2,sp,st | S_H,pr,st | S_F,1,pr,st | S_F,2,pr,st']
                'layout.shafts', ['L_1 | M_in | M_mid | M_alt,prop | M_lim,prop | W_b,in | A_in | σ_a,in | ' ...
                    'σ_m,in | k_b,in | S_e,in | n_f,in | σ_lim,in | n_y,in | n_u,in | ' ...
                    'W_b,mid | A_mid | σ_a,mid | σ_m,mid | k_b,mid | S_e,mid | n_f,mid | ' ...
                    'σ_lim,mid | n_y,mid | n_u,mid | W_b,prop | A_prop | σ_a,prop | ' ...
                    'σ_m,prop | k_b,prop | S_e,prop | n_f,prop | σ_lim,prop | n_y,prop | ' ...
                    'n_u,prop']
                'layout.bearings', ['D_or | D_w | D_pw | Z_w | L_w | d_pin | C | C_0 | F_gear | r_c | ω_c | ' ...
                    'F_c | P_100 | L_10,100 | P_1 | L_1 | P_2 | L_2 | P_3 | L_3 | L_10,mis | ' ...
                    's_0 | DN_planet | P_eq,in,roller | C_req,in,roller | C_0,req,in,roller | ' ...
                    'P_eq,in,QJ | C_req,in,QJ | P_eq,mid,roller | C_req,mid,roller | ' ...
                    'C_0,req,mid,roller | P_eq,mid,QJ | C_req,mid,QJ | P_eq,prop,QJ | ' ...
                    'C_req,prop,QJ | P_eq,prop,outer | C_req,prop,outer | ' ...
                    'C_0,req,prop,outer | P_eq,prop,inner | C_req,prop,inner | ' ...
                    'C_0,req,prop,inner | DN_in | DN_mid | DN_prop']
                'layout.critical', ['L_1 | I_in | ω_d,in | μ_in | ω_s,in | ω_crit,in | n_crit,in | n_lim,in | ' ...
                    'I_mid | ω_d,mid | μ_mid | ω_s,mid | ω_crit,mid | n_crit,mid | ' ...
                    'n_lim,mid | I_prop | ω_crit,prop | n_crit,prop | n_lim,prop']
                'mass', ['m_pinion | m_gear | m_sun | m_planets | D_h | m_ring | t_c | m_carrier | ' ...
                    'L_g | m_housing | m_misc | m_total']
                'select', ['z_r | u_1 | i_2 | i | Δi/i | n_keep | m_band']}
                tc.Coax, {
                'derived.torque', ['ω_out | ω_prop | T_TO | T_design | P_design | T_prop,design | T_tr | ' ...
                    'T_prop,tr']
                'derived.ratio', ['i_target | i_low | i_high']
                'derived.tip', ['M_tip | M_tip,0 | n_prop,max | i_min']
                'arch.screen', ['n_pass']
                'teeth.rules', ['i_low | i_high | n_gap']
                'stage1', ['T_s | n_s | d_s | d_p | d_r | b_1 | g_post | n_c | n_p,rel | v_sp | ' ...
                    'F_t1 | σ_H,sp | S_H,sp | K_Hβ,lim,sp | h | N_F | K_Fβ,sp | σ_F,1,sp | ' ...
                    'σ_F,2,sp | S_F,1,sp | S_F,2,sp | σ_H,pr | S_H,pr | K_Hβ,lim,pr | ' ...
                    'K_Fβ,pr | σ_F,1,pr | σ_F,2,pr | S_F,1,pr | S_F,2,pr | S_H,sp,st | ' ...
                    'S_F,1,sp,st | S_F,2,sp,st | S_H,pr,st | S_F,1,pr,st | S_F,2,pr,st']
                'layout.shafts', ['M_alt,prop | M_lim,prop | W_b,in | A_in | σ_a,in | σ_m,in | k_b,in | ' ...
                    'S_e,in | n_f,in | σ_lim,in | n_y,in | n_u,in | W_b,prop | A_prop | ' ...
                    'σ_a,prop | σ_m,prop | k_b,prop | S_e,prop | n_f,prop | σ_lim,prop | ' ...
                    'n_y,prop | n_u,prop']
                'layout.bearings', ['D_or | D_w | D_pw | Z_w | L_w | d_pin | C | C_0 | F_gear | r_c | ω_c | ' ...
                    'F_c | P_100 | L_10,100 | P_1 | L_1 | P_2 | L_2 | P_3 | L_3 | L_10,mis | ' ...
                    's_0 | DN_planet | P_eq,prop,QJ | C_req,prop,QJ | P_eq,prop,outer | ' ...
                    'C_req,prop,outer | C_0,req,prop,outer | P_eq,prop,inner | ' ...
                    'C_req,prop,inner | C_0,req,prop,inner | DN_prop']
                'layout.critical', ['L_in | I_in | ω_d,in | μ_in | ω_s,in | ω_crit,in | n_crit,in | ' ...
                    'n_lim,in | I_prop | ω_crit,prop | n_crit,prop | n_lim,prop']
                'mass', ['m_sun | m_planets | D_h | m_ring | t_c | m_carrier | D_z | L_g | ' ...
                    'm_housing | m_misc | m_total']
                'select', ['z_r | i | Δi/i | n_keep | m_band']}};
            for j = 1:size(cases, 1)
                [res, pinned] = cases{j, :};
                for k = 1:size(pinned, 1)
                    e = entryOf(res.trace, pinned{k, 1});
                    for lang = {'tr', 'en'}
                        leads = {};
                        for item = e.(['guide_' lang{1}]).design
                            lines = strsplit(item{1}, newline);
                            leads = [leads, cellfun(@(s) extractBefore(s, ' = '), lines(2:end), ...
                                'UniformOutput', false)]; %#ok<AGROW>
                        end
                        tc.verifyEqual(strjoin(leads, ' | '), pinned{k, 2}, [pinned{k, 1} ' ' lang{1}]);
                    end
                end
            end
        end

        function testArchitectureSelectionIsTheLastStep(tc)
            % arch.select of an automatic run has its guide, and its next step says that
            % it is the last step of the run
            e = entryOf(tc.Auto.trace, 'arch.select');
            verifyGuide(tc, e);
            tc.verifySubstring(strjoin(e.guide_tr.next, ' '), 'son adımıdır');
            tc.verifySubstring(strjoin(e.guide_en.next, ' '), 'last step of the run');
            tc.verifyTrue(any(contains(e.guide_en.design, 'S2: m_total = 50 kg')));
        end

        function testStudyFirstStageTangentialForce(tc)
            % the substituted tangential force of the study's first stage, in both languages
            e = entryOf(tc.Study.trace, 'stage1');
            tc.verifyTrue(any(contains(e.guide_tr.design, ...
                [newline 'F_t1 = 2000·T_design/d_1 = 2000·388,48/64,187 = 12.105 N' newline])), ...
                strjoin(e.guide_tr.design, newline));
            tc.verifyTrue(any(contains(e.guide_en.design, ...
                [newline 'F_t1 = 2000·T_design/d_1 = 2000·388.48/64.187 = 12,105 N' newline])), ...
                strjoin(e.guide_en.design, newline));
        end

        function testFaceLoadFactorLimitOfEachMesh(tc)
            % K_Hβ,lim = K_Hβ (S_H/S_H,min)^2, the K_Hβ at which S_H would equal S_H,min,
            % an output row of each mesh: the study's 1.222 (first stage), 1.192 (sun-planet)
            % and 2.440 (planet-ring)
            s1 = entryOf(tc.Study.trace, 'stage1');
            s2 = entryOf(tc.Study.trace, 'stage2');
            x = @(e, name) valueOf(e.outputs, name);
            tc.verifyEqual(x(s1, 'K_Hβ,lim'), 1.15 * (x(s1, 'S_H') / 1.2)^2, 'RelTol', 1e-15);
            tc.verifyEqual(x(s2, 'K_Hβ,lim,sp'), 1.15 * (x(s2, 'S_H,sp') / 1.2)^2, 'RelTol', 1e-15);
            tc.verifyEqual(x(s2, 'K_Hβ,lim,pr'), 1.15 * (x(s2, 'S_H,pr') / 1.2)^2, 'RelTol', 1e-15);
            tc.verifyEqual([x(s1, 'K_Hβ,lim'), x(s2, 'K_Hβ,lim,sp'), x(s2, 'K_Hβ,lim,pr')], ...
                [1.222 1.192 2.440], 'AbsTol', 5e-4);
            m4 = entryOf(tc.Coax.trace, 'stage1');
            tc.verifyEqual(x(m4, 'K_Hβ,lim,sp'), 1.15 * (x(m4, 'S_H,sp') / 1.2)^2, 'RelTol', 1e-15);
            tc.verifyEqual(x(m4, 'K_Hβ,lim,pr'), 1.15 * (x(m4, 'S_H,pr') / 1.2)^2, 'RelTol', 1e-15);
            % each row follows its mesh's contact safety, and the units are those of a factor
            tc.verifyEqual(find(strcmp(s1.outputs.name, 'K_Hβ,lim')), find(strcmp(s1.outputs.name, 'S_H')) + 1);
            tc.verifyEqual(s1.outputs.unit{strcmp(s1.outputs.name, 'K_Hβ,lim')}, '–');
        end

        function testAssumptionsEachStepStates(tc)
            % the fixed assumptions of each step, in its guide in both languages
            gear = struct('tr', {{'ISO 1328-1', '4. hassasiyet sınıfında', 'tasarlanmış diş başı rahatlatmasıyla', ...
                'rezonans oranı', 'K_Hβ,lim', 'K_A = 1,25 tasarım torku T_design''a uygulanır', ...
                'görev profili dışındaki yükler', '10¹⁰ çevrimde', 'Z_L·Z_v·Z_R = Z_LvR = 0,95 toplu bir kabuldür', ...
                'seçilen tasarım bu değere duyarlıdır', 'DIN 3990-3 yöntem C', 'ISO 53 A temel kremayeri', ...
                'h_aP = 1·m_n, h_fP = 1,25·m_n, ρ_fP = 0,38·m_n', 'x = 0', 'taşlama çentiği yok', 'MQ sınıfı', ...
                '10³ çevrime kadar', 'LD-01 olayı', 'Yenme (scuffing), mikro çukurlaşma ve yanak kırılması', ...
                '74–94 m/s', 'yağlama denetimi değildir', 'Torklar kayıpsızdır'}}, ...
                'en', {{'ISO 1328-1', 'accuracy grade 4', 'designed tip relief', 'resonance ratio', 'K_Hβ,lim', ...
                'K_A = 1.25 is applied to the design torque T_design', 'loads outside the mission', '10¹⁰ cycles', ...
                'Z_L·Z_v·Z_R = Z_LvR = 0.95 is one lumped assumption', 'the selected design is sensitive to it', ...
                'DIN 3990-3 method C', 'ISO 53 A basic rack', 'h_aP = 1·m_n, h_fP = 1.25·m_n, ρ_fP = 0.38·m_n', ...
                'x = 0', 'no grinding notch', 'grade MQ', 'holds up to 10³ cycles', 'LD-01 event', ...
                'Scuffing, micropitting and flank fracture are not rated', '74–94 m/s', 'no lubrication check', ...
                'lossless'}});
            parallel = struct('tr', {{'doğrulanmış bir temas izi ya da bombe ile helis (diş yönü) düzeltmesi', ...
                'f_ZCa = 1', '3B yük dağılımı hesabıyla', 'ISO 6336-2:2019 Tablo 3, ilk satır'}}, ...
                'en', {{'a verified contact pattern, or crowning with a helix (lead) correction', 'f_ZCa = 1', ...
                '3-D load distribution analysis', 'ISO 6336-2:2019, Table 3, first row'}});
            planetary = struct('tr', {{'güneşin burulmasına göre tasarlanmış bir helis (diş yönü) düzeltmesi', ...
                'ideale yakın bir temas izi', 'birkaç µm''lik pim eğikliği', 'planet kademesinin rezonans oranı denetlenmez', ...
                'yüzer bir güneş ve esnek bir çember jantı', 'en az 3,5 modüllük bir jantla', ...
                'iç kavramada planetin Z_B''si 1 alınır', 'tam diş başı yüksekliğiyle', ...
                'aktif profil başlangıcı denetlenmez', '0,1·m_n'}}, ...
                'en', {{'a helix (lead) correction designed for the torsion of the sun', 'a near-ideal contact pattern', ...
                'a pin tilt of a few µm', 'the resonance ratio of the planetary stage is not checked', ...
                'requires a floating sun and a flexible ring rim', 'a rim of at least 3.5 modules', ...
                'the planet takes Z_B = 1 in the internal mesh', 'a full addendum', ...
                'start of active profile is not checked', '0.1·m_n'}});
            steps = {
                'stage1', [gear.tr, parallel.tr], [gear.en, parallel.en]
                'stage2', [gear.tr, planetary.tr, {'15–16 dişli planetler alttan kesiktir'}], ...
                          [gear.en, planetary.en, {'planets of 15–16 teeth are undercut'}]
                'layout.bearings', {'ISO 281 temel anma ömrüdür', 'işletme boşluğu yoktur', 'makaralar eğilmez', ...
                    'ISO 281 Tablo 7''nin üst değerine yakındır', '2,5·D_w', 'yuvarlanma yoludur', ...
                    'tek bir rulmanın ömrüdür', 'a_ISO = 1', '100 °C', 'tasarım torku T_design''ı çarpar', ...
                    'her motora aynen uygulanır', 'yalnız gereken yük sayılarıyla', 'DN_max = 2.000.000 mm·rpm'}, ...
                    {'basic rating life of ISO 281', 'no operating clearance and no tilt', 'top of ISO 281 Table 7', ...
                    '2.5·D_w', 'are the raceways', 'the life of one bearing', 'a_ISO = 1', '100 °C', ...
                    'multiplies the design torque T_design', 'applied to every engine', 'required ratings only', ...
                    'DN_max = 2,000,000 mm·rpm'}
                'layout.shafts', {'Goodman doğrusu ve Marin katsayılarıyla', 'DIN 743', 'tutucudur', ...
                    'yalnız dayanıma göre', 'rijitlik', 'yörünge dönmesi (whirl)', 'Tork sabittir', ...
                    'Tek bir çentik katsayısı', 'Mesnetler rijittir', 'T700 çalışmasınındır', 'AMC 23.371', ...
                    '2·I_p·ω·Ω'}, ...
                    {'Goodman line with Marin factors', 'DIN 743', 'conservative', 'strength alone', 'stiffness', ...
                    'whirl', 'The torque is constant', 'One notch factor', 'The supports are rigid', 'T700 study', ...
                    'AMC 23.371', '2·I_p·ω·Ω'}
                'layout.critical', {'nokta kütlenin öteleme modudur', 'rijit yataklarda', ...
                    'Esnek yataklarda ileri kritik hız daha düşüktür', 'çapsal atalet momenti dışarıda bırakılır', ...
                    'yörünge dönmesi (whirl)', 'DYN-05', 'DYN-02'}, ...
                    {'translational mode of a point mass on rigid bearings', 'the forward critical speed is lower', ...
                    'diametral moment of inertia of the propeller is left out', 'whirl', 'DYN-05', 'DYN-02'}};
            for j = 1:size(steps, 1)
                e = entryOf(tc.Study.trace, steps{j, 1});
                for lang = {'tr', 2; 'en', 3}'
                    txt = strjoin(e.(['guide_' lang{1}]).assumptions, ' ');
                    for s = steps{j, lang{2}}
                        tc.verifySubstring(txt, s{1}, [steps{j, 1} ' ' lang{1}]);
                    end
                end
            end
            m4 = entryOf(tc.Coax.trace, 'stage1');
            for s = [gear.tr, planetary.tr]
                tc.verifySubstring(strjoin(m4.guide_tr.assumptions, ' '), s{1});
            end
            for s = [gear.en, planetary.en]
                tc.verifySubstring(strjoin(m4.guide_en.assumptions, ' '), s{1});
            end
        end

        function testSupersededSentencesAreGone(tc)
            % the planets that align themselves and the forward whirl bound give way to
            % the statements of K_Hβ and of the critical speed model: no note and no guide
            % says them any more; the notes keep no assumption the guide states
            for res = {tc.Study, tc.Coax}
                for e = reshape(res{1}.trace, 1, [])
                    texts = [{e.note_tr, e.note_en}, struct2cell(e.guide_tr)', struct2cell(e.guide_en)'];
                    txt = strjoin(cellfun(@(c) strjoin(cellstr(c), ' '), texts, 'UniformOutput', false), ' ');
                    for s = {'kendiliğinden hizalanan', 'align themselves', 'kendini hizalayan', ...
                            'ileri senkron whirl', 'forward synchronous whirl', 'yalnız ileri whirl'}
                        tc.verifyFalse(contains(txt, s{1}), [e.id ': ' s{1}]);
                    end
                    for note = {e.note_tr, e.note_en}
                        tc.verifyFalse(contains(note{1}, {'derecelendirilmez', 'are not rated'}), e.id);
                    end
                end
            end
        end

        function testGuideShownAboveTheTables(tc)
            % the window and the report show the guide of each entry after its formula
            % and above its tables, each part under its heading, the symbols typeset
            heads = struct('tr', {{'Amaç', 'Yöntem', 'Bu tasarımda', 'Sonuç ne anlama geliyor', ...
                'Sonraki adım', 'Varsayımlar'}}, 'en', {{'Purpose', 'Method', 'For this design', ...
                'What the result means', 'Next step', 'Assumptions'}});
            k = find(strcmp({tc.Study.trace.id}, 'stage1'));
            for lang = {'tr', 'en'}
                html = gbd.report.entryHtml(tc.Study.trace(k), k, lang{1}, [], 'lang');
                at = cellfun(@(h) strfind(html, ['<h4>' h '</h4>']), heads.(lang{1}), 'UniformOutput', false);
                tc.assertTrue(all(cellfun(@isscalar, at)), lang{1});
                tc.verifyTrue(issorted([at{:}]), lang{1});
                inputs = strfind(html, ['<h3>' gbd.ui.str('html_inputs', lang{1}) '</h3>']);
                tc.verifyLessThan(at{end}, inputs, lang{1});
                tc.verifyLessThan(strfind(html, '<div class="guide">'), strfind(html, '<p class="note">'), lang{1});
                tc.verifySubstring(html, 'F<sub>t1</sub>');
                tc.verifySubstring(html, '<span class="rel">');
                tc.verifySubstring(html, 'K<sub>Hβ</sub><sup>N<sub>F</sub></sup>');
            end
            tc.verifySubstring(gbd.report.entryHtml('css'), '.guide');
            % an entry with the empty guide shows none
            e = tc.Study.trace(k);
            [e.guide_tr, e.guide_en] = deal(gbd.trace.guide());
            tc.verifyFalse(contains(gbd.report.entryHtml(e, k, 'tr', []), 'class="guide"'));
        end

        function testGearSteelGrade(tc)
            % gear_steel names the quality grade: carb_1300 is grade ML, whose sigma_Flim
            % row cites it (the English page translates the note); the notes and the
            % guide say that the grade sets both limits; the label of the input names it
            reg = studyRegistry(); reg.set('gear_steel', 'carb_1300');
            in = gbd.arch.m1.toLegacyInputs(reg.toStruct());
            s = gbd.arch.stage.parallelSize(31, 112, in.T_PT, in.n_PT, in, 'helical');
            txt = gbd.arch.entries.texts('Kademe', 'Stage', 'v \le v_{max}', 'NASA RP-1152', 'NASA RP-1152', '', '');
            opt = struct('stage', '1', 'gear', {{'1', '2'}}, 'beta', in.beta1, 'beta_src', 'varsayım: rgb_inputs.beta1', ...
                'v_max', 200, 'v_max_src', gbd.arch.entries.plvSource());
            e = gbd.arch.entries.parallelStage('stage1', txt, {'z_1', 31, '–', 'iz: select'; 'z_2', 112, '–', 'iz: select'}, ...
                s, in, opt);
            row = strcmp(e.inputs.name, 'σ_Flim');
            tc.verifyEqual(e.inputs.value{row}, 312);
            tc.verifyEqual(e.inputs.source{row}, ...
                'parametre: gear_steel (ISO 6336-5:2016, sementasyon çeliği, kalite sınıfı ML)');
            tc.verifySubstring(textOf(gbd.report.entryHtml(e, 1, 'en', [], 'lang')), ...
                'parameter: gear_steel (ISO 6336-5:2016, case-carburised steel, quality grade ML)');
            tc.verifySubstring(strjoin(e.guide_tr.assumptions, ' '), 'σ_Hlim = 1.300 ve σ_Flim = 312 MPa');
            tc.verifySubstring(strjoin(e.guide_en.assumptions, ' '), 'grade ML');
            tc.verifyFalse(contains(strjoin(e.guide_en.assumptions, ' '), 'core hardness'));
            % the study's grade MQ keeps the source of rgb_inputs, its value
            st = entryOf(tc.Study.trace, 'stage1');
            tc.verifyEqual(st.inputs.source{strcmp(st.inputs.name, 'σ_Flim')}, 'varsayım: rgb_inputs.f.sFlim1');
            for id = {'stage1', 'stage2'}
                e = entryOf(tc.Study.trace, id{1});
                tc.verifySubstring(e.note_tr, 'σ_Flim', id{1});
                tc.verifyFalse(contains(e.note_tr, 'yalnız σ_Hlim'), id{1});
                tc.verifyFalse(contains(e.note_en, 'changes only σ_Hlim'), id{1});
            end
            tc.verifySubstring(entryOf(tc.Study.trace, 'stage1').note_en, ...
                'gear_steel chooses the quality grade of case-carburised steel in ISO 6336-5');
            defs = gbd.params.definitions();
            d = defs(strcmp({defs.id}, 'gear_steel'));
            tc.verifyEqual({d.label_tr, d.label_en}, {'Dişli çeliği (kalite sınıfı, σHlim ve σFlim)', ...
                'Gear steel (quality grade, σHlim and σFlim)'});
        end
    end
end
