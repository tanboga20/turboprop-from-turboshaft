function D = caseDesign(q)
%CASEDESIGN The hard layer of a carburized or nitrided part: its depth, time and checks.
%   D = gbd.prod.caseDesign(q), used by gbd.prod.heat and gbd.calc.heat.compute. A number of q
%   that is not known is NaN, a depth nobody gave [].
%   Fields of q:
%     process   'carburize' or 'nitride'
%     contact   'tooth' (a gear), 'race' (rollers run on the part), 'film' (an oil film does)
%               or 'none' (no contact to judge)
%     quality   'ML', 'MQ' or 'ME' (ISO 6336-5), for a tooth
%     mn, san   normal module and thickness of the tooth at its tip [mm]
%     p0, R, E, k          contact and factor of gbd.prod.neededDepth [MPa, mm, MPa]
%     HV, core  hardness of the surface [HV] and of the core [HRC], the least or [least most]
%     depth_lo, depth_hi   depth the user asks for, after grinding [mm]
%     stock     metal the grinding takes off per flank [mm]
%     T_C, Cs, C0          furnace [°C] and carbon [%] of gbd.prod.carburizeTime
%     why       {tr, en} why nothing can be judged, {} when the numbers are good
%   Fields of D [mm, h]:
%     lo, hi, opt          the window of gbd.prod.caseWindow; NaN where no tooth sets one
%     deep                 true: the load asks for more than the usual nitriding gives, so hi
%                          is the depth of deep nitriding
%     need, z, bH          gbd.prod.neededDepth
%     tip_max              largest depth for the tooth tip, 0.56 san (carburized)
%     depth_lo, depth_hi   the depth to ask for, after grinding: the user's, else the
%                          window, raised to the need and cut at the tip, in steps of 0.01.
%                          A nitrided band is 0.2 wide (assumption of the app). The least
%                          depth of a ground tooth is at least 4 stock, so that the grinding
%                          takes at most a fifth of the layer (gbd.prod.grindStock); a band of
%                          0.1 mm is left for the furnace, an assumption of the app
%     top                  the largest depth the app asks for by itself
%     raised               true when the stock, not the window or the load, set depth_lo
%     before_lo, before_hi the depth to leave the furnace with, stock deeper
%     limit_HV             [lo hi] the hardness the depth is measured to: 550 HV for a
%                          carburized part (ISO 18203:2026, 3.1), for a nitrided one 50 HV
%                          above its core (3.3), the core rounded to 10 HV, and at least the
%                          400 HV of ISO 6336-5:2016, Table 7. A band because the core is one
%     time_h               time in the carburizing furnace to before_lo; NaN for nitriding
%     fits                 which process gives the need: 'both', 'carburize', 'nitride' or
%                          'none'; '' when it is not known or there is no tooth
%     checks               gbd.calc.check: depth_low, depth_high, depth_load, tip_through,
%                          surface_hardness, core_hardness, those that apply. Each gives its
%                          reason in plain words, also when it passes
%   Limits: gbd.prod.caseWindow; 0.56 san: Errichello and Milburn (there), p. 62. Hardness of
%   a tooth: ISO 6336-5:2016, Table 1 (free preview of iTeh): surface 600 HV (ML), 660 HV (MQ,
%   ME), nitrided 650 HV; core 30 HRC for the sigma_Flim = 500 MPa of quality MQ. It gives no
%   core for the others: 30 HRC for ME and 25 HRC, the least of MQ, for ML are assumptions of
%   the app. Raceway 58 HRC: NASA TN D-6632, 1972.

carb = strcmp(q.process, 'carburize');
tooth = strcmp(q.contact, 'tooth');
mn = q.mn;
if ~carb && ~tooth
    mn = 1;                                % the range of nitriding holds without teeth too
end
[D.lo, D.hi, D.opt, deep] = gbd.prod.caseWindow(q.process, mn);
[D.need, D.z, D.bH] = gbd.prod.neededDepth(q.p0, q.R, q.E, q.k);
D.deep = ~carb && tooth && D.need > D.hi && deep > D.hi;
if D.deep
    D.hi = deep;
end
D.tip_max = NaN;
if carb && tooth
    D.tip_max = 0.56 * q.san;
end

lo = min(max(D.lo, D.need), D.hi);         % the need counts up to the window's end
top = D.hi;
if D.tip_max >= lo
    top = min(top, D.tip_max);
