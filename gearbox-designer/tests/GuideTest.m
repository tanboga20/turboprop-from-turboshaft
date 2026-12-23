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
                tc.verifyEqual({res.trace.id}, withSizes(ids, res));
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
                'stage1', ['d_1 | d_2 | a_1 | b_1 | v_1 | F_t1 | F_r1 | F_a1 | N_L,1 | N_L,2 | ' ...
                    'Z_NT,1 | Y_NT,1 | Z_NT,2 | Y_NT,2 | σ_H | S_H | S_H,full | K_Hβ,lim | h | ' ...
                    'N_F | K_Fβ | σ_F,1 | σ_F,2 | S_F,1 | S_F,2 | S_F,1,full | S_F,2,full | ' ...
                    'S_H,st | S_F,1,st | S_F,2,st']
                'stage2', ['T_s | n_s | d_s | d_p | d_r | b_2 | g_post | n_c | n_p,rel | v_sp | ' ...
                    'F_t2 | N_L,sun | N_L,planet | N_L,ring | Z_NT,sun | Y_NT,sun | ' ...
                    'Z_NT,planet | Y_NT,planet | Z_NT,ring | Y_NT,ring | σ_H,sp | S_H,sp | ' ...
                    'S_H,sp,full | K_Hβ,lim,sp | h | N_F | K_Fβ,sp | σ_F,1,sp | σ_F,2,sp | ' ...
                    'S_F,1,sp | S_F,2,sp | S_F,1,sp,full | S_F,2,sp,full | σ_H,pr | S_H,pr | ' ...
                    'S_H,pr,full | K_Hβ,lim,pr | K_Fβ,pr | σ_F,1,pr | σ_F,2,pr | S_F,1,pr | ' ...
                    'S_F,2,pr | S_F,1,pr,full | S_F,2,pr,full | S_H,sp,st | S_F,1,sp,st | ' ...
                    'S_F,2,sp,st | S_H,pr,st | S_F,1,pr,st | S_F,2,pr,st']
                'layout.shafts', ['L_1 | M_in | M_mid | M_alt,prop | M_lim,prop | W_b,in | W_t,in | A_in | ' ...
                    'σ_a,in | σ_m,in | k_b,in | S_e,in | n_f,in | σ_lim,in | n_y,in | n_u,in | ' ...
                    'W_b,mid | W_t,mid | A_mid | σ_a,mid | σ_m,mid | k_b,mid | S_e,mid | n_f,mid | ' ...
                    'σ_lim,mid | n_y,mid | n_u,mid | W_b,prop | W_t,prop | A_prop | σ_a,prop | ' ...
                    'σ_m,prop | k_b,prop | S_e,prop | n_f,prop | σ_lim,prop | n_y,prop | ' ...
                    'n_u,prop']
                'layout.bearings', ['D_or | D_w | D_pw | Z_w | L_w | d_pin | C | C_0 | F_gear | r_c | ω_c | ' ...
                    'F_c | P_100 | L_10,100 | P_1 | L_10,1 | P_2 | L_10,2 | P_3 | L_10,3 | L_10,mis | ' ...
                    's_0 | DN_planet | ψ | F_w,lim | R_prop,outer,lim | R_prop,inner,lim | F_w,1g | ' ...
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
                    'F_t1 | N_L,sun | N_L,planet | N_L,ring | Z_NT,sun | Y_NT,sun | ' ...
                    'Z_NT,planet | Y_NT,planet | Z_NT,ring | Y_NT,ring | σ_H,sp | S_H,sp | ' ...
                    'S_H,sp,full | K_Hβ,lim,sp | h | N_F | K_Fβ,sp | σ_F,1,sp | σ_F,2,sp | ' ...
                    'S_F,1,sp | S_F,2,sp | S_F,1,sp,full | S_F,2,sp,full | σ_H,pr | S_H,pr | ' ...
                    'S_H,pr,full | K_Hβ,lim,pr | K_Fβ,pr | σ_F,1,pr | σ_F,2,pr | S_F,1,pr | ' ...
                    'S_F,2,pr | S_F,1,pr,full | S_F,2,pr,full | S_H,sp,st | S_F,1,sp,st | ' ...
                    'S_F,2,sp,st | S_H,pr,st | S_F,1,pr,st | S_F,2,pr,st']
                'layout.shafts', ['M_alt,prop | M_lim,prop | W_b,in | W_t,in | A_in | σ_a,in | σ_m,in | ' ...
                    'k_b,in | S_e,in | n_f,in | σ_lim,in | n_y,in | n_u,in | W_b,prop | W_t,prop | A_prop | ' ...
                    'σ_a,prop | σ_m,prop | k_b,prop | S_e,prop | n_f,prop | σ_lim,prop | ' ...
                    'n_y,prop | n_u,prop']
                'layout.bearings', ['D_or | D_w | D_pw | Z_w | L_w | d_pin | C | C_0 | F_gear | r_c | ω_c | ' ...
                    'F_c | P_100 | L_10,100 | P_1 | L_10,1 | P_2 | L_10,2 | P_3 | L_10,3 | L_10,mis | ' ...
                    's_0 | DN_planet | ψ | F_w,lim | R_prop,outer,lim | R_prop,inner,lim | F_w,1g | ' ...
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
                    'F_t1 | N_L,sun | N_L,planet | N_L,ring | Z_NT,sun | Y_NT,sun | ' ...
                    'Z_NT,planet | Y_NT,planet | Z_NT,ring | Y_NT,ring | σ_H,sp | S_H,sp | ' ...
                    'S_H,sp,full | K_Hβ,lim,sp | h | N_F | K_Fβ,sp | σ_F,1,sp | σ_F,2,sp | ' ...
                    'S_F,1,sp | S_F,2,sp | S_F,1,sp,full | S_F,2,sp,full | σ_H,pr | S_H,pr | ' ...
                    'S_H,pr,full | K_Hβ,lim,pr | K_Fβ,pr | σ_F,1,pr | σ_F,2,pr | S_F,1,pr | ' ...
                    'S_F,2,pr | S_F,1,pr,full | S_F,2,pr,full | S_H,sp,st | S_F,1,sp,st | ' ...
                    'S_F,2,sp,st | S_H,pr,st | S_F,1,pr,st | S_F,2,pr,st']
                'stage2', ['T_s2 | n_s2 | T_s2,i1 | T_s | n_s | d_s | d_p | d_r | b_2 | g_post | ' ...
                    'n_c | n_p,rel | v_sp | F_t2 | N_L,sun | N_L,planet | N_L,ring | ' ...
                    'Z_NT,sun | Y_NT,sun | Z_NT,planet | Y_NT,planet | Z_NT,ring | Y_NT,ring | ' ...
                    'σ_H,sp | S_H,sp | S_H,sp,full | K_Hβ,lim,sp | h | N_F | K_Fβ,sp | ' ...
                    'σ_F,1,sp | σ_F,2,sp | S_F,1,sp | S_F,2,sp | S_F,1,sp,full | ' ...
                    'S_F,2,sp,full | σ_H,pr | S_H,pr | S_H,pr,full | K_Hβ,lim,pr | K_Fβ,pr | ' ...
                    'σ_F,1,pr | σ_F,2,pr | S_F,1,pr | S_F,2,pr | S_F,1,pr,full | ' ...
                    'S_F,2,pr,full | S_H,sp,st | S_F,1,sp,st | S_F,2,sp,st | S_H,pr,st | ' ...
                    'S_F,1,pr,st | S_F,2,pr,st']
                'layout.shafts', ['M_alt,prop | M_lim,prop | W_b,in | W_t,in | A_in | σ_a,in | σ_m,in | ' ...
                    'k_b,in | S_e,in | n_f,in | σ_lim,in | n_y,in | n_u,in | W_b,mid | W_t,mid | A_mid | ' ...
                    'σ_a,mid | σ_m,mid | k_b,mid | S_e,mid | n_f,mid | σ_lim,mid | n_y,mid | n_u,mid | ' ...
                    'W_b,prop | W_t,prop | A_prop | σ_a,prop | σ_m,prop | k_b,prop | S_e,prop | n_f,prop | ' ...
                    'σ_lim,prop | n_y,prop | n_u,prop']
                'layout.bearings', ['D_or,1 | D_w,1 | D_pw,1 | Z_w,1 | L_w,1 | d_pin,1 | C,1 | C_0,1 | ' ...
                    'F_gear,1 | r_c,1 | ω_c,1 | F_c,1 | P_100,1 | L_10,100,1 | P_1,1 | L_10,1,1 | P_2,1 | ' ...
                    'L_10,2,1 | P_3,1 | L_10,3,1 | L_10,mis,1 | s_0,1 | DN_planet,1 | ψ,1 | D_or,2 | D_w,2 | ' ...
                    'D_pw,2 | Z_w,2 | L_w,2 | d_pin,2 | C,2 | C_0,2 | F_gear,2 | r_c,2 | ω_c,2 | F_c,2 | ' ...
                    'P_100,2 | L_10,100,2 | P_1,2 | L_10,1,2 | P_2,2 | L_10,2,2 | P_3,2 | L_10,3,2 | ' ...
                    'L_10,mis,2 | s_0,2 | DN_planet,2 | ψ,2 | F_w,lim | R_prop,outer,lim | R_prop,inner,lim | ' ...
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
                'stage1', ['d_1 | d_2 | a_1 | b_1 | v_1 | F_t1 | F_r1 | F_a1 | N_L,1 | N_L,2 | ' ...
                    'Z_NT,1 | Y_NT,1 | Z_NT,2 | Y_NT,2 | σ_H | S_H | S_H,full | K_Hβ,lim | h | ' ...
                    'N_F | K_Fβ | σ_F,1 | σ_F,2 | S_F,1 | S_F,2 | S_F,1,full | S_F,2,full | ' ...
                    'S_H,st | S_F,1,st | S_F,2,st']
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
                'stage1', ['T_path | d_1 | d_2 | a_1 | b_1 | v_1 | F_t1 | F_r1 | F_a1 | N_L,1 | ' ...
                    'N_L,2 | Z_NT,1 | Y_NT,1 | Z_NT,2 | Y_NT,2 | σ_H | S_H | S_H,full | ' ...
                    'K_Hβ,lim | h | N_F | K_Fβ | σ_F,1 | σ_F,2 | S_F,1 | S_F,2 | S_F,1,full | ' ...
                    'S_F,2,full | S_H,st | S_F,1,st | S_F,2,st']
                'stage2', ['T_s2 | n_s2 | T_s2,u1 | d_3 | d_4 | a_2 | b_2 | v_2 | F_t2 | F_r2 | ' ...
                    'F_a2 | N_L,3 | N_L,4 | Z_NT,3 | Y_NT,3 | Z_NT,4 | Y_NT,4 | σ_H | S_H | ' ...
                    'S_H,full | K_Hβ,lim | h | N_F | K_Fβ | σ_F,3 | σ_F,4 | S_F,3 | S_F,4 | ' ...
                    'S_F,3,full | S_F,4,full | S_H,st | S_F,3,st | S_F,4,st']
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
            tc.verifyEqual(ids, withSizes({'derived.torque', 'derived.ratio', 'derived.tip', 'arch.screen', ...
                'teeth.rules', 'stage1', 'stage2', 'layout.shafts', 'layout.bearings', 'layout.critical', ...
                'mass', 'select', 'arch.select'}, res));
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
            tc.verifyEqual({res.trace.id}, withSizes({'derived.torque', 'derived.ratio', 'derived.tip', 'arch.screen', ...
                'teeth.rules', 'stage1', 'stage2', 'layout.shafts', 'layout.bearings', 'layout.critical', ...
                'mass', 'select', 'arch.select'}, res));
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
            tc.verifyEqual({res.trace.id}, withSizes({'derived.torque', 'derived.ratio', 'derived.tip', 'arch.screen', ...
                'teeth.rules', 'stage1', 'stage2', 'layout.offset', 'layout.shafts', 'layout.bearings', ...
                'layout.critical', 'mass', 'select', 'arch.select'}, res));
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
            tc.verifyFalse(any(contains(e.guide_en.meaning, 'the tip Mach number in cruise')));
        end

        function testSelectionNamesWhatDecided(tc)
            % the reading of select names what decided the choice: in the study the band
            % and the ratio error (the stand-in cases below cover the hunting preference); in M4's coaxial case the lightest design is
            % selected and no lever is named
            g = entryOf(tc.Study.trace, 'select');
            tc.verifySubstring(strjoin(g.guide_en.meaning, ' '), 'Two things decided this choice');
            tc.verifySubstring(strjoin(g.guide_tr.meaning, ' '), 'Bu seçimi iki şey belirledi');
            verifySays(tc, strjoin(g.guide_en.meaning, ' '), {0.5, 'kg', 'band', 'ratio', 'selected', ...
                'design', 'lightest'});
            verifySays(tc, strjoin(g.guide_tr.meaning, ' '), {0.5, 'kg', 'seçilen', 'bant', 'oran', ...
                'tasarım', 'en hafif'});
            g = entryOf(tc.Coax.trace, 'select');
            verifySays(tc, strjoin(g.guide_en.meaning, ' '), {'selected', 'design', 'lightest'});
            verifySays(tc, strjoin(g.guide_tr.meaning, ' '), {'seçilen', 'tasarım', 'en hafif'});
            tc.verifyFalse(contains(strjoin(g.guide_en.meaning, ' '), 'Two things decided this choice'));
            tc.verifyFalse(contains(strjoin(g.guide_tr.meaning, ' '), 'Bu seçimi iki şey belirledi'));
        end

        function testArchitectureSelectionIsTheLastStep(tc)
            % arch.select of an automatic run has its guide, and its next step says that
            % it is the last step of the run
            e = entryOf(tc.Auto.trace, 'arch.select');
            verifyGuide(tc, e);
            tc.verifySubstring(strjoin(e.guide_tr.next, ' '), 'son adımıdır');
            verifySays(tc, strjoin(e.guide_en.next, ' '), {'last', 'step'});
            verifySays(tc, e.guide_en.design{startsWith(e.guide_en.design, 'S2')}, {'first', 'm_total', 50, 'kg'});
            % the architecture shown with no suffix after its code, the count of the band
            % in the right number, and why the shown one comes before the next
            verifySays(tc, strjoin(e.guide_tr.meaning, ' '), {1, 'mimari', 'bant'});
            verifySays(tc, strjoin(e.guide_en.meaning, ' '), {1, 'architecture', 'band'});
            verifySays(tc, strjoin(e.guide_en.meaning, ' '), {2.00, 'kg', 52, 'lightest', 'band'});
            verifySays(tc, strjoin(e.guide_tr.meaning, ' '), {52, 'kg'});
            % the order of the criteria
            verifySays(tc, strjoin(e.guide_tr.method, ' '), {0.5, 'kg', 'bant', 'kavrama', 'hunting', ...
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
            % the Turkish line of a ranked candidate
            e = entryOf(gbd.run(S, 'Catalog', stubCatalog(spec)).trace, 'arch.select');
            verifySays(tc, strjoin(e.guide_tr.design, ' '), {'birinci', 'm_total', 50, 'kg', 0.1, 'hunting', 'yok'});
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
            % the floating input shaft in M4
            verifySays(tc, g(tc.Study, 'layout.critical', 'en', 'method'), {'two', 'bearing'});
            verifySays(tc, g(tc.Study, 'layout.critical', 'tr', 'method'), {'mesnet', 'rulman'});
            tc.verifyFalse(contains(g(tc.Study, 'layout.critical', 'en', 'method'), 'spline'));
            tc.verifyFalse(contains(g(tc.Study, 'layout.critical', 'tr', 'method'), 'yiv'));
            verifySays(tc, g(tc.Coax, 'layout.critical', 'en', 'method'), {'spline', 'floating'});
            verifySays(tc, g(tc.Coax, 'layout.critical', 'tr', 'method'), {'yüzer', {'spline', 'kama'}});
            % 1.07 of the propeller QJ explained where M4 and M2, without a gear shaft, first
            % use it, and once where a gear shaft comes before
            for res = {tc.Coax, tc.Two}
                verifySays(tc, g(res{1}, 'layout.bearings', 'en', 'method'), {'F_thrust,j', 't_Fj', 1.07, ...
                    'SKF', 'bearing'});
                verifySays(tc, g(res{1}, 'layout.bearings', 'tr', 'method'), {'F_thrust,j', 't_Fj', 1.07, ...
                    'yalnız', 'SKF', 'rulman'});
            end
            for res = {tc.Study, tc.Coax, tc.Two}
                for lang = {'en', 'tr'}
                    tc.verifyEqual(numel(strfind(g(res{1}, 'layout.bearings', lang{1}, 'method'), 'SKF')), 1, lang{1});
                end
            end
            tc.verifySubstring(g(tc.Study, 'layout.bearings', 'en', 'method'), 'P_j,QJ = 1.07·F_thrust,j,  P_0,QJ = F_thrust');
            verifySays(tc, g(tc.Study, 'layout.bearings', 'tr', 'method'), {'F_a,x', 1.07, 'yalnız'});
            tc.verifyFalse(contains(g(tc.Study, 'layout.bearings', 'tr', 'method'), {'F_a,x''tir', 'P_0,b''den'}));
            % where the shaft diameters of the main bearings come from
            verifySays(tc, g(tc.Study, 'layout.bearings', 'en', 'next'), {'mass', 'bearing', 'diameter', ...
                'pin', 'shaft'});
            verifySays(tc, g(tc.Study, 'layout.bearings', 'tr', 'next'), {'rulman', 'kütle', 'pim', 'mil'});
            % the reading of the mission profile: the planet bearing passes only with it
            full = valueOf(entryOf(tc.Study.trace, 'layout.bearings').outputs, 'L_10,100');
            verifySays(tc, g(tc.Study, 'layout.bearings', 'en', 'meaning'), {'mission profile', 'L_10,100', ...
                'L_10,req', full, 12000, 'torque', 'planet', 'bearing', 'thanks to', 'change'});
            verifySays(tc, g(tc.Study, 'layout.bearings', 'tr', 'meaning'), {'görev profili', 'L_10,100', ...
                'L_10,req', full, 12000, 'tork', 'planet', 'rulman', 'sayesinde'});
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
                tc.verifyEqual(numel(strfind(m, gbd.ui.byLang(lang{1}, 'ucundan yüklenen kısa bir kiriş', ...
                    'a short beam loaded at its tip'))), 1, lang{1});
            end
            % the root stress item names its model, the load position stated once above
            verifySays(tc, g(tc.Coax, 'stage1', 'en', 'method'), {'DIN 3990-3', 'ISO 6336-3', 'ISO 6336-1', ...
                'Y_FS', 'Y_β', 'K_Fβ', 400, 8, 'root', 'stress', 'ring', 'assum', 'gear'});
            verifySays(tc, g(tc.Coax, 'stage1', 'tr', 'method'), {'DIN 3990-3', 'Y_FS', 'diş dibi', ...
                'gerilme', 'çember'});
            tc.verifySubstring(g(tc.Coax, 'stage1', 'tr', 'method'), '(ISO 6336-3:2019, madde 8; ISO 6336-1:2019)');
            for lang = {'en', 'tr'}
                tc.verifyFalse(contains(g(tc.Coax, 'stage1', lang{1}, 'method'), {'that model', 'bu modelin'}), lang{1});
            end
            % Turkish lists with decimals separated by semicolons
            tc.verifySubstring(g(tc.Study, 'derived.torque', 'tr', 'method'), 'T_design = max(T_TO; T_lim)');
            tc.verifySubstring(g(tc.Study, 'layout.critical', 'tr', 'method'), ...
                '0,75·ρ·π·d_1²·b_1/4; çark m_d,mid = 0,45·ρ·π·d_2²·b_1/4');
        end

        function testStudyFirstStageTangentialForce(tc)
            % the substituted tangential force of the study's first stage, in both languages
            % (d_1 = z_1·m_n/cos 15° by hand, whatever teeth the search has chosen)
            e = entryOf(tc.Study.trace, 'stage1');
            d = valueOf(e.inputs, 'z_1') * valueOf(e.outputs, 'm_n') / cosd(15);
            for lang = {'tr', 'en'}
                f = @(x) gbd.ui.fmt(x, lang{1});
                tc.verifyTrue(any(contains(e.(['guide_' lang{1}]).design, [newline ...
                    'F_t1 = 2000·T_design/d_1 = 2000·' f(388.483) '/' f(d) ' = ' f(2000 * 388.483 / d) ' N' newline])), ...
                    strjoin(e.(['guide_' lang{1}]).design, newline));
            end
        end

        function testFaceLoadFactorLimitOfEachMesh(tc)
            % K_Hβ,lim = K_Hβ (S_H/S_H,min)^2, the K_Hβ at which S_H would equal S_H,min,
            % an output row of each mesh; it is no less than K_Hβ, as every S_H reaches S_H,min
            s1 = entryOf(tc.Study.trace, 'stage1');
            s2 = entryOf(tc.Study.trace, 'stage2');
            x = @(e, name) valueOf(e.outputs, name);
            tc.verifyEqual(x(s1, 'K_Hβ,lim'), 1.15 * (x(s1, 'S_H') / 1.2)^2, 'RelTol', 1e-15);
            tc.verifyEqual(x(s2, 'K_Hβ,lim,sp'), 1.15 * (x(s2, 'S_H,sp') / 1.2)^2, 'RelTol', 1e-15);
            tc.verifyEqual(x(s2, 'K_Hβ,lim,pr'), 1.15 * (x(s2, 'S_H,pr') / 1.2)^2, 'RelTol', 1e-15);
            tc.verifyGreaterThanOrEqual([x(s1, 'K_Hβ,lim'), x(s2, 'K_Hβ,lim,sp'), x(s2, 'K_Hβ,lim,pr')], 1.15);
            m4 = entryOf(tc.Coax.trace, 'stage1');
            tc.verifyEqual(x(m4, 'K_Hβ,lim,sp'), 1.15 * (x(m4, 'S_H,sp') / 1.2)^2, 'RelTol', 1e-15);
            tc.verifyEqual(x(m4, 'K_Hβ,lim,pr'), 1.15 * (x(m4, 'S_H,pr') / 1.2)^2, 'RelTol', 1e-15);
            % each row follows its mesh's contact safety, and the units are those of a factor
            tc.verifyEqual(find(strcmp(s1.outputs.name, 'K_Hβ,lim')), find(strcmp(s1.outputs.name, 'S_H')) + 1);
            tc.verifyEqual(s1.outputs.unit{strcmp(s1.outputs.name, 'K_Hβ,lim')}, '–');
        end

        function testAssumptionsEachStepStates(tc)
            % the fixed assumptions of each step, in its guide in both languages
            gear = struct('tr', {{'yaklaşık 4. hassasiyet sınıfı (ISO 1328-1:2013)', 'tasarlanmış bir diş başı düzeltmesi', ...
                'rezonans oranı bu adımda hesaplanmaz', 'Gerçek değer şu sınırın altında kalmalıdır: K_Hβ,lim', ...
                'K_A = 1,25, tasarım torku T_design''a uygulanır', 'Görev profilinin göstermediği yükler', ...
                '12.000 saatlik ömre göre hesaplanır', 'görevin bütün basamaklarında aynı alınır', 'Z_LvR = 0,95 tek bir varsayımdır (Z_L·Z_v·Z_R)', ...
                'Seçilen tasarım bu değere duyarlıdır', 'ISO 53 A temel kremayerinden', 'x = 0', ...
                'taşlama çentiği yoktur', 'MQ sınıfında', 'Çekirdek sertliği en az 30 HRC', ...
                '(Z_W ve Z_X; ISO 6336-2:2019, madde 14)', 'yanakları da sertleştirilmiştir', ...
                '(Y_δrelT, Y_RrelT ve Y_X)', 'Rz 10 µm', 'modül en çok 5 mm', ...
                '8 mm modülde 0,97 olur (ISO 6336-3:2019, Tablo 5)', 'yaklaşık %3 iyimserdir', ...
                'büyüklüğü 3 değerini aşan tasarımlara da izin verilir (|ζ| > 3)', ...
                'Y_NT,st = 2,5', 'en çok 10³ çevrim için', 'Z_NT,st = 1,6 en çok 10⁵ çevrim için', ...
                'Diş dibinin statik kontrolü bu yüzden iyimserdir. Temas katsayısı bu çevrimlerde geçerlidir', ...
                '20 saniyelik bir aşırı torkta', 'Yenme (scuffing), mikro çukurlaşma ve yanak kırılması bu adımda hesaplanmaz', ...
                'Çevre hızı yüksekse dişlileri yenme sınırlayabilir', 'yağlama kontrolü değildir', 'Torklarda kayıp hesaba katılmaz'}}, ...
                'en', {{'accuracy grade 4 (ISO 1328-1:2013)', 'a designed tip relief', ...
                'The resonance ratio of the stage is not calculated in this step', ...
                'The real value must stay below this limit: K_Hβ,lim', 'K_A = 1.25 is applied to the design torque T_design', ...
                'the loads the mission profile does not show', 'for a life of 12,000 hours', 'stay the same in every step', ...
                'Z_LvR = 0.95 is one single assumption (Z_L·Z_v·Z_R)', 'The selected design is sensitive to this value', ...
                'ISO 53 A basic rack', 'x = 0', 'no grinding notch', 'For grade MQ', ...
                'The core hardness must be at least 30 HRC', '(Z_W and Z_X; ISO 6336-2:2019, clause 14)', ...
                'Both flanks are surface-hardened', '(Y_δrelT, Y_RrelT and Y_X)', 'Rz 10 µm', 'a module up to 5 mm', ...
                '0.97 at 8 mm (ISO 6336-3:2019, Table 5)', 'optimistic by about 3 %', ...
                'its size exceeds 3 are allowed too (|ζ| > 3)', 'Y_NT,st = 2.5', ...
                'holds up to 10³ cycles, in contact Z_NT,st = 1.6 up to 10⁵ cycles', 'In an overtorque of 20 seconds', ...
                'The static check of the root is therefore optimistic. The contact factor holds for these cycles', ...
                'Scuffing, micropitting and flank fracture are not calculated in this step', ...
                'At a high pitch line speed scuffing can become the limit', ...
                'is not a lubrication check', 'The torques leave out the losses'}});
            parallel = struct('tr', {{'temas izinin doğrulandığını ya da dişlere bombe ve helis düzeltmesi verildiğini', ...
                'f_ZCa = 1', 'üç boyutlu bir yük dağılımı hesabıyla', 'ISO 6336-2:2019, Tablo 3, ilk satır', ...
                'h_aP = 1·m_n, h_fP = 1,25·m_n ve ρ_fP = 0,38·m_n', 'pinyonda n_out·20/60, çarkta n_out·z_1/z_2·20/60'}}, ...
                'en', {{'a verified contact pattern, or crowning with a helix correction', 'f_ZCa = 1', ...
                'three-dimensional load distribution analysis', 'ISO 6336-2:2019, Table 3, first row', ...
                'h_aP = 1·m_n, h_fP = 1.25·m_n, ρ_fP = 0.38·m_n', 'the pinion n_out·20/60, the gear n_out·z_1/z_2·20/60'}});
            planetary = struct('tr', {{'Güneş dişlinin burulması, diş boyunca verilen bir helis düzeltmesiyle karşılanır', ...
                'Temas izi ideale yakındır', 'pim yalnız birkaç µm eğiktir', ...
                'yüzer bir güneş dişli ve esnek bir halka jantı', 'en az 3,5 modül kalınlığında bir jantla', ...
                'İçten kavramada planetin Z_B katsayısı 1 alınır', 'h_aP = 1·m, h_fP = 1,25·m ve ρ_fP = 0,38·m', ...
                'Y_NT,st,ring = 1,6', 'güneşte N·(n_s − n_c)·20/60, planette n_p,rel·20/60, halkada N·n_c·20/60', ...
                'tam diş başı yüksekliğiyle', 'planetin diş dibi yuvarlatmasına değebilir', ...
                'Bu adım bunu kontrol etmez', 'Yapılacak halkanın diş ucu bu yüzden kısaltılır', ...
                'en az 15 mm boşluk bırakılır (g_post,min)', 'bir standarttan gelmez', ...
                ['Planet sayısı ya da planetlerin çapı artınca boşluk daralır. O zaman daha büyük ve daha ağır bir modül ' ...
                'gerekir. Listedeki hiçbir modül yetmezse bu diş sayıları çıkarılır']}}, ...
                'en', {{'A helix correction along the teeth makes up for the torsion of the sun', 'The contact pattern is near-ideal', ...
                'the pin tilts by only a few µm', 'requires a floating sun and a flexible ring rim', ...
                'a rim of at least 3.5 modules', 'In the internal mesh the planet takes Z_B = 1', ...
                'h_aP = 1·m, h_fP = 1.25·m, ρ_fP = 0.38·m', 'for the ring Y_NT,st,ring = 1.6', ...
                'the sun N·(n_s − n_c)·20/60, the planet n_p,rel·20/60, the ring N·n_c·20/60', 'a full addendum', ...
                'can touch the root fillet of the planet', 'This step does not check it', ...
                'The ring that is made therefore has a shorter tip', 'At least 15 mm are left for the carrier post (g_post,min)', ...
                'not of a standard', ['With more or larger planets the gap shrinks. A larger and heavier module is then ' ...
                'needed. If no module of the list is enough, these tooth counts are dropped']}});
            z = cellfun(@(n) valueOf(entryOf(tc.Study.trace, 'stage2').inputs, n), {'z_s', 'z_p'});
            tc.verifyGreaterThanOrEqual(min(z), 18);
            steps = {
                'stage1', [gear.tr, parallel.tr], [gear.en, parallel.en]
                'stage2', [gear.tr, planetary.tr, {sprintf(['Bu tasarımın diş sayıları z_s = %d ve z_p = %d. Hiçbiri alttan ' ...
                              'kesik değildir, çünkü hepsinin en az 18 dişi vardır.'], z)}], ...
                          [gear.en, planetary.en, {sprintf(['The tooth counts of this design are z_s = %d and z_p = %d. ' ...
                              'None is undercut, because each has at least 18 teeth.'], z)}]
                'teeth.rules', {'z_min = 2/sin²(α_n) = 17,1', ['(α_n = 20°, Dudley''s Handbook of Practical Gear Design ' ...
                    'and Manufacture, bölüm 9.1.2)'], 'En çok 17 dişli olan alttan kesilir, 17 dişte kesilme çok azdır', ...
                    'Arama aralığı z_p için 15 dişten başlar. 15–17 dişli olanlar alttan kesiktir', ...
                    'Helisel bir dişli, alın kesitindeki eşdeğer düz dişliyle değerlendirilir', '(β = 15°, ', ...
                    'z_min = 2·cos(β)/sin²(α_t) = 15,5'}, ...
                    {'z_min = 2/sin²(α_n) = 17.1', ['(α_n = 20°, Dudley''s Handbook of Practical Gear Design and ' ...
                    'Manufacture, section 9.1.2)'], 'A gear of 17 teeth or fewer is undercut, at 17 teeth only slightly', ...
                    'The search range of z_p starts at 15 teeth. Gears of 15–17 teeth are undercut', ...
                    'A helical gear is judged by the equivalent spur gear', '(β = 15°, ', ...
                    'z_min = 2·cos(β)/sin²(α_t) = 15.5'}
                'layout.bearings', {'ikisi de gereken ömrü sağlamalıdır', 'L_10,mis ISO 281''in temel ömrüdür', ...
                    '(ISO 16281:2025)', '5–20 µm', 'Gövdenin payı ψ_h = 0,1 mrad bir varsayımdır', '1,16 mrad', ...
                    '(ISO 281:2007, bölüm 7.1.1, Tablo 7, PDF s. 22)', '2,5·D_w', 'pimin ve planetin deliğinin üstünde', ...
                    'en az 58 HRC', 'tek bir rulmanındır', '120 °C sıcaklıkta', 'Bir bölümün torku τ_j·T_design', ...
                    'Bu adım ana rulman seçmez', 'DN_max = 2.000.000 mm·rpm', ...
                    'DN değeri (DN_planet) yalnız gösterilir, sınırla (DN_max) karşılaştırılmaz'}, ...
                    {'both must reach the life asked for', 'L_10,mis is the basic life of ISO 281', ...
                    '(ISO 16281:2025)', '5–20 µm', 'The part of the housing, ψ_h = 0.1 mrad, is an assumption', '1.16 mrad', ...
                    '(ISO 281:2007, section 7.1.1, Table 7, PDF p. 22)', '2.5·D_w', 'directly on the pin', ...
                    'at least 58 HRC', 'that of a single bearing', 'to run at 120 °C', ...
                    'The torque of a part is τ_j·T_design', 'This step does not choose the main bearings', ...
                    'DN_max = 2,000,000 mm·rpm', '(DN_planet) is only shown, it is not compared with the limit (DN_max)'}
                'layout.shafts', {'Goodman doğrusuyla ve Marin katsayılarıyla', 'DIN 743', 'daha kalın mil verir', ...
                    'yalnız dayanıma göre', 'eğimi, sehimi ve yörünge dönmesi (whirl) burada kontrol edilmez', ...
                    'Tork sabit alınır', '(K_f = 2 ve K_fs = 1,6)', 'kamalı bölümler', 'Rulmanlar ve gövde rijit alınır', ...
                    'AMC 23.371 verir (EASA CS-23, Amendment 4)', '2·I_p·ω·Ω', 'pervanenin kutupsal atalet momenti', ...
                    'CS 23.371(a)(2), uçağın aynı anda 2,5 rad/s ile saptığını ve 1,0 rad/s ile yunusladığını'}, ...
                    {'Goodman line and the Marin factors', 'DIN 743', 'thicker shafts', 'strength alone', ...
                    'The slope, the deflection and the whirl of the shaft are not checked here', ...
                    'whether a bearing of that bore carries the load', 'The torque is taken as steady', ...
                    '(K_f = 2 and K_fs = 1.6)', 'splines', 'The bearings and the housing are taken as rigid', ...
                    'AMC 23.371 gives the calculation (EASA CS-23, Amendment 4)', '2·I_p·ω·Ω', ...
                    'polar moment of inertia of the propeller', ...
                    'CS 23.371(a)(2) assumes that the aircraft yaws at 2.5 rad/s and pitches at 1.0 rad/s at the same time'}
                'layout.critical', {'Rulmanlar ve gövde tam rijit alınır', 'gerçek kritik devir daha düşüktür', ...
                    'çapsal atalet momenti, jiroskopik etki ve yörünge dönmesi (whirl) hesaplanmaz', ...
                    'yaklaşık yarıya inebilirdi', 'ters yönlü yörünge dönmesi doğurup doğurmadığını kontrol etmez', ...
                    '“Burulma dinamiği” sayfası hesaplar'}, ...
                    {'taken as fully rigid', 'the real critical speed is lower', 'diametral moment of inertia of the propeller', ...
                    'whirl are not calculated', 'fall to about half', ...
                    'does not check whether an unbalance excites the backward whirl', 'on the page “Torsional dynamics”'}
                'select', {['Güneş-planet ve planet-halka kavramalarının ikisinde de diş sayılarının aralarında asal ' ...
                    'olması bir kural değil, bir tercihtir.'], ['Birinci kademe kavramasında diş sayılarının aralarında ' ...
                    'asal olması bir kuraldır.']}, ...
                    {['Hunting tooth counts in both the sun-planet and the planet-ring mesh are a preference, not a ' ...
                    'rule.'], 'Hunting tooth counts in the first-stage mesh are a rule.'}};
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
            for s = [gear.tr, planetary.tr, {'Bu tasarımın diş sayıları z_s = 33 ve z_p = 66. Hiçbiri alttan kesik değildir'}]
                % K_γ of three planets has a text of its own (gearlife_sharing_3)
                tc.verifySubstring(strjoin(m4.guide_tr.assumptions, ' '), strrep(s{1}, ...
                    'yüzer bir güneş dişli ve esnek bir halka jantı', 'Yüzer bir güneş ve esnek bir halka dişli jantı'));
            end
            for s = [gear.en, planetary.en, {'The tooth counts of this design are z_s = 33 and z_p = 66. None is undercut'}]
                tc.verifySubstring(strjoin(m4.guide_en.assumptions, ' '), s{1});
            end
            % M4's search starts the sun and the planet at 17, the marginal count; its
            % selection names no first stage, which it does not have
            m4 = entryOf(tc.Coax.trace, 'teeth.rules');
            verifySays(tc, strjoin(m4.guide_en.assumptions, ' '), {'z_s', 'z_p', 17, 'range'});
            verifySays(tc, strjoin(m4.guide_tr.assumptions, ' '), {'z_s', 'z_p', 17, 'aralık', ...
                'alttan kesil', 'sınır', 'arama'});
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
            prop = @(margin) {['The fatigue check sets the diameter of this shaft (n_f,prop, margin ' margin ' %)'], ...
                'M_alt,prop = M_1P + m_p·g·a_p/1000', 'T_prop,design', 'F_thrust', 'mean stress', ...
                'The gear stages do not make this shaft thicker', ...
                'The gyroscopic moment (M_gyro) enters only the checks at limit load'};
            % the three heaviest parts of the study with their masses and shares of the whole
            e = entryOf(tc.Study.trace, 'mass');
            T = e.outputs;
            total = valueOf(e.outputs, 'm_total');
            T = T(startsWith(T.name, 'm_') & strcmp(T.unit, 'kg') & ~ismember(T.name, {'m_total', 'm_misc', 'm_shaft,prop'}), :);
            [kg, j] = sort(cell2mat(T.value), 'descend');
            names = reshape(T.name(j(1:3)), 1, []);
            tc.verifyEqual(sort(names(1:2)), {'m_housing', 'm_shafts'});
            verifySays(tc, mass(tc.Study), [prop('21'), names, num2cell(kg(1:3)'), {100 * kg(1) / total, ...
                'D_z', 'D_h', 'a_1', 'L_g', 'm_shaft,prop', 'kg', 12.485, 84, 'mass', 'diameter', ...
                'ring', 'centre distance', 'face width', 'propeller shaft'}]);
            verifySays(tc, mass(tc.Coax), [prop('7.4'), {'m_carrier', 'm_housing', 'm_shafts', 'd_s', 'd_p', 't_c', ...
                'd_pin', 'D_z', 'D_h', 'L_g', 'm_shaft,prop', 17.431, 'kg', 23, 12.886, 17, 12.738, 2, ...
                0.25, 12.485, 97, 'mass', 'planet', 'face width', 'pin', 'diameter', 'bearing'}]);
            verifySays(tc, strjoin(entryOf(tc.Study.trace, 'mass').guide_tr.meaning, ' '), {'m_shaft,prop', ...
                'm_shafts', 'n_f,prop', 'M_alt,prop', 'M_1P', 'm_p', 'a_p', 'T_prop,design', 'F_thrust', ...
                'M_gyro', 12.485, 'kg', 85, 21, 1000, 'pervane mili', 'yorulma', 'rulman', ...
                'tork', 'itki'});
            tc.verifyFalse(contains(mass(tc.Study), 'L_p'));
            % M1's envelope is the ring's because the ring's outer diameter exceeds the
            % gear's tip circle in the study's rows (D_h against d_2 + 2·m_n)
            e = entryOf(tc.Study.trace, 'mass');
            tc.verifyGreaterThanOrEqual(valueOf(e.outputs, 'D_h'), valueOf(e.inputs, 'd_2') + 2 * valueOf(e.inputs, 'm_n'));
            verifySays(tc, strjoin(entryOf(tc.Study.trace, 'mass').guide_tr.meaning, ' '), {'m_housing', ...
                'D_h', 'D_z', 'a_1', 'L_g', 'çember', 'eksen aralığı'});
            b = strjoin(entryOf(tc.Study.trace, 'layout.bearings').guide_en.meaning, ' ');
            % both lives of the planet bearing: the life goes with the load to the power 10/3
            % (ISO 281); the shorter one is named with its margin in load
            o = entryOf(tc.Study.trace, 'layout.bearings').outputs;
            L = [valueOf(o, 'L_10,mis'), valueOf(o, 'L_nm')];
            verifySays(tc, b, {'L_10,mis', L(1), 100 * (L(1) / 12000 - 1), 100 * ((L(1) / 12000)^0.3 - 1), ...
                'L_nm', L(2), 100 * (L(2) / 12000 - 1), 12000, 'life', 'planet', 'bearing', 'only', 'load'});
            tc.verifySubstring(b, 'The check closest to its limit is L_nm');
            verifySays(tc, b, {'DN_in', 968000, 'mm·rpm', 2000000, 52});
            c = strjoin(entryOf(tc.Study.trace, 'layout.critical').guide_en.meaning, ' ');
            tc.verifySubstring(c, 'n_crit,prop = 5,372.9 rpm ≥ 2,060.4 rpm: margin 161 %');
            verifySays(tc, c, {'inertia', 'propeller', 'backward whirl', 'half', 'forward whirl'});
            verifySays(tc, c, {'propeller shaft', 'smaller'});
            c = strjoin(entryOf(tc.Study.trace, 'layout.critical').guide_tr.meaning, ' ');
            verifySays(tc, c, {'dönme', 'devir'});
            verifySays(tc, c, {'pervane mili', 'dönme'});
            % the planet bearing's ratings rest on γ = D_w/D_pw = 0.160 in both designs,
            % which the note's sentence on ISO 281:2007 Table 7 assumes
            for res = {tc.Study, tc.Coax}
                o = entryOf(res{1}.trace, 'layout.bearings').outputs;
                tc.verifyEqual(valueOf(o, 'D_w') / valueOf(o, 'D_pw'), 0.160, 'AbsTol', 5e-4);
            end
            for lang = {'en', 'tr'}
                verifySays(tc, gbd.arch.entries.ratingBasis(lang{1}, 0.2), {'ISO 281:2007', 'ISO 76:2006', '(12)', ...
                    'f_c', 88, 7, 'ISO 16281', 'L_nm'});
            end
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
            verifySays(tc, strjoin(e.guide_tr.assumptions, ' '), {'σ_Hlim', 1300, 'σ_Flim', 312, 'MPa', 'ML'});
            tc.verifySubstring(strjoin(e.guide_en.assumptions, ' '), 'grade ML');
            tc.verifyFalse(contains(strjoin(e.guide_en.assumptions, ' '), 'core hardness'));
            % the study's grade MQ keeps the source of rgb_inputs, its value
            st = entryOf(tc.Study.trace, 'stage1');
            tc.verifyEqual(st.inputs.source{strcmp(st.inputs.name, 'σ_Flim')}, 'varsayım: rgb_inputs.f.sFlim1');
            for id = {'stage1', 'stage2'}
                e = entryOf(tc.Study.trace, id{1});
                for lang = {'tr', 'en'}             % the grade sets both limits
                    verifySays(tc, strjoin(e.(['guide_' lang{1}]).assumptions, ' '), {'σ_Hlim', 'σ_Flim', ...
                        'ISO 6336-5', 1500, 500, 'MPa', 'MQ', gbd.ui.readableText('gear_steel', lang{1})}, id{1});
                end
            end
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
text = regexp(seg{end}, '[-−]?\d+(?:,\d{3})*(?:\.\d+)?(?:·10⁻?[⁰¹²³⁴⁵⁶⁷⁸⁹]+)?', 'match', 'once');
want = numberOf(text);
expr = translated(seg{end - 1});
got = evaluated(expr);
bound = halfUnit(want);
[nums, at, to] = regexp(expr, '(?<![A-Za-z\d.])\d+(\.\d+)?', 'match', 'start', 'end');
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
x = str2double(strrep(strrep(parts{1}, ',', ''), '−', '-'));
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
