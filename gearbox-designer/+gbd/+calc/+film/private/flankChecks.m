function T = flankChecks(in, m, c, label)
%FLANKCHECKS The two checks of the tooth flanks by the ISO documents, for the page of the film.
%   T = flankChecks(in, m, c, label) for the inputs in of gbd.calc.film.spec, its mesh m
%   (gbd.calc.film.meshOf), the path of contact c (gbd.calc.film.path) and the labels of the
%   inputs, a struct of {tr, en}. T has the fields
%     checks     flank_fracture, the greatest material exposure A_FF,max, at most 0.8
%                (gbd.calc.film.fracture), and micropitting, the smallest specific film, at
%                least that of the oil's class (gbd.calc.film.micropitting). A planet with its
%                ring has them as flank_fracture_ring and micropitting_ring: both documents
%                are for external gears only, so they are never evaluated
%     rows       the values behind them
%     warnings   for a check that fails, what cures it, found by calculating it again
%     figures    a drawing each, none for a check without a result

CHECK = {'flank_fracture', 'micropitting'};
FFC = 'ISO/TS 6336-4:2019, B';
MPT = 'ISO/TS 6336-22:2018, B';
h = struct('process', char(in.film_case), 'CHD', in.CHD_mm, 'HV_surface', in.HV_surface, 'HV_core', in.HV_core);
q = struct('oil', char(in.film_oil), 'T_oil', in.Tb_C, 'class', char(in.mp_class));
T = struct('checks', gbd.calc.check(), 'rows', gbd.calc.row(), 'warnings', gbd.calc.warn(), 'figures', {{}});

% ---------------------------------------------------------------- fracture below the layer
r = gbd.calc.film.fracture(m, h, c);
if r.ok
    addRow('ff_p', 'p_H', r.p, 'N/mm²', say('film_m_ff_p', near(100 * r.P.s(r.k))), FFC);
    addRow('ff_y', 'y', r.y, 'mm', say('film_m_ff_y'), FFC);
    addRow('ff_tau', '\tau_{eff}', r.tau, 'N/mm²', say('film_m_ff_tau'), FFC);
    addRow('ff_per', '\tau_{per}', r.per, 'N/mm²', say('film_m_ff_per'), FFC);
    addRow('ff_A', 'A_{FF}', r.A, '–', say('film_m_ff_A'), FFC);
    t = say('film_ff_state', short(r.y), percent(r.A, r.limit));
    if any(r.outside)
        t = strcat(t, {' '}, say('film_ff_outside'));
    end
    state = verdict(r.A <= r.limit);
    addCheck(1, state, r.A, r.limit, t);
    if strcmp(state, 'finding')
        [t, field] = deeper(m, h, c, r, label);
        T.warnings(end + 1) = gbd.calc.warn('film_fracture', field, 'warning', ...
            say('film_ff_msg', short(r.y), percent(r.A, r.limit)), t);
    end
    T.figures{end + 1} = @(ax, lang) drawFracture(ax, lang, r, h);
else
    switch r.why
        case 'hardness'
            t = say('film_reason_hardness', label.CHD_mm, label.HV_surface, label.HV_core);
        case 'depth'
            t = say('film_reason_depth', short(h.CHD));
        case 'radius'
            t = say('film_reason_radius', short(r.rho));
        case 'stress'
            t = say('film_reason_stress', near(r.p));
        otherwise
            t = say(['film_reason_' r.why]);
    end
    addCheck(1, 'not_evaluated', NaN, NaN, t);
end

% ---------------------------------------------------------------- micropitting
r = gbd.calc.film.micropitting(m, q, c);
if r.ok
    addRow('mp_mu', '\mu_{mp}', r.mu, '–', say('film_m_mp_mu'), MPT);
    addRow('mp_T', '\theta_M', r.T_M, '°C', say('film_m_mp_T'), MPT);
    addRow('mp_h', 'h_Y', r.h, 'µm', say('film_m_mp_h', near(100 * r.P.s(r.k))), MPT);
    addRow('mp_lam', '\lambda_{GF}', r.lam, '–', say('film_m_mp_lam'), MPT);
    addRow('mp_limit', '\lambda_{GFP}', r.limit, '–', say(['film_m_mp_limit_' q.class]), [MPT ', Annex B']);