end
D.top = top;
D.raised = false;
if carb && tooth && 4 * q.stock > lo && top - 0.1 > lo
    lo = min(4 * q.stock, top - 0.1);
    D.raised = isempty(q.depth_lo) && isempty(q.depth_hi) && isempty(q.why);
end
lo = min(ceil(100 * lo - 1e-6) / 100, top);
hi = top;
if ~carb
    hi = min(hi, lo + 0.2);
end
hi = max(floor(100 * hi + 1e-6) / 100, lo);
if ~isempty(q.depth_lo)
    lo = q.depth_lo;
    hi = max(hi, lo);
end
if ~isempty(q.depth_hi)
    hi = q.depth_hi;
    lo = min(lo, hi);
end
if ~isempty(q.why)
    [lo, hi] = deal(NaN);
end
[D.depth_lo, D.depth_hi] = deal(lo, hi);
[D.before_lo, D.before_hi] = deal(lo + q.stock, hi + q.stock);
D.limit_HV = max(400, round(gbd.prod.hrcToHv(q.core([1, end])), -1) + 50);
D.time_h = NaN;
if carb
    D.limit_HV = [550, 550];
    D.time_h = gbd.prod.carburizeTime(D.before_lo, q.T_C + 273.15, q.Cs, q.C0);
end
D.fits = '';
if tooth && ~isnan(D.need) && isempty(q.why)
    [~, most] = gbd.prod.caseWindow('carburize', q.mn);
    [~, ~, ~, thin] = gbd.prod.caseWindow('nitride', q.mn);
    names = {'none', 'nitride', 'carburize', 'both'};
    D.fits = names{1 + (D.need <= thin) + 2 * (D.need <= min(most, 0.56 * q.san))};
end

% ---------------------------------------------------------------- checks
C = gbd.calc.check();
if ~isnan(D.lo) || (tooth && carb) || isnan(lo)
    add('depth_low', q.process, lo, D.lo, 'mm', lo >= D.lo - 1e-9);
end
if ~isnan(D.lo) || (tooth && carb)
    kind = q.process;
    if D.deep
        kind = 'deep';
    end
    add('depth_high', kind, hi, D.hi, 'mm', hi <= D.hi + 1e-9);
end
if strcmp(q.contact, 'film')
    label = say('heat_check_depth_load');
    C(end + 1) = gbd.calc.check('depth_load', label, 'pass', NaN, NaN, '–', say('heat_ok_depth_load_film'));
elseif ~strcmp(q.contact, 'none')
    add('depth_load', q.contact, lo, D.need, 'mm', lo >= D.need - 1e-9);
end
if carb && tooth
    add('tip_through', '', hi, D.tip_max, 'mm', hi <= D.tip_max + 1e-9);
end
if tooth
    least = struct('ML', 600, 'MQ', 660, 'ME', 660).(q.quality);
    if ~carb
        least = 650;
    end
    add('surface_hardness', 'tooth', q.HV, least, 'HV', q.HV >= least, q.quality);
    if carb
        least = struct('ML', 25, 'MQ', 30, 'ME', 30).(q.quality);
        add('core_hardness', '', q.core(1), least, 'HRC', q.core(1) >= least);
    end
elseif strcmp(q.contact, 'race')
    least = gbd.prod.hrcToHv(58);
    add('surface_hardness', 'race', q.HV, least, 'HV', q.HV >= least);
end
D.checks = C;

    function add(id, kind, value, limit, unit, ok, varargin)
        % One check with its reason: heat_ok_<id>[_<kind>], heat_bad_... or heat_none_<id>.
        key = [id, repmat('_', 1, ~isempty(kind)), kind];
        if ~isempty(q.why)
            [state, why, value] = deal('not_evaluated', q.why, NaN);
        elseif isnan(value) || isnan(limit)
            [state, why] = deal('not_evaluated', say(['heat_none_' id]));
        elseif ok
            [state, why] = deal('pass', say(['heat_ok_' key], short(value), short(limit), varargin{:}));
        else
            [state, why] = deal('finding', say(['heat_bad_' key], short(value), short(limit), varargin{:}));
        end
        C(end + 1) = gbd.calc.check(id, say(['heat_check_' id]), state, value, limit, unit, why);
    end
end

function t = short(x)
% A number in both languages with three digits.
t = {gbd.ui.fmt(x, 'tr', 'Significant', 3), gbd.ui.fmt(x, 'en', 'Significant', 3)};
end

function t = say(key, varargin)
t = gbd.calc.shared.say(key, varargin{:});
end
