function [s, why] = mesh(z1, z2, mn, beta, load, in, opt)
%MESH The narrowest gear pair of the accessory train that carries three load cases.
%   [s, why] = gbd.agb.mesh(z1, z2, mn, beta, load, in)
%   [s, why] = gbd.agb.mesh(z1, z2, mn, beta, load, in, opt)
%
%   z1, z2    tooth numbers of an external pair, in any order
%   mn, beta  normal module [mm] and helix angle [deg]
%   load      T, T_over, T_static [N·m]: rated, overload and static torque on gear 1, and
%             n [rpm], its speed. A T_over that is [] or NaN is T, a T_static five times T.
%             Give the static torque behind a shear neck as its T_train (gbd.agb.neck), so
%             that the neck breaks before the teeth
%   in        the inputs of the design (gbd.arch.baseInputs): steel, rating factors and
%             least safeties are those of the reduction gearbox
%   opt       optional fields
%     x       profile shift: [] balances the sliding (default) as far as both tooth tips
%             stay 0.4 mn thick, a number is x1, a pair [x1 x2]. Without aw, x2 = -x1
%     aw      working centre distance [mm]; the shifts then add up to what it asks for
%     idler   1x2 logical: the tooth of gear 1, gear 2 bends both ways, Y_M = in.YM_planet
%             in all three load cases, as the design takes it for its planets (for a single
%             static load it is on the safe side)
%     YM      1x2 factors Y_M of the two gears, such as gbd.agb.secondFlank gives
%     b_min   first width tried [mm], 6
%     b_max   widest pair allowed [mm], next to the bound 0.8 d of the smaller gear
%     v_max   pitch line speed limit [m/s], 100 for spur and 200 for helical teeth
%
%   Load cases, rated by gbd.calc.gearpair.rate. The root method is that of the design for a
%   pair without shift; it leaves the shift out, so a shifted pair takes Method B:
%     1  the overload torque: S_H >= in.SH_min, S_F >= in.SF_min
%     2  1.5 times that torque without end: S_H >= 1, S_F >= 1
%     3  the static torque with the static life factors: S_H >= 1, S_F >= 1
%   The width goes up from b_min in steps of 1 mm to the first that passes all three. The
%   safeties rise with the width, so it is found by halving the range.
%
%   s has the fields b [mm], x1, x2, root ('design' or 'iso_b'), v [m/s], g (gbd.calc.gearpair.geometry), r, rf and rs
%   (the ratings of cases 1, 2 and 3), T (their torques on gear 1 [N·m]), f and fs (the rating
%   factors, and those of the static case) and margin (the smallest safety over the one asked
%   for, of the three cases). When no width passes s is
%   [] and why says the reason, a struct with the fields
%     code      'speed'     the pitch line speed is above its limit
%               'geometry'  the pair cannot run: contact ratio below 1, undercut teeth, a
%                           tooth tip thinner than 0.4 mn, or a centre distance without a
%                           working pressure angle
%               'strength'  the widest pair is still too weak
%     quantity  'v', 'eps_alpha', 'undercut', 'tip', 'aw', 'S_H' or 'S_F'
%     value, limit   the quantity and its limit
%     load_case the load case of a strength reason, else 0
%     b         the widest pair tried [mm]
%   why is [] when s is not. gbd.agb.meshFinding writes it as text.
%   Sources: the torques of load cases 2 and 3, 1.5 and 5 times the rated one, are those of
%   EASA TCDS IM.E.010, note 11; the speed limits of NASA
%   RP-1152, Table 1, footnote a. The widths 6 mm and 0.8 d are assumptions of the app, 0.8 d
%   that of the reduction gearbox.

if nargin < 7
    opt = struct();
end
TIP = 0.4;                                  % least tip thickness in modules, as in gbd.calc.gearpair.compute
s = [];
why = [];
T = [given(load.T_over, load.T), NaN, given(load.T_static, 5 * load.T)];
T(2) = 1.5 * T(1);
v_max = gbd.audit.limit('pitch_line_spur', 'N');
if beta ~= 0
    v_max = gbd.audit.limit('pitch_line_helical', 'N');
end
if isfield(opt, 'v_max')
    v_max = opt.v_max;
end
v = pi * z1 * mn / cosd(beta) * load.n / 60000;
if v > v_max
    why = reason('speed', 'v', v, v_max, 0, NaN);
    return
end
b_min = 6;
if isfield(opt, 'b_min')
    b_min = opt.b_min;
end
b_max = floor(0.8 * min(z1, z2) * mn / cosd(beta) + 1e-9);
if isfield(opt, 'b_max')
    b_max = min(b_max, floor(opt.b_max));
end
b_min = min(b_min, b_max);

% geometry at the widest pair; only the overlap ratio changes with the width
[x, aw, balanced] = shifts(z1, z2, mn, beta, in.alpha_n, opt);
G = pair(x);
while balanced && min(G.s_an1, G.s_an2) < TIP * mn
    if G.s_an1 < G.s_an2                    % shift goes from the gear with the thinner tip
        y = x + [-0.02 0.02];               % to the other, until both are thick enough
    else
        y = x + [0.02 -0.02];
    end
    H = pair(y);
    if ~(min(H.s_an1, H.s_an2) > min(G.s_an1, G.s_an2))
        break
    end
    x = y;
    G = H;
end
why = cannotRun(G, TIP * mn, b_max);
if ~isempty(why)
    return
end
root = 'design';
if any(x ~= 0)
    root = 'iso_b';
    G.hfP = 1.25;                           % the tool, which Method B reads
    G.rhofP = 0.38;
end

