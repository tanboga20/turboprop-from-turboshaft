function in = baseInputs(S)
%BASEINPUTS Inputs of the legacy sizing functions from the design parameters, for any architecture.
%   in = gbd.arch.baseInputs(S)
%
%   S holds the parameter values with the parameter ids as field names
%   (gbd.params.Registry toStruct). in starts from legacy rgb_inputs(), the verified
%   step 1.3 inputs and assumptions, without the tooth-count search ranges of M1
%   (z1_range, u1_range, zs_range, zp_range: each architecture searches its own ranges),
%   and takes from S:
%     T_PT      = T_design_Nm, the design torque max(T_TO, T_lim)           [N·m]
%     P         = T_design_Nm 2 pi n_out_rpm/60, the design power           [W]
%                 (the take-off power while no torque limit is above T_TO)
%     K_over    = K_transient
%     n_PT      = n_out_rpm,  n_prop = n_prop_rpm,  i_target = n_PT/n_prop
%     T_prop    = P/(2 pi n_prop/60)                                        [N·m]
%     M_1P      = the steady 1P bending moment of the T700 study (rgb_inputs M_1P,
%                 2000 N·m) times T_prop/T_prop,T700, the propeller torque over that of
%                 the study (rgb_inputs T_prop): the 1P moment comes from the propeller's
%                 own load, which grows with its torque, so a fixed value would be far too
%                 large for a small engine and too small for a large one. No input sets
%                 it; the study's torque gives the ratio 1 exactly, so the study keeps
%                 2000 N·m bit for bit
%     M_gyro    = M_gyro_Nm,  m_prop = prop_mass_kg,  Ip_prop = prop_Ip_kgm2,
%     thrust    = thrust_N; the thrust column of thrust_spectrum is scaled by
%                 thrust_N/20000 N, the legacy spectrum being that of 20 kN
%     N_list    = unique(planet_counts): each planet count once, ascending (a repeated
%                 count would be searched twice); Kgam = interp1([3 4 5],
%                 [1.00 1.15 1.19], N_list) (the K_gamma table of rgb_inputs)
%     L10_req   = L10_req_h
%     f.sHlim1 = f.sHlim2 and f.sFlim1 = f.sFlim2, the contact and bending fatigue
%                 limits of the gear_steel grade, case-carburised steel of ISO 6336-5
%                 (ISO 6336-5:2016, case-carburised steels, quality grades ML and MQ):
%                 carb_1500 grade MQ, 1500 and 500 MPa (the values of rgb_inputs),
%                 carb_1300 grade ML, 1300 and 312 MPa (gbd.arch.gearSteels)
%     m_max     = m_max_kg,  SH_min,  SF_min
%   Every other field keeps its rgb_inputs value. gbd.run builds the entries every run
%   starts with from in (gbd.arch.sharedEntries), gbd.arch.rank reads select_band from
%   it, and the shared blocks of the architectures (gbd.arch.stage, gbd.arch.layout)
%   take it as the in of the legacy functions they call. M1 adds its search ranges
%   (gbd.arch.m1.toLegacyInputs).
%
%   The derived values T_design_Nm and M_gyro_Nm are used as S holds them, so S must
%   come from one registry (its derived values agree with its inputs); the ratio and
%   the torques computed here follow from the speeds and T_design_Nm in S.
%   Error gbd:arch:steel when gear_steel names no grade of this list.

base = rgb_inputs();
in = rmfield(base, {'z1_range', 'u1_range', 'zs_range', 'zp_range'});

% Torques, power and speeds
in.n_PT = S.n_out_rpm;
in.n_prop = S.n_prop_rpm;
in.i_target = in.n_PT / in.n_prop;
in.T_PT = S.T_design_Nm;
in.P = in.T_PT * (in.n_PT * 2 * pi / 60);
in.T_prop = in.P / (in.n_prop * 2 * pi / 60);
in.K_over = S.K_transient;

% Propeller loads; the study's own torque keeps its 1P moment as written
in.M_1P = base.M_1P * (in.T_prop / base.T_prop);
in.M_gyro = S.M_gyro_Nm;
in.m_prop = S.prop_mass_kg;
in.Ip_prop = S.prop_Ip_kgm2;
in.thrust = S.thrust_N;
in.thrust_spectrum(:, 2) = base.thrust_spectrum(:, 2) * (S.thrust_N / base.thrust);

% Planet counts (each once, ascending) and their load sharing factors
in.N_list = reshape(unique(S.planet_counts), 1, []);
in.Kgam = interp1(base.N_list, base.Kgam, in.N_list);

% Bearing life, gear steel and criteria
in.L10_req = S.L10_req_h;
grades = gbd.arch.gearSteels();
steel = char(S.gear_steel);
k = find(strcmp({grades.id}, steel), 1);
if isempty(k)
    error('gbd:arch:steel', 'gear_steel = %s names no gear steel grade (%s).', steel, ...
        strjoin({grades.id}, ' or '));
end
[in.f.sHlim1, in.f.sHlim2] = deal(grades(k).sHlim);
[in.f.sFlim1, in.f.sFlim2] = deal(grades(k).sFlim);
in.m_max = S.m_max_kg;
in.SH_min = S.SH_min;
in.SF_min = S.SF_min;
end
