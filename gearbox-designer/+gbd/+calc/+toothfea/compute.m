function out = compute(in, levels)
%COMPUTE The tooth root stress of an external gear by two methods: ISO 6336-3 Method B and
%   finite elements.
%   out = gbd.calc.toothfea.compute(in) follows the calculator contract
%   (gbd.calc.validateOut) for the inputs in of gbd.calc.toothfea.spec.
%   out = gbd.calc.toothfea.compute(in, levels) takes the meshes levels (elements on a length
%   of the fillet radius, two or more) in place of [6 12 24].
%
%   Both methods rate the gear in.gear on the virtual spur tooth of its normal section, with
%   the load at the outer point of single pair contact:
%     ISO   Y_F Y_S/f_eps of gbd.calc.gearpair.rootFormB
%     FEA   the largest first principal stress on the fillet over F_t/(b m_n),
%           gbd.calc.toothfea.rootFea, on each mesh; the finest one counts
%   sigma_F0 = F_t/(b m_n) times either, F_t = 2000 T1/d1. The load distribution f_eps, the
%   helix, rim and tooth depth factors Y_beta, Y_B, Y_DT and the K factors multiply both
%   alike and stay outside.
%
%   Checks: root_difference (the two stresses differ by at most 10 %) and mesh_convergence
%   (the two finest meshes by at most 2 %), both limits the app's assumption. A difference
%   above its limit has a warning on the field that acts: with the higher ISO value (the safe
%   side) on the gear's shift (alphan_deg above 20 deg without one), with which the difference
%   grows, with the higher FEA value on mn_mm.
%   Without the Partial Differential Equation Toolbox (gbd.calc.shared.toolbox), or for a tooth
%   that cannot be modelled (private modelWarnings says why and on which field), the rows of
%   the finite elements are left out and both checks are not evaluated; the rows of ISO stay.
%   A rim s_R below 1.2 tooth depths gets a warning: both values are those of a solid rim.
%   The headline is the difference FEA/ISO - 1 [%]. The summary says whether the two methods
%   agree, the two stresses and which method is lower. Every text comes from
%   data/strings/toothfea.csv.

if nargin < 2
    levels = [6 12 24];
end
MAX_DIFFERENCE = gbd.audit.limit('root_second');            % %
MAX_CONVERGENCE = 2;            % %
FEM = 'MATLAB Partial Differential Equation Toolbox';

S = gbd.calc.toothfea.spec();
label = struct();
for d = S.inputs
    label.(d.id) = {d.label_tr, d.label_en};
end
[warnings, bad] = gbd.calc.shared.checkInputs(in, S);
why = inputReason(bad(~strcmp(bad, 'sR_mm')), label);    % why there is no value of either method

% ---------------------------------------------------------------- the pair and ISO's tooth
valid = isempty(why);
G = [];
if valid
    k = str2double(char(in.gear));
    pair = struct('z1', in.z1, 'z2', in.z2, 'mn', in.mn_mm, 'alpha_n', in.alphan_deg, ...
        'beta', in.beta_deg, 'b', in.b_mm, 'x1', in.x1, 'x2', in.x2, 'internal', false, ...
        'haP', in.haP, 'hfP', in.hfP, 'rhofP', in.rhofP, 'aw', in.aw_mm, 'da1', in.da1_mm, ...
        'da2', in.da2_mm);
    G = gbd.calc.gearpair.geometry(pair);
    G.hfP = in.hfP;
    G.rhofP = in.rhofP;
    w = pairWarning(in, G, pair, label);
    if ~isempty(w)
        warnings = [warnings, w];
        why = say('toothfea_reason_pair');
    end
end
paired = isempty(why);
iso = NaN;
Y = [];
whyIso = why;
if paired
    Y = gbd.calc.gearpair.rootFormB(G, k);
    iso = Y.Y_F / Y.f_eps * Y.Y_S;
    if isnan(iso)
        w = notchWarning(Y, G, k, label);
        whyIso = {w.msg_tr, w.msg_en};
        warnings(end + 1) = w;
    end
