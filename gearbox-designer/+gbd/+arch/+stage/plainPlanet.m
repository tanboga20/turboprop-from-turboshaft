function p = plainPlanet(D, B, F, n_rel, opt)
%PLAINPLANET The plain journal bearing between a planet and its pin.
%   p = gbd.arch.stage.plainPlanet(D, B, F, n_rel)
%   p = gbd.arch.stage.plainPlanet(D, B, F, n_rel, opt)
%   opt = gbd.arch.stage.plainPlanet()           the default options
%
%   D and B [mm] are the bore and the width, F [N] the load, which stands still relative
%   to the carrier as the pin does, and n_rel [rpm] the speed of the planet on the pin.
%   The oil is force fed through one hole opposite the load and carries all the heat. The
%   relations are those of gbd.calc.plainbearing.heatBalance (ISO 7902-1:2026, 7.4), but
%   the film is read from the table gbd.arch.stage.filmTable (cubic in ln(B/D)) instead of
%   being solved.
%   Fields of opt, each with a default when left out:
%     psi         relative clearance at 20 °C, 0.0015 (assumption of the app: within the
%                 0.1 % to 0.3 % that US 12,173,661 B2 gives for planet bearings of 120 to
%                 200 mm; no public value was found for smaller ones)
%     alphaB, alphaJ  linear expansion of planet and pin [1/K]: both steel, the value of
%                 the calculator's shaft, so the clearance does not change with
%                 temperature (assumption of the app: the lining is thin)
%     T_en, p_en, dL_mm  inlet temperature [°C], feed pressure [MPa] and feed hole [mm]:
%                 the calculator's (gbd.calc.plainbearing.spec, with their sources)
%     oil         struct with T [°C], eta [Pa·s] (ascending in T), rhoc [J/(m³ K)] and rho
%                 [kg/m³]: the calculator's default oil
%     p_lim_MPa, T_lim_C  the limits (gbd.calc.plainbearing.limits; the pressure that of a
%                 copper-lead lining, the calculator's default)
%     h_lim_um    the limit of the film; [] (default): that of the table for D and the
%                 sliding speed of each state (gbd.calc.plainbearing.filmLimit)
%     F_st, n_st  the transient loads [N] and their speeds [rpm], one element per state;
%                 [] (default): not checked. The mean pressure is checked at the largest
%                 load, the film at every state: the one nearest its limit is reported
%     F_lo, n_lo  other running loads [N] and their speeds [rpm], alike; [] (default): none.
%                 Only the film is checked at them, at every state, the one nearest its
%                 limit reported (gbd.arch.stage.plainStates gives both groups)
%     P_top_W     for a search, [] by default: a bearing that fails at the load F, or whose
%                 friction loss there is not below P_top_W, only says ok false; its
%                 transient film is not computed
%
%   p has the fields
%     ok          every check passes
%     cause       '' when ok, else what the check furthest from its limit is about: 'film'
%                 (h_min, Re, So, B/D), 'pressure' or 'temperature'
%     D B psi pbar U    [mm], [mm], the clearance at the oil temperature, [MPa], [m/s]
%     eps h_min_um T_ex P_f_W Q_Lmin Re Re_cr   the film; NaN when there is none
%     h_lim_um    the limit of h_min [µm]
%     st          of the transient state reported, a struct with k (its index in F_st), F
%                 [N], n [rpm], U [m/s] and h_lim_um [µm]; [] when none was checked
%     lo          the same of the other running state reported (k its index in F_lo)
%     So beta_deg T_eff eta   its Sommerfeld number, attitude angle [°], effective
%                 temperature [°C] and the viscosity there [Pa·s]
%     checks      rows {name, value, op, limit, unit} as gbd.arch.select.reading takes
%                 them: h_min, p_m (pbar), T_ex, Re <= Re_cr and So within the table (eps 0.98); of
%                 the transient load h_min,st, p_m,st and So_st; of the other running
%                 states h_min,lo and So_lo; and B/D alone in place of the film's when it
%                 lies outside the table
%   Where the oil heats up until the load no longer finds a film in the table, the film's
%   values are NaN and the So at which it is lost fails its check; where it would pass
%   500 °C, they are NaN and T_ex 500. No life is computed:
%   the wear of starts and stops is not covered.

persistent base K
if isempty(base)
    K = gbd.arch.stage.filmTable();
    base = defaults();
end
o = base;
if nargin == 0
    p = o;
    return
end
if nargin > 4
    for f = fieldnames(opt)'
        o.(f{1}) = opt.(f{1});
    end
end

r = B / D;
U = pi * D / 60000 * abs(n_rel);
h_lim = filmLimitOf(o, D, U);
[st, lo] = deal([]);
pbar = F / (D * B);
rows = {'p_m', pbar, '<=', o.p_lim_MPa, 'MPa'};
about = {'pressure'};
s = noFilm(NaN);
s.psi = o.psi;
if r < K.BD(1) || r > K.BD(end)
    if r < K.BD(1)
        rows(end + 1, :) = {'B/D', r, '>=', K.BD(1), '–'};
    else
        rows(end + 1, :) = {'B/D', r, '<=', K.BD(end), '–'};
    end
    about{end + 1} = 'film';
    inTable = false;
else
    c = columnsAt(K, r);
    [s, SoMax] = balance(c, D, B, F, n_rel, o);
    rows = [{'h_min', s.h_min_um, '>=', h_lim, 'µm'}; rows; {
        'T_ex', s.T_ex, '<=', o.T_lim_C, '°C'
        'Re',   s.Re,   '<=', s.Re_cr,   '–'
        'So',   s.So,   '<=', SoMax,     '–'}];
    about = {'film', 'pressure', 'temperature', 'film', 'film'};
    inTable = true;
end
out = ~isempty(o.P_top_W) && ~(s.P_f_W < o.P_top_W && s.h_min_um >= h_lim ...
    && s.T_ex <= o.T_lim_C && s.Re <= s.Re_cr && pbar <= o.p_lim_MPa);
if ~isempty(o.F_lo) && ~out && inTable
    [t, lo] = nearest(c, D, B, SoMax, o, o.F_lo, o.n_lo);
    rows = [rows; {
        'h_min,lo', t.h_min_um, '>=', lo.h_lim_um, 'µm'
        'So_lo',    t.So,       '<=', SoMax,       '–'}];
    about = [about, {'film', 'film'}];
end
if ~isempty(o.F_st) && ~out
    rows(end + 1, :) = {'p_m,st', max(o.F_st) / (D * B), '<=', o.p_lim_MPa, 'MPa'};
    about{end + 1} = 'pressure';
    if inTable
        [t, st] = nearest(c, D, B, SoMax, o, o.F_st, o.n_st);
        rows = [rows; {
            'h_min,st', t.h_min_um, '>=', st.h_lim_um, 'µm'
            'So_st',    t.So,       '<=', SoMax,      '–'}];
        about = [about, {'film', 'film'}];
    end
end

% ok only when every margin is a number of at least 1: a missing value never passes
value = [rows{:, 2}];
limit = [rows{:, 4}];
margin = limit ./ value;
atLeast = strcmp(rows(:, 3), '>=')';
margin(atLeast) = value(atLeast) ./ limit(atLeast);
ok = all(margin >= 1) && ~out;
cause = '';
if ~ok
    [m, k] = min(margin);
    cause = about{k};
    if ~(m < 1)
        cause = 'film';
    end
end
p = struct('ok', ok, 'cause', cause, 'D', D, 'B', B, 'psi', s.psi, 'pbar', pbar, ...
    'U', U, 'eps', s.eps, 'h_min_um', s.h_min_um, 'T_ex', s.T_ex, ...
    'P_f_W', s.P_f_W, 'Q_Lmin', s.Q_Lmin, 'Re', s.Re, 'Re_cr', s.Re_cr, ...
    'So', s.So, 'beta_deg', s.beta, 'T_eff', s.T_eff, 'eta', s.eta, ...
    'h_lim_um', h_lim, 'st', st, 'lo', lo, 'checks', {rows});
end

function [t, st] = nearest(c, D, B, SoMax, o, F, n)
% Of the states with the loads F [N] and the speeds n [rpm], the film t of the one nearest
% its limit (the smallest h_min/h_lim; one without a film before any other, by its So) and
% that state st. For a search (o.P_top_W given) the first state that fails is enough: the
% bearing is not taken.
least = Inf;
for k = 1:numel(F)
    U = pi * D / 60000 * abs(n(k));
    h_lim = filmLimitOf(o, D, U);
    s = balance(c, D, B, F(k), n(k), o);
    margin = s.h_min_um / h_lim;
    if isnan(margin)
        margin = -s.So / SoMax;
    end
    if k == 1 || margin < least
        least = margin;
        t = s;
        st = struct('k', k, 'F', F(k), 'n', n(k), 'U', U, 'h_lim_um', h_lim);
    end
    if least < 1 && ~isempty(o.P_top_W)
        return
    end
end
end

function h = filmLimitOf(o, D, U)
% The limit of the film [µm]: the option's, else the table's.
h = o.h_lim_um;
if isempty(h)
    h = gbd.calc.plainbearing.filmLimit(D, U);
end
end

function o = defaults()
% The options of the calculator's defaults and limits, one place for both.
L = gbd.calc.plainbearing.limits();
in = gbd.calc.defaults(gbd.calc.plainbearing.spec());
o = struct('psi', 0.0015, 'alphaB', in.alphaJ, 'alphaJ', in.alphaJ, ...
    'T_en', in.Ten_C, 'p_en', in.pen_MPa, 'dL_mm', in.dL_mm, ...
    'oil', struct('T', in.eta_table.T_C, 'eta', in.eta_table.eta_Pas, 'rhoc', in.rhoc, 'rho', L.rho), ...
    'h_lim_um', [], 'p_lim_MPa', L.p_lim_MPa.(char(in.pb_material)), 'T_lim_C', L.T_force_C, ...
    'F_st', [], 'n_st', [], 'F_lo', [], 'n_lo', [], 'P_top_W', []);
end

function c = columnsAt(K, r)
% ln So, beta and Q3* over the eccentricities of the fine table at the relative width r:
% the cubic through the four nearest widths, in ln(B/D).
n = numel(K.BD);
j = min(max(sum(K.BD <= r) - 1, 1), n - 3) + (0:3);
x = log(K.BD(j));
w = ones(1, 4);
for a = 1:4
    for b = [1:a - 1, a + 1:4]
        w(a) = w(a) * (log(r) - x(b)) / (x(a) - x(b));
    end
end
c = struct('eps', K.fine.eps, 'logSo', w * K.fine.logSo(j, :), ...
    'beta', w * K.fine.beta_deg(j, :), 'Q3', w * K.fine.Q3(j, :));
end

function [s, SoMax] = balance(c, D, B, F, n, o)
% The film in thermal balance: the outlet temperature T with T = T_en + P_f/(rho c_p Q).
% T is bracketed between lo, where the balance asks for more, and hi, where it asks for
% less or no film is left (So beyond the table), and closed in on by the secant (the
% Illinois rule: an end kept twice counts half), or by halving, to 0.01 K; at most 60
% states.
TOL = 0.01;         % K, as gbd.calc.plainbearing.heatBalance
TOP = 500;          % °C, far above any limit: the balance is not followed further
q = struct('D', D / 1000, 'B', B / 1000, 'F', F, 'w', 2 * pi * abs(n) / 60, 'dL', o.dL_mm / 1000, ...
    'lnEta', log(o.oil.eta(:)));
SoMax = exp(c.logSo(end));
lo = o.T_en;
[s, g] = film(c, q, o, lo);
if isnan(g)
    return
end
gLo = g;
hi = lo + 20;
gHi = NaN;
found = false;       % hi bounds the root from above
last = [];           % the state at hi when no film is left there
side = 0;            % the end the last state replaced
for k = 1:59
    if found && isnan(gHi)
        T = (lo + hi) / 2;
    elseif found
        T = lo + (hi - lo) * gLo / (gLo - gHi);
    else
        T = hi;
    end
    [s, g] = film(c, q, o, T);
    if abs(g) < TOL
        return
    elseif g > 0
        [lo, gLo] = deal(T, g);
        if side == 1
            gHi = gHi / 2;
        end
        side = 1;
        if ~found
            if T >= TOP
                s = noFilm(s.So);
                s.T_ex = TOP;
                return
            end
            hi = min(T + 2 * (T - o.T_en), TOP);
        end
    else
        [hi, gHi, found] = deal(T, g, true);
        if side == -1
            gLo = gLo / 2;
        end
        side = -1;
        if isnan(g)
            last = s;
        end
    end
    if found && isnan(gHi) && hi - lo < TOL
        break
    end
end
% no balance: the film is lost while the oil heats up, or the steps ran out
if isempty(last)
    last = noFilm(s.So);
end
s = last;
end

function [s, g] = film(c, q, o, T)
% The film at the outlet temperature T and how much hotter the balance asks it to be
% (g [K]); g and the film are NaN when there is none.
Teff = (o.T_en + T) / 2;
t = o.oil.T;
j = min(max(sum(t <= Teff), 1), numel(t) - 1);
eta = exp(q.lnEta(j) + (q.lnEta(j + 1) - q.lnEta(j)) * (Teff - t(j)) / (t(j + 1) - t(j)));
psi = o.psi + (o.alphaB - o.alphaJ) * (Teff - 20);
So = q.F * psi^2 / (q.D * q.B * eta * q.w);
s = noFilm(So);
s.psi = psi;
g = NaN;
x = log(So);
if ~(psi > 0 && So > 0 && x <= c.logSo(end) && q.dL < q.B)
    return
end
if x < c.logSo(1)
    e = c.eps(1) * So / exp(c.logSo(1));      % the light-load limit: So proportional to eps
    beta = c.beta(1);
    Q3 = c.Q3(1) * e / c.eps(1);
else
    j = min(sum(c.logSo <= x), numel(c.eps) - 1);
    u = (x - c.logSo(j)) / (c.logSo(j + 1) - c.logSo(j));
    e = c.eps(j) + u * (c.eps(j + 1) - c.eps(j));
    beta = c.beta(j) + u * (c.beta(j + 1) - c.beta(j));
    Q3 = c.Q3(j) + u * (c.Q3(j + 1) - c.Q3(j));
end
f = (pi / (So * sqrt(1 - e^2)) + e / 2 * sin(beta * pi / 180)) * psi;
Pf = f * q.F * q.D * q.w / 2;
a = q.dL / q.B;
qL = 1.204 + 0.368 * a - 1.046 * a^2 + 1.942 * a^3;
Q = q.D^3 * psi * q.w * Q3 ...
    + q.D^3 * psi^3 * o.p_en * 1e6 / eta * pi * (1 + e)^3 / (48 * log(1 / a) * qL);
g = o.T_en + Pf / (o.oil.rhoc * Q) - T;
s.eps = e;
s.beta = beta;
s.T_eff = Teff;
s.eta = eta;
s.h_min_um = q.D * psi * (1 - e) / 2 * 1e6;
s.T_ex = T;
s.P_f_W = Pf;
s.Q_Lmin = Q * 60000;
s.Re = o.oil.rho * q.w * q.D / 2 * (q.D * psi / 2) / eta;
s.Re_cr = 41.3 * sqrt(1 / psi);
end

function s = noFilm(So)
% A state without a film at the Sommerfeld number So.
s = struct('psi', NaN, 'So', So, 'eps', NaN, 'h_min_um', NaN, 'T_ex', NaN, 'P_f_W', NaN, ...
    'Q_Lmin', NaN, 'Re', NaN, 'Re_cr', NaN, 'beta', NaN, 'T_eff', NaN, 'eta', NaN);
end
