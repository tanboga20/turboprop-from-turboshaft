function in = legacyInputs(p)
%LEGACYINPUTS The sizing inputs of a planetary stage from the inputs of the page.
%   in = gbd.calc.planetary.legacyInputs(p) starts from rgb_inputs() and writes
%   every input of the page p (a struct by the input ids of gbd.calc.planetary.spec) over
%   the field planet_stage and planet_bearing read:
%     alpha_n                 alphan_deg
%     f                       KA Kv KHb KHa ZE ZLvR fZCa; sHlim1 = sHlim2 =
%                             sHlim_MPa and sFlim1 = sFlim2 = sFlim_MPa (sun and planet)
%     life_entered            [ZNT YNT] of the page for all three gears, NaN for an empty
%                             one: the factor of each gear then comes from the mission and
%                             L10req_h (gbd.arch.stage.gearLife)
%     N_list, Kgam            Np and its load sharing factor: Kgam, or when it is empty
%                             the design's table value for Np (NaN for a planet count the
%                             table does not hold)
%     K_over, overspeed       Kst, kos
%     ZNT_static, YNT_static, ring_ZNT_static, ring_YNT_static
%                             ZNTst, YNTst, ZNTstR, YNTstR
%     ring_sHlim, ring_sFlim  sHlimR_MPa, sFlimR_MPa
%     ring_steel              ringHeat: 'carburize' is 'case', 'nitride' is 'nitrided'
%     YM_planet               YMp
%     brg_Dw_ratio, brg_pitch, brg_Lw_ratio, rim
%                             brgDw, brgPitch, brgLw, rim
%     mission                 the table mission: [time share, torque share], the time
%                             shares share_pct divided by their sum, the torque shares
%                             torque_pct per cent of the rated torque
%     L10_req, s0_min, SH_min, SF_min, tip_clear_min, post_gap_min
%                             L10req_h, s0min, SHmin, SFmin, cmin, gpostmin_mm
%   The fields the stage reads that the page does not hold stay those of
%   rgb_inputs: rho_steel (the planet's mass when mplanet_kg is empty) and f.YM1, f.YM2
%   (1, the sun and the ring bend one way; planet_stage sets the planet's to YM_planet).

in = rgb_inputs();

in.alpha_n = p.alphan_deg;
f = in.f;
f.KA = p.KA;
f.Kv = p.Kv;
f.KHb = p.KHb;
f.KHa = p.KHa;
f.ZE = p.ZE;
f.ZLvR = p.ZLvR;
f.fZCa = p.fZCa;
f.sHlim1 = p.sHlim_MPa;
f.sHlim2 = p.sHlim_MPa;
f.sFlim1 = p.sFlim_MPa;
f.sFlim2 = p.sFlim_MPa;
in.f = f;
in.life_entered = [NaN NaN];
if ~isempty(p.ZNT)
    in.life_entered(1) = p.ZNT;
end
if ~isempty(p.YNT)
    in.life_entered(2) = p.YNT;
end

in.N_list = p.Np;
if isempty(p.Kgam)
    [N, K] = gbd.arch.stage.loadSharing();
    k = K(N == p.Np);
    if isempty(k)
        k = NaN;
    end
    in.Kgam = k;
else
    in.Kgam = p.Kgam;
end

in.K_over = p.Kst;
in.overspeed = p.kos;
in.ZNT_static = p.ZNTst;
in.YNT_static = p.YNTst;
in.ring_ZNT_static = p.ZNTstR;
in.ring_YNT_static = p.YNTstR;
in.ring_sHlim = p.sHlimR_MPa;
in.ring_steel = 'nitrided';
if strcmp(p.ringHeat, 'carburize')
    in.ring_steel = 'case';
end
in.ring_sFlim = p.sFlimR_MPa;
in.YM_planet = p.YMp;

in.brg_Dw_ratio = p.brgDw;
in.brg_pitch = p.brgPitch;
in.brg_Lw_ratio = p.brgLw;
in.rim = p.rim;

share = p.mission.share_pct(:);
in.mission = [share / sum(share), p.mission.torque_pct(:) / 100];

in.L10_req = p.L10req_h;
if any(strcmp(char(p.planet_steel), gbd.calc.bearing.steel()))
    a = gbd.calc.bearing.steel(p.planet_steel, 'roller', p.brg_steel_a).a;
    if ~isequal(a, 1)                       % as gbd.arch.baseInputs
        in.a_steel = struct('planet', a);
    end
end
in.s0_min = p.s0min;
in.SH_min = p.SHmin;
in.SF_min = p.SFmin;
in.tip_clear_min = p.cmin;
in.post_gap_min = p.gpostmin_mm;
end
