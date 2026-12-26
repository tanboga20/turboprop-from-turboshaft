function C = coupling(res, t, X, opt)
%COUPLING What an accessory gearbox does to the reducer that drives it.
%   C = gbd.agb.coupling(res, t, X)
%   C = gbd.agb.coupling(res, t, X, opt) for the design res (never changed), the take-off t of
%   gbd.agb.site(res) and a train X of gbd.agb.sizeTrain. opt.next false leaves out the
%   search for another design.
%
%   The power of the accessories is taken from that of the engine, for which the reducer is
%   sized, so no torque in the reducer rises on a single power path. What can rise is checked:
%     power    the accessories may take no more than the take-off passes
%     stage    M3 behind one idler shaft: that path carries more than its half
%              (gbd.agb.takeoffCheck, rise)
%     end      a take-off with its own drive shaft: the end of the reducer's shaft, with the
%              spline of the quill in its bore, twists under the static torque of the
%              accessories; yield safety at least 1
%     shaft    a take-off whose shaft carries the drive gear itself: its bending moment adds
%              to that of the shaft (gbd.agb.takeoffCheck). While the engine starts the reducer
%              carries only the share T_start/T of its own moment. In front of the reducer the box
%              stands between the nose and the propeller, so the propeller moves forward by what
%              it lacks in depth and bends the propeller shaft more
%     bearings the radial force of the drive gear, and of the propeller that moved, on the two
%              radial bearings of that shaft. The design asks for a dynamic rating C, no
%              bearing is chosen yet: what C has to be now, and whether the catalogue has it
%   C has the fields
%     ok         true when every one of these holds
%     checks     struct array: code ('power', 'S_H', 'S_F', 'S_F_mate', 'n_f', 'n_yield',
%                'n_ult', 'end', 'bearing'), before, value, limit, pass; before is the value
%                without the accessory gearbox, NaN where there is none
%     root       before and after: R, Y_M, S_F0, S_F of the tooth root of the gear on the
%                take-off (gbd.agb.takeoffCheck), [] for a take-off without a gear
%     rise       load of the first stage over that of the design, 1 but for an idler shaft
%     push       X.push
%     flange_mm  how far the propeller flange moves forward [mm]
%     overhang   the propeller's distance from its bearing with the box between [mm]: in,
%                what the design counts with; far, with the box; given, true when the user
%                entered it (overhang_mm). His distance is then the whole one, the box
%                included, and far is larger only if the box does not fit into it; ask, the
%                distance to enter so that the reducer sizes its shaft for it, for a shaft one
%                step of 5 mm thicker, never less than in; push, the moment of the box on the
%                shaft for fatigue and at limit load, with a tenth more because the box of the
%                next design may push a little harder [N·m]; known, the push the design was
%                sized for; held, true when in came from a box (gbd.agb.heldByBox). [] for a box that is not in front of the propeller's bearing
%     bearings   struct array: name ('near' the drive gear, 'far'), C0_req and C_req before
%                and after [N], C_max of the catalogue for the bore [N]
%     next       the lightest other design of the same search that holds: row (its number in
%                res.R.designs), mass_kg, dm_kg (heavier by), d_o; [] when C.ok, or none was
%                found. A run that searched every face width holds only the designs near the
%                lightest: there the search looks on with this load as one more condition
%                (gbd.goal.search, fast), and row is NaN
%     next_why   why there is none: '' , 'power' (no design can pass more than the engine
%                gives), 'overhang' (only the propeller shaft is too weak, and the reducer does
%                not know the distance or the push of the box yet) or 'none' (all fail). With
%                'overhang' no other design is looked at: every one has a shaft that is just
%                strong enough for its own loads. gbd.agb.again sizes the shaft for the box
%     looked     how many designs were looked at

full = struct('next', true);
if nargin > 3 && isfield(opt, 'next')
    full.next = opt.next;
end
C = check(res, t, X);
[C.next, C.next_why, C.looked] = deal([], '', 0);
if C.ok || ~full.next
    return
end
failed = {C.checks(~[C.checks.pass]).code};
if any(strcmp(failed, 'power'))
    C.next_why = 'power';
    return
end

o = C.overhang;
if all(ismember(failed, {'n_f', 'n_yield', 'n_ult'})) && ~isempty(o) && (o.ask > o.in || any(o.push > o.known))
    C.next_why = 'overhang';
    return
end

% another design of the same search, the lightest first; designs that agree in everything the
% checks read are looked at once
[~, wide] = gbd.arch.stage.widths(res.params);
if wide && isempty(res.choice)
    C = lookOn(C, res, t, X);
    return
