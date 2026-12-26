function [cands, nearest, pick] = select(L, req, T, F)
%SELECT The bearings of a type judged against a duty, best first, and the one to take.
%   cands = gbd.calc.bearing.select(L, req, T, F)
%   [cands, nearest, pick] = gbd.calc.bearing.select(L, req, T, F)
%
%   L    the loads and requirements of gbd.calc.bearing.life (its ec is set here, for
%        each bearing)
%   req  type (a type of the catalogue: 'deep_groove', 'cyl_roller', 'angular_40' or
%        'four_point'), d (the shaft diameter: the bore asked for) [mm], Dmax and Bmax
%        (the envelope: the largest outside diameter and width [mm]; [] for no limit),
%        cleanliness (a class of F.ec), DNmax (the largest d n kos of the design
%        [mm·rpm]; no limit when the field is missing)
%   T    the catalogue, gbd.calc.bearing.catalog(), or a part of it
%   F    the factor tables, gbd.calc.bearing.factors()
%
%   The speed is judged by gbd.calc.bearing.speed. Three results are possible: a standard
%   bearing fits; none does, but an aircraft bearing made to order carries the load at this
%   speed; or neither.
%
%   An aircraft roller has to meet the same life as a standard bearing. Its maker does not
%   publish the fatigue load limit C_u that life needs, so three lives stand for it:
%     with C_u = 0    a_ISO is 0.1, its least value: the roller lives at least so long,
%                     whatever its C_u is. For e_C = 0 this is its life exactly
%     with the rough estimate of ISO 281 (gbd.calc.bearing.cuEstimate; for the 54 rollers
%                     of the catalogue the maker's value is 0.98 to 1.12 times that)
%     its basic life at the reliability asked for, a_1 L_10h
%   When the first is long enough the roller is sure to last. When only the second is, it is
%   offered, but the maker has to confirm its life (sure false). Otherwise it is not taken,
%   however long its basic life is. Its maker calls the ratings approximate, without the
%   effects of higher speeds (Timken, Aerospace Design Guide, page 46).
%
%   cands has one element for each catalogue row of the type (whatever its series or
%   maker). When no standard bearing fits, for its speed or for its load, the aircraft
%   rollers of the bore d follow (gbd.calc.bearing.aero, type 'cyl_roller' only; not under an
%   axial load, which none of them carries). Fields:
%     designation  the maker's designation (char); of an aircraft roller with the letter
%                  of the cage the speed needs ('RUB 308')
%     mass         [kg], NaN where the maker does not publish it
%     pass         true when the bearing meets every criterion as it stands in the catalogue
%     order        true when it meets them all as an aircraft bearing made to order
%     sure         true when its life is known; false for an aircraft roller that is long
%                  enough, or not, by the estimate of C_u only
%     confirmed    true for an aircraft roller: its maker publishes it for such speeds. For
%                  a catalogue size with order true no maker's page does
%     reasons      the criteria it fails, a cellstr in this order of {'bore',
%                  'envelope', 'axial', 'life', 'static', 'speed'}:
%                    bore      its bore is not d
%                    envelope  D > Dmax or B > Bmax
%                    axial     its type cannot carry the direction of the load
%                              (gbd.calc.bearing.axial)
%                    life      the life below L10req, or not known (kappa below 0.1: no
%                              bearing cures an oil that thin)
%                    static    s0 < s0min
%                    speed     d n kos above the limit of the best cage or above DNmax
%     life         the life it is judged by [h]: Lnm_h, or with a running clearance in L
%                  (gbd.calc.bearing.life) the shorter one of Lnm_h and Lnmr_h; where that is not known Lnm_least when
%                  it is long enough, else Lnm_est
%     Lnm_h, s0, n_need   of gbd.calc.bearing.life for the bearing. Lnm_h is NaN for an
%                  aircraft roller, except for e_C = 0
%     L10h         its basic life at 90 % reliability [h]
%     Lnmr_h       its life with tilt and clearance (gbd.calc.bearing.life), NaN without them
%     Lnm_est      life with the rough estimate of C_u for an aircraft roller, else Lnm_h
%     Lnm_least    life with C_u = 0 for an aircraft roller, else Lnm_h
%     n_lim        its limiting speed [rpm], NaN for an aircraft roller
%     speed        the struct of gbd.calc.bearing.speed
%     axial        the struct of gbd.calc.bearing.axial
%     excess       the ratio of its worst criterion, requirement over capability: the
%                  largest of max(d_b/d, d/d_b), D/Dmax, B/Bmax, the ratio of the axial load,
%                  L10req over its life, s0min/s0 and of the speed n kos/n_lim, or for a faster
%                  bearing d n kos over the largest one possible (Inf for a life not known);
%                  at most 1 for a bearing with pass or order
%   e_C of each bearing is the lower value of the cleanliness class (F.ec) for its pitch
%   diameter (d + D)/2: below 100 mm or from 100 mm (ISO 281:2007, Table 13). First come the
%   bearings with pass, lightest first; then those with order: the aircraft rollers whose
%   a_1 L_10h and Lnm_est both reach L10req, smallest first (not a larger one for the sake of
%   a sure life: the maker advises against rollers with little load), then those of which only
%   Lnm_est does, the longest basic life first, then the catalogue sizes, lightest first; then
%   the others by excess, lightest first at a tie. nearest is the index in cands of the first
%   of these others with the bore d; [] when there is none.
%
%   pick, the bearing to take, a struct with the fields
%     result       'standard'  a catalogue bearing
%                  'order'     an aircraft bearing by its part number, made to order
%                  'ask'       a size that carries the load; no maker's page confirms it for
%                              this speed, so the maker has to be asked
%                  'none'      nothing fits
%     designation, cage, code, DN, DN_max   of that bearing and its speed ('' and NaN
%                  without one; the cage '' for a standard bearing)
%     sure         false for an aircraft roller whose life is only estimated: the maker has
%                  to confirm it

if ~isfield(req, 'DNmax')
    req.DNmax = Inf;
end
rows = T(T.type == string(req.type), :);
cands = judged(table2struct(rows), L, req, F, false);        % reading a field of a table is slow
if strcmp(req.type, 'cyl_roller') && ~any([cands.pass]) ...
        && gbd.calc.bearing.axial(req.type, struct('C0', Inf, 'd', req.d, 'D', NaN), L).ok
    A = gbd.calc.bearing.aero();
    cands = [cands, judged(table2struct(A(A.d == req.d, :)), L, req, F, true)];
end

% best first
n = numel(cands);
key = zeros(n, 3);
for j = 1:n
    key(j, :) = rankOf(cands(j), L);
end
[key, i] = sortrows(key);
cands = cands(i);

nearest = [];
for j = reshape(find(key(:, 1) == 4), 1, [])
    if ~ismember('bore', cands(j).reasons)
        nearest = j;
        break
    end
end

if n > 0
    pick = pickOf(cands(1), key(1, 1));
else
    pick = pickOf([], 4);
end
end
