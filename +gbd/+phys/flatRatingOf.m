function F = flatRatingOf(S)
%FLATRATINGOF The flat rating of a set of parameter values, as the app shows it.
%   F = gbd.phys.flatRatingOf(S) with S the parameter values by id (gbd.params.Registry
%   toStruct, or res.params of gbd.run) reads the engine (P_TO_kW, T_corner_C), the
%   aircraft (P_req_kW, dT_hot_C, h_TO_m) and the chosen rating (flat_pct); a value not
%   given ([] or NaN) is NaN. F is a struct:
%     engine   true when the engine's take-off power is given; the fields below are
%              those of gbd.phys.flatRating only then (R and rec empty otherwise)
%     R        gbd.phys.flatRating of the engine, the aircraft and the chosen rating
%     rec      gbd.phys.flatRating at the recommended rating R.pct_rec, whose P_rated and
%              T_corner_new_dT the engine's page names with it; [] when there is none
%     pct      the chosen rating [%], NaN for none
%     T_isa, T_hot   the ISA temperature at h_TO_m and the hottest day, ISA + dT_hot_C [°C]
%     delta    the pressure ratio p(h_TO_m)/p0 of the airfield [-]
%     P_th_hot the thermodynamic power on the hottest day, not limited to the rating [kW]
%     notes    the note codes of R the app shows (dictionary rows of data/strings.csv of
%              the same id), in their order: 'flat_corner_assumed', 'flat_pct_invalid' and
%              'flat_beyond_examples' whenever R has them; 'flat_outside_fit' only when the
%              hottest day lies outside the data of the fit (gbd.phys.flatRating with no
%              rating notes it) and a verdict that stops the user rests on it: the
%              engine is found insufficient, or the chosen rating is below the smallest
%              one. Elsewhere the line beyond its data changes no decision: the
%              recommended rating comes from the rated and the requested power alone, and
%              at an airfield above sea level the note fires below the corner on most
%              runs (the line taken below the corner, where the data hold the rated power).

P_c = number(S, 'P_TO_kW');
F = struct('engine', ~isnan(P_c), 'R', [], 'rec', [], 'pct', number(S, 'flat_pct'), ...
    'T_isa', NaN, 'T_hot', NaN, 'delta', NaN, 'P_th_hot', NaN, 'notes', {{}});
if ~F.engine
    return
end
T_c = number(S, 'T_corner_C');
P_req = number(S, 'P_req_kW');
dT = number(S, 'dT_hot_C');
h = number(S, 'h_TO_m');
F.R = gbd.phys.flatRating(P_c, T_c, P_req, dT, h, F.pct);
if ~isnan(F.R.pct_rec)
    F.rec = gbd.phys.flatRating(P_c, T_c, P_req, dT, h, F.R.pct_rec);
end
if ~isnan(h)
    [~, T_K, ~, p] = gbd.phys.isa(h);
    F.T_isa = T_K - 273.15;
    F.delta = p / gbd.phys.flatRatingData().p0;
    F.T_hot = F.T_isa + dT;
    if isnan(T_c)
        T_c = 15;
    end
    F.P_th_hot = F.delta * P_c * (1 - F.R.k * (F.T_hot - T_c));
end
hot = gbd.phys.flatRating(P_c, T_c, P_req, dT, h, NaN);      % the hottest day alone
stops = strcmp(F.R.status, 'insufficient') || F.pct < F.R.pct_min;
F.notes = F.R.notes(~strcmp(F.R.notes, 'flat_outside_fit'));
if stops && ismember('flat_outside_fit', hot.notes)
    F.notes{end + 1} = 'flat_outside_fit';
end
end

function x = number(S, id)
% The value of id in S as a scalar, NaN when it is not given (absent, [] or not a number).
x = NaN;
if isfield(S, id) && isnumeric(S.(id)) && isscalar(S.(id))
    x = double(S.(id));
end
end
