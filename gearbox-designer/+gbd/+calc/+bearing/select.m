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
%        cleanliness (a class of F.ec)
%   T    the catalogue, gbd.calc.bearing.catalog(), or a part of it
%   F    the factor tables, gbd.calc.bearing.factors()
%
%   The speed is judged by gbd.calc.bearing.speed. Three results are possible: a standard
%   bearing fits; none does, but an aircraft bearing made to order carries the load at this
%   speed; or neither.
%
%   cands has one element for each catalogue row of the type (whatever its series or
%   maker). When no standard bearing fits, the aircraft rollers of the bore d follow
%   (gbd.calc.bearing.aero, type 'cyl_roller' only). Fields:
%     designation  the maker's designation (char); of an aircraft roller with the letter
%                  of the cage the speed needs ('RUB 308')
%     mass         [kg], NaN where the maker does not publish it
%     pass         true when the bearing meets every criterion as it stands in the catalogue
%     order        true when it meets them all as an aircraft bearing made to order
%     confirmed    true for an aircraft roller: its maker publishes it for such speeds. For
%                  a catalogue size with order true no maker's page does
%     reasons      the criteria it fails, a cellstr in this order of {'bore',
%                  'envelope', 'life', 'static', 'speed'}:
%                    bore      its bore is not d
%                    envelope  D > Dmax or B > Bmax
%                    life      L_nm < L10req, or L_nm not known (kappa below 0.1); of an
%                              aircraft roller L_10h and Lnm_est both below L10req, or
%                              Lnm_est not known: no bearing cures an oil that thin
%                    static    s0 < s0min
%                    speed     d n kos above the limit of the best cage
%     Lnm_h, s0, n_need   of gbd.calc.bearing.life for the bearing. Lnm_h is NaN for an
%                  aircraft roller, whose fatigue load limit is not published
%     L10h         its basic life [h]
%     Lnm_est      L_nm with the rough estimate of that limit (gbd.calc.bearing.cuEstimate)
%                  for an aircraft roller, else Lnm_h
%     n_lim        its limiting speed [rpm], NaN for an aircraft roller
%     speed        the struct of gbd.calc.bearing.speed
%     excess       the ratio of its worst criterion, requirement over capability: the
%                  largest of max(d_b/d, d/d_b), D/Dmax, B/Bmax, L10req over its life,
%                  s0min/s0 and of the speed n kos/n_lim, or for a faster bearing d n kos over
%                  the limit of the best cage (Inf for a life not known; of an aircraft
%                  roller the longer of its lives); at most 1 for a bearing with pass or order
%   e_C of each bearing is the lower value of the cleanliness class (F.ec) for its pitch
%   diameter (d + D)/2: below 100 mm or from 100 mm (ISO 281:2007, Table 13). First come the
%   bearings with pass, lightest first; then those with order: the aircraft rollers whose
%   L_10h and Lnm_est both reach L10req, smallest first, those of which only one does, the
%   longest life first, then the catalogue sizes, lightest first; then the others by excess,
%   lightest first at a tie. nearest is the index in cands of the first of these others with
%   the bore d; [] when there is none.
%
%   pick, the bearing to take, a struct with the fields
%     result       'standard'  a catalogue bearing
%                  'order'     an aircraft bearing by its part number, made to order
%                  'ask'       a size that carries the load; no maker's page confirms it for
%                              this speed, so the maker has to be asked
%                  'none'      nothing fits
%     designation, cage, code, DN, DN_max   of that bearing and its speed ('' and NaN
%                  without one; the cage '' for a standard bearing)
%     sure         false for an aircraft roller of which only one of L_10h and Lnm_est
%                  reaches L10req: the maker has to confirm its life

rows = T(T.type == string(req.type), :);
cands = judged(rows, L, req, F, false);
if strcmp(req.type, 'cyl_roller') && ~any([cands.pass])
    A = gbd.calc.bearing.aero();
    cands = [cands, judged(A(A.d == req.d, :), L, req, F, true)];
end

