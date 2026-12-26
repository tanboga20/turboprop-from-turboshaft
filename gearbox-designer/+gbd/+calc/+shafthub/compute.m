function out = compute(in)
%COMPUTE The shaft-hub connections calculator: an involute spline, a parallel key or
%   a cylindrical press fit, by the joint chosen.
%   out = gbd.calc.shafthub.compute(in) follows the calculator contract
%   (gbd.calc.validateOut) for the inputs in of gbd.calc.shafthub.spec. Only the inputs
%   and the checks of the chosen joint (in.joint) enter.
%
%   Spline (gbd.calc.shafthub.spline, 30°, ISO 4156-1): the flank pressure
%   p = 2000 T/(D z h_w L K_phi) (Springer Handbook of Mechanical Engineering, 2nd ed.
%   2021, (15.86), with d_m = D and h = h_w as the ITU course note Mil-Gobek, p. 109,
%   defines them), the shear of the teeth on the pitch circle 2000 T/(D z K_phi L S) and
%   the torsion of the shaft at its minor diameter 16e3 T D_ie/(pi (D_ie^4 - d_i^4)).
%   The allowed surface pressure of splines and keys is p_all = min(pall_MPa, R_e/S_min):
%   pall_MPa is the textbook's empirical value (Springer, Table 15.35, p. 553), R_e/S_min
%   the yield of the shaft steel. Checks: spline_pressure (p <= p_all), spline_tooth_shear
%   and spline_shaft_shear (tau <= R_e/(sqrt(3) S_min), von Mises). A tooth count that is
%   not a whole number is an error on z (gbd.calc.shared.checkInputs) and leaves the
%   spline checks not evaluated. With the outer diameter D_hub of the hub (0: not known, no
%   check) the hub is checked too (gbd.calc.shafthub.splineHub): spline_hub_tension
%   (sigma_t <= sigma_t,all) and spline_hub_shear (tau_h <= sigma_t,all/sqrt(3)).
%   Key (gbd.calc.shafthub.keyJoint with the DIN 6885-1 table, keys): key_hub and
%   key_shaft against the key steel as well, p <= min(p_all, 0.6 R_m,k/S_min), and
%   key_shear against the key steel, tau <= 0.6 R_m,k/(sqrt(3) S_min): the course note
%   gives only the key steel's R_m (Mil-Gobek, p. 100), and the yield 0.6 R_m of a plain
%   carbon steel is the app's assumption.
%   Press fit (gbd.calc.shafthub.pressFit): each limit deviation left empty comes from
%   its ISO 286 class (gbd.std.iso286.limits); one entered replaces it. A class the
%   module cannot give (gbd:iso286:* errors) leaves the press checks not evaluated with
%   the warning shafthub_fit_not_computed. Checks: press_interference (U_w,min > 0),
%   press_slip (T_min >= S_slip T), press_hub_stress and press_shaft_stress (sigma <= R_e).
%
%   A check whose inputs are missing or invalid is not evaluated and names them. Every
%   finding has a warning on the field to change that says which way and how far, as a
%   round number (gbd.calc.shared.roundBound): the
%   spline's length (pressure, tooth shear) or module (shaft torsion), the key's length
%   (its worst of the three), the fit's length (slip), the hub's outer diameter or the
%   shaft's class (hub stress), the shaft's bore or class (shaft stress), the shaft's
%   deviation (no interference). The summary says whether the joint carries the torque and
%   which value comes closest to its limit. The headline is the strength
%   margin, the smallest ratio of limit to value over the evaluated checks (value to
%   limit for press_slip). press_interference has no ratio; when it is a finding (no
%   effective interference) the headline is 0 on that check, its state a finding: the
%   slip and stress ratios of a fit without grip mean nothing. Every text comes from
%   data/strings/shafthub.csv.

S = gbd.calc.shafthub.spec();
label = struct();
def = struct();
for d = S.inputs
    label.(d.id) = {d.label_tr, d.label_en};
    def.(d.id) = d;
end
OWN = struct( ...
    'spline', {{'m_mm', 'z', 'Ls_mm', 'spline_root', 'esv_mm', 'Kphi', 'dis_mm', 'Smin', ...
    'pall_MPa', 'Dh_mm', 'sigt_MPa'}}, ...
    'key', {{'dk_mm', 'lk_mm', 'key_form', 'Rmk_MPa', 'Smin', 'pall_MPa'}}, ...
    'press', {{'DF_mm', 'DAa_mm', 'DIi_mm', 'LF_mm', 'fit_hole', 'fit_shaft', 'ES_um', 'EI_um', ...
    'es_um', 'ei_um', 'RzA_um', 'RzI_um', 'smooth', 'clear_rel', 'EA_MPa', 'EI_MPa', 'nuA', ...
    'nuI', 'mu', 'alphaA', 'Sslip'}});