end
if r.ok && isfinite(r.limit)
    t = strcat(say('film_mp_state', short(r.lam, r.limit), short(r.limit)), {' '}, say(['film_mp_' q.class]));
    if m.mn < 3 || m.mn > 11 || c.v < 8 || c.v > 60
        t = strcat(t, {' '}, say('film_mp_outside'));
    end
    state = verdict(r.lam >= r.limit);
    addCheck(2, state, r.lam, r.limit, t);
    if strcmp(state, 'finding')
        [t, field] = smoother(m, q, c, label);
        T.warnings(end + 1) = gbd.calc.warn('film_micropitting', field, 'warning', ...
            say('film_mp_msg', short(r.lam, r.limit), short(r.limit)), t);
    end
    T.figures{end + 1} = @(ax, lang) drawMicropitting(ax, lang, r);
elseif r.ok
    addCheck(2, 'not_evaluated', r.lam, NaN, say(['film_reason_' r.whyLimit], near(in.Tb_C)));
else
    addCheck(2, 'not_evaluated', NaN, NaN, say(['film_reason_' r.why]));
end

    function addRow(id, symbol, value, unit, method, source)
        T.rows(end + 1) = gbd.calc.row(id, say(['film_row_' id]), symbol, value, unit, method, source);
    end

    function addCheck(k, state, value, limit, reason)
        id = CHECK{k};
        name = say(['film_check_' id]);
        if m.internal
            id = [id '_ring'];
        end
        T.checks(end + 1) = gbd.calc.check(id, name, state, value, limit, '–', reason);
    end
end

function [t, field] = deeper(m, h, c, r, label)
% The least change that brings the exposure to the limit: a deeper layer by up to half, then
% teeth up to twice as wide, else a larger module.
for CHD = ceil(20 * h.CHD + 0.1) / 20:0.05:1.5 * h.CHD
    h2 = h;
    h2.CHD = CHD;
    if holds(gbd.calc.film.fracture(m, h2, c))
        [t, field] = deal(say('film_ff_depth', label.CHD_mm, short(CHD)), 'CHD_mm');
        return
    end
end
for b = ceil(1.02 * m.b):ceil(m.b / 20):2 * m.b
    m2 = m;
    m2.b = b;
    r = gbd.calc.film.fracture(m2, h);
    if holds(r)
        [t, field] = deal(say('film_ff_width', label.CHD_mm, label.b_mm, short(b)), 'b_mm');
        return
    end
end
[t, field] = deal(say('film_ff_module', label.CHD_mm, label.b_mm, label.mn_mm), 'mn_mm');
end

function yes = holds(r)
yes = r.ok && r.A <= r.limit;
end

function [t, field] = smoother(m, q, c, label)
% The roughest flank that keeps the film above the limit, down to 0.05 µm; else the oil.
field = 'Ra_um';
for Ra = floor(20 * m.Ra - 0.1) / 20:-0.05:0.05
    m2 = m;
    m2.Ra = Ra;
    r = gbd.calc.film.micropitting(m2, q, c);
    if r.lam >= r.limit
        t = say('film_mp_rough', label.Ra_um, short(Ra));
        return
    end
end
if strcmp(q.class, 'high')
    [t, field] = deal(say('film_mp_cooler', label.Ra_um, label.Tb_C), 'Tb_C');
else
    [t, field] = deal(say('film_mp_test', label.Ra_um, label.mp_class), 'mp_class');
end
end

function s = verdict(ok)
s = 'finding';
if ok
    s = 'pass';
end
end

function t = percent(x, limit)
% A share in per cent, a whole number that stays on its side of the limit.
p = round(100 * x);
if x > limit && p <= round(100 * limit)
    p = ceil(100 * x);
end
t = {gbd.ui.fmt(p, 'tr'), gbd.ui.fmt(p, 'en')};
end

function t = near(x)
t = {gbd.ui.fmt(round(x), 'tr'), gbd.ui.fmt(round(x), 'en')};
end

function t = short(varargin)
t = gbd.calc.shared.short(varargin{:});
end

function t = say(key, varargin)
t = gbd.calc.shared.say(key, varargin{:});
end
