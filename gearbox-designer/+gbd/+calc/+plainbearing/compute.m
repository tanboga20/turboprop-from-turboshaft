function out = compute(in)
%COMPUTE The plain journal bearing calculator: the operating state of a full (360°)
%   hydrodynamic journal bearing by ISO 7902-1:2026 and its check against the limits of
%   ISO 7902-3:2026.
%   out = gbd.calc.plainbearing.compute(in) follows the calculator contract
%   (gbd.calc.validateOut) for the inputs in of gbd.calc.plainbearing.spec.
%
%   The film comes from the app's own solution of the Reynolds equation
%   (gbd.calc.plainbearing.reynolds, tabled per B/D by characteristics) and the
%   temperature from the heat balance of ISO 7902-1:2026, 7.4 (heatBalance): with force
%   feed the oil carries the heat (T_ex), without pressure the housing does by
%   convection (T_B). The Reynolds number takes the density of Eastman Turbo Oil 2380.
%
%   Checks: hmin (h_min at least h_lim; h_lim empty: the table by D and U of
%   gbd.calc.plainbearing.limits, an info warning for a D outside it), pbar (F/(DB)
%   at most p_lim; p_lim empty: that of the material, Table 3), temperature (T_ex or T_B at most T_lim;
%   empty: Table 4, 100 °C with force feed, 90 °C without pressure), laminar (Re at most
%   Re_cr), eps_range (So within the table of the bearing's B/D, eps up to 0.98). A
%   check whose inputs are missing or invalid is not evaluated and names them; a film
%   that cannot be computed (no hydrodynamic speed, a clearance that closes when hot,
%   So beyond the table) leaves the checks of the film not evaluated with the cause;
%   a heat balance that does not converge leaves every check not evaluated. Every
%   finding has a warning on the field to change that says which way: h_min on psi_pm,
%   p̄ on B_mm (the width that meets p_lim; on D_mm where the page takes no such width), the
%   temperature on pen_MPa with force feed (on pb_feed without pressure), the Reynolds number
%   on psi_pm (the largest clearance that keeps Re at or below Re_cr), on the faster of
%   nJ_rpm and nB_rpm when no clearance the page takes does (the largest such speed), and on
%   both when neither alone does. Both limits are the heat balance's own (laminarLimit):
%   entered as shown, they pass. At the least clearance only the speed is left, and when no
%   lower one passes the warning says so. The headline is h_min [µm] with its limit; the
%   summary says whether the bearing carries the load. The numbers of an advice are rounded
%   to the safe side (gbd.calc.shared.advised).
%   Every text comes from data/strings/plainbearing.csv.

LIM = gbd.calc.plainbearing.limits();     % the limits and their sources
RHO = LIM.rho;               % kg/m³, for the Reynolds number
PLIM = LIM.p_lim_MPa;        % MPa, by material
TLIM_FORCE = LIM.T_force_C;  % °C, force feed
TLIM_CONV = LIM.T_conv_C;    % °C, lubrication without pressure

S = gbd.calc.plainbearing.spec();
label = struct();
def = struct();
for d = S.inputs
    label.(d.id) = {d.label_tr, d.label_en};
    def.(d.id) = d;
end

% ---------------------------------------------------------------- inputs of the mode
[warnings, bad] = gbd.calc.shared.checkInputs(in, S, {'pb_feed'});
feedOk = isempty(bad);
force = feedOk && strcmp(char(in.pb_feed), 'force_feed');
COMMON = {'D_mm', 'B_mm', 'psi_pm', 'alphaB', 'alphaJ', 'F_N', 'nJ_rpm', 'nB_rpm', 'nF_rpm', ...
    'eta_table', 'pb_material', 'plim_MPa', 'Tlim_C', 'hlim_um'};
own = {};
if force
    own = {'rhoc', 'Ten_C', 'pen_MPa', 'dL_mm'};
elseif feedOk
    own = {'A_m2', 'kA', 'Tamb_C'};
end
[w, more] = gbd.calc.shared.checkInputs(in, S, [COMMON, own]);
warnings = [warnings, w];
bad = [bad, more];
if feedOk && ~force
    for id = own
        if ~isfield(in, id{1}) || isempty(in.(id{1}))
            d = def.(id{1});
            warnings(end + 1) = gbd.calc.warn('plainbearing_convection_inputs', id{1}, 'warning', ...
                say('plainbearing_convection_inputs_msg', label.(id{1})), ...
                say('plainbearing_convection_inputs_action', label.(id{1}), d.lo, d.hi, d.unit)); %#ok<AGROW>
            bad{end + 1} = id{1}; %#ok<AGROW>
        end
    end
end

% the viscosity table: two rows or more, each temperature once, positive viscosities
visc = [];
if ~any(strcmp(bad, 'eta_table'))
    t = in.eta_table;
    ok = all(ismember({'T_C', 'eta_Pas'}, t.Properties.VariableNames)) && height(t) >= 2;
    if ok
        [Tv, order] = sort(t.T_C);
        ev = t.eta_Pas(order);
        ok = all(diff(Tv) > 0) && all(ev > 0);
    end
    if ok
        visc = struct('T', Tv(:), 'eta', ev(:));
    else
        warnings(end + 1) = gbd.calc.warn('plainbearing_eta_table', 'eta_table', 'warning', ...
            say('plainbearing_eta_table_msg'), say('plainbearing_eta_table_action', label.eta_table));
        bad{end + 1} = 'eta_table';
    end
end

% the feed hole narrower than the bearing
if force && ~any(ismember({'dL_mm', 'B_mm'}, bad)) && in.dL_mm >= in.B_mm
    warnings(end + 1) = gbd.calc.warn('plainbearing_dl_width', 'dL_mm', 'warning', ...
        say('plainbearing_dl_width_msg', in.dL_mm, in.B_mm), ...
        say('plainbearing_dl_width_action', label.dL_mm, in.B_mm));
    bad{end + 1} = 'dL_mm';
end

v = @(id) valueOf(in, id, bad);
D = v('D_mm') / 1000;
B = v('B_mm') / 1000;
F = v('F_N');
wJ = 2 * pi * v('nJ_rpm') / 60;
wB = 2 * pi * v('nB_rpm') / 60;
wF = 2 * pi * v('nF_rpm') / 60;
wh = abs(wJ + wB - 2 * wF);
U = abs(wJ - wB) * D / 2;

% ---------------------------------------------------------------- the film and its heat balance
HB = {'D_mm', 'B_mm', 'psi_pm', 'alphaB', 'alphaJ', 'F_N', 'nJ_rpm', 'nB_rpm', 'nF_rpm', ...
    'pb_feed', 'eta_table'};
HB = [HB, own];
whyFilm = inputReason(bad, HB, label);
whyAll = {};
if isempty(whyFilm) && ~(wh > 0)
    whyFilm = say('plainbearing_reason_omega');
    warnings(end + 1) = gbd.calc.warn('plainbearing_omega_zero', 'nJ_rpm', 'warning', ...
        say('plainbearing_omega_zero_msg'), say('plainbearing_omega_zero_action', label.nJ_rpm, def.nJ_rpm.hi));
end
H = [];
soEnd = NaN;
if isempty(whyFilm)
    p = struct('D', D, 'B', B, 'psi', in.psi_pm / 1000, 'alphaB', in.alphaB, 'alphaJ', in.alphaJ, ...
        'F', F, 'omegaJ', wJ, 'omegaB', wB, 'omegaF', wF, 'feed', char(in.pb_feed), ...
        'T', visc.T, 'eta', visc.eta, 'rho', RHO, 'rhoc', NaN, 'Ten', NaN, 'pen', NaN, 'dL', NaN, ...
        'A', NaN, 'kA', NaN, 'Tamb', NaN);
    if force
        p.rhoc = in.rhoc;
        p.Ten = in.Ten_C;
        p.pen = in.pen_MPa * 1e6;
        p.dL = in.dL_mm / 1000;
    else
        p.A = in.A_m2;
        p.kA = in.kA;
        p.Tamb = in.Tamb_C;
    end
    H = gbd.calc.plainbearing.heatBalance(p);
    K = gbd.calc.plainbearing.characteristics(B / D);
    soEnd = K.So(end);
    if ~(H.psi_eff > 0)
        whyFilm = say('plainbearing_reason_psi', short(H.T_eff), short(1000 * H.psi_eff, 0));
        warnings(end + 1) = gbd.calc.warn('plainbearing_psi_eff', 'psi_pm', 'warning', ...
            say('plainbearing_psi_eff_msg', short(H.T_eff), short(1000 * H.psi_eff, 0)), ...
            say('plainbearing_psi_eff_action', label.psi_pm, def.psi_pm.hi));
    elseif isnan(H.eps)
        whyFilm = say('plainbearing_reason_beyond', short(H.So, soEnd), short(soEnd, H.So));
        warnings(end + 1) = gbd.calc.warn('plainbearing_eps_beyond', 'F_N', 'warning', ...
            say('plainbearing_eps_beyond_msg', short(H.So, soEnd), short(soEnd, H.So)), ...
            say('plainbearing_eps_beyond_action', label.F_N, about(F * soEnd / H.So), label.B_mm));
    elseif ~H.converged
        whyAll = say('plainbearing_reason_noconv', H.iterations);
        field = 'Ten_C';
        if ~force
            field = 'Tamb_C';
        end
        warnings(end + 1) = gbd.calc.warn('plainbearing_no_convergence', field, 'warning', ...
            say('plainbearing_no_convergence_msg', H.iterations), ...
            say('plainbearing_no_convergence_action', label.(field), label.F_N));
    end
    if H.extrapolated
        warnings(end + 1) = gbd.calc.warn('plainbearing_eta_extrapolated', 'eta_table', 'warning', ...
            say('plainbearing_eta_extrapolated_msg', short(H.T_eff, visc.T(end)), visc.T(1), visc.T(end)), ...
            say('plainbearing_eta_extrapolated_action', label.eta_table, beyond(H.T_eff, visc.T)));
    end
end
film = isempty(whyFilm) && isempty(whyAll);

% ---------------------------------------------------------------- limits
material = '';
if ~any(strcmp(bad, 'pb_material'))
    material = char(in.pb_material);
end
plim = NaN;
if ~isempty(material)
    plim = PLIM.(material);
end
if ~isnan(valueOf(in, 'plim_MPa', bad)) || any(strcmp(bad, 'plim_MPa'))
    plim = valueOf(in, 'plim_MPa', bad);    % given, or at fault (the check names it)
end
hlim = valueOf(in, 'hlim_um', bad);
inTable = true;
if isnan(hlim) && ~any(strcmp(bad, 'hlim_um'))
    [hlim, inTable] = gbd.calc.plainbearing.filmLimit(v('D_mm'), U);
end
Tlim = valueOf(in, 'Tlim_C', bad);
if ~isnan(Tlim) || any(strcmp(bad, 'Tlim_C'))
    % given, or at fault (the check names it)
elseif force
    Tlim = TLIM_FORCE;
elseif feedOk
    Tlim = TLIM_CONV;
end

% ---------------------------------------------------------------- checks
pbar = F / (v('D_mm') * v('B_mm'));          % N/mm² = MPa
hmin = NaN;
Tbearing = NaN;
Re = NaN;
ReCr = NaN;
So = NaN;
if film
    hmin = H.hmin * 1e6;
    if force
        Tbearing = H.T_ex;
    else
        Tbearing = H.T_B;
    end
    Re = H.Re;
    ReCr = H.Re_cr;
    So = H.So;
end
need = struct('hmin', {[HB, {'hlim_um'}]}, 'pbar', {{'D_mm', 'B_mm', 'F_N', 'pb_material', 'plim_MPa'}}, ...
    'temperature', {[HB, {'Tlim_C'}]}, 'laminar', {HB}, 'eps_range', {HB});
checks = gbd.calc.check();
checks(end + 1) = checkOf('hmin', hmin, hlim, 'µm', 'min');
checks(end + 1) = checkOf('pbar', pbar, plim, 'MPa', 'max');
checks(end + 1) = checkOf('temperature', Tbearing, Tlim, '°C', 'max');
checks(end + 1) = checkOf('laminar', Re, ReCr, '–', 'max');
checks(end + 1) = checkOf('eps_range', So, soEnd, '–', 'max');

% ---------------------------------------------------------------- warnings on the result
if ~inTable && ~isnan(hlim)
    warnings(end + 1) = gbd.calc.warn('plainbearing_hlim_cell', 'hlim_um', 'info', ...
        say('plainbearing_hlim_cell_msg', in.D_mm, hlim), ...
        say('plainbearing_hlim_cell_action', label.hlim_um, def.hlim_um.lo, def.hlim_um.hi));
end
if strcmp(checks(1).state, 'finding')
    % the film has an optimum clearance: a trial at 1.1 psi says which way thickens it
    trial = p;
    trial.psi = 1.1 * p.psi;
    wider = gbd.calc.plainbearing.heatBalance(trial);
    if wider.converged && wider.hmin > H.hmin
        action = say('plainbearing_hmin_action_up', label.psi_pm, def.psi_pm.hi, label.B_mm);
    else
        action = say('plainbearing_hmin_action_down', label.psi_pm, def.psi_pm.lo, label.B_mm);
    end
    warnings(end + 1) = gbd.calc.warn('plainbearing_hmin', 'psi_pm', 'warning', ...
        say('plainbearing_hmin_msg', short(hmin, hlim), hlim), action);
end
if strcmp(checks(2).state, 'finding')
    % p̄ = F/(D B): the width that brings it to the limit, or the diameter where no width the
    % page takes does; and a material with a higher limit, or, for one with the highest, the
    % limit of the maker
    [width, shownB] = gbd.calc.shared.advised(F / (in.D_mm * plim), 'up');
    [field, action] = deal('B_mm', say('plainbearing_pbar_action', label.B_mm, width));
    if shownB > def.B_mm.hi
        [field, action] = deal('D_mm', say('plainbearing_pbar_size_action', label.D_mm, def.B_mm.hi));
    end
    if isempty(in.plim_MPa) && plim < max(structfun(@(x) x, PLIM))
        other = say('plainbearing_pbar_material_action', label.pb_material);
    else
        other = say('plainbearing_pbar_maker_action', label.plim_MPa);
    end
    warnings(end + 1) = gbd.calc.warn('plainbearing_pbar', field, 'warning', ...
        say('plainbearing_pbar_msg', short(pbar, plim), plim), strcat(action, {' '}, other));
end
if strcmp(checks(3).state, 'finding')
    % hot oil: with force feed more flow (a higher feed pressure) or cooler feed oil;
    % without pressure the oil carries no heat away, force feed does
    if force
        field = 'pen_MPa';
        action = say('plainbearing_temperature_force_action', label.pen_MPa, def.pen_MPa.hi, ...
            label.Ten_C, def.Ten_C.lo);
    else
        field = 'pb_feed';
        action = say('plainbearing_temperature_convection_action', label.pb_feed, label.A_m2, ...
            def.A_m2.hi);
    end
    warnings(end + 1) = gbd.calc.warn('plainbearing_temperature', field, 'warning', ...
        say('plainbearing_temperature_msg', short(Tbearing, Tlim), Tlim), action);
end
if strcmp(checks(4).state, 'finding')
    % Re = rho U C_R/eta ∝ psi_eff U and Re_cr = 41.3 sqrt(1/psi_eff): at the same viscosity
    % Re = Re_cr at psi_eff (Re_cr/Re)^(2/3), which is psi - psi_eff (1 - (Re_cr/Re)^(2/3)) at
    % 20 °C, or at the sliding speed U Re_cr/Re. The viscosity does not stay, though: a
    % smaller clearance runs hotter and a slower bearing cooler (under a turning load it may
    % run hotter too, as omega_h grows). So the heat balance gives the limit (laminarLimit):
    % of the clearance, down to the least the page takes; when none passes, of the faster of
    % the shaft's and the bush's speed (U ∝ |n_J - n_B|), searched down to a tenth of the
    % speed at the same viscosity; when none passes either (the slower film no longer
    % carries the load, or its heat balance has no state), the two have to come down
    % together. A clearance already at the least cannot: then no way was found, and the
    % warning says that
    least = def.psi_pm.lo;
    tightest = in.psi_pm <= least;
    [fast, slow, omega] = deal('nJ_rpm', 'nB_rpm', 'omegaJ');
    if in.nB_rpm > in.nJ_rpm
        [fast, slow, omega] = deal('nB_rpm', 'nJ_rpm', 'omegaB');
    end
    psiTo = NaN;
    if ~tightest
        clearances = logspace(log10(in.psi_pm), log10(least), 40);
        clearances(end) = least;
        psiTo = laminarLimit(@(x) excess(p, 'psi', shown(x) / 1000), clearances);
    end
    speed = @(share) in.(slow) + share * (in.(fast) - in.(slow));
    lowest = ReCr / Re / 10;
    shareTo = NaN;
    if isnan(psiTo)
        shareTo = laminarLimit(@(x) excess(p, omega, 2 * pi * shown(speed(x)) / 60), ...
            logspace(0, log10(lowest), 60));
    end
    field = fast;
    if ~isnan(psiTo)
        field = 'psi_pm';
        action = say('plainbearing_laminar_action', label.psi_pm, about(psiTo), least, label.(fast));
    elseif ~isnan(shareTo)
        key = 'plainbearing_laminar_speed_action';
        if tightest
            key = 'plainbearing_laminar_speed_least_action';
        end
        action = say(key, label.(fast), about(speed(shareTo)), label.psi_pm, least);
    elseif tightest
        action = say('plainbearing_laminar_none_action', label.(fast), about(speed(lowest)), ...
            label.psi_pm, least);
    else
        field = 'psi_pm';
        action = say('plainbearing_laminar_both_action', label.psi_pm, least, label.(fast));
    end
    warnings(end + 1) = gbd.calc.warn('plainbearing_laminar', field, 'warning', ...
        say('plainbearing_laminar_msg', short(Re, ReCr), short(ReCr, Re)), action);
end

% ---------------------------------------------------------------- rows
rows = gbd.calc.row();
BD = B / D;
rows = addRow(rows, 'BD', 'B/D', BD, '–', say('plainbearing_m_BD'), 'ISO 7902-1:2026, (4)');
rows = addRow(rows, 'U_J', 'U', U, 'm/s', say('plainbearing_m_U_J'), 'ISO 7902-1:2026, (3)');
rows = addRow(rows, 'omega_h', '\omega_h', wh, '1/s', say('plainbearing_m_omega_h'), 'ISO 7902-1:2026, (17)');
rows = addRow(rows, 'pbar', 'p̄', pbar, 'MPa', say('plainbearing_m_pbar'), 'ISO 7902-1:2026, (16)');
if ~isempty(H) && ~film
    % no film: the state that shows the cause
    rows = addRow(rows, 'psi_eff', '\psi_{eff}', 1000 * H.psi_eff, '‰', say('plainbearing_m_psi_eff'), ...
        'ISO 7902-1:2026, (21), (23)');
    rows = addRow(rows, 'So', 'So', H.So, '–', say('plainbearing_m_So'), 'ISO 7902-1:2026, (4)');
    rows = addRow(rows, 'iterations', 'n_{it}', H.iterations, '–', say('plainbearing_m_iterations'), ...
        'ISO 7902-1:2026, 7.4.3');
elseif ~isempty(H)
    if force
        rows = addRow(rows, 'T_eff', 'T_{eff}', H.T_eff, '°C', say('plainbearing_m_T_eff_force'), ...
            'ISO 7902-1:2026, 7.4.3');
        rows = addRow(rows, 'T_ex', 'T_{ex}', H.T_ex, '°C', say('plainbearing_m_T_ex'), ...
            'ISO 7902-1:2026, (14), 7.4.3');
    else
        rows = addRow(rows, 'T_eff', 'T_{eff}', H.T_eff, '°C', say('plainbearing_m_T_eff_convection'), ...
            'ISO 7902-1:2026, 7.4.3');
        rows = addRow(rows, 'T_B', 'T_B', H.T_B, '°C', say('plainbearing_m_T_B'), ...
            'ISO 7902-1:2026, (13), 7.4.3');
    end
    etaMethod = say('plainbearing_m_eta_eff');
    if H.extrapolated
        etaMethod = say('plainbearing_m_eta_eff_extrapolated');
    end
    rows = addRow(rows, 'eta_eff', '\eta_{eff}', H.eta_eff, 'Pa·s', etaMethod, ...
        'ISO 7902-2:2020, 8; ISO 7902-1:2026, Annex A, Example 1');
    rows = addRow(rows, 'psi_eff', '\psi_{eff}', 1000 * H.psi_eff, '‰', say('plainbearing_m_psi_eff'), ...
        'ISO 7902-1:2026, (21), (23)');
    rows = addRow(rows, 'So', 'So', H.So, '–', say('plainbearing_m_So'), 'ISO 7902-1:2026, (4)');
    numerical = 'ISO 7902-1:2026, 5.1–5.4';
    rows = addRow(rows, 'eps', '\epsilon', H.eps, '–', say('plainbearing_m_eps'), numerical);
    rows = addRow(rows, 'beta', '\beta', H.beta_deg, '°', say('plainbearing_m_beta'), numerical);
    rows = addRow(rows, 'hmin', 'h_{min}', H.hmin * 1e6, 'µm', say('plainbearing_m_hmin'), ...
        'ISO 7902-1:2026, (15)');
    rows = addRow(rows, 'fpsi', 'f/\psi_{eff}', H.fpsi, '–', say('plainbearing_m_fpsi'), ...
        'ISO 7902-1:2026, (5), (6); ISO 7902-2:2020, 6');
    rows = addRow(rows, 'f', 'f', H.f, '–', say('plainbearing_m_f'), 'ISO 7902-1:2026, (6)');
    rows = addRow(rows, 'Pf', 'P_f', H.Pf, 'W', say('plainbearing_m_Pf'), 'ISO 7902-1:2026, (7), (8)');
    rows = addRow(rows, 'Q3', 'Q_3', H.Q3 * 60000, 'L/min', say('plainbearing_m_Q3'), ...
        'ISO 7902-1:2026, (9)');
    rows = addRow(rows, 'Qp', 'Q_p', H.Qp * 60000, 'L/min', say('plainbearing_m_Qp'), ...
        'ISO 7902-1:2026, (10); ISO 7902-2:2020, 7.2, (6)');
    rows = addRow(rows, 'Q', 'Q', H.Q * 60000, 'L/min', say('plainbearing_m_Q'), 'ISO 7902-1:2026, (12)');
    rows = addRow(rows, 'Re', 'Re', H.Re, '–', say('plainbearing_m_Re', RHO), ...
        'ISO 7902-1:2026, (3); Eastman Turbo Oil 2380, TDS');
    rows = addRow(rows, 'Re_cr', 'Re_{cr}', H.Re_cr, '–', say('plainbearing_m_Re_cr'), ...
        'ISO 7902-1:2026, (3); Annex A, Example 1');
    rows = addRow(rows, 'iterations', 'n_{it}', H.iterations, '–', say('plainbearing_m_iterations'), ...
        'ISO 7902-1:2026, 7.4.3');
end

% ---------------------------------------------------------------- headline, summary, drawing
value = NaN;
if film
    value = hmin;
end
if isnan(checks(1).limit)
    out.headline = gbd.calc.shared.headline(say('plainbearing_headline'), value, 'µm', checks);
else
    out.headline = gbd.calc.shared.headline(say('plainbearing_headline'), value, 'µm', checks, {'min', checks(1).limit});
end
if film
    if isnan(hlim)
        t = {checks(1).reason_tr, checks(1).reason_en};
    elseif force
        t = say('plainbearing_summary_force', short(hmin, hlim), short(hlim), short(H.T_ex, Tlim), ...
            short(H.Pf), short(H.Q * 60000));
    else
        t = say('plainbearing_summary_convection', short(hmin, hlim), short(hlim), short(H.T_B, Tlim), short(H.Pf));
    end
    if any(strcmp({checks.state}, 'finding'))
        t = say('plainbearing_summary_bad', failing(checks), t);
    elseif any(strcmp({checks.state}, 'not_evaluated'))
        t = say('plainbearing_summary_open', t);
    else
        t = say('plainbearing_summary_good', t);
    end
else
    first = checks(find(strcmp({checks.state}, 'not_evaluated'), 1));
    t = say('plainbearing_summary_none', {first.reason_tr, first.reason_en});
end
out.summary_tr = t{1};
out.summary_en = t{2};
out.rows = rows;
out.checks = checks;
out.warnings = warnings;
out.figures = {};
out.zero_load = false;              % the load F is at least 1 N
if film
    out.figures = {@(ax, lang) drawPressure(ax, lang, H.eps, BD, D, H.psi_eff, H.eta_eff, wh)};
end

    function c = checkOf(id, value, limit, unit, sense)
        % The check id: not evaluated when an input it needs is at fault, when the
        % film cannot be computed (all but pbar) or when the heat balance did not
        % converge (all), each with its reason.
        why = inputReason(bad, need.(id), label);
        if isempty(why) && ~strcmp(id, 'pbar')
            why = whyFilm;
        end
        if isempty(why)
            why = whyAll;
        end
        if ~isempty(why)
            value = NaN;
        end
        c = gbd.calc.shared.limitCheck(id, say(['plainbearing_check_' id]), value, limit, unit, sense, why);
    end
end

% ---------------------------------------------------------------- helpers

function x = valueOf(in, id, bad)
% The value of a number input, NaN when it is at fault or empty.
x = NaN;
if ~any(strcmp(bad, id)) && isfield(in, id) && ~isempty(in.(id))
    x = in.(id);
end
end

function why = inputReason(bad, ids, label)
% The reason {tr, en} of a check that needs the inputs ids, naming those at fault;
% {} when none is.
hit = ids(ismember(ids, bad));
why = {};
if isempty(hit)
    return
end
tr = strjoin(cellfun(@(id) label.(id){1}, hit, 'UniformOutput', false), ', ');
en = strjoin(cellfun(@(id) label.(id){2}, hit, 'UniformOutput', false), ', ');
why = say('plainbearing_reason_inputs', {tr, en});
end

function rows = addRow(rows, id, symbol, value, unit, method, source)
% A result row, kept only when its value is a number.
if ~(isscalar(value) && isfinite(value))
    return
end
rows(end + 1) = gbd.calc.row(id, say(['plainbearing_row_' id]), symbol, value, unit, method, source);
end

function x = laminarLimit(e, grid)
% The largest value below grid(1) at which e, Re/Re_cr - 1 of the bearing there, is at most
% zero; NaN when there is none. Re is above Re_cr at grid(1): the values of grid (positive,
% descending) are tried in turn, and where one no longer lies above the limit, because it
% passes or because the film is lost (e NaN), 12 bisections find the largest passing value
% between it and the one before it, if there is any.
x = NaN;
before = 1;
for k = 2:numel(grid)
    v = e(grid(k));
    if v <= 0 || (isnan(v) && before > 0)
        low = grid(k);
        high = grid(k - 1);
        if v <= 0
            x = low;
        end
        for step = 1:12
            mid = sqrt(low * high);
            w = e(mid);
            if w <= 0
                x = mid;
                low = mid;
            elseif w > 0 || v <= 0
                high = mid;
            else
                low = mid;
            end
        end
        if ~isnan(x)
            return
        end
    end
    before = v;
end
end

function e = excess(p, field, value)
% Re/Re_cr - 1 of the bearing p with its field set to value, by the heat balance
% (gbd.calc.plainbearing.heatBalance); NaN when that finds no film or does not converge.
p.(field) = value;
H = gbd.calc.plainbearing.heatBalance(p);
e = NaN;
if H.converged && H.psi_eff > 0 && ~isnan(H.eps)
    e = H.Re / H.Re_cr - 1;
end
end

function x = shown(x)
% The number x as an action shows it (about), read back: what the user enters.
[~, x] = gbd.calc.shared.advised(x, 'down');
end

function t = about(x)
% An upper bound to keep to, roughly, {tr, en}: rounded down (gbd.calc.shared.advised).
t = gbd.calc.shared.advised(x, 'down');
end

function t = beyond(T, rows)
% The temperature of a row that makes the viscosity table, with rows at the temperatures
% rows, cover T [°C], {tr, en}: above the table rounded up, below it down.
way = 'up';
if T < rows(1)
    way = 'down';
end
t = gbd.calc.shared.advised(T, way);
end

function t = short(varargin)
% A computed value of a sentence, {tr, en} (gbd.calc.shared.short).
t = gbd.calc.shared.short(varargin{:});
end

function t = failing(checks)
% What fails, {tr, en}: the short names of the checks that are not met, for the summary.
ids = {checks(strcmp({checks.state}, 'finding')).id};
names = cellfun(@(id) say(['plainbearing_bad_' id]), ids, 'UniformOutput', false);
names = vertcat(names{:});
t = {strjoin(names(:, 1), ', '), strjoin(names(:, 2), ', ')};
end

function t = say(key, varargin)
% A dictionary text in both languages ({tr, en}), filled (gbd.calc.shared.say).
t = gbd.calc.shared.say(key, varargin{:});
end