COMMON = {'T_Nm', 'Re_MPa'};

% ---------------------------------------------------------------- inputs of the joint
[warnings, bad] = gbd.calc.shared.checkInputs(in, S, {'joint'});
if isempty(bad)
    kinds = {char(in.joint)};
    [w, more] = gbd.calc.shared.checkInputs(in, S, [COMMON, OWN.(kinds{1})]);
    warnings = [warnings, w];
    bad = [bad, more];
else
    kinds = {'spline', 'key', 'press'};
end
v = @(id) valueOf(in, id, bad);
Re = v('Re_MPa');
pYield = Re / v('Smin');
pAll = min(v('pall_MPa'), pYield);
if isnan(v('pall_MPa')) || isnan(pYield)
    pAll = NaN;
end
tauAll = Re / (sqrt(3) * v('Smin'));
% the key steel's yield taken as 0.6 R_m: the app's assumption, the course note gives R_m
tauKey = 0.6 * v('Rmk_MPa') / (sqrt(3) * v('Smin'));
pKeySteel = 0.6 * v('Rmk_MPa') / v('Smin');
pAllKey = min(pAll, pKeySteel);
if isnan(pAll) || isnan(pKeySteel)
    pAllKey = NaN;
end

checks = gbd.calc.check();
rows = gbd.calc.row();
figures = {};
sense = struct();
for kind = kinds
    switch kind{1}
        case 'spline'
            doSpline();
        case 'key'
            doKey();
        case 'press'
            doPress();
    end
end

% ---------------------------------------------------------------- headline, summary
ratio = NaN;
best = 0;
for k = 1:numel(checks)
    c = checks(k);
    if strcmp(c.state, 'not_evaluated') || ~isfield(sense, c.id)
        continue
    end
    if strcmp(sense.(c.id), 'max')
        q = c.limit / c.value;
    else
        q = c.value / c.limit;
    end
    if c.value == 0 && strcmp(sense.(c.id), 'max') || c.limit == 0 && strcmp(sense.(c.id), 'min')
        q = Inf;
    end
    if isnan(ratio) || q < ratio
        ratio = q;
        best = k;
    end
end
% a fit without effective interference has no margin: 0, on that check
k = find(strcmp({checks.id}, 'press_interference') & strcmp({checks.state}, 'finding'), 1);
if ~isempty(k)
    ratio = 0;
    best = k;
end
out.headline = gbd.calc.shared.headline(say('shafthub_headline'), ratio, '–', checks, {'min', 1});
if best > 0
    t = summaryOf(char(in.joint), checks(best), checks);
else
    first = checks(find(strcmp({checks.state}, 'not_evaluated'), 1));
    t = say('shafthub_summary_none', {first.reason_tr, first.reason_en});
end
out.summary_tr = t{1};
out.summary_en = t{2};
out.rows = rows;
out.checks = checks;
out.warnings = warnings;
out.figures = figures;
out.zero_load = isnumeric(in.T_Nm) && isscalar(in.T_Nm) && in.T_Nm == 0;

