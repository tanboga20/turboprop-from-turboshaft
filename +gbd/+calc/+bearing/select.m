function [cands, nearest] = select(L, req, T, F)
%SELECT Every catalogue bearing of a type, judged against a duty, best first.
%   cands = gbd.calc.bearing.select(L, req, T, F)
%   [cands, nearest] = gbd.calc.bearing.select(L, req, T, F)
%
%   L    the loads and requirements of gbd.calc.bearing.life (its ec is set here, for
%        each bearing)
%   req  type (a type of the catalogue: 'deep_groove', 'cyl_roller', 'angular_40' or
%        'four_point'), d (the shaft diameter: the bore asked for) [mm], Dmax and Bmax
%        (the envelope: the largest outside diameter and width [mm]; [] for no limit),
%        cleanliness (a class of F.ec)
%   T    the catalogue, gbd.calc.bearing.catalog()
%   F    the factor tables, gbd.calc.bearing.factors()
%
%   cands has one element for each catalogue row of the type (whatever its series or
%   maker), with the fields
%     designation  the maker's designation (char)
%     mass         [kg]
%     pass         true when the bearing meets every criterion
%     reasons      the criteria it fails, a cellstr in this order of {'bore',
%                  'envelope', 'life', 'static', 'speed'}:
%                    bore      its bore is not d
%                    envelope  D > Dmax or B > Bmax
%                    life      L_nm < L10req, or L_nm not known (kappa below 0.1)
%                    static    s0 < s0min
%                    speed     n kos > n_lim, the catalogue's limiting speed
%     Lnm_h, s0, n_need   of gbd.calc.bearing.life for the bearing
%     n_lim        its limiting speed [rpm]
%     excess       the ratio of its worst criterion, requirement over capability: the
%                  largest of max(d_b/d, d/d_b), D/Dmax, B/Bmax, L10req/L_nm, s0min/s0 and
%                  n kos/n_lim (Inf for a life not known); at most 1 for a bearing that
%                  passes
%   e_C of each bearing is the lower value of the cleanliness class (F.ec) for its pitch
%   diameter (d + D)/2: below 100 mm or from 100 mm (ISO 281:2007, Table 13). The bearings
%   that pass come first, lightest first; then the others by excess, lightest first at a
%   tie. nearest is the index in cands of the first bearing that fails with the bore d
%   (the smallest excess among them); [] when no failing bearing has that bore.

rows = T(T.type == string(req.type), :);
ec = F.ec(F.ec.class == string(req.cleanliness), :);
n = height(rows);
cands = struct('designation', {}, 'mass', {}, 'pass', {}, 'reasons', {}, 'Lnm_h', {}, ...
    's0', {}, 'n_need', {}, 'n_lim', {}, 'excess', {});
names = {'bore', 'envelope', 'life', 'static', 'speed'};
for j = 1:n
    t = rows(j, :);
    b = struct('type', req.type, 'C', t.C, 'C0', t.C0, 'Pu', t.Pu, 'f0', t.f0, 'd', t.d, ...
        'D', t.D, 'n_lim', t.n_lim);
    Lj = L;
    Lj.ec = ec.ec_small_lo;
    if (t.d + t.D) / 2 >= 100
        Lj.ec = ec.ec_large_lo;
    end
    r = gbd.calc.bearing.life(b, Lj);
    envelope = 0;
    if ~isempty(req.Dmax)
        envelope = max(envelope, t.D / req.Dmax);
    end
    if ~isempty(req.Bmax)
        envelope = max(envelope, t.B / req.Bmax);
    end
    lifeRatio = L.L10req / r.Lnm_h;
    if isnan(lifeRatio)
        lifeRatio = Inf;
    end
    ratio = [max(t.d / req.d, req.d / t.d), envelope, lifeRatio, L.s0min / r.s0, r.n_need / t.n_lim];
    fails = [t.d ~= req.d, envelope > 1, ~(r.Lnm_h >= L.L10req), ~(r.s0 >= L.s0min), ...
        ~(r.n_need <= t.n_lim)];
    cands(j) = struct('designation', char(t.designation), 'mass', t.mass, 'pass', ~any(fails), ...
        'reasons', {names(fails)}, 'Lnm_h', r.Lnm_h, 's0', r.s0, 'n_need', r.n_need, ...
        'n_lim', t.n_lim, 'excess', max(ratio)); %#ok<AGROW>
end
cands = reshape(cands, 1, []);

% the bearings that pass by mass, then the others by excess and mass
pass = find([cands.pass]);
fail = find(~[cands.pass]);
[~, i] = sort([cands(pass).mass]);
pass = pass(i);
[~, i] = sortrows([[cands(fail).excess].', [cands(fail).mass].']);
fail = fail(i);
cands = cands([pass, fail]);

nearest = [];
for j = numel(pass) + 1:numel(cands)
    if ~ismember('bore', cands(j).reasons)
        nearest = j;
        break
    end
end
end