% the factors of the two gears, and of the static case
f = in.f;
if isfield(opt, 'idler')
    f.YM1 = f.YM1 * in.YM_planet^opt.idler(1);
    f.YM2 = f.YM2 * in.YM_planet^opt.idler(2);
end
if isfield(opt, 'YM')
    f.YM1 = f.YM1 * opt.YM(1);
    f.YM2 = f.YM2 * opt.YM(2);
end
fs = f;
fs.ZNT = in.ZNT_static;
fs.YNT = in.YNT_static;

% S_H goes with 1/sqrt(T) and S_F with 1/T, so the three cases ask for one safety each at
% the torque of case 1
k = T / T(1);
H = [in.SH_min, sqrt(k(2)), sqrt(k(3)) * f.ZNT / fs.ZNT];
F = [in.SF_min, k(2), k(3) * f.YNT / fs.YNT];
needH = max(H);
needF = max(F);
[ok, r] = passes(b_max);
if ~ok
    [value, j] = min([r.S_H / needH, min(r.S_F1, r.S_F2) / needF]);
    if j == 1
        [~, c] = max(H);
        limits = [in.SH_min, 1, 1];
        why = reason('strength', 'S_H', value * limits(c), limits(c), c, b_max);
    else
        [~, c] = max(F);
        limits = [in.SF_min, 1, 1];
        why = reason('strength', 'S_F', value * limits(c), limits(c), c, b_max);
    end
    return
end
lo = b_min - 1;                             % too narrow, or not tried
hi = b_max;                                 % passes
while hi - lo > 1
    b = floor((lo + hi) / 2);
    if passes(b)
        hi = b;
    else
        lo = b;
    end
end

g = wide(hi);
r = gbd.calc.gearpair.rate(g, T(1), load.n, f, root);
rf = gbd.calc.gearpair.rate(g, T(2), load.n, f, root);
rs = gbd.calc.gearpair.rate(g, T(3), load.n, fs, root);
margin = min([r.S_H / needH, r.S_F1 / needF, r.S_F2 / needF]);
s = struct('b', hi, 'x1', x(1), 'x2', x(2), 'root', root, 'v', r.v, 'g', g, 'r', r, 'rf', rf, 'rs', rs, 'T', T, ...
    'f', f, 'fs', fs, 'margin', margin);

    function g = pair(x)
        % The geometry of the widest pair with the shifts x.
        g = gbd.calc.gearpair.geometry(struct('z1', z1, 'z2', z2, 'mn', mn, 'alpha_n', in.alpha_n, ...
            'beta', beta, 'b', b_max, 'x1', x(1), 'x2', x(2), 'internal', false, 'haP', 1, 'hfP', 1.25, ...
            'rhofP', 0.38, 'aw', aw, 'da1', [], 'da2', []));
    end

    function g = wide(b)
        % The geometry with the width b (overlap ratio of gbd.calc.gearpair.geometry).
        g = G;
        g.b = b;
        g.eps_beta = b * sin(g.beta) / (pi * mn);
        g.eps_gamma = g.eps_alpha + g.eps_beta;
    end

    function [ok, r] = passes(b)
        % Whether the width b carries the three cases, from the rating of case 1.
        r = gbd.calc.gearpair.rate(wide(b), T(1), load.n, f, root);
        ok = r.S_H >= needH && r.S_F1 >= needF && r.S_F2 >= needF;
    end
end

function [x, aw, balanced] = shifts(z1, z2, mn, beta, alpha_n, opt)
% The profile shifts [x1 x2] of the pair, its working centre distance ([] without one) and
% whether the shifts balance the sliding: a sum of zero, or the sum the centre distance of
% opt asks for.
aw = [];
balanced = false;
a = (z1 + z2) * mn / (2 * cosd(beta));
X = 0;
place = a;
if isfield(opt, 'aw') && ~isempty(opt.aw)
    aw = opt.aw;
    place = aw;
    alpha_t = atan(tand(alpha_n) / cosd(beta));
    c = a * cos(alpha_t) / aw;
    if c >= 1                               % no working pressure angle: geometry says so
        x = [0, 0];
        return
    end
    inv = @(q) tan(q) - q;
    X = (z1 + z2) * (inv(acos(c)) - inv(alpha_t)) / (2 * tand(alpha_n));
end
if isfield(opt, 'x') && ~isempty(opt.x)
    x = opt.x;
    if isscalar(x)
        x = [x, X - x];
    end
else
    x1 = round(balancedShift(z1, z2, mn, beta, alpha_n, X, place), 2);
    x = [x1, X - x1];
    balanced = true;
end
end

function why = cannotRun(G, tip, b)
% Why the pair cannot run, [] when it can; tip the least tip thickness [mm].
why = [];
if ~isfinite(G.alpha_wt)
    why = reason('geometry', 'aw', G.aw, G.a * cos(G.alpha_t), 0, b);
elseif ~(G.eps_alpha >= 1)
    why = reason('geometry', 'eps_alpha', G.eps_alpha, 1, 0, b);
elseif G.x1 < G.x_min1 - 1e-9
    why = reason('geometry', 'undercut', G.x1, G.x_min1, 0, b);
elseif G.x2 < G.x_min2 - 1e-9
    why = reason('geometry', 'undercut', G.x2, G.x_min2, 0, b);
elseif ~(min(G.s_an1, G.s_an2) >= tip)
    why = reason('geometry', 'tip', min(G.s_an1, G.s_an2), tip, 0, b);
end
end

function why = reason(code, quantity, value, limit, c, b)
why = struct('code', code, 'quantity', quantity, 'value', value, 'limit', limit, 'load_case', c, 'b', b);
end

function x = given(value, standard)
% A given torque, or the standard one when none is known.
x = standard;
if ~isempty(value) && ~isnan(value)
    x = value;
end
end