% ================================================================ the joints

    function doSpline()
        % Involute spline: geometry, flank pressure, tooth and shaft shear.
        need = [COMMON, OWN.spline];
        why = jointReason(need);
        geoOk = ~any(ismember({'m_mm', 'z', 'spline_root', 'esv_mm'}, bad)) && isempty(jointReason({}));
        g = [];
        withHub = false;
        if geoOk
            g = gbd.calc.shafthub.spline(in.m_mm, in.z, char(in.spline_root), in.esv_mm);
            if ~any(strcmp(bad, 'dis_mm')) && in.dis_mm >= g.D_ie
                warnings(end + 1) = gbd.calc.warn('shafthub_bore', 'dis_mm', 'warning', ...
                    say('shafthub_bore_msg', in.dis_mm, g.D_ie), ...
                    say('shafthub_bore_action', label.dis_mm, g.D_ie));
                bad{end + 1} = 'dis_mm';
                why = jointReason(need);
            end
            withHub = ~any(strcmp(bad, 'Dh_mm')) && in.Dh_mm > 0;
            if withHub && in.Dh_mm <= g.D_ei
                warnings(end + 1) = gbd.calc.warn('shafthub_hub_bore', 'Dh_mm', 'warning', ...
                    say('shafthub_hub_bore_msg', in.Dh_mm, g.D_ei), ...
                    say('shafthub_hub_bore_action', label.Dh_mm, g.D_ei));
                bad{end + 1} = 'Dh_mm';
                why = jointReason(need);
            end
            src = 'ISO 4156-1:2021, A.4, A.5 (30°)';
            addRow('D', 'D', g.D, 'mm', say('shafthub_m_D'), src);
            addRow('D_b', 'D_b', g.D_b, 'mm', say('shafthub_m_D_b'), src);
            addRow('D_ee', 'D_{ee}', g.D_ee, 'mm', say('shafthub_m_D_ee'), src);
            addRow('D_ii', 'D_{ii}', g.D_ii, 'mm', say('shafthub_m_D_ii'), src);
            addRow('D_ie', 'D_{ie}', g.D_ie, 'mm', say('shafthub_m_D_ie'), src);
            addRow('D_Fe', 'D_{Fe}', g.D_Fe, 'mm', say('shafthub_m_D_Fe'), src);
            if withHub
                addRow('D_ei', 'D_{ei}', g.D_ei, 'mm', say('shafthub_m_D_ei'), 'ISO 4156-1:2021 (30°)');
            end
            addRow('S', 'S', g.S, 'mm', say('shafthub_m_S'), src);
            addRow('h_w', 'h_w', g.h_w, 'mm', say('shafthub_m_h_w'), src);
        end
        p = NaN;
        tTooth = NaN;
        tShaft = NaN;
        h = struct('sigma_t', NaN, 'tau_h', NaN);
        if isempty(why)
            T = in.T_Nm;
            Ft = 2000 * T / g.D;
            p = Ft / (in.z * g.h_w * in.Ls_mm * in.Kphi);
            tTooth = Ft / (in.z * in.Kphi * in.Ls_mm * g.S);
            tShaft = 16e3 * T * g.D_ie / (pi * (g.D_ie^4 - in.dis_mm^4));
            book = 'Springer Handbook of Mechanical Engineering (2021), 15.4.1, (15.86), 555';
            addRow('F_t', 'F_t', Ft, 'N', say('shafthub_m_F_t'), book);
            addRow('p', 'p', p, 'MPa', say('shafthub_m_p'), [book '; V. Temiz, Mil-Göbek (ITU), 109']);
            addRow('tau_tooth', '\tau_t', tTooth, 'MPa', say('shafthub_m_tau_tooth'), ...
                'ISO 4156-1:2021, A.4 (S)');
            addRow('tau_shaft', '\tau_s', tShaft, 'MPa', say('shafthub_m_tau_shaft'), ...
                'Shigley''s Mechanical Engineering Design, 10th ed. (torsion)');
            allowedRow(false);
            if withHub
                h = gbd.calc.shafthub.splineHub(T, g, in.Ls_mm, in.Dh_mm);
                help = 'Autodesk Inventor 2026 Help, Involute Spline Calculation Formulas (ANSI B92.1)';
                addRow('p_r', 'p_r', h.p_r, 'MPa', say('shafthub_m_p_r'), help);
                addRow('sigma_h', '\sigma_h', h.sigma_h, 'MPa', say('shafthub_m_sigma_h'), 'V. Temiz, Mil-Göbek (ITU)');
                addRow('sigma_b', '\sigma_b', h.sigma_b, 'MPa', say('shafthub_m_sigma_b'), help);
                addRow('sigma_t', '\sigma_t', h.sigma_t, 'MPa', say('shafthub_m_sigma_t'), help);
                addRow('tau_h', '\tau_h', h.tau_h, 'MPa', say('shafthub_m_tau_h'), ...
                    'Shigley''s Mechanical Engineering Design, 10th ed. (torsion)');
            end
        end
        addCheck('spline_pressure', p, pAll, 'MPa', 'max', why);
        addCheck('spline_tooth_shear', tTooth, tauAll, 'MPa', 'max', why);
        addCheck('spline_shaft_shear', tShaft, tauAll, 'MPa', 'max', why);
        drawn = {'spline_pressure', 'spline_tooth_shear', 'spline_shaft_shear'};
        if withHub
            addCheck('spline_hub_tension', h.sigma_t, v('sigt_MPa'), 'MPa', 'max', why);
            addCheck('spline_hub_shear', h.tau_h, v('sigt_MPa') / sqrt(3), 'MPa', 'max', why);
            drawn = [drawn, {'spline_hub_tension', 'spline_hub_shear'}];
        end
        if isempty(why)
            % the flank pressure and the tooth shear go with 1/L; the shaft's torsion with
            % the minor diameter D_ie, linear in the module at a given tooth count
            if p > pAll
                warnings(end + 1) = gbd.calc.warn('shafthub_spline_pressure', 'Ls_mm', 'warning', ...
                    say('shafthub_spline_pressure_msg', short(p, pAll), pAll), ...
                    raise('shafthub_spline_pressure_action', 'Ls_mm', in.Ls_mm * p / pAll));
            end
            if tTooth > tauAll
                warnings(end + 1) = gbd.calc.warn('shafthub_spline_tooth_shear', 'Ls_mm', 'warning', ...
                    say('shafthub_spline_tooth_shear_msg', short(tTooth, tauAll), short(tauAll)), ...
                    raise('shafthub_spline_pressure_action', 'Ls_mm', in.Ls_mm * tTooth / tauAll));
            end
            if tShaft > tauAll
                Dreq = torsionDiameter(in.T_Nm, in.dis_mm, tauAll);
                e = in.esv_mm / tand(30);
                warnings(end + 1) = gbd.calc.warn('shafthub_spline_shaft_shear', 'm_mm', 'warning', ...
                    say('shafthub_spline_shaft_shear_msg', short(tShaft, tauAll), short(tauAll)), ...
                    raise('shafthub_spline_shaft_shear_action', 'm_mm', in.m_mm * (Dreq + e) / (g.D_ie + e)));
            end
            if withHub
                hubWarning(g, h);
            end
            figures = {barsOf(drawn)};
        end
    end

    function hubWarning(g, h)
        % A hub whose tension or torsion is above its limit: the least whole-millimetre outer
        % diameter that holds, or longer teeth where no diameter does.
        all = [in.sigt_MPa, in.sigt_MPa / sqrt(3)];
        now = [h.sigma_t, h.tau_h];
        [worst, k] = max(now ./ all);
        if ~(worst > 1)
            return
        end
        D = floor(in.Dh_mm) + 1:2 * ceil(in.Dh_mm);
        t = gbd.calc.shafthub.splineHub(in.T_Nm, g, in.Ls_mm, D);
        D = D(find(t.sigma_t <= all(1) & t.tau_h <= all(2), 1));
        if isempty(D)
            action = raise('shafthub_spline_pressure_action', 'Ls_mm', in.Ls_mm * worst);
            field = 'Ls_mm';
        else
            action = say('shafthub_spline_hub_action', label.Dh_mm, D);
            field = 'Dh_mm';
        end
        names = {'shafthub_spline_hub_tension', 'shafthub_spline_hub_shear'};
        warnings(end + 1) = gbd.calc.warn(names{k}, field, 'warning', ...
            say([names{k} '_msg'], short(now(k), all(k)), short(all(k))), action);
    end

    function doKey()
        % Parallel key of DIN 6885-1: surface pressures and shear.
        need = [COMMON, OWN.key];
        K = gbd.calc.shafthub.keys();
        r = [];
        if ~any(strcmp(bad, 'dk_mm')) && isempty(jointReason({}))
            if ~any(K.d_lo < in.dk_mm & K.d_hi >= in.dk_mm)
                if in.dk_mm <= K.d_lo(1)
                    action = say('shafthub_key_range_up', label.dk_mm, K.d_lo(1));
                else
                    action = say('shafthub_key_range_down', label.dk_mm, K.d_hi(end));
                end
                warnings(end + 1) = gbd.calc.warn('shafthub_key_range', 'dk_mm', 'warning', ...
                    say('shafthub_key_range_msg', K.d_lo(1), K.d_hi(end), in.dk_mm), action);
                bad{end + 1} = 'dk_mm';
            end
        end
        if isempty(jointReason(need))
            r = gbd.calc.shafthub.keyJoint(in.T_Nm, in.dk_mm, in.lk_mm, char(in.key_form), K);
            if ~(r.l_tr > 0)
                warnings(end + 1) = gbd.calc.warn('shafthub_key_length', 'lk_mm', 'error', ...
                    say('shafthub_key_length_msg', in.lk_mm, r.b), ...
                    say('shafthub_key_length_action', label.lk_mm, r.b));
                bad{end + 1} = 'lk_mm';
            end
        end
        why = jointReason(need);
        if ~isempty(r) && r.found
            src = sprintf('DIN 6885-1 (fasten.it, %s)', char(K.read_date(1)));
            addRow('b', 'b', r.b, 'mm', say('shafthub_m_b'), src);
            addRow('h', 'h', r.h, 'mm', say('shafthub_m_h'), src);
            addRow('t1', 't_1', r.t1, 'mm', say('shafthub_m_t1'), src);
            addRow('t2', 't_2', r.t2, 'mm', say('shafthub_m_t2'), src);
        end
        pHub = NaN;
        pShaft = NaN;
        tau = NaN;
        if isempty(why)
            pHub = r.p_hub;
            pShaft = r.p_shaft;
            tau = r.tau;
            book = 'Springer Handbook of Mechanical Engineering (2021), 15.4.1';
            addRow('l_tr', 'l_{tr}', r.l_tr, 'mm', say('shafthub_m_l_tr'), [book ', 553']);
            addRow('p_hub', 'p_{hub}', pHub, 'MPa', say('shafthub_m_p_hub'), [book ', (15.84), 552']);
            addRow('p_shaft', 'p_{shaft}', pShaft, 'MPa', say('shafthub_m_p_shaft'), [book ', (15.85), 552']);
            addRow('tau_key', '\tau_k', tau, 'MPa', say('shafthub_m_tau_key'), 'V. Temiz, Mil-Göbek (ITU), 100');
            allowedRow(true);
            addRow('tau_all_key', '\tau_{k,all}', tauKey, 'MPa', say('shafthub_m_tau_all_key'), ...
                'V. Temiz, Mil-Göbek (ITU), 100; von Mises');
        end
        addCheck('key_hub', pHub, pAllKey, 'MPa', 'max', why);
        addCheck('key_shaft', pShaft, pAllKey, 'MPa', 'max', why);
        addCheck('key_shear', tau, tauKey, 'MPa', 'max', why);
        if isempty(why)
            % the pressures and the shear go with 1/l_tr: the key length that brings the
            % worst of them to its limit
            K3 = checks(ismember({checks.id}, {'key_hub', 'key_shaft', 'key_shear'}));
            [worst, kw] = max([K3.value] ./ [K3.limit]);
            if worst > 1
                warnings(end + 1) = gbd.calc.warn('shafthub_key_load', 'lk_mm', 'warning', ...
                    say(['shafthub_' K3(kw).id '_msg'], short(K3(kw).value, K3(kw).limit), short(K3(kw).limit)), ...
                    raise('shafthub_key_load_action', 'lk_mm', in.lk_mm + r.l_tr * (worst - 1)));
            end
            figures = {barsOf({'key_hub', 'key_shaft', 'key_shear'})};
        end
    end

    function doPress()
        % Cylindrical press fit: the deviations, the joint pressure, torque, stresses.
        need = [COMMON, OWN.press];
        dev = struct('ES_um', NaN, 'EI_um', NaN, 'es_um', NaN, 'ei_um', NaN);
        src = struct('ES_um', '', 'EI_um', '', 'es_um', '', 'ei_um', '');
        entered = struct('ES_um', false, 'EI_um', false, 'es_um', false, 'ei_um', false);
        whyFit = {};
        sides = {'fit_hole', {'ES_um', 'EI_um'}; 'fit_shaft', {'es_um', 'ei_um'}};
        for s = 1:2
            ids = sides{s, 2};
            for id = ids
                if ~any(strcmp(bad, id{1})) && ~isempty(in.(id{1}))
                    dev.(id{1}) = in.(id{1});
                    src.(id{1}) = 'ISO 286-1:2010';
                    entered.(id{1}) = true;
                end
            end
            if ~any(isnan([dev.(ids{1}), dev.(ids{2})])) || any(ismember([ids, {sides{s, 1}, 'DF_mm'}], bad)) ...
                    || ~isempty(jointReason({}))
                continue
            end
            cls = char(in.(sides{s, 1}));
            try
                [hi, lo] = gbd.std.iso286.limits(in.DF_mm, cls);
            catch err
                if ~startsWith(err.identifier, 'gbd:iso286:')
                    rethrow(err);
                end
                if isempty(whyFit)
                    warnings(end + 1) = gbd.calc.warn('shafthub_fit_not_computed', 'es_um', 'warning', ...
                        say('shafthub_fit_not_computed_msg', cls, in.DF_mm), ...
                        say('shafthub_fit_not_computed_action')); %#ok<AGROW>
                end
                whyFit = say('shafthub_reason_fit', cls, in.DF_mm);
                continue
            end
            limitsOf = [hi, lo];
            for j = 1:2
                if isnan(dev.(ids{j}))
                    dev.(ids{j}) = limitsOf(j);
                    src.(ids{j}) = sprintf('ISO 286-1:2010, ISO 286-2:2010 (%s)', cls);
                end
            end
        end
        % geometry and deviations that make no fit
        if isempty(jointReason({}))
            if ~any(ismember({'DAa_mm', 'DF_mm'}, bad)) && in.DAa_mm <= in.DF_mm
                warnings(end + 1) = gbd.calc.warn('shafthub_hub_wall', 'DAa_mm', 'warning', ...
                    say('shafthub_hub_wall_msg', in.DAa_mm, in.DF_mm), ...
                    say('shafthub_hub_wall_action', label.DAa_mm, in.DF_mm));
                bad{end + 1} = 'DAa_mm';
            end
            if ~any(ismember({'DIi_mm', 'DF_mm'}, bad)) && in.DIi_mm >= in.DF_mm
                warnings(end + 1) = gbd.calc.warn('shafthub_shaft_bore', 'DIi_mm', 'warning', ...
                    say('shafthub_shaft_bore_msg', in.DIi_mm, in.DF_mm), ...
                    say('shafthub_shaft_bore_action', label.DIi_mm, in.DF_mm));
                bad{end + 1} = 'DIi_mm';
            end
            for pair = {{'ES_um', 'EI_um'}, {'es_um', 'ei_um'}}
                u = pair{1}{1};
                l = pair{1}{2};
                if dev.(u) < dev.(l)
                    warnings(end + 1) = gbd.calc.warn('shafthub_deviation_order', u, 'warning', ...
                        say('shafthub_deviation_order_msg', label.(u), dev.(u), label.(l), dev.(l)), ...
                        say('shafthub_deviation_order_action', label.(u), label.(l), dev.(l))); %#ok<AGROW>
                    bad{end + 1} = u; %#ok<AGROW>
                end
            end
        end
        why = jointReason(need);
        if isempty(why)
            why = whyFit;
        end
        for id = {'ES_um', 'EI_um', 'es_um', 'ei_um'}
            if ~isnan(dev.(id{1}))
                rid = [id{1}(1:2), '_hole'];
                if id{1}(1) == 'e'
                    rid = [id{1}(1:2), '_shaft'];
                end
                method = say(['shafthub_m_' rid]);
                if entered.(id{1})
                    method = say('shafthub_m_dev_entered', {def.(id{1}).label_tr, def.(id{1}).label_en});
                end
                addRow(rid, def.(id{1}).symbol, dev.(id{1}), 'µm', method, src.(id{1}));
            end
        end
        r = [];
        if isempty(why)
            p = in;
            for id = fieldnames(dev).'
                p.(id{1}) = dev.(id{1});
            end
            r = gbd.calc.shafthub.pressFit(p);
            book = 'Springer Handbook of Mechanical Engineering (2021), 15.4.2';
            note = 'V. Temiz, Mil-Göbek (ITU)';
            addRow('U_max', 'U_{max}', r.U_max, 'mm', say('shafthub_m_U_max'), 'ISO 286-1:2010; es − EI');
            addRow('U_min', 'U_{min}', r.U_min, 'mm', say('shafthub_m_U_min'), 'ISO 286-1:2010; ei − ES');
            addRow('dU', '\Delta U', r.dU, 'mm', say('shafthub_m_dU', in.smooth), [book ', (15.100), 559']);
            addRow('Uw_min', 'U_{w,min}', r.Uw_min, 'mm', say('shafthub_m_Uw_min'), [book ', (15.101), 560']);
            addRow('Uw_max', 'U_{w,max}', r.Uw_max, 'mm', say('shafthub_m_Uw_max'), [book ', (15.101), 560']);
            addRow('Q_A', 'Q_A', in.DF_mm / in.DAa_mm, '–', say('shafthub_m_Q_A'), [book ', 559']);
            addRow('Q_I', 'Q_I', in.DIi_mm / in.DF_mm, '–', say('shafthub_m_Q_I'), [book ', 559']);
            addRow('p_min', 'p_{min}', r.p_min, 'MPa', say('shafthub_m_p_min'), ...
                [book ', (15.98), (15.99), 559; ' note ', 52']);
            addRow('p_max', 'p_{max}', r.p_max, 'MPa', say('shafthub_m_p_max'), ...
                [book ', (15.98), (15.99), 559; ' note ', 52']);
            addRow('T_min', 'T_{min}', r.T_min, 'N·m', say('shafthub_m_T_min'), [book ', (15.91), 555; ' note ', 37']);
            addRow('T_max', 'T_{max}', r.T_max, 'N·m', say('shafthub_m_T_max'), [book ', (15.91), 555; ' note ', 37']);
            addRow('sigma_hub', '\sigma_A', r.sigma_hub, 'MPa', say('shafthub_m_sigma_hub'), [note ', 46 (Tresca)']);
            addRow('sigma_shaft', '\sigma_I', r.sigma_shaft, 'MPa', say('shafthub_m_sigma_shaft'), [note ', 47 (Tresca)']);
            addRow('T_joint', '\vartheta_A', r.T_joint, '°C', say('shafthub_m_T_joint'), ...
                [book ', (15.104), 560; ' note ', 39; ISO 1:2016']);
        end
        % press_interference: strictly positive, no ratio for the headline
        if isempty(r)
            checks(end + 1) = gbd.calc.check('press_interference', say('shafthub_check_press_interference'), ...
                'not_evaluated', NaN, 0, 'mm', why);
        else
            state = 'finding';
            if r.Uw_min > 0
                state = 'pass';
            end
            checks(end + 1) = gbd.calc.check('press_interference', say('shafthub_check_press_interference'), ...
                state, r.Uw_min, 0, 'mm', say('shafthub_reason_interference', short(r.Uw_min, 0)));
        end
        val = @(f) fieldOr(r, f);
        carried = val('T_min');
        if carried < 0                              % no interference left: friction carries nothing
            carried = 0;
        end
        addCheck('press_slip', carried, v('Sslip') * v('T_Nm'), 'N·m', 'min', why);
        addCheck('press_hub_stress', val('sigma_hub'), Re, 'MPa', 'max', why);
        addCheck('press_shaft_stress', val('sigma_shaft'), Re, 'MPa', 'max', why);
        if isempty(r)
            return
        end
        if ~(r.Uw_min > 0)
            warnings(end + 1) = gbd.calc.warn('shafthub_no_interference', 'es_um', 'warning', ...
                say('shafthub_no_interference_msg', short(r.Uw_min, 0)), ...
                say('shafthub_no_interference_action', gbd.calc.shared.roundBound(dev.ES_um + 1000 * r.dU, 'up')));
        elseif r.T_min < in.Sslip * in.T_Nm
            warnings(end + 1) = gbd.calc.warn('shafthub_slip', 'LF_mm', 'warning', ...
                say('shafthub_slip_msg', short(r.T_min, in.Sslip * in.T_Nm), in.Sslip * in.T_Nm), ...
                raise('shafthub_slip_action', 'LF_mm', in.LF_mm * in.Sslip * in.T_Nm / r.T_min));
        end
        if r.sigma_hub > Re
            % a thicker hub: the least whole-millimetre outer diameter that keeps the stress
            % at R_e. Twice the pressure stays however thick it is: then a smaller interference
            field = 'fit_shaft';
            action = say('shafthub_hub_stress_fit_action', label.fit_shaft);
            for da = floor(in.DAa_mm) + 1:def.DAa_mm.hi
                trial = p;
                trial.DAa_mm = da;
                if gbd.calc.shafthub.pressFit(trial).sigma_hub <= Re
                    field = 'DAa_mm';
                    action = say('shafthub_hub_stress_action', label.DAa_mm, da);
                    break
                end
            end
            warnings(end + 1) = gbd.calc.warn('shafthub_hub_stress', field, 'warning', ...
                say('shafthub_hub_stress_msg', short(r.sigma_hub, Re), Re), action);
        end
        if r.sigma_shaft > Re
            % a thicker wall of a hollow shaft: the largest whole-millimetre bore below
            % D_Ii that keeps the stress at R_e; a solid shaft only a smaller interference
            bore = NaN;
            for di = ceil(in.DIi_mm) - 1:-1:0
                trial = p;
                trial.DIi_mm = di;
                if gbd.calc.shafthub.pressFit(trial).sigma_shaft <= Re
                    bore = di;
                    break
                end
            end
            if isnan(bore)
                warnings(end + 1) = gbd.calc.warn('shafthub_shaft_stress', 'fit_shaft', 'warning', ...
                    say('shafthub_shaft_stress_msg', short(r.sigma_shaft, Re), Re), ...
                    say('shafthub_shaft_stress_fit_action', label.fit_shaft));
            else
                warnings(end + 1) = gbd.calc.warn('shafthub_shaft_stress', 'DIi_mm', 'warning', ...
                    say('shafthub_shaft_stress_msg', short(r.sigma_shaft, Re), Re), ...
                    say('shafthub_shaft_stress_action', label.DIi_mm, bore));
            end
        end
        if r.p_max > 0
            figures = {@(ax, lang) drawJoint(ax, lang, 'press', ...
                struct('DF', in.DF_mm, 'DAa', in.DAa_mm, 'p', r.p_max))};
        end
    end