end

% ---------------------------------------------------------------- the finite elements
R = [];                         % one result per mesh
whyFea = why;
if paired
    first = gbd.calc.toothfea.rootFea(G, k, []);
    T = gbd.calc.shared.toolbox('pde');
    if isempty(first.why) && T.ok
        for n = levels
            gbd.calc.shared.pace(find(levels == n, 1), numel(levels));
            r = gbd.calc.toothfea.rootFea(G, k, n);
            if ~isempty(r.why)
                first = r;
                R = [];
                break
            end
            R = [R, r]; %#ok<AGROW>
        end
    end
    warnings = [warnings, modelWarnings(in, G, k, first, label)];
    if ~isempty(first.why)
        whyFea = say('toothfea_reason_model');
    elseif ~T.ok
        whyFea = {T.reason_tr, T.reason_en};
    end
end
fea = NaN;
change = NaN;
if ~isempty(R)
    fea = R(end).Y;
    change = 100 * abs(R(end).Y / R(end - 1).Y - 1);
end
difference = 100 * (fea / iso - 1);

% ---------------------------------------------------------------- the stresses
sigma = NaN;                    % F_t/(b m_n) [MPa]
if paired
    F_t = 2000 * in.T1_Nm / G.d1;
    sigma = F_t / (in.b_mm * in.mn_mm);
end
rows = gbd.calc.row();
if isfinite(iso)
    rows(end + 1) = row('sF0_iso', '\sigma_{F0,ISO}', iso * sigma, 'MPa', 'ISO 6336-3:2019, (4)');
end
if isfinite(fea)
    rows(end + 1) = row('sF0_fea', '\sigma_{F0,FEA}', fea * sigma, 'MPa', FEM);
end
if isfinite(difference)
    rows(end + 1) = row('difference', '\Delta', difference, '%', [FEM '; ISO 6336-3:2019']);
end
if paired
    rows = [rows, ...
        row('Y_iso', 'Y_{FS,ISO}', iso, '–', 'ISO 6336-3:2019, (9), (62)'), ...
        row('Y_F', 'Y_F/f_\varepsilon', Y.Y_F / Y.f_eps, '–', 'ISO 6336-3:2019, (9)'), ...
        row('Y_S', 'Y_S', Y.Y_S, '–', 'ISO 6336-3:2019, (62)')];
end
if ~isempty(R)
    rows = [rows, ...
        row('Y_fea', 'Y_{FS,FEA}', fea, '–', FEM), ...
        row('angle', '\vartheta_{max}', R(end).angle_deg, '°', FEM)];
end
if paired
    rows = [rows, ...
        row('z_n', 'z_n', first.outline.z_n, '–', 'ISO 6336-3:2019, (16)'), ...
        row('eps_alpha', '\varepsilon_\alpha', G.eps_alpha, '–', 'ISO 21771-1:2024, (113)'), ...
        row('s_Fn', 's_{Fn}', Y.s_Fn, 'mm', 'ISO 6336-3:2019, (30)'), ...
        row('rho_F', '\rho_F', Y.rho_F, 'mm', 'ISO 6336-3:2019, (31)'), ...
        row('q_s', 'q_s', Y.q_s, '–', 'ISO 6336-3:2019, (64)'), ...
        row('h_Fe', 'h_{Fe}', Y.h_Fe, 'mm', 'ISO 6336-3:2019, (32)'), ...
        row('f_eps', 'f_\varepsilon', Y.f_eps, '–', 'ISO 6336-3:2019, (10)–(14)'), ...
        row('F_t', 'F_t', F_t, 'N', 'ISO 6336-1:2019, (1)')];
end
if ~isempty(R)
    rows = [rows, row('convergence', '\delta_{mesh}', change, '%', FEM), ...
        row('nodes', 'N_{node}', R(end).nodes, '–', FEM)];
