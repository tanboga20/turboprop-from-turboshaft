classdef GuideTest < matlab.unittest.TestCase
%GUIDETEST The guide of each calculation trace step: purpose, method, numbers, meaning, next step, assumptions.
%   The class setup runs the study (designCase, a forced M1 run), the
%   coaxial case of M4 (archCase('M4', 9000, 1500)), the lower-speed case of M2 (the
%   PT6A's power and ratio at 15,000 rpm, where its roller planet bearings pass; forced,
%   and automatic on a coaxial axis, where M2 is the one candidate of the real catalog),
%   the offset case of M0 (archCase('M0', 4500, 1500); forced, and automatic on its
%   offset axis, where M0 is the one candidate of the real catalog), the CT7-like case
%   of M3 (as in M3Test; forced, and automatic on its offset axis with the propeller
%   turning the same way as the engine, where M3 is the one candidate of the real
%   catalog), the study as an
%   automatic run over two stand-in architectures, for the entry arch.select, and the
%   study as an automatic run over the real catalog. The tests check
%   that every entry of these traces has the
%   six parts of its guide in both languages, its numbers those of the entry and its next
%   step a later one that its rows feed (verifyGuide, over the whole automatic trace
%   too), and every relation of its part 'design' (none left out as not computing its
%   row), whose printed arithmetic computes its result; the stage steps derived.torque
%   names, by id and title; the static tip Mach number's reading when it governs; the
%   substituted tangential force of the study's first stage; the limit K_Hβ,lim of the
%   face load factor of each mesh; the rating factors a planetary stage defines; the
%   assumptions each step states, the sentences they supersede gone from the notes; the
%   reading of the heaviest parts and of the selection; the guide shown above the tables
%   with its symbols typeset; and the source and texts of the gear steel grade.

    properties
        Study   % designCase('M1'): the study, a forced M1 run
        Coax    % designCase('M4'): the coaxial case, a forced M4 run
        Two     % the lower-speed case of M2, a forced M2 run (two planetary stages)
        TwoAuto % the same case as an automatic run on a coaxial axis: M2 its one candidate
        Offset  % the offset case of M0, a forced M0 run (one helical stage, the gear on the propeller shaft)
        OffsetAuto  % the same case as an automatic run on an offset axis: M0 its one candidate
        Three   % the CT7-like case of M3, a forced M3 run (two spur stages, two power paths)
        ThreeAuto   % the same case, automatic, the propeller turning as the engine: M3 its one candidate
        Auto    % the study as an automatic run over two stand-in architectures
        Real    % the study as an automatic run over the real catalog
    end

    methods (TestClassSetup)
        function runTheCases(tc)
            tc.Study = designCase('M1');
            tc.Coax = designCase('M4');
            two = {'M2', 15000, 1000, 'P_TO_kW', 559.3, 'P_MC_kW', 559.3, 'D_prop_m', 2.362, 'n_cruise_pct', 85};
            tc.Two = gbd.run(archCase(two{:}));
            tc.TwoAuto = gbd.run(archCase(two{:}, 'architecture', 'auto'));
            tc.Offset = gbd.run(archCase('M0', 4500, 1500));
            tc.OffsetAuto = gbd.run(archCase('M0', 4500, 1500, 'architecture', 'auto'));
            three = {'M3', 22000, 1384, 'P_TO_kW', 1305, 'P_MC_kW', 1305, 'T_lim_Nm', 692, 'K_transient', 1.1763};
            tc.Three = gbd.run(archCase(three{:}));
            tc.ThreeAuto = gbd.run(archCase(three{:}, 'architecture', 'auto', 'prop_rotation', 'same'));
            S = gbd.lib.studyCase();
            S.architecture = 'auto';
            tc.Auto = gbd.run(S, 'Catalog', stubCatalog(struct('code', {'S1', 'S2'}, 'mass', {52, 50})));
            tc.Real = gbd.run(S);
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
                'layout.critical', 'mass', 'select'}]
                tc.Two, [shared, {'teeth.rules', 'stage1', 'stage2', 'layout.shafts', ...
                'layout.bearings', 'layout.critical', 'mass', 'select'}]
                tc.Offset, [shared, {'teeth.rules', 'stage1', 'layout.shafts', 'layout.bearings', ...
                'layout.critical', 'mass', 'select'}]
                tc.Three, [shared, {'teeth.rules', 'stage1', 'stage2', 'layout.offset', 'layout.shafts', ...
                'layout.bearings', 'layout.critical', 'mass', 'select'}]};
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
            % finds: a relation whose function does not give its row's value is left out
            % (gbd.trace.guideCalc), so a relation computed wrong shows here as missing; a
            % relation whose printed text is wrong shows in testPrintedArithmeticComputesTheResult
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
                'layout.shafts', ['L_1 | M_in | M_mid | M_alt,prop | M_lim,prop | W_b,in | W_t,in | A_in | ' ...
                    'σ_a,in | σ_m,in | k_b,in | S_e,in | n_f,in | σ_lim,in | n_y,in | n_u,in | ' ...
                    'W_b,mid | W_t,mid | A_mid | σ_a,mid | σ_m,mid | k_b,mid | S_e,mid | n_f,mid | ' ...
                    'σ_lim,mid | n_y,mid | n_u,mid | W_b,prop | W_t,prop | A_prop | σ_a,prop | ' ...
                    'σ_m,prop | k_b,prop | S_e,prop | n_f,prop | σ_lim,prop | n_y,prop | ' ...
                    'n_u,prop']
                'layout.bearings', ['D_or | D_w | D_pw | Z_w | L_w | d_pin | C | C_0 | F_gear | r_c | ω_c | ' ...
                    'F_c | P_100 | L_10,100 | P_1 | L_10,1 | P_2 | L_10,2 | P_3 | L_10,3 | L_10,mis | ' ...
                    's_0 | DN_planet | F_w,lim | R_prop,outer,lim | R_prop,inner,lim | F_w,1g | ' ...
                    'R_prop,outer,1g | R_prop,inner,1g | P_eq,in,roller | C_req,in,roller | ' ...
                    'C_0,req,in,roller | P_eq,in,QJ | C_req,in,QJ | C_0,req,in,QJ | P_eq,mid,roller | ' ...
                    'C_req,mid,roller | C_0,req,mid,roller | P_eq,mid,QJ | C_req,mid,QJ | C_0,req,mid,QJ | ' ...
                    'P_eq,prop,QJ | C_req,prop,QJ | C_0,req,prop,QJ | P_eq,prop,outer | C_req,prop,outer | ' ...
                    'C_0,req,prop,outer | P_eq,prop,inner | C_req,prop,inner | ' ...
                    'C_0,req,prop,inner | DN_in | DN_mid | DN_prop']
                'layout.critical', ['L_1 | I_in | ω_d,in | μ_in | ω_s,in | ω_crit,in | n_crit,in | n_lim,in | ' ...
                    'I_mid | ω_d,mid | μ_mid | ω_s,mid | ω_crit,mid | n_crit,mid | ' ...
                    'n_lim,mid | I_prop | ω_crit,prop | n_crit,prop | n_lim,prop']
                'mass', ['m_pinion | m_gear | m_sun | m_planets | D_h | m_ring | t_c | m_carrier | ' ...
                    'D_z | L_g | m_housing | m_misc | m_total']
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
                'layout.shafts', ['M_alt,prop | M_lim,prop | W_b,in | W_t,in | A_in | σ_a,in | σ_m,in | ' ...
                    'k_b,in | S_e,in | n_f,in | σ_lim,in | n_y,in | n_u,in | W_b,prop | W_t,prop | A_prop | ' ...
                    'σ_a,prop | σ_m,prop | k_b,prop | S_e,prop | n_f,prop | σ_lim,prop | ' ...
                    'n_y,prop | n_u,prop']
                'layout.bearings', ['D_or | D_w | D_pw | Z_w | L_w | d_pin | C | C_0 | F_gear | r_c | ω_c | ' ...
                    'F_c | P_100 | L_10,100 | P_1 | L_10,1 | P_2 | L_10,2 | P_3 | L_10,3 | L_10,mis | ' ...
                    's_0 | DN_planet | F_w,lim | R_prop,outer,lim | R_prop,inner,lim | F_w,1g | ' ...
                    'R_prop,outer,1g | R_prop,inner,1g | P_eq,prop,QJ | C_req,prop,QJ | C_0,req,prop,QJ | ' ...
                    'P_eq,prop,outer | C_req,prop,outer | C_0,req,prop,outer | P_eq,prop,inner | ' ...
                    'C_req,prop,inner | C_0,req,prop,inner | DN_prop']
                'layout.critical', ['L_in | I_in | ω_d,in | μ_in | ω_s,in | ω_crit,in | n_crit,in | ' ...
                    'n_lim,in | I_prop | ω_crit,prop | n_crit,prop | n_lim,prop']
                'mass', ['m_sun | m_planets | D_h | m_ring | t_c | m_carrier | D_z | L_g | ' ...
                    'm_housing | m_misc | m_total']
                'select', ['z_r | i | Δi/i | n_keep | m_band']}
                tc.Two, {
                'teeth.rules', ['n_gap | i_low | i_high | n_pairs']
                'stage1', ['T_s | n_s | d_s | d_p | d_r | b_1 | g_post | n_c | n_p,rel | v_sp | ' ...
                    'F_t1 | σ_H,sp | S_H,sp | K_Hβ,lim,sp | h | N_F | K_Fβ,sp | σ_F,1,sp | ' ...
                    'σ_F,2,sp | S_F,1,sp | S_F,2,sp | σ_H,pr | S_H,pr | K_Hβ,lim,pr | ' ...
                    'K_Fβ,pr | σ_F,1,pr | σ_F,2,pr | S_F,1,pr | S_F,2,pr | S_H,sp,st | ' ...
                    'S_F,1,sp,st | S_F,2,sp,st | S_H,pr,st | S_F,1,pr,st | S_F,2,pr,st']
                'stage2', ['T_s2 | n_s2 | T_s2,i1 | T_s | n_s | d_s | d_p | d_r | b_2 | g_post | n_c | ' ...
                    'n_p,rel | v_sp | F_t2 | σ_H,sp | S_H,sp | K_Hβ,lim,sp | h | N_F | K_Fβ,sp | σ_F,1,sp | ' ...
                    'σ_F,2,sp | S_F,1,sp | S_F,2,sp | σ_H,pr | S_H,pr | K_Hβ,lim,pr | ' ...
                    'K_Fβ,pr | σ_F,1,pr | σ_F,2,pr | S_F,1,pr | S_F,2,pr | S_H,sp,st | ' ...
                    'S_F,1,sp,st | S_F,2,sp,st | S_H,pr,st | S_F,1,pr,st | S_F,2,pr,st']
                'layout.shafts', ['M_alt,prop | M_lim,prop | W_b,in | W_t,in | A_in | σ_a,in | σ_m,in | ' ...
                    'k_b,in | S_e,in | n_f,in | σ_lim,in | n_y,in | n_u,in | W_b,mid | W_t,mid | A_mid | ' ...
                    'σ_a,mid | σ_m,mid | k_b,mid | S_e,mid | n_f,mid | σ_lim,mid | n_y,mid | n_u,mid | ' ...
                    'W_b,prop | W_t,prop | A_prop | σ_a,prop | σ_m,prop | k_b,prop | S_e,prop | n_f,prop | ' ...
                    'σ_lim,prop | n_y,prop | n_u,prop']
                'layout.bearings', ['D_or,1 | D_w,1 | D_pw,1 | Z_w,1 | L_w,1 | d_pin,1 | C,1 | C_0,1 | ' ...
                    'F_gear,1 | r_c,1 | ω_c,1 | F_c,1 | P_100,1 | L_10,100,1 | P_1,1 | L_10,1,1 | P_2,1 | ' ...
                    'L_10,2,1 | P_3,1 | L_10,3,1 | L_10,mis,1 | s_0,1 | DN_planet,1 | D_or,2 | D_w,2 | ' ...
                    'D_pw,2 | Z_w,2 | L_w,2 | d_pin,2 | C,2 | C_0,2 | F_gear,2 | r_c,2 | ω_c,2 | F_c,2 | ' ...
                    'P_100,2 | L_10,100,2 | P_1,2 | L_10,1,2 | P_2,2 | L_10,2,2 | P_3,2 | L_10,3,2 | ' ...
                    'L_10,mis,2 | s_0,2 | DN_planet,2 | F_w,lim | R_prop,outer,lim | R_prop,inner,lim | ' ...
                    'F_w,1g | R_prop,outer,1g | R_prop,inner,1g | P_eq,prop,QJ | C_req,prop,QJ | ' ...
                    'C_0,req,prop,QJ | P_eq,prop,outer | C_req,prop,outer | C_0,req,prop,outer | ' ...
                    'P_eq,prop,inner | C_req,prop,inner | C_0,req,prop,inner | DN_prop']
                'layout.critical', ['L_in | L_mid | I_in | ω_d,in | μ_in | ω_s,in | ω_crit,in | n_crit,in | ' ...
                    'n_lim,in | I_mid | ω_d,mid | μ_mid | ω_s,mid | ω_crit,mid | n_crit,mid | n_lim,mid | ' ...
                    'I_prop | ω_crit,prop | n_crit,prop | n_lim,prop']
                'mass', ['m_sun,1 | m_planets,1 | D_h,1 | m_ring,1 | t_c,1 | m_carrier,1 | m_sun,2 | ' ...
                    'm_planets,2 | D_h,2 | m_ring,2 | t_c,2 | m_carrier,2 | D_z | L_g | m_housing | ' ...
                    'm_stage,1 | m_stage,2 | LB | m_misc | m_total']
                'select', ['z_r,1 | z_r,2 | i_1 | i_2 | i | Δi/i | n_keep | m_band']}
                tc.Offset, {
                'teeth.rules', ['i_low | i_high | n_prop,lo | n_prop,hi']
                'stage1', ['d_1 | d_2 | a_1 | b_1 | v_1 | F_t1 | F_r1 | F_a1 | σ_H | S_H | ' ...
                    'K_Hβ,lim | h | N_F | K_Fβ | σ_F,1 | σ_F,2 | S_F,1 | S_F,2 | S_H,st | ' ...
                    'S_F,1,st | S_F,2,st']
                'layout.shafts', ['L_1 | M_in | M_gear,1 | M_gear,2 | F_a,gear | M_alt,prop | M_lim,prop | ' ...
                    'W_b,in | W_t,in | A_in | σ_a,in | σ_m,in | k_b,in | S_e,in | n_f,in | σ_lim,in | n_y,in | ' ...
                    'n_u,in | W_b,prop | W_t,prop | A_prop | σ_a,prop | σ_m,prop | k_b,prop | S_e,prop | ' ...
                    'n_f,prop | σ_lim,prop | n_y,prop | n_u,prop']
                'layout.bearings', ['L_1 | R_in | R_gear,1 | R_gear,2 | F_a,gear | F_w,lim | R_prop,outer,lim | ' ...
                    'R_prop,inner,lim | F_w,1g | R_prop,outer,1g | R_prop,inner,1g | P_eq,in,roller | ' ...
                    'C_req,in,roller | C_0,req,in,roller | P_eq,in,QJ | C_req,in,QJ | C_0,req,in,QJ | ' ...
                    'P_1,prop,QJ | P_2,prop,QJ | P_3,prop,QJ | P_eq,prop,QJ | C_req,prop,QJ | C_0,req,prop,QJ | ' ...
                    'P_1,prop,outer | P_2,prop,outer | P_3,prop,outer | P_eq,prop,outer | C_req,prop,outer | ' ...
                    'C_0,req,prop,outer | P_1,prop,inner | P_2,prop,inner | P_3,prop,inner | P_eq,prop,inner | ' ...
                    'C_req,prop,inner | C_0,req,prop,inner | DN_in | DN_prop']
                'layout.critical', ['L_1 | I_in | ω_d,in | μ_in | ω_s,in | ω_crit,in | n_crit,in | n_lim,in | ' ...
                    'I_prop | ω_p,prop | ω_d,prop | ω_crit,prop | n_crit,prop | n_lim,prop']
                'mass', ['m_pinion | m_gear | D_z | L_g | m_housing | m_misc | m_total']
                'select', ['i | Δi/i | n_keep | m_band']}
                tc.Three, {
                'teeth.rules', ['i_low | i_high']
                'stage1', ['T_path | d_1 | d_2 | a_1 | b_1 | v_1 | F_t1 | F_r1 | F_a1 | σ_H | S_H | K_Hβ,lim | h | ' ...
                    'N_F | K_Fβ | σ_F,1 | σ_F,2 | S_F,1 | S_F,2 | S_H,st | S_F,1,st | S_F,2,st']
                'stage2', ['T_s2 | n_s2 | T_s2,u1 | d_3 | d_4 | a_2 | b_2 | v_2 | F_t2 | F_r2 | F_a2 | σ_H | S_H | ' ...
                    'K_Hβ,lim | h | N_F | K_Fβ | σ_F,3 | σ_F,4 | S_F,3 | S_F,4 | S_H,st | S_F,3,st | S_F,4,st']
                'layout.offset', ['d_a1 | d_a2 | d_a3 | d_a4 | y_m | l_1 | l_2 | e_1 | e_2 | e_3 | e_4 | e_lo | α | ' ...
                    'β | y | c_2 | c_3 | c_14 | H | k | ΔH']
                'layout.shafts', ['L_1 | M_in | L_mid | x_2 | x_3 | F_p,1 | F_p,2 | R_B,1 | R_B,2 | R_A,1 | R_A,2 | ' ...
                    'M_mid | M_gear,1 | M_gear,2 | F_a,gear | c_2,prop | c_3,in | D_brg,in | c_4,in | M_alt,prop | M_lim,prop | W_b,in | ' ...
                    'W_t,in | A_in | ' ...
                    'σ_a,in | σ_m,in | k_b,in | S_e,in | n_f,in | σ_lim,in | n_y,in | n_u,in | W_b,mid | W_t,mid | ' ...
                    'A_mid | σ_a,mid | σ_m,mid | k_b,mid | S_e,mid | n_f,mid | σ_lim,mid | n_y,mid | n_u,mid | ' ...
                    'W_b,prop | W_t,prop | A_prop | σ_a,prop | σ_m,prop | k_b,prop | S_e,prop | n_f,prop | ' ...
                    'σ_lim,prop | n_y,prop | n_u,prop']
                'layout.bearings', ['R_in | L_mid | x_2 | x_3 | F_p,1 | F_p,2 | R_B,1 | R_B,2 | R_A,1 | R_A,2 | ' ...
                    'R_mid | R_gear,1 | R_gear,2 | F_a,gear | F_w,lim | R_prop,outer,lim | R_prop,inner,lim | ' ...
                    'F_w,1g | R_prop,outer,1g | R_prop,inner,1g | P_eq,in,roller | C_req,in,roller | ' ...
                    'C_0,req,in,roller | P_eq,in,QJ | C_req,in,QJ | C_0,req,in,QJ | P_eq,mid,roller | ' ...
                    'C_req,mid,roller | C_0,req,mid,roller | P_eq,mid,QJ | C_req,mid,QJ | C_0,req,mid,QJ | ' ...
                    'P_1,prop,QJ | P_2,prop,QJ | P_3,prop,QJ | P_eq,prop,QJ | C_req,prop,QJ | C_0,req,prop,QJ | ' ...
                    'P_1,prop,outer | P_2,prop,outer | P_3,prop,outer | P_eq,prop,outer | C_req,prop,outer | ' ...
                    'C_0,req,prop,outer | P_1,prop,inner | P_2,prop,inner | P_3,prop,inner | P_eq,prop,inner | ' ...
                    'C_req,prop,inner | C_0,req,prop,inner | DN_in | DN_mid | DN_prop']
                'layout.critical', ['L_1 | L_mid | x_2 | x_3 | I_mid | k_d,2 | k_d,3 | μ_mid | ω_s,mid | ' ...
                    'ω_crit,mid | n_crit,mid | n_lim,mid | I_in | ω_d,in | μ_in | ω_s,in | ω_crit,in | n_crit,in | ' ...
                    'n_lim,in | I_prop | ω_p,prop | ω_d,prop | ω_crit,prop | n_crit,prop | n_lim,prop']
                'mass', ['m_pinion,1 | m_gear,2 | m_pinion,3 | m_gear,4 | D_z | L_g | m_housing | LB | m_misc | ' ...
                    'm_total']
                'select', ['u_1 | u_2 | i | Δi/i | n_keep | m_band']}};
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

        function testAutomaticRunFollowsItsSteps(tc)
            % the study as an automatic run over the real catalog: the guide of every
            % entry and the flow over the whole trace (verifyGuide), the ratio and the
            % screening feeding arch.select, select the last step of its architecture
            % and arch.select that of the run; derived.torque names the stage steps of
            % the architecture shown
            res = tc.Real;
            tc.assertTrue(res.ok, res.message_en);
            ids = {res.trace.id};
            tc.verifyEqual(ids, {'derived.torque', 'derived.ratio', 'derived.tip', 'arch.screen', ...
                'teeth.rules', 'stage1', 'stage2', 'layout.shafts', 'layout.bearings', 'layout.critical', ...
                'mass', 'select', 'arch.select'});
            verifyGuide(tc, res.trace);
            verifyTraceTexts(tc, res.trace);
            for id = {'derived.ratio', 'arch.screen'}
                e = entryOf(res.trace, id{1});
                verifySays(tc, strjoin(e.guide_en.next, ' '), {'architecture', 'selected'});
                verifySays(tc, strjoin(e.guide_tr.next, ' '), {'mimari', 'seçilen'});
            end
            sel = entryOf(res.trace, 'select');
            verifySays(tc, strjoin(sel.guide_en.next, ' '), {'last', 'step', 'architecture', 'selected', ...
                'design'});
            arch = entryOf(res.trace, 'arch.select');
            verifySays(tc, strjoin(arch.guide_en.next, ' '), {'last', 'step'});
            tc.verifyEqual(entryOf(res.trace, 'derived.torque').guide_en.next, ...
                entryOf(tc.Study.trace, 'derived.torque').guide_en.next);
            % an automatic run on the real catalog with M2 among its candidates, here the one
            % its coaxial axis and ratio leave: the guides of its two planetary stages and
            % shared steps, select before arch.select
            res = tc.TwoAuto;
            tc.assertTrue(res.ok, res.message_en);
            tc.verifyEqual({res.mode, res.arch}, {'auto', 'M2'});
            tc.verifyEqual({res.candidates(strcmp({res.candidates.status}, 'ranked')).code}, {'M2'});
            tc.verifyEqual({res.trace.id}, {'derived.torque', 'derived.ratio', 'derived.tip', 'arch.screen', ...
                'teeth.rules', 'stage1', 'stage2', 'layout.shafts', 'layout.bearings', 'layout.critical', ...
                'mass', 'select', 'arch.select'});
            verifyGuide(tc, res.trace);
            verifyTraceTexts(tc, res.trace);
            verifySays(tc, strjoin(entryOf(res.trace, 'select').guide_en.next, ' '), {'last', 'step', ...
                'architecture'});
            verifySays(tc, entryOf(res.trace, 'derived.torque').guide_en.next{1}, {'T_design', 'K_tr', ...
                'stage', 'torque', 'static'});
            % an automatic run on the real catalog with M0 among its candidates, the one its
            % offset axis and ratio leave: the guides of its one helical stage and of the
            % shared steps with the gear on the propeller shaft, select before arch.select
            res = tc.OffsetAuto;
            tc.assertTrue(res.ok, res.message_en);
            tc.verifyEqual({res.mode, res.arch}, {'auto', 'M0'});
            tc.verifyEqual({res.candidates(strcmp({res.candidates.status}, 'ranked')).code}, {'M0'});
            tc.verifyEqual({res.trace.id}, {'derived.torque', 'derived.ratio', 'derived.tip', 'arch.screen', ...
                'teeth.rules', 'stage1', 'layout.shafts', 'layout.bearings', 'layout.critical', 'mass', ...
                'select', 'arch.select'});
            verifyGuide(tc, res.trace);
            verifyTraceTexts(tc, res.trace);
            verifySays(tc, strjoin(entryOf(res.trace, 'select').guide_en.next, ' '), {'last', 'step', ...
                'architecture'});
            verifySays(tc, entryOf(res.trace, 'derived.torque').guide_en.next{1}, {'T_design', 'K_tr', ...
                'stage', 'offset', 'helical', 'torque', 'static'});
            % an automatic run on the real catalog with M3 among its candidates, the one its
            % offset axis, ratio and propeller turning the same way as the engine leave: the
            % guides of its two spur stages, of the axis offset of its idler shafts and of the
            % shared steps, layout.offset between the stages and the shafts, select before
            % arch.select
            res = tc.ThreeAuto;
            tc.assertTrue(res.ok, res.message_en);
            tc.verifyEqual({res.mode, res.arch}, {'auto', 'M3'});
            tc.verifyEqual({res.candidates(strcmp({res.candidates.status}, 'ranked')).code}, {'M3'});
            tc.verifyEqual({res.trace.id}, {'derived.torque', 'derived.ratio', 'derived.tip', 'arch.screen', ...
                'teeth.rules', 'stage1', 'stage2', 'layout.offset', 'layout.shafts', 'layout.bearings', ...
                'layout.critical', 'mass', 'select', 'arch.select'});
            verifyGuide(tc, res.trace);
            verifyTraceTexts(tc, res.trace);
            verifySays(tc, strjoin(entryOf(res.trace, 'select').guide_en.next, ' '), {'last', 'step', ...
                'architecture'});
            verifySays(tc, entryOf(res.trace, 'derived.torque').guide_en.next{1}, {'T_design', 'K_tr', ...
                'stage', 'torque', 'static'});
        end

        function testTorqueNamesTheStagesOfTheDesignShown(tc)
            % derived.torque names the stage steps of the architecture shown by id and
            % title, a single stage in the singular, in a forced run as in an automatic one
            item = @(res, lang) entryOf(res.trace, 'derived.torque').(['guide_' lang]).next{1};
            verifySays(tc, item(tc.Study, 'en'), {'T_design', 'K_tr', 'stage', 'torque', 'static'});
            verifySays(tc, item(tc.Study, 'tr'), {'T_design', 'K_tr', 'kademe', 'tork', 'statik'});
            verifySays(tc, item(tc.Coax, 'en'), {'T_design', 'K_tr', 'stage', 'planet', 'torque', 'static'});
            verifySays(tc, item(tc.Coax, 'tr'), {'T_design', 'K_tr', 'planet', 'kademe', 'tork', 'statik'});
            tc.verifyEqual(item(tc.Real, 'en'), item(tc.Study, 'en'));
            % built alone, before an architecture is shown, the item names no stage id
            S = tc.Study.params;
            E = gbd.arch.sharedEntries(S, gbd.arch.baseInputs(S));
            verifySays(tc, E(1).guide_en.next{1}, {'T_design', 'K_tr', 'stage', 'step', 'torque', 'static'});
        end

        function testStaticTipMachNumberGoverning(tc)
            % with a limit M_tip_static_max just above the static tip Mach number, the
            % static check governs derived.tip, and the reading says so
            S = tc.Study.params;
            S.M_tip_static_max = 0.699;
            E = gbd.arch.sharedEntries(S, gbd.arch.baseInputs(S));
            e = entryOf(E, 'derived.tip');
            T = tc.Study.trace;                       % the study's trace with this entry
            T(strcmp({T.id}, 'derived.tip')) = e;
            verifyGuide(tc, T);
            verifySays(tc, strjoin(e.guide_en.meaning, ' '), {'M_tip,0', 0.086, 'static', 'speed', 'limit'});
            verifySays(tc, strjoin(e.guide_tr.meaning, ' '), {'M_tip,0', 0.086, 'statik', 'sınır'});
            tc.verifyFalse(any(startsWith(e.guide_en.meaning, 'The check that governs is M_tip (')));
        end

        function testSelectionNamesWhatDecided(tc)
            % the reading of select names what decided the choice: in the study the band
            % and the hunting preference; in M4's coaxial case the lightest design is
            % selected and no lever is named
            g = entryOf(tc.Study.trace, 'select');
            verifySays(tc, strjoin(g.guide_en.meaning, ' '), {0.5, 'kg', 'band', 'hunting', 'selected', ...
                'design', 'lightest'});
            verifySays(tc, strjoin(g.guide_tr.meaning, ' '), {0.5, 'kg', 'seçilen', 'bant', 'hunting', ...
                'tasarım', 'en hafif'});
            g = entryOf(tc.Coax.trace, 'select');
            verifySays(tc, strjoin(g.guide_en.meaning, ' '), {'selected', 'design', 'lightest'});
            verifySays(tc, strjoin(g.guide_tr.meaning, ' '), {'seçilen', 'tasarım', 'en hafif'});
            tc.verifyFalse(contains(strjoin(g.guide_en.meaning, ' '), 'The band Δm'));
            tc.verifyFalse(contains(strjoin(g.guide_tr.meaning, ' '), 'Seçimi bant'));
        end

        function testArchitectureSelectionIsTheLastStep(tc)
            % arch.select of an automatic run has its guide, and its next step says that
            % it is the last step of the run
            e = entryOf(tc.Auto.trace, 'arch.select');
            verifyGuide(tc, e);
            tc.verifySubstring(strjoin(e.guide_tr.next, ' '), 'son adımıdır');
            verifySays(tc, strjoin(e.guide_en.next, ' '), {'last', 'step'});
            tc.verifyTrue(any(contains(e.guide_en.design, 'S2: m_total = 50 kg')));
            % the architecture shown with no suffix after its code, the count of the band
            % in the right number, and why the shown one comes before the next
            verifySays(tc, strjoin(e.guide_tr.meaning, ' '), {1, 'mimari', 'bant'});
            verifySays(tc, strjoin(e.guide_en.meaning, ' '), {1, 'architecture', 'band'});
            verifySays(tc, strjoin(e.guide_en.meaning, ' '), {2.00, 'kg', 52, 'lightest', 'band'});
            verifySays(tc, strjoin(e.guide_tr.meaning, ' '), {52, 'kg'});
            % the Turkish sentence takes its own arguments, none of the English
            verifySays(tc, strjoin(e.guide_tr.meaning, ' '), {1, 'mimari', 'bant', 'kavrama', 'hunting', ...
                'oran', 'en hafif'});
        end

        function testRankingSaysWhyTheFirstLeads(tc)
            % two candidates within the band: the first leads by its hunting teeth, by its
            % smaller ratio error |i/i_target − 1| or, both equal, by its mass; two ratio
            % errors that print alike are not called different
            S = gbd.lib.studyCase();
            S.architecture = 'auto';
            why = @(spec, lang) whyOf(gbd.run(S, 'Catalog', stubCatalog(spec)), lang);
            spec = struct('code', {'S1', 'S2'}, 'mass', {50.2, 50}, 'hunt', {true, false});
            verifySays(tc, why(spec, 'en'), {0.20, 'kg', 'two', 'band', 'hunting', 'mesh', 'none', 'mass'});
            spec = struct('code', {'S1', 'S2'}, 'mass', {50.2, 50}, 'err', {0.001, 0.002});
            verifySays(tc, why(spec, 'en'), {0.1, 0.2, 'two', 'band', 'hunting', 'ratio', 'decrease'});
            verifySays(tc, why(spec, 'tr'), {0.2, 0.1, 'iki', 'bant', 'hunting', 'oran'});
            spec = struct('code', {'S1', 'S2'}, 'mass', {50, 50.2}, 'err', {0.001, 0.001});
            verifySays(tc, why(spec, 'en'), {50, 'kg', 50.2, 'two', 'band', 'hunting', 'ratio', 'lightest'});
            verifySays(tc, why(spec, 'tr'), {50.2, 'kg', 50, 'iki', 'bant', 'hunting', 'oran', 'en hafif'});
            % ratio errors equal to the printed digits: the heavier first by the unrounded value
            spec = struct('code', {'S1', 'S2'}, 'mass', {50.3, 50}, 'err', {0.00100001, 0.00100002});
            verifySays(tc, why(spec, 'en'), {0.1, 'two', 'band', 'hunting', 'ratio', 'decrease'});
            verifySays(tc, why(spec, 'tr'), {0.1, 'iki', 'bant', 'hunting', 'oran'});
            % the hunting sentence in Turkish
            spec = struct('code', {'S1', 'S2'}, 'mass', {50.2, 50}, 'hunt', {true, false});
            verifySays(tc, why(spec, 'tr'), {0.20, 'kg', 'iki', 'bant', 'kavrama', 'hunting', 'kütle'});
            % the keys compared as the ranking compares them (gbd.arch.select.ratioKey): two
            % errors a bit apart are the same ratio error, and the mass decides
            spec = struct('code', {'S1', 'S2'}, 'mass', {50.3, 50}, 'err', {0.0013, 0.0013 + eps(0.0013)});
            tc.assertEqual(100 * spec(1).err, 100 * spec(2).err);
            verifySays(tc, why(spec, 'en'), {50, 'kg', 50.3, 'two', 'band', 'hunting', 'ratio', 'lightest'});
            % masses that print alike are said to print alike
            spec = struct('code', {'S1', 'S2'}, 'mass', {50.000001, 50.000002}, 'err', {0.001, 0.001});
            verifySays(tc, why(spec, 'en'), {50, 'kg', 'two', 'band', 'hunting', 'ratio', 'mass', ...
                'decrease'});
            verifySays(tc, why(spec, 'tr'), {50, 'kg', 'iki', 'bant', 'hunting', 'oran', 'kütle'});
            % keys equal throughout: the ranking keeps their order
            spec = struct('code', {'S1', 'S2'}, 'mass', {50, 50}, 'err', {0.001, 0.001});
            verifySays(tc, why(spec, 'en'), {50, 'kg', 'two', 'band', 'hunting', 'ratio', 'mass'});
            verifySays(tc, why(spec, 'tr'), {50, 'kg', 'iki', 'bant', 'hunting', 'oran', 'kütle'});
            % the Turkish line of a ranked candidate separates its items with semicolons
            e = entryOf(gbd.run(S, 'Catalog', stubCatalog(spec)).trace, 'arch.select');
            verifySays(tc, strjoin(e.guide_tr.design, ' '), {'m_total', 50, 'kg', 0.1, 1, 'hunting', 'yok'});
        end

        function testVerifyGuideReportsAMistypedId(tc)
            % a token of the form word.word in a part 'next' that is no later entry fails
            % verifyGuide, a mistyped id included
            T = tc.Study.trace;
            T(1).guide_en.next{end + 1} = 'layuot.shafts (Shafts): a mistyped id.';
            probe = RecordingCase();
            verifyGuide(probe, T);
            tc.verifyNumElements(probe.Failures, 1);
            tc.verifySubstring(strjoin(probe.Failures, newline), 'names no later entry layuot.shafts');
            probe = RecordingCase();
            verifyGuide(probe, tc.Study.trace);
            tc.verifyEmpty(probe.Failures);
        end

        function testStepTextsOfTheStudyAndTheCoaxialCase(tc)
            % texts the guides of the study and of the coaxial case give, in both languages
            g = @(res, id, lang, p) strjoin(entryOf(res.trace, id).(['guide_' lang]).(p), newline);
            % M1's sentence on the gear shaft reactions, kept as a sentence item
            verifySays(tc, g(tc.Study, 'layout.bearings', 'en', 'design'), {'R_in', 'R_mid', 'F_t1', 'F_r1', ...
                'F_a1', 'd_1', 'd_2', 'L_1', 'b_1', 'ΔL_1', 'gear', 'stage', 'step', 'input', ...
                'intermediate shaft'});
            verifySays(tc, g(tc.Study, 'layout.bearings', 'tr', 'design'), {'R_in', 'R_mid', 'F_t1', 'F_r1', ...
                'F_a1', 'd_1', 'd_2', 'L_1', 'b_1', 'ΔL_1', 'kademe', 'adım', 'giriş mili', 'ara mil'});
            % the supports of the shafts with a disc: bearings in the study, the splines of
            % the floating input shaft in M4; the spline glossed once in a Turkish guide
            verifySays(tc, g(tc.Study, 'layout.critical', 'en', 'method'), {'two', 'bearing'});
            verifySays(tc, g(tc.Study, 'layout.critical', 'tr', 'method'), {'mesnet', 'rulman'});
            tc.verifyFalse(contains(g(tc.Study, 'layout.critical', 'en', 'method'), 'spline'));
            tc.verifyFalse(contains(g(tc.Study, 'layout.critical', 'tr', 'method'), 'yiv'));
            verifySays(tc, g(tc.Coax, 'layout.critical', 'en', 'method'), {'spline', 'floating'});
            verifySays(tc, g(tc.Coax, 'layout.critical', 'tr', 'method'), {'yüzer', {'spline', 'kama'}});
            for res = {tc.Study, tc.Coax}
                for e = reshape(res{1}.trace, 1, [])
                    t = strjoin(cellfun(@(p) strjoin(e.guide_tr.(p), ' '), fieldnames(e.guide_tr)', ...
                        'UniformOutput', false), ' ');
                    tc.verifyLessThanOrEqual(numel(strfind(t, 'yiv (spline)')), 1, e.id);
                end
            end
            e = entryOf(tc.Coax.trace, 'layout.critical');
            tc.verifyEqual(numel(strfind(strjoin(cellfun(@(p) strjoin(e.guide_tr.(p), ' '), ...
                fieldnames(e.guide_tr)', 'UniformOutput', false), ' '), 'yiv (spline)')), 1);
            % 1.07 of the propeller QJ explained where M4 and M2, without a gear shaft, first
            % use it, the gloss attached to the product 1.07·F_thrust,j that is the
            % equivalent load, not to the factor
            for res = {tc.Coax, tc.Two}
                verifySays(tc, g(res{1}, 'layout.bearings', 'en', 'method'), {'F_thrust,j', 't_Fj', 1.07, ...
                    'earlier', 'bearing'});
                verifySays(tc, g(res{1}, 'layout.bearings', 'tr', 'method'), {'F_thrust,j', 't_Fj', 1.07, ...
                    'yalnız', 'önceki', 'rulman'});
                for lang = {'en', 'tr'}
                    tc.verifyFalse(contains(g(res{1}, 'layout.bearings', lang{1}, 'method'), {'; 1.07: ', '; 1,07: '}));
                end
            end
            tc.verifySubstring(g(tc.Study, 'layout.bearings', 'en', 'method'), '(1.07·F_thrust,j, time shares t_Fj)');
            verifySays(tc, g(tc.Study, 'layout.bearings', 'tr', 'method'), {'F_a,x', 1.07, 'yalnız'});
            tc.verifyFalse(contains(g(tc.Study, 'layout.bearings', 'tr', 'method'), {'F_a,x''tir', 'P_0,b''den'}));
            % where the shaft diameters of the main bearings come from
            verifySays(tc, g(tc.Study, 'layout.bearings', 'en', 'next'), {'mass', 'bearing', 'diameter', ...
                'step'});
            verifySays(tc, g(tc.Study, 'layout.bearings', 'tr', 'next'), {'rulman', 'kütle', 'adım'});
            % the reading of the mission profile: the planet bearing passes only with it
            verifySays(tc, g(tc.Study, 'layout.bearings', 'en', 'meaning'), {'A-05', 'L_10,100', 'L_10,req', ...
                2828, 12000, 'torque', 'planet', 'bearing', 'only', 'change'});
            verifySays(tc, g(tc.Study, 'layout.bearings', 'tr', 'meaning'), {'A-05', 'L_10,100', 'L_10,req', ...
                2828, 12000, 'tork', 'planet', 'rulman'});
            % the first stage feeds the housing's envelope D_z with d_2 and m_n
            verifySays(tc, g(tc.Study, 'stage1', 'en', 'next'), {'d_2', 'm_n', 'D_z', 'D_h', 2, 30, 'mass', ...
                'input', 'diameter', 'housing'});
            verifySays(tc, g(tc.Study, 'stage1', 'tr', 'next'), {'d_2', 'm_n', 'D_z', 'D_h', 2, 30, 'kütle', ...
                'gövde'});
            % the root stress items: one coordinated Turkish list, the load position once,
            % the place of Y_β
            verifySays(tc, g(tc.Study, 'stage1', 'tr', 'method'), {'ISO 6336-3', 'ISO 6336-1', 'Y_ε', 'Y_β', ...
                'K_Fβ', 'K_Hβ', 'N_F', 8, 'kavrama', 'oran', 'helis'});
            for lang = {'en', 'tr'}
                m = g(tc.Coax, 'stage1', lang{1}, 'method');
                tc.verifyEqual(numel(strfind(m, gbd.ui.byLang(lang{1}, 'yükün diş ucuna geldiği', ...
                    'with the load at the tooth tip'))), 1, lang{1});
            end
            % the root stress item names its model, the load position stated once above
            verifySays(tc, g(tc.Coax, 'stage1', 'en', 'method'), {'DIN 3990-3', 'ISO 6336-3', 'ISO 6336-1', ...
                'Y_FS', 'Y_β', 'K_Fβ', 400, 8, 'root', 'stress', 'ring', 'assum', 'gear'});
            verifySays(tc, g(tc.Coax, 'stage1', 'tr', 'method'), {'DIN 3990-3', 'Y_FS', 'diş dibi', ...
                'gerilme', 'çember'});
            tc.verifySubstring(g(tc.Coax, 'stage1', 'tr', 'method'), '(Y_β: ISO 6336-3:2019, madde 8; K_Fβ: ');
            for lang = {'en', 'tr'}
                tc.verifyFalse(contains(g(tc.Coax, 'stage1', lang{1}, 'method'), {'that model', 'bu modelin'}), lang{1});
            end
            % Turkish lists with decimals separated by semicolons
            tc.verifySubstring(g(tc.Study, 'derived.torque', 'tr', 'method'), '(LD-01: %137,5 tork; 20 s)');
            tc.verifySubstring(g(tc.Study, 'layout.critical', 'tr', 'method'), ...
                '0,75·ρ·π·d_1²·b_1/4; çark m_d,mid = 0,45·ρ·π·d_2²·b_1/4');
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
            gear = struct('tr', {{'ISO 1328-1', '4. hassasiyet sınıfında', ...
                'tasarlanmış diş başı düzeltmesiyle (tip relief)', 'rezonans oranı', 'K_Hβ,lim', ...
                'K_A = 1,25 tasarım torku T_design''a uygulanır', 'görev profili dışındaki yükler', ...
                '10¹⁰ çevrime göre hesaplanır', 'Z_L·Z_v·Z_R = Z_LvR = 0,95 toplu bir kabuldür', ...
                'seçilen tasarım bu değere duyarlıdır', 'DIN 3990-3 yöntem C', 'ISO 53 A temel kremayeri', ...
                'x = 0', 'taşlama çentiği yok', 'MQ sınıfı', ...
                ['Z_W = 1 (iki yanak da yüzeyi sertleştirilmiş, iş sertleşmesi yok) ve Z_X = 1 ' ...
                '(ISO 6336-2:2019, madde 14) alınır'], 'Y_δrelT = Y_RrelT = Y_X = 1', 'Rz 10 µm', ...
                'modül en çok 5 mm', '8 mm''de 0,97; ISO 6336-3:2019, Tablo 5', 'yaklaşık %3 iyimser', ...
                'ζ > 3 olan tasarımlar da kabul edilir', ...
                'Y_NT,st = 2,5', 'en çok 10³ çevrimde geçerlidir', 'Z_NT,st = 1,6 ise 10⁵ çevrime kadar', ...
                ['Statik diş dibi kontrolü Y_NT,st değerini geçerli olduğu çevrimlerin ötesinde kullanır, ' ...
                'yani iyimserdir; Z_NT,st ise bu çevrimlerde geçerlidir'], ...
                'LD-01 olayı', 'Yenme (scuffing), mikro çukurlaşma ve yanak kırılması hesaplanmaz', ...
                '74–94 m/s', 'yağlama denetimi değildir', 'Torklar kayıpsızdır'}}, ...
                'en', {{'ISO 1328-1', 'accuracy grade 4', 'designed tip relief', 'resonance ratio', 'K_Hβ,lim', ...
                'K_A = 1.25 is applied to the design torque T_design', 'loads outside the mission', '10¹⁰ cycles', ...
                'Z_L·Z_v·Z_R = Z_LvR = 0.95 is one lumped assumption', 'the selected design is sensitive to it', ...
                'DIN 3990-3 method C', 'ISO 53 A basic rack', 'x = 0', 'no grinding notch', 'grade MQ', ...
                ['Z_W = 1 (both flanks surface-hardened, no work hardening) and Z_X = 1 (ISO 6336-2:2019, ' ...
                'clause 14) are taken'], 'Y_δrelT = Y_RrelT = Y_X = 1 hold', 'Rz 10 µm', 'a module up to 5 mm', ...
                '0.97 at 8 mm, ISO 6336-3:2019, Table 5', 'optimistic by about 3 %', ...
                'designs with ζ > 3 are accepted', 'Y_NT,st = 2.5', ...
                'holds up to 10³ cycles, Z_NT,st = 1.6 up to 10⁵', 'LD-01 event', ...
                ['So the static root check uses Y_NT,st beyond the cycles it holds for and is optimistic; ' ...
                'Z_NT,st holds for these cycles'], ...
                'Scuffing, micropitting and flank fracture are not rated', '74–94 m/s', ...
                'is not a lubrication check', 'lossless'}});
            parallel = struct('tr', {{'doğrulanmış bir temas izi ya da bombe ile helis (diş yönü) düzeltmesi', ...
                'f_ZCa = 1', '3B yük dağılımı hesabıyla', 'ISO 6336-2:2019 Tablo 3, ilk satır', ...
                'h_aP = 1·m_n; h_fP = 1,25·m_n; ρ_fP = 0,38·m_n', 'pinyonda n_out·20/60, çarkta n_out·z_1/z_2·20/60'}}, ...
                'en', {{'a verified contact pattern, or crowning with a helix (lead) correction', 'f_ZCa = 1', ...
                '3-D load distribution analysis', 'ISO 6336-2:2019, Table 3, first row', ...
                'h_aP = 1·m_n, h_fP = 1.25·m_n, ρ_fP = 0.38·m_n', 'the pinion n_out·20/60, the gear n_out·z_1/z_2·20/60'}});
            planetary = struct('tr', {{'güneşin burulmasına göre tasarlanmış bir helis (diş yönü) düzeltmesi', ...
                'ideale yakın bir temas izi', 'birkaç µm''lik pim eğikliği', 'planet kademesinin rezonans oranı denetlenmez', ...
                'yüzer bir güneş ve esnek bir çember jantı', 'en az 3,5 modüllük bir jantla', ...
                'iç kavramada planetin Z_B''si 1 alınır', 'h_aP = 1·m; h_fP = 1,25·m; ρ_fP = 0,38·m', ...
                'çemberin Y_NT,st,ring = 1,6', 'güneşte N·(n_s − n_c)·20/60, planette n_p,rel·20/60, çemberde N·n_c·20/60', ...
                'tam diş başı yüksekliğiyle', 'diş başı planetin diş dibi form dairesinin altına', ...
                'planetin aktif profil başlangıcı denetlenmez', 'önceki projede 0,1·m', ...
                'g_post,min = 15 mm önceki projenin kendi kuralıdır, bir standarttan gelmez', ...
                ['N büyüdükçe sin(π/N) küçülür ve modül cinsinden boşluk daralır; boyutlandırma, boşluğun bu ' ...
                'değerin altında kaldığı her modülü atlar. Bu yüzden daha çok ya da daha büyük planetli bir takım ' ...
                'daha büyük, daha ağır bir modül ister ve listenin hiçbir modülü geçmezse elenir']}}, ...
                'en', {{'a helix (lead) correction designed for the torsion of the sun', 'a near-ideal contact pattern', ...
                'a pin tilt of a few µm', 'the resonance ratio of the planetary stage is not checked', ...
                'requires a floating sun and a flexible ring rim', 'a rim of at least 3.5 modules', ...
                'the planet takes Z_B = 1 in the internal mesh', 'h_aP = 1·m, h_fP = 1.25·m, ρ_fP = 0.38·m', ...
                'the ring''s Y_NT,st,ring = 1.6', 'the sun N·(n_s − n_c)·20/60, the planet n_p,rel·20/60, the ring N·n_c·20/60', ...
                'a full addendum', 'its tip reaches below the root form circle of the planet, into its fillet', ...
                'the planet''s start of active profile is not checked', 'by 0.1·m in the earlier project', ...
                'g_post,min = 15 mm is a rule of the earlier project, not of a standard', ...
                ['As N grows, sin(π/N) falls and the gap in modules shrinks; the sizing skips every module at ' ...
                'which the gap is below this value. So a set with more or larger planets needs a larger, heavier ' ...
                'module and is removed when no module of the list passes']}});
            steps = {
                'stage1', [gear.tr, parallel.tr], [gear.en, parallel.en]
                'stage2', [gear.tr, planetary.tr, {'Bu tasarımda z_s = 39, z_p = 31: ikisi de en az 18 dişlidir, alttan kesilmez.'}], ...
                          [gear.en, planetary.en, {'This design has z_s = 39, z_p = 31: both have at least 18 teeth, free of undercut.'}]
                'teeth.rules', {['z_min = 2/sin²(α_n) = 17,1 (Dudley''s Handbook of Practical Gear Design and ' ...
                    'Manufacture, bölüm 9.1.2)'], 'en çok 17 dişi olan bir dişli alttan kesilir (17 dişte sınırda)', ...
                    'z_p aralığının alt ucu 15: 15–17 dişi olanlar alttan kesiktir', ...
                    'Helisel bir dişli (β = 15°) alın kesitindeki eşdeğer düz dişliyle değerlendirilir', ...
                    'z_min = 2·cos(β)/sin²(α_t) = 15,5'}, ...
                    {['z_min = 2/sin²(α_n) = 17.1 teeth on (Dudley''s Handbook of Practical Gear Design and ' ...
                    'Manufacture, section 9.1.2)'], 'a gear of 17 teeth or fewer is undercut (17 marginally)', ...
                    'The range of z_p starts at 15: those of 15–17 teeth are undercut', ...
                    'A helical gear (β = 15°)', 'z_min = 2·cos(β)/sin²(α_t) = 15.5'}
                'layout.bearings', {'ISO 281 temel anma ömrüdür', 'işletme boşluğu yoktur', 'makaralarda eğiklik yoktur', ...
                    'ISO 281 Tablo 7''nin üst değerine yakındır', '2,5·D_w', 'yuvarlanma yoludur', ...
                    'tek bir rulmanın ömrüdür', 'Ömür düzeltme katsayısı a_ISO = 1', '100 °C', ...
                    'tasarım torku T_design''ı çarpar', 'her motora aynen uygulanır', 'yalnız gereken yük sayılarıyla', ...
                    'DN_max = 2.000.000 mm·rpm', 'DN değeri (DN_planet) gösterilir ama DN_max ile denetlenmez', ...
                    'Görev profili (A-05) tasarım torku T_design''ı çarpar ve her motora aynen uygulanır.'}, ...
                    {'basic rating life of ISO 281', 'no operating clearance and no tilt', 'top of ISO 281 Table 7', ...
                    '2.5·D_w', 'are the raceways', 'the life of one bearing', 'a_ISO = 1', '100 °C', ...
                    'multiplies the design torque T_design', 'applied to every engine', 'required ratings only', ...
                    'DN_max = 2,000,000 mm·rpm', '(DN_planet) is shown but not checked against DN_max', ...
                    'The mission profile (A-05) multiplies the design torque T_design and is applied to every engine as it is.'}
                'layout.shafts', {'Goodman doğrusu ve Marin katsayılarıyla', 'DIN 743', 'tutucudur', ...
                    'yalnız dayanıma göre', 'rijitlik', 'yörünge dönmesi (whirl)', 'Tork sabittir', ...
                    'Tek bir çentik katsayısı (K_f = 2; K_fs = 1,6)', 'yiv (spline)', 'Mesnetler rijittir', ...
                    'T700 çalışmasınındır', 'AMC 23.371''dir (EASA CS-23, Amendment 4)', '2·I_p·ω·Ω', ...
                    'I_p pervanenin kutupsal atalet momenti, ω pervanenin açısal hızı', ...
                    ['uçağın birleşik yunuslama ve sapma hızıdır (CS 23.371(a)(2): sapma 2,5 rad/s; yunuslama ' ...
                    '1,0 rad/s; LD-05)']}, ...
                    {'Goodman line with Marin factors', 'DIN 743', 'conservative', ...
                    ['strength alone: stiffness (slope and deflection), whether a bearing of that bore can carry ' ...
                    'the load, and whirl are not checked'], ...
                    'The torque is constant', 'One notch factor', 'The supports are rigid', 'T700 study', ...
                    'AMC 23.371 (EASA CS-23, Amendment 4)', '2·I_p·ω·Ω', ...
                    'I_p is the polar moment of inertia of the propeller, ω its angular speed', ...
                    ['the combined pitch and yaw rate of the aircraft (CS 23.371(a)(2): yaw 2.5 rad/s, pitch ' ...
                    '1.0 rad/s; LD-05)']}
                'layout.critical', {'rijit yataklarda öteleme modudur', ...
                    'esnek yataklarda ileri kritik hız daha düşüktür', 'disk nokta kütledir', ...
                    'çapsal atalet momenti dışarıda bırakılır', 'yörünge dönmesi (whirl)', ...
                    'n_crit,prop değerinin yaklaşık yarısına inebilir (T700 çalışmasında yaklaşık yarısı)', ...
                    'DYN-05', 'DYN-02'}, ...
                    {'translational mode on rigid bearings', 'on flexible bearings the forward critical speed is lower', ...
                    'the disc is a point mass', 'diametral moment of inertia of the propeller is left out', ...
                    'can fall to about half n_crit,prop (about half in the T700 study)', 'whirl', 'DYN-05', 'DYN-02'}
                'select', {'Güneş-planet ve planet-çember kavramalarında hunting diş bir kural değil, bir tercihtir; ' ...
                    'birinci kademe kavramasında ise bir kuraldır'}, ...
                    {['Hunting teeth in the sun-planet and planet-ring meshes are a preference, not a rule; in the ' ...
                    'first-stage mesh they are a rule']}};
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
            for s = [gear.tr, planetary.tr, {'Bu tasarımda z_s = 35, z_p = 70: ikisi de en az 18 dişlidir, alttan kesilmez.'}]
                tc.verifySubstring(strjoin(m4.guide_tr.assumptions, ' '), s{1});
            end
            for s = [gear.en, planetary.en, {'This design has z_s = 35, z_p = 70: both have at least 18 teeth, free of undercut.'}]
                tc.verifySubstring(strjoin(m4.guide_en.assumptions, ' '), s{1});
            end
            % M4's search starts the sun and the planet at 17, the marginal count; its
            % selection names no first stage, which it does not have
            m4 = entryOf(tc.Coax.trace, 'teeth.rules');
            verifySays(tc, strjoin(m4.guide_en.assumptions, ' '), {'z_s', 'z_p', 17, 'range'});
            verifySays(tc, strjoin(m4.guide_tr.assumptions, ' '), {'z_s', 'z_p', 17, 'aralık', ...
                'alttan kesil', 'sınır', 'varsayım'});
            sel = entryOf(tc.Coax.trace, 'select');
            for lang = {'tr', 'en'}
                g = sel.(['guide_' lang{1}]);
                txt = strjoin([g.purpose, g.method, g.meaning, g.assumptions], ' ');
                tc.verifyFalse(contains(txt, {'birinci kademe', 'first stage', 'first-stage', 'n_offset', ...
                    'a_1,min', 'kaçıklı', 'offset'}), [lang{1} ': ' txt]);
            end
            verifySays(tc, strjoin(sel.guide_en.assumptions, ' '), {'hunting', 'sun', 'planet', 'ring', ...
                'mesh', 'none'});
            verifySays(tc, strjoin(sel.guide_tr.purpose, ' '), {'kademe', 'çevre hızı', 'sınır'});
        end

        function testPlanetaryStageDefinesItsRatingFactors(tc)
            % a planetary stage defines its rating factors in its own method, whatever
            % stage comes before: M4's first stage is planetary, and its method names
            % Z_H, N_F and Y_ST, with h, Y_FS and Y_M; the root stress carries K_Fα = K_Hα,
            % the root relation is cited as of the DIN 3990-3 method C type and Y_M by its
            % place in ISO 6336-3:2019 (Annex B)
            e = entryOf(tc.Coax.trace, 'stage1');
            for lang = {'tr', 'en'}
                method = strjoin(e.(['guide_' lang{1}]).method, ' ');
                for s = {'Z_H,j', 'Z_E', 'Z_NT', 'Z_LvR', 'Y_FS = 3', 'N_F = (b_1/h)²', 'h = 2', 'Y_ST = 2', ...
                        'Y_M', 'K_Fα = K_Hα', 'DIN 3990-3', 'ISO 6336-3:2019'}
                    tc.verifySubstring(method, s{1}, lang{1});
                end
                tc.verifyFalse(contains(method, 'ISO 6336-5:2016, iki yönlü'), lang{1});
                tc.verifyFalse(contains(method, 'reversed load'), lang{1});
            end
            verifySays(tc, strjoin(e.guide_en.method, ' '), {'ISO 6336-3', 'Y_M', 'stress'});
            verifySays(tc, strjoin(e.guide_tr.method, ' '), {'ISO 6336-3', 'Y_M', 'gerilme'});
            s1 = entryOf(tc.Study.trace, 'stage1');
            tc.verifyTrue(any(contains(s1.guide_en.design, '·K_Fβ·K_Fα = ')));
            tc.verifyFalse(any(contains(s1.guide_en.design, '·K_Fβ·K_Hα')));
        end

        function testReadingsNameWhatMovesThem(tc)
            % the reading of the heaviest parts names what drives each of them (the
            % propeller shaft's share of the shafts and its loads, the carrier's planet
            % circle and pin); the bearings compare a life by its margin in load; the
            % critical speeds say that the propeller's margin is that of the
            % translational mode
            % The propeller shaft is sized by the check of layout.shafts that governs it,
            % here its fatigue check n_f,prop, whose margin the reading gives; M_gyro
            % enters only its limit-load check. The housing's envelope D_z is set by the
            % ring in both designs.
            mass = @(res) strjoin(entryOf(res.trace, 'mass').guide_en.meaning, ' ');
            for res = {tc.Study, '21'; tc.Coax, '7.4'}'
                % n_f,prop governs: the smallest margin of the propeller shaft's checks
                c = entryOf(res{1}.trace, 'layout.shafts').checks;
                c = c(endsWith({c.quantity}, ',prop'));
                [~, j] = min([c.value] ./ [c.limit]);
                tc.verifyEqual(c(j).quantity, 'n_f,prop');
                tc.verifyEqual(gbd.ui.fmt(100 * (c(j).value / c(j).limit - 1), 'en', 'Significant', 2), res{2});
            end
            prop = [' Its diameter is set by the fatigue check n_f,prop (margin %s %%): the steady bending moment ' ...
                'M_alt,prop = M_1P + m_p·g·a_p/1000 at the outer bearing, which the rotating shaft sees as fully ' ...
                'reversed bending, the torque T_prop,design and the thrust F_thrust (its axial mean stress); the ' ...
                'stages do not size it, and M_gyro enters only its limit-load checks.'];
            verifySays(tc, mass(tc.Study), {'m_housing', 'm_shafts', 'm_gear', 'D_z', 'D_h', 'a_1', 'L_g', ...
                'm_shaft,prop', 15.082, 'kg', 19, 14.802, 7.7586, 9.9, 12.485, 84, 'mass', 'diameter', ...
                'ring', 'centre distance', 'face width', 'propeller shaft', sprintf(prop, '21')});
            verifySays(tc, mass(tc.Coax), {'m_carrier', 'm_housing', 'm_shafts', 'd_s', 'd_p', 't_c', ...
                'd_pin', 'D_z', 'D_h', 'L_g', 'm_shaft,prop', 20.872, 'kg', 25, 13.8, 17, 12.897, 16, 2, ...
                0.25, 12.485, 97, 'mass', 'planet', 'face width', 'pin', 'diameter', 'bearing', ...
                sprintf(prop, '7.4')});
            verifySays(tc, strjoin(entryOf(tc.Study.trace, 'mass').guide_tr.meaning, ' '), {'m_shaft,prop', ...
                'm_shafts', 'n_f,prop', 'M_alt,prop', 'M_1P', 'm_p', 'a_p', 'T_prop,design', 'F_thrust', ...
                'M_gyro', 12.485, 'kg', 84, 21, 1000, 'pervane mili', 'yorulma', 'rulman', 'diş dibi', ...
                'tork', 'itki'});
            tc.verifyFalse(contains(mass(tc.Study), 'L_p'));
            % M1's envelope is the ring's because the ring's outer diameter exceeds the
            % gear's tip circle in the study's rows (D_h against d_2 + 2·m_n)
            e = entryOf(tc.Study.trace, 'mass');
            tc.verifyGreaterThanOrEqual(valueOf(e.outputs, 'D_h'), valueOf(e.inputs, 'd_2') + 2 * valueOf(e.inputs, 'm_n'));
            verifySays(tc, strjoin(entryOf(tc.Study.trace, 'mass').guide_tr.meaning, ' '), {'m_housing', ...
                'D_h', 'D_z', 'a_1', 'L_g', 'çember', 'eksen aralığı'});
            b = strjoin(entryOf(tc.Study.trace, 'layout.bearings').guide_en.meaning, ' ');
            tc.verifySubstring(b, 'L_10,mis = 20,286 h ≥ 12,000 h: margin 69 % (17 % in load)');
            verifySays(tc, b, {'L_10,mis', 69, 10, 3, 17, 'life', 'planet', 'bearing', 'only'});
            verifySays(tc, b, {'DN_in', 968000, 'mm·rpm', 2000000, 52});
            c = strjoin(entryOf(tc.Study.trace, 'layout.critical').guide_en.meaning, ' ');
            tc.verifySubstring(c, 'n_crit,prop = 5,372.9 rpm ≥ 2,060.4 rpm: margin 161 %');
            verifySays(tc, c, {'inertia', 'propeller', 'backward whirl', 'half', 'forward whirl'});
            verifySays(tc, c, {'propeller shaft', 'decrease'});
            c = strjoin(entryOf(tc.Study.trace, 'layout.critical').guide_tr.meaning, ' ');
            verifySays(tc, c, {'dönme', 'devir'});
            verifySays(tc, c, {'pervane mili', 'dönme'});
            % the planet bearing's ratings rest on γ = D_w/D_pw = 0.160 in both designs,
            % which the note's sentence on ISO 281:2007 Table 7 assumes
            for res = {tc.Study, tc.Coax}
                o = entryOf(res{1}.trace, 'layout.bearings').outputs;
                tc.verifyEqual(valueOf(o, 'D_w') / valueOf(o, 'D_pw'), 0.160, 'AbsTol', 5e-4);
            end
            verifySays(tc, gbd.arch.entries.ratingBasis('en', 0.2), {'ISO/TR 1281-1', 'ISO 281', 'f_c', 88, ...
                7});
            verifySays(tc, gbd.arch.entries.ratingBasis('tr', 0.2), {'ISO/TR 1281-1', 'ISO 281', 'f_c', 88, ...
                7});
        end

        function testPrintedArithmeticComputesTheResult(tc)
            % the substituted part of every English relation of the study's, the coaxial
            % case's, M2's, M0's and M3's guides (M2's tagged symbols N,1 and m,2 substituted whole),
            % evaluated (thousands separators, ·, −, √, powers, °,
            % ⌈⌉, ⌊⌋, |x| and π translated), gives the printed result within the rounding of its
            % five-significant-digit operands and of the result: the bound is the sum of
            % the changes each operand makes when it moves by half a unit of its fifth
            % significant digit, with half a unit of the result's fifth. A relation whose printed text is wrong while its function is right
            % (shown, as the function gives the row) fails here: the first case below
            % shows it. No line is exempt.
            V = gbd.trace.guideValues({'T', 388.483, 'N·m', 'iz: a'}, {'d_1', 64.18706, 'mm'; ...
                'F_t1', 2000 * 388.483 / 64.18706, 'N'});
            wrong = gbd.trace.guideCalc(V, {{'Kuvvet.', 'Force.', {'F_t1', '1000·T/d_1', ...
                @(v) 2000 * v('T') / v('d_1')}}}, 'en');
            lines = strsplit(wrong{1}, newline);
            [ok, got] = arithmeticHolds(lines{2});
            tc.verifyFalse(ok, sprintf('a wrong relation text passes (%g)', got));
            n = 0;
            for res = {tc.Study, tc.Coax, tc.Two, tc.Offset, tc.Three}
                for e = reshape(res{1}.trace, 1, [])
                    for item = e.guide_en.design
                        lines = strsplit(item{1}, newline);
                        for line = lines(2:end)
                            if numel(strsplit(line{1}, ' = ')) < 4
                                continue                     % no substituted part
                            end
                            [ok, got, want, bound] = arithmeticHolds(line{1});
                            tc.verifyTrue(ok, sprintf('%s: %s (evaluates to %.6g, prints %.6g, bound %.3g)', ...
                                e.id, line{1}, got, want, bound));
                            n = n + 1;
                        end
                    end
                end
            end
            tc.verifyGreaterThan(n, 300);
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
            verifySays(tc, textOf(gbd.report.entryHtml(e, 1, 'en', [], 'lang')), {'ISO 6336-5', 'steel', ...
                gbd.ui.readableText('gear_steel', 'en')});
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
            verifySays(tc, entryOf(tc.Study.trace, 'stage1').note_en, {'ISO 6336-5', 'gear', 'steel', ...
                'input', 'selected'});
            defs = gbd.params.definitions();
            d = defs(strcmp({defs.id}, 'gear_steel'));
            tc.verifyEqual({d.label_tr, d.label_en}, {'Dişli çeliği', 'Gear steel'});
        end
    end
end

function s = whyOf(res, lang)
% The last sentence of the reading of arch.select of res in lang: why the first leads.
e = entryOf(res.trace, 'arch.select');
s = e.(['guide_' lang]).meaning{end};
end

function [ok, got, want, bound] = arithmeticHolds(line)
% Whether the substituted part of an English relation "lead = expression = substituted =
% result unit" evaluates to its printed result within the rounding of its numbers: got
% is the value of the substituted part, want the printed result, bound the sum of the
% changes each number of the substituted part makes when it moves by half a unit of its
% fifth significant digit, with half a unit of the result's fifth significant digit.
seg = strsplit(line, ' = ');
text = regexp(seg{end}, '-?\d+(?:,\d{3})*(?:\.\d+)?(?:·10⁻?[⁰¹²³⁴⁵⁶⁷⁸⁹]+)?', 'match', 'once');
want = numberOf(text);
expr = translated(seg{end - 1});
got = evaluated(expr);
bound = halfUnit(want);
[nums, at, to] = regexp(expr, '\d+(\.\d+)?', 'match', 'start', 'end');
for k = 1:numel(nums)
    x = str2double(nums{k});
    moved = [expr(1:at(k) - 1) sprintf('%.17g', x + halfUnit(x)) expr(to(k) + 1:end)];
    bound = bound + abs(evaluated(moved) - got);
end
ok = isfinite(got) && abs(got - want) <= bound + 1e-9 * max(1, abs(want));
end

function s = translated(s)
% The substituted part of an English relation as a MATLAB expression.
s = regexprep(s, '(?<=\d),(?=\d{3}(?!\d))', '');
s = regexprep(s, '√(\d+(\.\d+)?)', 'sqrt($1)');
sup = '⁻⁰¹²³⁴⁵⁶⁷⁸⁹';
plain = '-0123456789';
[runs, at, to] = regexp(s, ['[' sup ']+'], 'match', 'start', 'end');
for k = numel(runs):-1:1
    p = arrayfun(@(c) plain(sup == c), runs{k});
    s = [s(1:at(k) - 1) '^(' p ')' s(to(k) + 1:end)];
end
pairs = {'·', '*'; '−', '-'; '√', 'sqrt'; 'π', 'pi'; '°', '*pi/180'; '⌈', 'ceil('; '⌉', ')'; ...
    '⌊', 'floor('; '⌋', ')'};
for k = 1:size(pairs, 1)
    s = strrep(s, pairs{k, 1}, pairs{k, 2});
end
s = regexprep(s, '\|([^|]*)\|', 'abs($1)');      % |x|, as the guide writes an absolute value
end

function y = evaluated(expr)
% The value of a MATLAB expression; NaN when it cannot be evaluated.
try
    f = str2func(['@() ' expr]);
    y = double(f());
catch
    y = NaN;
end
if ~isscalar(y)
    y = NaN;
end
end

function x = numberOf(text)
% An English number of a guide, with a power of ten written after '·10'.
parts = strsplit(text, '·10');
x = str2double(strrep(parts{1}, ',', ''));
if numel(parts) > 1
    sup = '⁻⁰¹²³⁴⁵⁶⁷⁸⁹';
    plain = '-0123456789';
    x = x * 10^str2double(arrayfun(@(c) plain(sup == c), parts{2}));
end
end

function d = halfUnit(x)
% Half a unit of the fifth significant digit of x, the integer part never rounded.
if x == 0
    d = 0;
else
    d = 0.5 * 10^(min(floor(log10(abs(x))), 4) - 4);
end
end