% ================================================================ shared helpers

    function allowedRow(isKey)
        % The row of the allowed surface pressure; its source names the value that
        % governs. A key adds the bearing limit of its own steel, 0.6 R_m,k/S_min.
        src = {'Springer Handbook of Mechanical Engineering (2021), 15.4.1, Table 15.35, 553', ...
            'Springer Handbook of Mechanical Engineering (2021), 15.4.1, 553; Re/Smin', ...
            'V. Temiz, Mil-Göbek (ITU), 100'};
        value = pAll;
        method = say('shafthub_m_p_all');
        candidates = [v('pall_MPa'), pYield];
        if isKey
            value = pAllKey;
            method = say('shafthub_m_p_all_key');
            candidates(3) = pKeySteel;
        end
        [~, k] = min(candidates);
        governs = say(sprintf('shafthub_m_p_all_governs_%d', k));
        addRow('p_all', 'p_{all}', value, 'MPa', strcat(method, {' '}, governs), src{k});
    end

    function why = jointReason(need)
        % The reason {tr, en} of a check of the chosen joint: the joint itself when it is
        % invalid, else the inputs of need at fault; {} when none is.
        why = {};
        if any(strcmp(bad, 'joint'))
            why = inputReason({'joint'});
        elseif ~isempty(need)
            why = inputReason(need);
        end
    end

    function why = inputReason(ids)
        % The reason naming the inputs of ids at fault; {} when none is.
        hit = ids(ismember(ids, bad));
        why = {};
        if isempty(hit)
            return
        end
        tr = strjoin(cellfun(@(id) label.(id){1}, hit, 'UniformOutput', false), ', ');
        en = strjoin(cellfun(@(id) label.(id){2}, hit, 'UniformOutput', false), ', ');
        why = say('shafthub_reason_inputs', {tr, en});
    end

    function addCheck(id, value, limit, unit, how, why)
        % A check of value against limit (gbd.calc.shared.limitCheck), not evaluated with
        % the reason why when it is given. A spline or key without torque has no stress to
        % judge: not evaluated, with the one reason of a zero load (value_reason_zero_load,
        % as gbd.ui.notEvaluated gives it to every calculator).
        if isempty(why) && ~startsWith(id, 'press') && isnumeric(in.T_Nm) && isscalar(in.T_Nm) ...
                && in.T_Nm == 0
            why = say('value_reason_zero_load');
        end
        if ~isempty(why)
            value = NaN;
        end
        sense.(id) = how;
        checks(end + 1) = gbd.calc.shared.limitCheck(id, say(['shafthub_check_' id]), value, limit, ...
            unit, how, why);
    end

    function addRow(id, symbol, value, unit, method, source)
        % A result row, kept only when its value is a number.
        if isscalar(value) && isfinite(value)
            rows(end + 1) = gbd.calc.row(id, say(['shafthub_row_' id]), symbol, value, unit, method, source);
        end
    end

    function t = raise(key, id, need)
        % The action that raises input id to at least need, the text key with its label and
        % the round number; when the field does not take so much, the action that says so.
        need = min(gbd.calc.shared.roundBound(need, 'up'), max(need, def.(id).hi));
        if need > def.(id).hi
            t = say('shafthub_action_none', label.(id), def.(id).hi);
        else
            t = say(key, label.(id), need);
        end
    end

    function f = barsOf(ids)
        % The drawing of the values of the checks ids against their limits, each bar under
        % the short name of its check.
        sel = checks(ismember({checks.id}, ids));
        names = cellfun(@(id) say(['shafthub_bar_' id]), {sel.id}, 'UniformOutput', false);
        names = vertcat(names{:});
        data = struct('tr', {names(:, 1).'}, 'en', {names(:, 2).'}, 'value', [sel.value], ...
            'limit', [sel.limit]);
        f = @(ax, lang) drawJoint(ax, lang, 'bars', data);
    end
