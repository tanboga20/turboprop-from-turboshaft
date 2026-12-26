function F = flatRatingOf(S)
%FLATRATINGOF The flat rating of a set of parameter values, as the app shows it.
%   F = gbd.phys.flatRatingOf(S) with S the parameter values by id (gbd.params.Registry
%   toStruct, or res.params of gbd.run) reads the engine (P_TO_kW, T_corner_C), the
%   aircraft (P_req_kW, dT_hot_C, h_TO_m) and the chosen rating (flat_pct); a value not
%   given ([] or NaN) is NaN (gbd.params.numberOf). F is a struct:
%     engine   true when the engine's take-off power is given; the fields below are
%              those of gbd.phys.flatRating only then (R and rec empty otherwise)
%     R        gbd.phys.flatRating of the engine, the aircraft and the chosen rating, its
%              recommended rating R.pct_rec at most the upper bound of the input
%              flat_pct (gbd.params.definitions), so that the app accepts it: at that
%              bound the flat-rated power is above the power the aircraft needs. NaN
%              when that bound is below the smallest rating R.pct_min: no rating the
%              input allows holds the power on the hottest day, and R.status is then
%              'above_input' (the request needs a rating the input does not allow)
%     pct_hi   the upper end of the allowed range of ratings: R.pct_max, at most the
%              upper bound of flat_pct; NaN without the power the aircraft needs
%     capped   true when that bound caps the recommended rating (R.pct_rec < R.pct_max)
%     margin, marginPct   the power the capped rating leaves above the request [kW], and
%              its share of the request [%]; NaN when not capped or when the request is
%              zero or less (a value its field rejects)
%     rec      gbd.phys.flatRating at the recommended rating R.pct_rec, whose P_rated and
%              T_corner_new_dT the engine's page names with it; [] when there is none
%     pct      the chosen rating [%], NaN for none
%     T_isa, T_hot   the ISA temperature at h_TO_m and the hottest day, ISA + dT_hot_C
%              [°C]; NaN without the airfield
%     delta    the pressure ratio p(h_TO_m)/p0 of the airfield [-]
%     P_th_hot the thermodynamic power on the hottest day, not limited to the rating [kW]
%     extrapolated   true when the verdict on the hottest day and the corner of the
%              recommended rating rest on the line taken below the engine's corner,
%              beyond the data of its fit: the hottest day is below the corner (T_hot <
%              T_c) and the aircraft needs more than the engine's corner power at the
%              airfield (P_req > delta P_TO), which only that part of the line gives
%     chosenExtrapolated   true when the corner of the chosen rating lies there: the
%              flat-rated power is above delta P_TO
%     notes    the note codes of R the app shows (dictionary rows of data/strings of
%              the same id), in their order: 'flat_corner_assumed', 'flat_pct_invalid' and
%              'flat_beyond_examples' whenever R has them; 'flat_outside_fit' when a
%              decision rests on the line beyond its data: the verdict that the engine
%              suffices or the corner the page names (extrapolated or
%              chosenExtrapolated); a verdict that the engine suffices (status
%              recommended or not_needed) when the hottest day, the corner of the
%              recommended rating or the corner of the chosen one is above the corner
%              by more than the upper end of the data (T - T_c > dT_fit_max of
%              gbd.phys.flatRatingData); or, with the hottest day outside the data of
%              the fit (gbd.phys.flatRating with no rating notes it), a verdict that
%              stops the user: the engine is found insufficient, or the chosen rating
%              is below the smallest one; and whenever the line is used (the hottest
%              day and the airfield given, or a rating chosen) for an engine whose own
%              corner temperature lies above the highest corner of the fit's models
%              (corner_max of gbd.phys.flatRatingData): k, the slope of those models
%              taken relative to their highest power, is too shallow there, so the
%              power on a hot day is optimistic (a corner below them errs on the safe
%              side, and an assumed 15 °C has its own note). Elsewhere the line beyond its data changes no
%              decision: below the corner, with the request within the corner power at
%              the airfield, the engine holds its rating on the hottest day and the
%              corner of the rating is above the present one, where the data are.

persistent top                                              % the upper bound of flat_pct [%]
if isempty(top)
    defs = gbd.params.definitions();
    top = defs(strcmp({defs.id}, 'flat_pct')).hi;
end
P_c = gbd.params.numberOf(S, 'P_TO_kW');
F = struct('engine', ~isnan(P_c), 'R', [], 'pct_hi', NaN, 'capped', false, 'margin', NaN, ...
    'marginPct', NaN, 'rec', [], ...
    'pct', gbd.params.numberOf(S, 'flat_pct'), 'T_isa', NaN, 'T_hot', NaN, 'delta', NaN, ...
    'P_th_hot', NaN, 'extrapolated', false, 'chosenExtrapolated', false, 'notes', {{}});
if ~F.engine
    return
end
T_c = gbd.params.numberOf(S, 'T_corner_C');
P_req = gbd.params.numberOf(S, 'P_req_kW');
dT = gbd.params.numberOf(S, 'dT_hot_C');
h = gbd.params.numberOf(S, 'h_TO_m');
R = gbd.phys.flatRating(P_c, T_c, P_req, dT, h, F.pct);
if ~isnan(R.pct_max)                                        % min would drop a NaN
    F.pct_hi = min(R.pct_max, top);
end
if R.pct_rec > top                                          % a rating the input accepts
    R.pct_rec = top;
    if top < R.pct_min
        R.pct_rec = NaN;
        R.status = 'above_input';
    end
end
F.R = R;
if ~isnan(R.pct_rec)
    F.rec = gbd.phys.flatRating(P_c, T_c, P_req, dT, h, R.pct_rec);
    F.capped = R.pct_rec < R.pct_max;
    if F.capped && P_req > 0
        F.margin = F.rec.P_rated - P_req;
        F.marginPct = 100 * F.margin / P_req;
    end
end
if ~isnan(h)
    F.T_isa = R.T_isa;
    F.delta = R.delta;
    F.T_hot = R.T_hot;
    F.P_th_hot = R.P_th_hot;
end
corner = R.delta * P_c;                                     % the corner power at h [kW]
F.extrapolated = R.T_hot < R.T_c && P_req > corner;
F.chosenExtrapolated = ~isnan(R.T_corner_new_dT) && R.P_rated > corner;
hot = gbd.phys.flatRating(P_c, T_c, P_req, dT, h, NaN);      % the hottest day alone
stops = any(strcmp(R.status, {'insufficient', 'above_input'})) || F.pct < R.pct_min;
D = gbd.phys.flatRatingData();
above = @(dT_isa) dT_isa + R.T_isa - R.T_c > D.dT_fit_max;   % ISA+dT above the data
corners = R.T_corner_new_dT;
if ~isempty(F.rec)
    corners(end + 1) = F.rec.T_corner_new_dT;
end
beyond = any(strcmp(R.status, {'recommended', 'not_needed'})) ...
    && (above(R.T_hot - R.T_isa) || any(above(corners(~isnan(corners)))));
used = ~isnan(R.T_hot) || ~isnan(R.T_corner_new_dT);       % the line gives a number
foreign = used && R.T_c > D.corner_max;                     % optimistic above the data
F.notes = R.notes(~strcmp(R.notes, 'flat_outside_fit'));
if F.extrapolated || F.chosenExtrapolated || beyond || foreign ...
        || (stops && ismember('flat_outside_fit', hot.notes))
    F.notes{end + 1} = 'flat_outside_fit';
end
end
