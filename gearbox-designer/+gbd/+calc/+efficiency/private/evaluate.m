function [D, detail] = evaluate(X, op)
%EVALUATE The losses of a set of meshes, bearings and turning discs at one power.
%   [D, detail] = evaluate(X, op) takes X in the form of designData and op with the
%   fields f_T (the share of X.P; it scales the torques, not the speeds), nu [mm²/s],
%   eta [mPa·s], Ra [µm], XL and P_extra_W [W], and f_n, the share of every speed, 1 when
%   left out. D is the output of gbd.calc.efficiency.designLosses; detail the meshLoss
%   result of each mesh.

items = struct('kind', {}, 'part', {}, 'label_tr', {}, 'label_en', {}, 'P', {}, 'count', {}, ...
    'Q_min', {}, 'P0', {});
missing = struct('part', {}, 'label_tr', {}, 'label_en', {}, 'reason_tr', {}, 'reason_en', {});
detail = cell(1, numel(X.mesh));
f = op.f_T;
if ~(isscalar(f) && isfinite(f) && f >= 0)
    f = NaN;
end
fn = 1;
if isfield(op, 'f_n')
    fn = op.f_n;
end
if ~(isscalar(fn) && isfinite(fn) && fn >= 0)
    fn = NaN;
end
for k = 1:numel(X.mesh)
    m = X.mesh(k);
    r = gbd.calc.efficiency.meshLoss(m.g, f * m.T1, m.n1 * fn, op.eta, op.Ra, op.XL);
    detail{k} = r;
    why = 'efficiency_reason_values';
    if isnan(r.H_V)
        why = 'efficiency_reason_eps';
    end
    add('mesh', m, r.P_loss, why, 0, 0);
end
for b = X.bearing
    F_0 = b.F_0;
    if startsWith(b.part, 'stage')              % a planet: its centrifugal force
        F_0 = b.F_0 * fn^2;
    end
    if ~isempty(b.film)                         % a plain bearing: its film at this load
        r = gbd.arch.stage.plainPlanet(b.film.D, b.film.B, hypot(f * b.F_t, F_0), b.n * fn, b.film.opt);
        add('bearing', b, r.P_f_W, 'efficiency_reason_film', r.Q_Lmin, NaN);
        continue
    end
    r = gbd.calc.efficiency.bearingLoss(b.d_m, b.n * fn, op.nu, hypot(f * b.F_t, F_0), b.f0, b.f1);
    add('bearing', b, r.P, 'efficiency_reason_values', 0, r.P * (r.M0 / max(r.M0 + r.M1, realmin)));   % never above r.P
end
for d = X.disc
    P = gbd.calc.efficiency.windageLoss(d.d, d.b, d.n * fn, op.eta);
    add('windage', d, P, 'efficiency_reason_values', 0, P);
end
if op.P_extra_W ~= 0
    t = gbd.calc.shared.say('efficiency_part_extra');
    add('extra', struct('part', '', 'label_tr', t{1}, 'label_en', t{2}, 'count', 1), op.P_extra_W, ...
        'efficiency_reason_values', 0, op.P_extra_W);
end
if isempty(X.mesh)
    t = gbd.calc.shared.say('efficiency_part_design');
    why = gbd.calc.shared.say('efficiency_reason_design');
    missing(end + 1) = struct('part', '', 'label_tr', t{1}, 'label_en', t{2}, ...
        'reason_tr', why{1}, 'reason_en', why{2});
end
P = [items.P];
D = struct('items', items, 'P_in', f * X.P * fn, 'P_loss', sum(P(~isnan(P))), 'Q_oil', NaN, 'eta', NaN, ...
    'complete', isempty(missing), 'missing', missing);
D.Q_oil = D.P_loss;
if D.complete && D.P_in > 0 && D.P_loss <= D.P_in
    D.eta = 1 - D.P_loss / D.P_in;
end

    function add(kind, x, P_one, reason, Q_min, P0_one)
        % An item: count alike ones together; one without a value is also in missing. Q_min
        % [L/min] is the oil each needs, P0_one [W] the part of the loss without the load.
        P_all = x.count * P_one;
        P0 = x.count * P0_one;
        if ~(isreal(P_all) && isfinite(P_all) && P_all >= 0)
            [P_all, P0] = deal(NaN);
            t = gbd.calc.shared.say(reason);
            missing(end + 1) = struct('part', x.part, 'label_tr', x.label_tr, 'label_en', x.label_en, ...
                'reason_tr', t{1}, 'reason_en', t{2});
        end
        items(end + 1) = struct('kind', kind, 'part', x.part, 'label_tr', x.label_tr, ...
            'label_en', x.label_en, 'P', P_all, 'count', x.count, 'Q_min', Q_min, ...
            'P0', P0);
    end
end