end

% ---------------------------------------------------------------- helpers

function x = valueOf(in, id, bad)
% The value of a number input, NaN when it is at fault, empty or not given.
x = NaN;
if ~any(strcmp(bad, id)) && isfield(in, id) && ~isempty(in.(id)) && isnumeric(in.(id))
    x = in.(id);
end
end

function D = torsionDiameter(T, d_i, tauAll)
% The minor diameter D [mm] at which the torsional shear 16e3 T D/(pi (D^4 - d_i^4)) of a
% shaft with the bore d_i [mm] under the torque T [N·m] equals tauAll [MPa]: the root
% above d_i, where the shear falls monotonically.
f = @(D) pi * tauAll * (D.^4 - d_i^4) - 16e3 * T * D;
solid = (16e3 * T / (pi * tauAll))^(1 / 3);
D = fzero(f, [d_i + 1e-9 * max(d_i, 1), 2 * (solid + d_i) + 1]);
end

function x = fieldOr(r, f)
% The field f of the press-fit result r, NaN when there is none.
x = NaN;
if ~isempty(r)
    x = r.(f);
end
end

function t = summaryOf(joint, c, checks)
% The summary {tr, en} of a joint whose check nearest to its limit is c, of its checks:
% whether it carries the torque, and that value with its limit.
short = @(x) gbd.calc.shared.short(x, c.limit);
if strcmp(c.id, 'press_interference')
    t = say('shafthub_summary_loose', gbd.calc.shared.short(c.value, 0));
    return
end
how = 'max';
if strcmp(c.id, 'press_slip')
    how = 'min';
end
if strcmp(c.state, 'finding')
    if strcmp(how, 'max')
        how = 'above';
    else
        how = 'below';
    end
end
near = say(['shafthub_summary_' how], say(['shafthub_near_' c.id]), short(c.value), gbd.calc.shared.short(c.limit));
if ~strcmp(c.state, 'finding')
    t = say('shafthub_summary_good', say(['shafthub_part_' joint]), near);
elseif strcmp(joint, 'press') && strcmp(checks(strcmp({checks.id}, 'press_slip')).state, 'pass')
    t = say('shafthub_summary_yield', near);
else
    t = say('shafthub_summary_bad', say(['shafthub_part_' joint]), near);
end
end

function t = short(varargin)
% A calculated value for a sentence (gbd.calc.shared.short).
t = gbd.calc.shared.short(varargin{:});
end

function t = say(key, varargin)
% A dictionary text in both languages ({tr, en}), filled (gbd.calc.shared.say).
t = gbd.calc.shared.say(key, varargin{:});
end