end

% ---------------------------------------------------------------- checks
whyDifference = whyFea;
if isempty(whyDifference)
    whyDifference = whyIso;
end
limit = [MAX_DIFFERENCE, MAX_CONVERGENCE];
if ~valid
    limit = [NaN, NaN];
end
checks = [check('root_difference', abs(difference), limit(1), whyDifference), ...
    check('mesh_convergence', change, limit(2), whyFea)];

% ---------------------------------------------------------------- warnings on the result
short = @(x, n) {gbd.ui.fmt(x, 'tr', 'Significant', n), gbd.ui.fmt(x, 'en', 'Significant', n)};
if strcmp(checks(1).state, 'finding')
    if difference < 0
        field = sprintf('x%d', k);
        least = max(G.(sprintf('x_min%d', k)), 0);
        args = {label.(field), rounded(least, 'up')};
        variant = '';
        if in.(field) <= least && in.alphan_deg > 20
            field = 'alphan_deg';
            args = {label.alphan_deg, 20};
        elseif in.(field) <= least
            args = args(1);
            variant = '_keep';
        end
        warnings(end + 1) = warnOf('toothfea_difference', field, 'warning', ...
            {gbd.calc.shared.short(-difference, MAX_DIFFERENCE)}, ...
            args, variant);
    else
        ratio = {gbd.ui.fmt(iso / fea, 'tr', 'Significant', 3, 'Round', 'down'), ...
            gbd.ui.fmt(iso / fea, 'en', 'Significant', 3, 'Round', 'down')};
        warnings(end + 1) = warnOf('toothfea_difference', 'mn_mm', 'warning', ...
            {gbd.calc.shared.short(difference, MAX_DIFFERENCE)}, ...
            {ratio, label.mn_mm, label.b_mm}, '_fea');
    end
end
if strcmp(checks(2).state, 'finding')
    warnings(end + 1) = warnOf('toothfea_convergence', 'rhofP', 'warning', ...
        {gbd.calc.shared.short(change, MAX_CONVERGENCE), MAX_CONVERGENCE}, {label.rhofP, rounded(min(first.outline.rho_max, 0.5), 'down')});
end
if paired && ~isempty(in.sR_mm) && ~any(strcmp(bad, 'sR_mm'))
    h_t = (G.(sprintf('da%d', k)) - G.(sprintf('df%d', k))) / 2;
    backup = in.sR_mm / h_t;
    if backup < 1.2
        variant = '';
        args = {short(backup, 3), short(1.6 * log(2.242 / backup), 3)};
        if backup <= 0.5
            variant = '_least';
            args = args(1);
        end
        warnings(end + 1) = warnOf('toothfea_thin_rim', 'sR_mm', 'warning', args, ...
            {label.sR_mm, rounded(1.2 * h_t, 'up')}, variant);
    end
end

% ---------------------------------------------------------------- headline, summary, drawings
out.headline = gbd.calc.shared.headline(say('toothfea_headline'), difference, '%', checks);
if isfinite(difference)
    word = 'agree';
    if strcmp(checks(1).state, 'finding')
        word = 'apart';
    elseif strcmp(checks(2).state, 'finding')
        word = 'mesh';
    end
    ways = {'toothfea_summary_lower', 'toothfea_summary_higher'};
    t = strcat(say(['toothfea_summary_' word]), {' '}, say(ways{1 + (difference > 0)}, ...
        say(sprintf('toothfea_gear%d', k)), short(iso * sigma, 4), short(fea * sigma, 4), ...
        gbd.calc.shared.short(abs(difference), MAX_DIFFERENCE), MAX_DIFFERENCE));
elseif isfinite(iso)
    t = say('toothfea_summary_iso', say(sprintf('toothfea_gear%d', k)), short(iso * sigma, 4), whyFea);
else
    t = say('toothfea_summary_none', {checks(1).reason_tr, checks(1).reason_en});
