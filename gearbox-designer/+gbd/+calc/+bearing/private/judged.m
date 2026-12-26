function cands = judged(S, L, req, F, aircraft)
%JUDGED The bearings S (rows of the catalogue as a struct array) as the candidates of select, in their order.
%   With L.enough the life of gbd.calc.bearing.life is only followed as far as pass and order need it.

ec = F.ec_of.(char(req.cleanliness));
kind = char(F.types_of.(char(req.type)).kind);
cands = struct('designation', {}, 'mass', {}, 'pass', {}, 'order', {}, 'sure', {}, 'confirmed', {}, ...
    'reasons', {}, 'life', {}, 'Lnm_h', {}, 'L10h', {}, 'Lnm_est', {}, 'Lnm_least', {}, 's0', {}, ...
    'n_need', {}, 'n_lim', {}, 'speed', {}, 'axial', {}, 'excess', {}, 'Lnmr_h', {});
names = {'bore', 'envelope', 'axial', 'life', 'static', 'speed'};
for j = 1:numel(S)
    t = S(j);
    b = struct('type', req.type, 'C', t.C, 'C0', t.C0, 'Pu', t.Pu, 'f0', t.f0, 'd', t.d, ...
        'D', t.D, 'n_lim', t.n_lim);
    Lj = L;
    Lj.ec = ec.ec_small_lo;
    if (t.d + t.D) / 2 >= 100
        Lj.ec = ec.ec_large_lo;
    end
    r = gbd.calc.bearing.life(b, Lj);
    s = gbd.calc.bearing.speed(req.type, t.d, r.n_need, t.n_lim, req.DNmax);
    a = gbd.calc.bearing.axial(req.type, b, L);
    name = char(t.designation);
    [life, est, least] = deal(gbd.calc.bearing.judgedLife(r));
    known = life;
    if aircraft
        name = strrep(name, 'RU ', ['RU' s.code ' ']);
        b.Pu = 0;
        least = gbd.calc.bearing.judgedLife(gbd.calc.bearing.life(b, Lj));
        b.Pu = gbd.calc.bearing.cuEstimate(kind, t.C0, (t.d + t.D) / 2);
        est = gbd.calc.bearing.judgedLife(gbd.calc.bearing.life(b, Lj));
        if isnan(life) && least >= L.L10req
            life = least;
        elseif isnan(life)
            life = est;
        end
    end
    sure = ~aircraft || ~isnan(known) || least >= L.L10req;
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
    speedRatio = s.DN / s.DN_best;
    if strcmp(s.state, 'standard')
        speedRatio = max(speedRatio, r.n_need / t.n_lim);
    end
    ratio = [max(t.d / req.d, req.d / t.d), envelope, a.ratio, lifeRatio, L.s0min / r.s0, speedRatio];
    fails = [t.d ~= req.d, envelope > 1, ~a.ok, ~(life >= L.L10req), ~(r.s0 >= L.s0min), ...
        ~any(strcmp(s.state, {'standard', 'order'}))];
    meets = ~any(fails);
    cands(j) = struct('designation', name, 'mass', t.mass, 'pass', meets && strcmp(s.state, 'standard'), ...
        'order', meets && strcmp(s.state, 'order'), 'sure', sure, 'confirmed', aircraft, ...
        'reasons', {names(fails)}, 'life', life, 'Lnm_h', r.Lnm_h, 'L10h', r.L10h, 'Lnm_est', est, ...
        'Lnm_least', least, 's0', r.s0, 'n_need', r.n_need, 'n_lim', t.n_lim, 'speed', s, 'axial', a, ...
        'excess', max(ratio), 'Lnmr_h', r.Lnmr_h);
end
cands = reshape(cands, 1, []);
end
