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
%                 carb_1300 grade ML, 1300 and 312 MPa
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

% Propeller loads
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
grades = struct('carb_1500', [1500 500], 'carb_1300', [1300 312]);   % [sigma_Hlim sigma_Flim], MPa
steel = char(S.gear_steel);
if ~isvarname(steel) || ~isfield(grades, steel)
    error('gbd:arch:steel', 'gear_steel = %s names no gear steel grade (carb_1500 or carb_1300).', steel);
end
limits = grades.(steel);
[in.f.sHlim1, in.f.sHlim2] = deal(limits(1));
[in.f.sFlim1, in.f.sFlim2] = deal(limits(2));
in.m_max = S.m_max_kg;
in.SH_min = S.SH_min;
in.SF_min = S.SF_min;
end