end
out.summary_tr = t{1};
out.summary_en = t{2};
out.rows = rows;
out.checks = checks;
out.warnings = warnings;
out.figures = {};
out.zero_load = false;
if ~isempty(R)
    out.figures = {@(ax, lang) drawStress(ax, lang, R(end), sigma), ...
        @(ax, lang) drawConvergence(ax, lang, levels, sigma * [R.Y], [R.nodes], sigma * iso)};
    out.data = @() ownData(R, levels, sigma);
end
end

% ---------------------------------------------------------------- helpers

function c = check(id, value, limit, why)
% The check id of a value [%] against its upper limit; why ({tr, en}) when not evaluated.
c = gbd.calc.shared.limitCheck(id, say(['toothfea_chk_' id]), value, limit, '%', 'max', why);
end

function why = inputReason(bad, label)
% The reason, {tr, en}, naming the invalid inputs bad; {} when there is none.
why = {};
if isempty(bad)
    return
end
of = @(j) strjoin(cellfun(@(id) label.(id){j}, bad, 'UniformOutput', false), ', ');
why = say('toothfea_reason_inputs', {of(1), of(2)});
end

function w = pairWarning(in, G, pair, label)
% Why the two gears do not mesh, on the field that acts, or an empty list: no working
% pressure angle, or a contact ratio below 1 (ISO 6336-1:2019, Clause 1), where a load by a
% single pair of teeth has no outer point. pair holds the inputs of the geometry G.
w = gbd.calc.warn();
if ~isfinite(G.alpha_wt)
    if ~isempty(in.aw_mm)
        w = warnOf('toothfea_aw', 'aw_mm', 'error', {}, {label.aw_mm, rounded(G.a * cos(G.alpha_t), 'up')});
    else
        sum_min = -(in.z1 + in.z2) * (tan(G.alpha_t) - G.alpha_t) / (2 * tand(in.alphan_deg));
        w = warnOf('toothfea_xsum', 'x1', 'error', {}, {label.x1, rounded(sum_min, 'up')});
    end
elseif ~(G.eps_alpha >= 1)
    ratio = gbd.calc.shared.short(G.eps_alpha, 1);
    pair.aw = [];
    aw = gbd.calc.gearpair.geometry(pair).aw;           % that of the given shifts
    if in.aw_mm > aw
        w = warnOf('toothfea_eps', 'aw_mm', 'warning', {ratio}, {label.aw_mm, rounded(aw, 'up')}, '_apart');
        return
    end
    % the tip diameters with which the path of contact is one base pitch long
    p_bt = pi * G.mt * cos(G.alpha_t);
    reach = @(d, db) sqrt(max(d^2 - db^2, 0)) / 2;
    need = p_bt + G.aw * sin(G.alpha_wt) - [reach(G.da2, G.db2), reach(G.da1, G.db1)];
    da = hypot(2 * max(need, 0), [G.db1, G.db2]);
    k = 1 + (isempty(in.da1_mm) && ~isempty(in.da2_mm));
    field = sprintf('da%d_mm', k);
    if isempty(in.(field))
        w = warnOf('toothfea_eps', 'haP', 'warning', {ratio}, {label.haP, label.(field), rounded(da(1), 'up')});
    else
        w = warnOf('toothfea_eps', field, 'warning', {ratio}, {label.(field), rounded(da(k), 'up')}, '_given');
    end
end
end

function w = notchWarning(Y, G, k, label)
% ISO's value is missing: the notch parameter outside 1 <= q_s < 8, or no 30 degree tangent.
x = sprintf('x%d', k);
if Y.q_s >= 8
    w = warnOf('toothfea_notch', 'rhofP', 'warning', {gbd.calc.shared.short(Y.q_s, 8)}, {label.rhofP});
else
    w = warnOf('toothfea_notch', x, 'warning', {}, {label.(x), rounded(G.(sprintf('x_min%d', k)), 'up')}, '_blunt');
end
end
