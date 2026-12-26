function sets = designSets(res)
%DESIGNSETS The input sets of the planetary stage calculator from the stages of a design.
%   sets = gbd.calc.planetary.designSets(res) is a struct array with one set per
%   planetary stage of gbd.arch.parts(res), in its order, each with the fields
%     label_tr, label_en   the label of the stage; with plain planet bearings also the
%                          words that the page tries a roller bearing in their place
%     values               the inputs of gbd.calc.planetary.spec the stage gives: its
%                          teeth, planet count, module and face width, the sun torque
%                          and speed it was sized at, its load sharing factor, the
%                          rating factors, limits and life factors of the run, the
%                          planet bearing model, the mission in per cent, the
%                          requirements, the tip clearance and carrier post rules and
%                          the speed limit of its sun-planet mesh; the ring's tip empty,
%                          so that the page takes that of the ring that is made
%                          (gbd.calc.planetary.ringTip); the planet mass empty (the
%                          design takes it from the geometry)
%     entry                the trace entry of each value, by input id: the stage's entry,
%                          'layout.bearings' for the inputs of the planet bearing
%   An empty result, a run without a design or a design without planetary stages gives
%   a 0x0 array with these fields.

sets = gbd.calc.shared.ofDesign('planetary_sets', res, @setsOf);
end

function sets = setsOf(res)
P = gbd.arch.parts(res);
sets = struct('label_tr', {}, 'label_en', {}, 'values', {}, 'entry', {});
if isempty(P.planetary)
    return
end
S = gbd.calc.planetary.spec();
template = S.inputs(strcmp({S.inputs.id}, 'mission')).default;
for k = 1:numel(P.planetary)
    q = P.planetary(k);
    in = q.in;
    f = in.f;
    sp = P.meshes(strcmp({P.meshes.key}, [q.key '_sp']));
    mission = template(ones(size(in.mission, 1), 1), :);
    mission.share_pct = 100 * in.mission(:, 1);
    mission.torque_pct = 100 * in.mission(:, 2);
    fZCa = 1;
    if isfield(f, 'fZCa')
        fZCa = f.fZCa;
    end
    % the life factors stay empty when the gears are rated over the mission: the page then
    % calculates them from the mission and the life, as the design does
    [ZNT, YNT] = deal(f.ZNT, f.YNT);
    if strcmp(sp.life.basis, 'mission')
        [ZNT, YNT] = deal([]);
    end
    heat = 'nitride';
    if strcmp(gbd.arch.stage.ringSteel(in), 'case')
        heat = 'carburize';
    end
    v = struct('zs', q.zs, 'zp', q.zp, 'zr', q.zr, 'Np', q.N, 'm_mm', q.m, 'b_mm', q.b, ...
        'alphan_deg', in.alpha_n, 'dar_mm', [], 'Ts_Nm', q.Ts, 'ns_rpm', q.ns, 'Kgam', q.Kgam, ...
        'Kst', in.K_over, 'KA', f.KA, 'Kv', f.Kv, 'KHb', f.KHb, 'KHa', f.KHa, ...
        'mission', mission, 'ZE', f.ZE, 'sHlim_MPa', f.sHlim1, 'sFlim_MPa', f.sFlim1, ...
        'sHlimR_MPa', in.ring_sHlim, 'sFlimR_MPa', in.ring_sFlim, 'ringHeat', heat, 'ZNT', ZNT, 'YNT', YNT, ...
        'ZNTst', in.ZNT_static, 'YNTst', in.YNT_static, 'ZNTstR', in.ring_ZNT_static, ...
        'YNTstR', in.ring_YNT_static, 'YMp', in.YM_planet, 'ZLvR', f.ZLvR, 'fZCa', fZCa, ...
        'brgDw', in.brg_Dw_ratio, 'brgPitch', in.brg_pitch, 'brgLw', in.brg_Lw_ratio, ...
        'rim', in.rim, 'mplanet_kg', [], 'SHmin', in.SH_min, 'SFmin', in.SF_min, ...
        'L10req_h', in.L10_req, 's0min', in.s0_min, 'kos', in.overspeed, ...
        'cmin', in.tip_clear_min, 'gpostmin_mm', in.post_gap_min, 'vmax_ms', sp.v_max);
    if ~strcmp(q.bearing, 'plain')
        own = gbd.size.runningOf(res, q.key);
        if ~isempty(own) && numel(own.T) == height(mission)     % its heat at each step
            v.mission.T_C = round(own.T(:), 1);
            v.mission.Properties.VariableUnits{end} = '°C';
            v.mission.Properties.CustomProperties.label_tr{end} = gbd.ui.str('bearing_col_T_C', 'tr');
            v.mission.Properties.CustomProperties.label_en{end} = gbd.ui.str('bearing_col_T_C', 'en');
        end
        run = gbd.arch.brgRun(res.params);
        v.play_um = run.play_um;
        if ~isempty(own)                    % ground to the clearance its heat asks for
            v.play_um = own.S(2);
        end
        v.case_tilt_mrad = run.tilt_mrad;
        if isfield(in, 'carrier_E')         % no steel (gbd.mat.put)
            [v.Ec_MPa, v.nuc] = deal(in.carrier_E, in.carrier_nu);
        end
        v.T_brg_C = run.T_C;
        v.cleanliness = run.clean;
        v.planet_steel = run.planet_steel;
        v.brg_steel_a = run.steel_a;
    end
    names = fieldnames(v);
    entry = cell2struct(repmat({q.entry}, numel(names), 1), names, 1);
    for id = intersect({'brgDw', 'brgPitch', 'brgLw', 'rim', 'mplanet_kg', 'mission', 'L10req_h', 's0min', ...
            'kos', 'play_um', 'case_tilt_mrad', 'Ec_MPa', 'nuc', 'T_brg_C', 'cleanliness', 'planet_steel', ...
            'brg_steel_a'}, names).'
        entry.(id{1}) = 'layout.bearings';
    end
    label = {q.label_tr, q.label_en};
    if strcmp(q.bearing, 'plain')
        label = gbd.calc.shared.say('planetary_set_plain', label);
    end
    sets(k) = struct('label_tr', label{1}, 'label_en', label{2}, 'values', v, 'entry', entry);
end
end
