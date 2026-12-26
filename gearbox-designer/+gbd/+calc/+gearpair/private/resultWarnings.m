function W = resultWarnings(in, G, R)
%RESULTWARNINGS The warnings on a result of the gear pair calculator: each on the field
%   that acts, saying which way and how far, its limit rounded the safe way.
%   W = resultWarnings(in, G, R) for the inputs in, the geometry G ([] when it was not
%   built) and R with the fields label (the input labels by id, {tr, en}), internal,
%   clash (1x2: the mate's tip meets the root of gear k below its involute), epsLow,
%   pointed (1x2), trochoid (the tip clearance of an internal pair, private trochoid; NaN
%   in an external pair), tight (the given shifts too thick for the given a_w), aw0 (the centre
%   distance of the given shifts), noBacklash (j_bn not above zero), shift (the field of
%   the first shift the design's root method leaves out, or ''), checks, v, vmax and d1
%   (the pitch line velocity, its limit and the pinion's reference diameter), noLoad,
%   pair (the geometry inputs, gbd.calc.gearpair.geometry) and x2max (the upper bound of
%   x2).
%   Limits: the mate's active tip diameter that keeps clear of a root form circle,
%   ISO 21771-1:2024, (82) and (89); the tip diameter for eps_alpha = 1, (94) and (113);
%   the ring's tip at its base circle, (36); the tip diameter where the flanks meet, (43);
%   the shift sum a_w takes, (77); the ring's tip that clears trochoid interference (KHK
%   Gear Technical Reference, private tipAt), or the ring's teeth when that tip leaves
%   eps_alpha below 1; the pinion's thickness deviation of zero backlash,
%   ISO 21771-2:2025, (219)-(226).

label = R.label;
W = gbd.calc.warn();
if ~isempty(G) && isfinite(G.alpha_wt)
    W = [W, geometryWarnings(in, G, R)];
end
if ~isempty(R.shift)
    W(end + 1) = warnOf('gearpair_root_design_shift', R.shift, 'warning', {}, {label.(R.shift)});
end
byId = @(id) R.checks(strcmp({R.checks.id}, id));
H = [byId('S_H'), byId('S_H_st')];
if any(strcmp({H.state}, 'finding'))
    c = furthest(H);
    W(end + 1) = warnOf('gearpair_strength_H', 'b_mm', 'warning', {short(c.value, c.limit), c.limit}, ...
        {label.b_mm, rounded(in.b_mm * (c.limit / c.value)^2, 'up')});
end
F = [byId('S_F1'), byId('S_F2'), byId('S_F1_st'), byId('S_F2_st')];
if any(strcmp({F.state}, 'finding'))
    c = furthest(F);
    W(end + 1) = warnOf('gearpair_strength_F', 'mn_mm', 'warning', {short(c.value, c.limit), c.limit}, ...
        {label.mn_mm, rounded(in.mn_mm * sqrt(c.limit / c.value), 'up')});
end
if isfinite(R.v) && isfinite(R.vmax) && R.v > R.vmax
    W(end + 1) = warnOf('gearpair_speed', 'n1_rpm', 'warning', {short(R.v, R.vmax), R.vmax}, ...
        {label.n1_rpm, rounded(R.vmax * 60000 / (pi * R.d1), 'down')});
end
if R.noLoad
    W(end + 1) = warnOf('gearpair_no_load', 'T1_Nm', 'info', {}, {label.T1_Nm});
end
end

function t = short(x, limit)
% A computed value of a message in both languages, {tr, en}: three significant digits, more
% where they would hide on which side of limit it stands (gbd.ui.fmtShort).
t = {gbd.ui.fmtShort(x, 'tr', limit), gbd.ui.fmtShort(x, 'en', limit)};
end

function W = geometryWarnings(in, G, R)
% Undercut, interference, contact ratio, the ring's tip, pointed tips, the shift sum, no
% backlash.
label = R.label;
internal = R.internal;
W = gbd.calc.warn();
T = G.aw * sin(G.alpha_wt);
db = [G.db1, G.db2];

for k = 1:2 - internal
    x = in.(sprintf('x%d', k));
    x_min = G.(sprintf('x_min%d', k));
    if x < x_min
        field = sprintf('x%d', k);
        W(end + 1) = warnOf('gearpair_undercut', field, 'warning', ...
            {say(sprintf('gearpair_gear%d', k)), x, short(x_min, x)}, ...
            {label.(field), rounded(x_min, 'up')}); %#ok<AGROW>
    end
end

if any(R.clash)
    % the gear whose root the mate's tip meets, k, and its mate m: the mate's active tip
    % that reaches the root form circle of k exactly (the base circle for an undercut k)
    k = find(R.clash, 1);
    m = 3 - k;
    dFf = G.(sprintf('dFf%d', k));
    gFf = 0;
    if isfinite(dFf)
        gFf = sqrt(max(dFf^2 - db(k)^2, 0)) / 2;
    end
    msg = {say(sprintf('gearpair_name%d', k))};
    if internal
        % the ring's tip larger: a shorter ring tooth. Left empty, the tip follows x2:
        % with a_w given x2 moves the tip alone, to the same limit; without it x2 moves
        % a_w too, and the shift that clears the overlap is searched for
        dNa = sqrt((2 * (T + gFf))^2 + db(2)^2);
        action = {label.da2_mm, rounded(dNa, 'up')};
        key = 'gearpair_interference_action_ring_tip';
        if isempty(in.da2_mm) && ~isempty(in.aw_mm)
            key = 'gearpair_interference_action_ring';
        elseif isempty(in.da2_mm)
            [x2, aw] = ringShiftClearing(R.pair, R.x2max);
            if isfinite(x2)
                key = 'gearpair_interference_action_ring_free';
                action = [action, {rounded(x2, 'up'), aw}];
            end
        end
        W(end + 1) = warnOf('gearpair_interference', 'da2_mm', 'warning', msg, action, key);
    else
        dNa = sqrt((2 * max(T - gFf, 0))^2 + db(m)^2);
        if isempty(in.aw_mm) && (in.(sprintf('x%d', k)) < G.(sprintf('x_min%d', k)) ...
                || in.x1 + in.x2 < 0)
            % a larger shift of k helps only while k is undercut (its root form circle
            % stays at the base circle) or while the shift sum is negative: the root form
            % circle rises with d(g_Ff)/dx = m_n/sin(alpha_t), the contact with d(g_f)/dx
            % = m_n sin(alpha_t)/sin^2(alpha_wt), the faster one while alpha_wt < alpha_t
            field = sprintf('x%d', k);
            W(end + 1) = warnOf('gearpair_interference', field, 'warning', msg, ...
                {label.(field), say(sprintf('gearpair_tip%d', m), rounded(dNa, 'down'))});
        else
            % with a_w given the shift does not move the contact, and otherwise a larger
            % shift raises the root form circle faster than the contact: the mate's tip,
            % which acts in every case
            field = sprintf('da%d_mm', m);
            W(end + 1) = warnOf('gearpair_interference', field, 'warning', msg, ...
                {label.(field), rounded(dNa, 'down')}, 'gearpair_act_down_mm');
        end
    end
end

if R.epsLow
    % the tip diameter that gives g_alpha = p_bt: the pinion's, or the given ring's or
    % gear's
    pbt = pi * G.mt * cos(G.alpha_t);
    e1 = sqrt(max(G.da1^2 - G.db1^2, 0)) / 2;
    e2 = sqrt(max(G.da2^2 - G.db2^2, 0)) / 2;
    if internal
        e1req = pbt - T + e2;
        e2req = e1 + T - pbt;
    else
        e1req = pbt + T - e2;
        e2req = pbt + T - e1;
    end
    da1 = sqrt((2 * max(e1req, 0))^2 + G.db1^2);
    da2 = sqrt((2 * max(e2req, 0))^2 + G.db2^2);
    msg = {short(G.eps_alpha, 1)};
    if ~isempty(in.da1_mm)
        W(end + 1) = warnOf('gearpair_eps_low', 'da1_mm', 'warning', msg, ...
            {label.da1_mm, rounded(da1, 'up')}, 'gearpair_act_up_mm');
    elseif ~isempty(in.da2_mm) && ~internal
        W(end + 1) = warnOf('gearpair_eps_low', 'da2_mm', 'warning', msg, ...
            {label.da2_mm, rounded(da2, 'up')}, 'gearpair_act_up_mm');
    elseif ~isempty(in.da2_mm) && e2req >= 0
        W(end + 1) = warnOf('gearpair_eps_low', 'da2_mm', 'warning', msg, ...
            {label.da2_mm, rounded(da2, 'down')}, 'gearpair_act_down_mm');
    else
        W(end + 1) = warnOf('gearpair_eps_low', 'x1', 'warning', msg, ...
            {label.x1, rounded(da1, 'up')});
    end
end

if internal && G.da2 < G.db2
    if ~isempty(in.da2_mm)
        W(end + 1) = warnOf('gearpair_tip_base', 'da2_mm', 'warning', {}, ...
            {label.da2_mm, rounded(G.db2, 'up')}, 'gearpair_act_up_mm');
    else
        % d_a2 = d2 - 2 m_n (h_aP - x2) reaches d_b2
        W(end + 1) = warnOf('gearpair_tip_base', 'x2', 'warning', {}, ...
            {label.x2, rounded(in.haP - (G.d2 - G.db2) / (2 * G.mn), 'up')});
    end
end

if internal && R.trochoid < 0
    % the pinion's tip sweeps through the ring's tip: a shorter ring tooth (a larger
    % tip diameter, up to its root circle) or a larger tooth difference. The larger tip
    % shortens the path of contact: when the tip that clears the tips, entered as shown,
    % leaves eps_alpha below 1, the contact ratio's warning would send it back down, so
    % the warning asks for more teeth on the ring instead (that eps_alpha rounded down:
    % one just below 1 must not read as 1)
    da2 = tipAt(R.pair, 2, 'trochoid');
    epsAt = NaN;
    if isfinite(da2)
        p = R.pair;
        p.da2 = gbd.ui.parseNum(gbd.ui.fmt(da2, 'en', 'Round', 'up'), 'en');
        epsAt = gbd.calc.gearpair.geometry(p).eps_alpha;
    end
    if epsAt >= 1
        W(end + 1) = warnOf('gearpair_trochoid', 'da2_mm', 'warning', {R.trochoid}, ...
            {label.da2_mm, rounded(da2, 'up')});
    elseif isfinite(epsAt)
        W(end + 1) = warnOf('gearpair_trochoid', 'z2', 'warning', {R.trochoid}, ...
            {label.z2, rounded(da2, 'up'), rounded(epsAt, 'down')}, 'gearpair_trochoid_eps_action');
    else
        W(end + 1) = warnOf('gearpair_trochoid', 'z2', 'warning', {R.trochoid}, ...
            {label.z2}, 'gearpair_trochoid_teeth_action');
    end
end

for k = find(R.pointed)
    field = sprintf('da%d_mm', k);
    d_pt = G.(sprintf('d_pt%d', k));
    msg = {say(sprintf('gearpair_gear%d', k)), short(G.(sprintf('s_an%d', k)), 0)};
    if internal && k == 2
        % the ring's tooth thins towards its tip: a larger tip diameter
        W(end + 1) = warnOf('gearpair_pointed', field, 'warning', msg, ...
            {label.(field), rounded(d_pt, 'up')}, 'gearpair_act_up_mm'); %#ok<AGROW>
    elseif ~isempty(in.(field))
        W(end + 1) = warnOf('gearpair_pointed', field, 'warning', msg, ...
            {label.(field), rounded(d_pt, 'down')}, 'gearpair_act_down_mm'); %#ok<AGROW>
    else
        x = sprintf('x%d', k);
        W(end + 1) = warnOf('gearpair_pointed', x, 'warning', msg, ...
            {label.(x), rounded(d_pt, 'down')}); %#ok<AGROW>
    end
end

for k = find(R.thin)
    % a tip thinner than 0.4 mn, not pointed: the tip diameter that keeps 0.4 mn (the
    % ring's tooth thins towards its tip: a larger one), else less shift
    field = sprintf('da%d_mm', k);
    x = sprintf('x%d', k);
    d = tipAt(R.pair, k, 'thick');
    msg = {say(sprintf('gearpair_gear%d', k)), short(G.(sprintf('s_an%d', k)), 0.4 * G.mn), 0.4 * G.mn};
    if ~isfinite(d)
        W(end + 1) = warnOf('gearpair_tip_thin', x, 'warning', msg, {label.(x)}, ...
            'gearpair_tip_thin_shift_action'); %#ok<AGROW>
    elseif internal && k == 2
        W(end + 1) = warnOf('gearpair_tip_thin', field, 'warning', msg, ...
            {label.(field), rounded(d, 'up')}, 'gearpair_act_up_mm'); %#ok<AGROW>
    elseif ~isempty(in.(field))
        W(end + 1) = warnOf('gearpair_tip_thin', field, 'warning', msg, ...
            {label.(field), rounded(d, 'down')}, 'gearpair_act_down_mm'); %#ok<AGROW>
    else
        W(end + 1) = warnOf('gearpair_tip_thin', x, 'warning', msg, ...
            {label.(x), rounded(d, 'down')}); %#ok<AGROW>
    end
end

if R.tight
    % x1 down to the sum a_w takes, or a_w to the one of the given shifts
    xsum = round(G.xsum_aw, 9);
    if internal
        given = in.x2 - in.x1;
        limit = in.x2 - xsum;
    else
        given = in.x1 + in.x2;
        limit = xsum - in.x2;
    end
    limit = round(limit, 9);
    msg = {given, xsum};
    if isfinite(R.aw0) && ~internal
        W(end + 1) = warnOf('gearpair_shift_sum', 'x1', 'warning', msg, ...
            {label.x1, rounded(limit, 'down'), say('gearpair_aw_up', rounded(R.aw0, 'up'))});
    elseif isfinite(R.aw0)
        W(end + 1) = warnOf('gearpair_shift_sum', 'x1', 'warning', msg, ...
            {label.x1, rounded(limit, 'down'), say('gearpair_aw_down', rounded(R.aw0, 'down'))});
    else
        W(end + 1) = warnOf('gearpair_shift_sum', 'x1', 'warning', msg, ...
            {label.x1, rounded(limit, 'down')}, 'gearpair_act_down');
    end
end

if R.noBacklash && ~R.tight
    % j_wt is linear in A_sn1, with the slope -d_w1/(z1 m_n) (ISO 21771-2:2025, (219)):
    % the pinion's deviation of zero backlash, which the tight shift sum's own warning
    % replaces
    [jt, jn] = backlash(G, in.Asn1_mm, in.Asn2_mm, in.Aa_mm);
    slope = jt - backlash(G, in.Asn1_mm - 1, in.Asn2_mm, in.Aa_mm);
    W(end + 1) = warnOf('gearpair_no_backlash', 'Asn1_mm', 'warning', {short(jn, 0)}, ...
        {label.Asn1_mm, rounded(in.Asn1_mm - jt / slope, 'down')});
end
end

function [x2, aw] = ringShiftClearing(p, x2max)
% The ring's shift (the sign of the KHK Gear Technical Reference) from which the pinion's
% root form circle keeps clear of the ring's tip with the working centre distance free,
% and that distance at the shift as shown, rounded up; NaN when no shift up to x2max
% clears it.
x2 = NaN;
aw = NaN;
grid = unique([p.x2:0.05:x2max, x2max]);
gap = arrayfun(@(x) clearance(p, x), grid);
at = find(gap >= 0, 1);
if isempty(at) || at == 1 || ~(gap(at - 1) < 0)
    return
end
root = fzero(@(x) clearance(p, x), grid([at - 1, at]));
p.x2 = gbd.ui.parseNum(gbd.ui.fmt(root, 'en', 'Round', 'up'), 'en');
if clearance(p, p.x2) >= 0
    x2 = root;
    G = gbd.calc.gearpair.geometry(p);
    aw = G.aw;
end
end

function c = clearance(p, x2)
% g_f1 - g_Ff1 of the pair p with the ring's shift x2: below 0 the ring's tip meets the
% pinion's root below its involute.
p.x2 = x2;
G = gbd.calc.gearpair.geometry(p);
gFf = 0;
if isfinite(G.dFf1)
    gFf = sqrt(max(G.dFf1^2 - G.db1^2, 0)) / 2;
end
c = G.g_f1 - gFf;
end

function c = furthest(checks)
% The one of the checks that is furthest below its limit.
checks = checks(strcmp({checks.state}, 'finding'));
[~, k] = min([checks.value] ./ [checks.limit]);
c = checks(k);
end