end
D = res.R.designs;
[m, order] = sort(arrayfun(@(d) d.key.mass, D));
order = order(m > res.R.best.key.mass);
seen = {};
C.next_why = 'none';
for k = order(:).'
    other = res;
    other.R.best = D(k);
    P = gbd.arch.parts(other);
    s = P.shafts(strcmp({P.shafts.key}, t.part));
    q = {s.d_o, round(s.T, 1), round(s.M_alt), round([P.meshes(1).ref.r.S_H, P.meshes(1).ref.r.S_F1], 3)};
    if any(cellfun(@(x) isequal(x, q), seen))
        continue
    end
    seen{end + 1} = q; %#ok<AGROW>
    C.looked = C.looked + 1;
    Y = gbd.agb.site(other);
    c = check(other, Y.takeoffs(strcmp({Y.takeoffs.id}, t.id)), X);
    if c.ok
        C.next = struct('row', k, 'mass_kg', D(k).key.mass, 'dm_kg', D(k).key.mass - res.R.best.key.mass, 'd_o', s.d_o);
        C.next_why = '';
        return
    end
    if C.looked >= 60
        break
    end
end
end

function C = lookOn(C, res, t, X)
% The lightest design of the arrangement of res that carries the load, over every width.
C.next_why = 'none';
opt = struct('fast', @carries, 'kind', 'agb', 'steps', [], 'others', false);
opt.arch = {res.arch};
F = gbd.goal.search(res, gbd.goal.spec(struct(), 'goal', 'mass'), opt);
if isempty(F.designs)
    return
end
d = F.designs(1);
[~, s] = seen(gbd.goal.asResult(res.params, d.arch, d.in, d.L, d.stage));
C.next = struct('row', NaN, 'mass_kg', d.mass, 'dm_kg', d.mass - res.R.best.key.mass, 'd_o', s.d_o);
C.next_why = '';

    function [ok, value, why] = carries(r, value)
        c = seen(r);
        C.looked = C.looked + 1;
        ok = c.ok;
        why = struct('cause', 'accessories', 'value', NaN, 'limit', NaN);
    end

    function [c, s] = seen(r)
        % The checks of the design of r and the shaft of its take-off.
        Y = gbd.agb.site(r);
        c = check(r, Y.takeoffs(strcmp({Y.takeoffs.id}, t.id)), X);
        P = gbd.arch.parts(r);
        s = P.shafts(strcmp({P.shafts.key}, t.part));
    end
end

function C = check(res, t, X)
% The checks of one design.
in = res.R.in;
T = X.W.shafts(1).T;
T_lim = X.W.shafts(1).T_lim;
P = gbd.arch.parts(res);
s = P.shafts(strcmp({P.shafts.key}, t.part));
C = struct('ok', false, 'checks', struct('code', {}, 'before', {}, 'value', {}, 'limit', {}, 'pass', {}), ...
    'root', [], 'rise', 1, 'push', X.push, 'flange_mm', 0, 'overhang', [], ...
    'bearings', struct('name', {}, 'C0_before', {}, 'C0_req', {}, 'C_before', {}, 'C_req', {}, 'C_max', {}));
add('power', NaN, T, t.T, T <= t.T);

M = max(X.push.M, X.push.M_start - (1 - X.push.T_start / t.T) * s.M_alt);
c = gbd.agb.takeoffCheck(res, t, struct('T', T, 'M', M, 'M_lim', X.push.M_lim));
C.rise = c.rise;
if ~isempty(c.root)
    C.root = rmfield(c.root, 'ok');
    add('S_F', c.root.S_F0, c.root.S_F, c.root.limit, c.root.S_F >= c.root.limit);
end
if ~isempty(c.mesh)
    add('S_H', c.mesh.S_H0, c.mesh.S_H, c.mesh.limits(1), c.mesh.S_H >= c.mesh.limits(1));
    add('S_F_mate', c.mesh.S_F_mate * c.rise, c.mesh.S_F_mate, c.mesh.limits(2), c.mesh.S_F_mate >= c.mesh.limits(2));
end
if strcmp(t.drive, 'own')
    d_i = max(s.d_i, X.quill.big.D_ei);     % the spline of the quill is cut into its bore
    n_y = in.shaft_sy / sqrt(3) / (16e3 * T_lim * s.d_o / (pi * (s.d_o^4 - d_i^4)));
    add('end', NaN, n_y, 1, n_y >= 1);