% best first
n = numel(cands);
key = zeros(n, 3);
for j = 1:n
    c = cands(j);
    if c.pass
        key(j, :) = [1, 0, c.mass];
    elseif c.order && c.confirmed
        t = gbd.calc.bearing.rowOf(c.designation);
        least = min(c.L10h, c.Lnm_est);
        key(j, :) = [2, 0, (t.D^2 - t.d^2) * t.B];
        if ~(least >= L.L10req)
            key(j, :) = [2, 1, -least];
        end
    elseif c.order
        key(j, :) = [3, 0, c.mass];
    else
        key(j, :) = [4, c.excess, c.mass];
    end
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

pick = struct('result', 'none', 'designation', '', 'cage', '', 'code', '', 'DN', NaN, 'DN_max', NaN, 'sure', true);
if n > 0 && key(1, 1) < 4
    c = cands(1);
    results = {'standard', 'order', 'ask'};
    pick.result = results{key(1, 1)};
    pick.designation = c.designation;
    pick.DN = c.speed.DN;
    if ~c.pass
        [pick.cage, pick.code, pick.DN_max] = deal(c.speed.cage, c.speed.code, c.speed.DN_max);
        pick.sure = key(1, 2) == 0;
    end
end
end

function cands = judged(rows, L, req, F, aircraft)
% The rows as candidates, in their order.
ec = F.ec(F.ec.class == string(req.cleanliness), :);
kind = char(F.types.kind(F.types.type == string(req.type)));
cands = struct('designation', {}, 'mass', {}, 'pass', {}, 'order', {}, 'confirmed', {}, 'reasons', {}, ...
    'Lnm_h', {}, 'L10h', {}, 'Lnm_est', {}, 's0', {}, 'n_need', {}, 'n_lim', {}, 'speed', {}, 'excess', {});
names = {'bore', 'envelope', 'life', 'static', 'speed'};
for j = 1:height(rows)
    t = rows(j, :);
    b = struct('type', req.type, 'C', t.C, 'C0', t.C0, 'Pu', t.Pu, 'f0', t.f0, 'd', t.d, ...
        'D', t.D, 'n_lim', t.n_lim);
    if aircraft
        b.Pu = gbd.calc.bearing.cuEstimate(kind, t.C0, (t.d + t.D) / 2);
    end
    Lj = L;
    Lj.ec = ec.ec_small_lo;
    if (t.d + t.D) / 2 >= 100
        Lj.ec = ec.ec_large_lo;
    end
    r = gbd.calc.bearing.life(b, Lj);
    s = gbd.calc.bearing.speed(req.type, t.d, r.n_need, t.n_lim);
    name = char(t.designation);
    [life, Lnm] = deal(r.Lnm_h);
    if aircraft
        name = strrep(name, 'RU ', ['RU' s.code ' ']);
        [life, Lnm] = deal(max([r.L10h, r.Lnm_h], [], 'includenan'), NaN);
    end
    envelope = 0;
    if ~isempty(req.Dmax)
        envelope = max(envelope, t.D / req.Dmax);
    end
    if ~isempty(req.Bmax)
        envelope = max(envelope, t.B / req.Bmax);
    end
    lifeRatio = L.L10req / life;
    if isnan(lifeRatio)
        lifeRatio = Inf;
    end
    speedRatio = r.n_need / t.n_lim;
    if ~strcmp(s.state, 'standard')
        speedRatio = s.DN / s.DN_best;
    end
    ratio = [max(t.d / req.d, req.d / t.d), envelope, lifeRatio, L.s0min / r.s0, speedRatio];
    fails = [t.d ~= req.d, envelope > 1, ~(life >= L.L10req), ~(r.s0 >= L.s0min), ...
        ~any(strcmp(s.state, {'standard', 'order'}))];
    meets = ~any(fails);
    cands(j) = struct('designation', name, 'mass', t.mass, 'pass', meets && strcmp(s.state, 'standard'), ...
        'order', meets && strcmp(s.state, 'order'), 'confirmed', aircraft, 'reasons', {names(fails)}, ...
        'Lnm_h', Lnm, 'L10h', r.L10h, 'Lnm_est', r.Lnm_h, 's0', r.s0, 'n_need', r.n_need, ...
        'n_lim', t.n_lim, 'speed', s, 'excess', max(ratio));
end
cands = reshape(cands, 1, []);
end
