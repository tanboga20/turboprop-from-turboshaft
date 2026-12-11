function R = flatRating(P_c, T_c, P_req, dT_hot, h, pct)
%FLATRATING The range of flat ratings an aircraft allows an engine, and a chosen rating.
%   R = gbd.phys.flatRating(P_c, T_c, P_req, dT_hot, h, pct), every input a scalar:
%     P_c     the engine's rated take-off power [kW]
%     T_c     its corner temperature, the ambient temperature up to which P_c is held
%             [°C]; NaN takes 15 °C (ISA sea level: the engine is not flat rated) and
%             adds the note 'flat_corner_assumed'
%     P_req   the shaft power the aircraft needs at take-off [kW]
%     dT_hot  the hottest day the power is to be held on, ISA + dT_hot [°C]
%     h       the pressure altitude of the take-off runway [m], 0-11000
%     pct     the chosen rating reduction [%], 0 <= pct < 100, or NaN for none
%   Above the corner the engine meets its turbine temperature limit and its thermodynamic
%   power falls linearly, P_th,SL(T) = P_c (1 - k (T - T_c)), with k of
%   gbd.phys.flatRatingData (EASA TCDS IM.E.008). At one ambient temperature the power
%   scales with the pressure ratio delta = p(h)/p0 of gbd.phys.isa (the referred power
%   P/(delta sqrt(theta)), NASA NDARC theory, PDF p. 33-34): P_th(h, T) = delta P_th,SL(T).
%   R is a struct:
%     P_avail_hot      the power the engine holds on the hot day, at most P_c [kW]
%     pct_min          the smallest reduction that holds the power on the hot day,
%                      max(0, 100 (1 - P_avail_hot/P_c)) [%]
%     pct_max          the largest reduction that keeps the power at P_req,
%                      100 (1 - P_req/P_c) [%]
%     pct_rec          the recommended reduction, pct_max; NaN if 'insufficient' [%]
%     status           'insufficient' (P_avail_hot < P_req), 'recommended' (pct_max at
%                      least the threshold of gbd.phys.flatRatingData) or 'not_needed'
%     P_rated          the flat-rated power, P_c (1 - pct/100); P_c if pct is NaN [kW]
%     T_corner_new_dT  the hottest day the rated power is held on, as ISA + dT at h [°C];
%                      NaN if pct is NaN
%     k                the drop of the thermodynamic power [1/°C]
%     notes            cellstr of note codes: 'flat_corner_assumed'; 'flat_outside_fit'
%                      (the line is used further above the corner than its data reach, or
%                      above the rated power at altitude); 'flat_beyond_examples' (pct is
%                      larger than every real example)
%   A NaN of P_req, dT_hot or pct gives NaN in the outputs that use it.

D = gbd.phys.flatRatingData();
k = D.k;
notes = {};
if isnan(T_c)
    T_c = 15;
    notes{end+1} = 'flat_corner_assumed';
end
[~, T_K, ~, p] = gbd.phys.isa(h);
delta = p / 101325;
T_isa = T_K - 273.15;                                 % ISA temperature at h [°C]
P_th = @(T) delta * P_c * (1 - k * (T - T_c));        % thermodynamic power [kW]

T_hot = T_isa + dT_hot;
P_avail_hot = P_th(T_hot);
if P_avail_hot > P_c                                  % the engine stays at its rating
    P_avail_hot = P_c;
elseif P_avail_hot < 0
    P_avail_hot = 0;
end
pct_min = 100 * (1 - P_avail_hot / P_c);
if pct_min < 0
    pct_min = 0;
end
pct_max = 100 * (1 - P_req / P_c);

if P_avail_hot < P_req
    status = 'insufficient';
    pct_rec = NaN;
else
    pct_rec = pct_max;
    if pct_max >= D.pct_threshold
        status = 'recommended';
    else
        status = 'not_needed';
    end
end

if isnan(pct)
    P_rated = P_c;
    T_corner_new_dT = NaN;
    used = T_hot;
else
    P_rated = P_c * (1 - pct / 100);
    T_new = T_c + (1 - P_rated / (delta * P_c)) / k;
    T_corner_new_dT = T_new - T_isa;
    used = [T_hot, T_new];
    if pct > D.pct_examples_max
        notes{end+1} = 'flat_beyond_examples';
    end
end
x = used - T_c;
if any(x > D.dT_fit_max | (x < D.dT_fit_min & P_th(used) < P_c))
    notes{end+1} = 'flat_outside_fit';
end

R = struct('P_avail_hot', P_avail_hot, 'pct_min', pct_min, 'pct_max', pct_max, ...
    'pct_rec', pct_rec, 'status', status, 'P_rated', P_rated, ...
    'T_corner_new_dT', T_corner_new_dT, 'k', k, 'notes', {notes});
end