end
front = strcmp(t.side, 'front');
now = c.shaft;
if front && strcmp(t.drive, 'shaft')
    r = gbd.agb.rules();
    C.flange_mm = max(0, X.depth + 2 * r.wall + gbd.cad.rule('running_clearance') - t.room);
    far = in;
    given = isfinite(res.params.overhang_mm);
    if given
        far.prop_overhang = max(in.prop_overhang, own(s.d_o) + C.flange_mm);
    else
        far.prop_overhang = in.prop_overhang + C.flange_mm;
    end
    [held, known] = gbd.agb.heldByBox(res);
    C.overhang = struct('in', in.prop_overhang, 'far', far.prop_overhang, 'given', given, ...
        'ask', max(in.prop_overhang, 5 * ceil((own(s.d_o + 5) + C.flange_mm) / 5)), ...
        'push', ceil(1.1 * [M, X.push.M_lim]), 'known', known, 'held', held);
    [M_alt0, M_lim0] = gbd.arch.layout.propMoments(in);
    [M_alt, M_lim] = gbd.arch.layout.propMoments(far);
    now = shaft_check(s.d_o, s.d_i, s.T, s.M_alt + M_alt - M_alt0 + M, s.F_a, s.T_lim, ...
        s.M_lim + M_lim - M_lim0 + X.push.M_lim, s.F_a_lim, in);
end
if ~isempty(c.shaft) && strcmp(t.drive, 'shaft')
    for f = {'n_f', 'n_yield', 'n_ult'; in.nf_min, 1, 1; 1, 2, 3}
        add(f{1}, c.shaft.before(f{3}), now.(f{1}), f{2}, now.(f{1}) >= f{2});
    end
end

% the radial bearings of the shaft that carries the drive gear, or of the idler shaft
if strcmp(t.drive, 'shaft') || C.rise > 1
    [near, far_, L] = radial(P, t, in);
    more = X.push.F * [1 0] + 1000 * X.push.M / L;          % the reactions to the force and its moment
    more0 = X.push.F_lim * [1 0] + 1000 * X.push.M_lim / L;
    if front                                % the propeller moved forward by d
        w = in.m_prop * in.g;
        d = (C.overhang.far - C.overhang.in) / L;
        more = more + w * d;
        more0 = more0 + in.nz_gyro * w * d;
    end
    T_b = gbd.calc.bearing.catalog();
    C_max = max([0; T_b.C(T_b.type == "cyl_roller" & T_b.d == s.d_o)]);
    b = {near, far_};
    names = {'near', 'far'};
    for i = 1:2
        F = b{i}.F;
        F(:, 2) = C.rise * F(:, 2) + more(i);
        q = gbd.arch.layout.steelRating(bearing_req('roller', F, b{i}.n, C.rise * b{i}.P0 + more0(i), b{i}.d, in), in);
        old = gbd.arch.layout.steelRating(bearing_req('roller', b{i}.F, b{i}.n, b{i}.P0, b{i}.d, in), in);
        C.bearings(end + 1) = struct('name', names{i}, 'C0_before', old.C0_req, 'C0_req', q.C0_req, ...
            'C_before', old.C_req, 'C_req', q.C_req, 'C_max', C_max);
    end
    worst = max([C.bearings.C_req]);        % a design whose own need is above the catalogue is
    before = max([C.bearings.C_before]);    % not held against the accessories
    add('bearing', before, worst, max(C_max, before), worst <= max(C_max, before * (1 + 1e-9)));
end
C.ok = all([C.checks.pass]);

    function add(code, before, value, limit, pass)
        C.checks(end + 1) = struct('code', code, 'before', before, 'value', value, 'limit', limit, 'pass', logical(pass));
    end

    function a = own(d)
        % The distance without the box for a shaft of diameter d, as gbd.arch.layout.overhang.
        cg = res.params.prop_cg_mm;
        if isnan(cg)
            cg = 0;
        end
        a = ceil(1.7 * gbd.arch.layout.bearingWidth(d) + 5 + 20 + cg);
    end
end

function [near, far, L] = radial(P, t, in)
% The two radial bearings of the shaft of the take-off: near and far from the drive gear, and
% the distance between them [mm].
key = @(k) P.bearings(strcmp({P.bearings.key}, k));
if startsWith(t.part, 'prop')
    near = key('prop_roller_out');
    far = key('prop_roller_in');
    L = in.prop_span;
else
    near = key([t.part '_roller']);
    far = near;
    s = P.shafts(strcmp({P.shafts.key}, t.part));
    L = s.crit.L;
end
end
