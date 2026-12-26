function P = finish(Q, res, opts)
%FINISH The part plan from the parts and places of an architecture.
%   P = gbd.cad.plan.finish(Q, res, opts) for gbd.cad.partPlan, whose header describes P and
%   opts. Fields of Q, the output of gbd.cad.plan.m0 and its like:
%     parts     cell of struct arrays, in the order of the part list; 'housing' stands where the housing
%               comes in once its bolts are chosen (gbd.cad.partPlan)
%     on        rows {part, the part it sits on}; 'brg_<shaft>' stands for all the bearings
%               of a shaft and for the spacer between them. A liner sits on the part of the
%               housing whose seat it fills
%     walls     gbd.cad.plan.wall; joint [mm], one plane or the two faces of the plate; ends,
%               the rear and the front face of the housing [mm]; axes (name, xy)
%     spans     gbd.cad.plan.span
%     mount     how the planets of the last stage sit (gbd.calc.housingfea.planetMount); none in
%               a design without planets on a coupling
%     coupling  how the propeller shaft drives the gears: gbd.cad.plan.coupling, or with type
%               'gear' the crowned spline under the output gear, or type 'none'
%     prop_flange   gbd.cad.plan.propFlange
%     cast      what gbd.cad.plan.housingParts has built the housing from
%     findings  those of the architecture, [] for none

parts = gbd.cad.plan.gradeParts(joined(Q.parts), res.R.in);
if ~isfield(opts, 'forJoint') && ~isfield(opts, 'weigh')     % what to order changes no mass
    [parts, notStandard] = gbd.cad.plan.orders(parts, res);
end
[parts, Q.on] = gbd.cad.plan.spacers(parts, Q.on);
parts = gbd.cad.plan.gradeParts(parts, res.R.in);           % the rings just added
if isfield(opts, 'forJoint')               % what gbd.cad.plan.jointBolt reads, before the bolts are chosen
    P = struct('parts', parts, 'layout', struct('axes', Q.axes, 'coupling', Q.coupling, 'cast', Q.cast, 'mount', []));
    if isfield(Q, 'mount')
        P.layout.mount = Q.mount;
    end
    return
end
P = struct('version', 1, 'arch', res.arch, 'project', '', 'units', 'mm', 'design_line', '');
a = gbd.arch.byCode(gbd.arch.catalog(), res.arch);
line = a.describe(res.R.best, 'en');
P.design_line = line.line;
P.parts = parts;

seats = cell(numel(parts), 2);
for k = 1:numel(parts)
    seats{k, 1} = parts(k).id;
    r = strcmp(Q.on(:, 1), parts(k).id);
    if ~any(r)
        r = strcmp(Q.on(:, 1), regexprep(parts(k).id, {'^(brg_[a-z]+)_.*$', '^spacer_'}, {'$1', 'brg_'}));
    end
    if any(strcmp(parts(k).kind, {'liner', 'retainer'}))
        seats{k, 2} = holderOf(parts(k), parts);
    elseif any(r)
        seats{k, 2} = Q.on{r, 2};
    else
        seats{k, 2} = '';                  % the rear half holds the others
    end
end
spans = arrayfun(@(s) spanOf(s, parts), Q.spans);
P.layout = struct('walls', struct('name', {Q.walls.name}, 'z', {Q.walls.z}), 'joint', Q.joint(1), 'joints', Q.joint, ...
    'axes', Q.axes, 'spans', spans, 'seats', cell2struct(seats, {'part', 'on'}, 2).');

housing = parts(strcmp({parts.kind}, 'housing'));
L = res.R.best;
H = struct('cad_mm', diff(Q.ends), 'estimate_mm', L.env.L_g, 'cad_kg', sum([housing.mass_kg]), ...
    'estimate_kg', L.mass.housing);
P.layout.housing = H;
P.layout.hardware = [gbd.cad.plan.hardware(housing, Q.walls, Q.cast.bolt, Q.coupling), pins(parts), screwsOf([Q.walls.holds])];
if isfield(opts, 'weigh')
    return
end
P.layout.liners = fitsOf(parts, res, [Q.walls.holds], Q.liner_T);
P.layout.prop_flange = Q.prop_flange;
P.layout.sized = gbd.size.record();
if isfield(Q, 'sized')
    P.layout.sized = Q.sized;
end
P.layout.coupling = Q.coupling;
P.layout.mount = [];
if isfield(Q, 'mount')
    P.layout.mount = Q.mount;
end
text = {'cadplan_coupling_', Q.coupling.type};
if strcmp(Q.coupling.type, 'none')
    text = gbd.calc.shared.say([text{:}]);
elseif strcmp(Q.coupling.type, 'diaphragm')
    text = gbd.calc.shared.say([text{:}], round(Q.coupling.t_disc(1), 1), round(Q.coupling.t_disc(2), 1), ...
        round(1000 * Q.coupling.angle, 1));
else
    text = gbd.calc.shared.say([text{:}], rad2deg(Q.coupling.angle_max));
end
[P.layout.coupling.text_tr, P.layout.coupling.text_en] = text{:};
P.layout.cast = rmfield(Q.cast, 'mass');

% ---- findings of the plan
F = struct('code', {}, 'msg_tr', {}, 'msg_en', {});
if ~isempty(Q.findings)
    F = [F, reshape(Q.findings, 1, [])];
end
state = Q.prop_flange.state;
if Q.prop_flange.taken
    state = 'taken';
end
if ~strcmp(state, 'known')
    F(end + 1) = struct('code', ['prop_flange_' state], 'msg_tr', Q.prop_flange.text_tr, ...
        'msg_en', Q.prop_flange.text_en);
end
mount = P.layout.mount;
if ~isempty(mount) && strcmp(mount.kind, 'spherical')
    F(end + 1) = gbd.cad.plan.finding('mount_unproven');
elseif ~isempty(mount) && strcmp(mount.kind, 'flexpin') && ~mount.flex.ok
    F(end + 1) = gbd.cad.plan.finding('flexpin_fails', gbd.calc.housingfea.partNames(mount.flex.why));
end
if strcmp(Q.coupling.type, 'diaphragm') && ~Q.coupling.ok
    F(end + 1) = gbd.cad.plan.finding('disc_fails', gbd.calc.housingfea.partNames(Q.coupling.why));
end
tol = gbd.cad.rule('layout_span_tol');
for s = spans(abs([spans.rel]) > tol)
    F(end + 1) = gbd.cad.plan.finding('span_differs', {s.name_tr, s.name_en}, s.design_mm, s.cad_mm); %#ok<AGROW>
end
if abs(H.cad_mm / H.estimate_mm - 1) > tol || abs(H.cad_kg / H.estimate_kg - 1) > tol
    F(end + 1) = gbd.cad.plan.finding('housing_differs', round(H.cad_mm, 1), round(H.cad_kg, 1), ...
        round(H.estimate_mm, 1), round(H.estimate_kg, 1));
end
F = [F, gbd.cad.plan.closedIn(parts, Q.walls, Q.ends)];
if ~isfield(opts, 'sweep') || ~isequal(opts.sweep, false)
    F = [F, overlaps(parts)];
end
F = [F, unknown(parts, opts), notStandard];
for s = P.layout.liners(~[P.layout.liners.ok])
    F(end + 1) = gbd.cad.plan.finding('liner_loose', {s.name_tr, s.name_en}, s.t_mm, round(s.hold_um), ...
        round(s.sigma_MPa), s.limit_MPa); %#ok<AGROW>
end
F = [F, heldBy(P.layout.liners)];
brg = parts(startsWith({parts.id}, 'brg_'));
if any([brg.representative])
    F(end + 1) = gbd.cad.plan.finding('brg_representative');
end

% ---- the parts asked for, their numbers and masses
if isfield(opts, 'include') && ~isempty(opts.include)
    include = cellstr(opts.include);
    odd = setdiff(include, {parts.id});
    if ~isempty(odd)
        error('gbd:cad:include', 'The part plan has no part %s.', strjoin(odd, ', '));
    end
    P.parts = parts(ismember({parts.id}, include));
end
[template, project] = deal([], 'RGB');
if isfield(opts, 'template') && ~isempty(opts.template)
    template = opts.template;
end
if isfield(opts, 'project') && ~isempty(opts.project)
    project = opts.project;
end
P.project = char(project);
[P, W] = gbd.cad.numbering(P, template, project);
for k = 1:numel(W)
    F(end + 1) = struct('code', W(k).code, 'msg_tr', [W(k).msg_tr ' ' W(k).action_tr], ...
        'msg_en', [W(k).msg_en ' ' W(k).action_en]); %#ok<AGROW>
end
P.findings = F;
P = gbd.cad.explode(P);
q = [P.parts.qty];
P.mass = struct('cad_kg', sum(q .* [P.parts.mass_kg]), 'model_kg', res.R.best.mass.total);
end

function H = screwsOf(holds)
% The screws of the rings before the liners and the wire inserts of their holes, bought and not
% modelled.
H = struct('id', {}, 'name_tr', {}, 'name_en', {}, 'size', {}, 'thread', {}, 'class', {}, 'standard', {}, 'qty', {}, ...
    'grip_mm', {}, 'mass_kg', {}, 'source_tr', {}, 'source_en', {});
[name, sleeve] = deal(gbd.calc.shared.say('cadplan_hold_screw'), gbd.calc.shared.say('cadplan_hold_insert'));
[~, tr, en] = gbd.cad.rule('hold_edge');
T = gbd.lib.readLibrary(fullfile(fileparts(fileparts(fileparts(fileparts(mfilename('fullpath'))))), 'data', 'cad', ...
    'fasteners.csv'), {'P', 's', 'k'});
rho = gbd.cad.material('carb_steel').rho;
for h = holds
    s = h.screw;
    B = T(T.size == string(s.thread), :);
    sizes = {sprintf('%s x %g - %s', s.thread, s.L, s.class), sprintf('%s x %g mm', s.thread, s.insert)};
    k = find(strcmp({H.size}, sizes{1}), 1);
    if isempty(k) || ~strcmp(H(k + 1).size, sizes{2})
        k = numel(H) + 1;
        tag = sprintf('%d', (k + 1) / 2);
        screw = sqrt(3) / 2 * B.s^2 * B.k + pi / 4 * (s.d - 0.6495 * B.P)^2 * s.L;
        wire = pi * s.d * 0.65 * B.P * s.insert;           % lies between two threads 0.65 P apart
        H(k) = struct('id', ['hold_screw' tag], 'name_tr', name{1}, 'name_en', name{2}, 'size', sizes{1}, 'thread', s.thread, ...
            'class', s.class, 'standard', 'ISO 4017', 'qty', 0, 'grip_mm', h.ring.t, 'mass_kg', screw * rho, 'source_tr', tr, 'source_en', en);
        H(k + 1) = struct('id', ['hold_insert' tag], 'name_tr', sleeve{1}, 'name_en', sleeve{2}, 'size', sizes{2}, 'thread', '', ...
            'class', '', 'standard', 'DIN 8140', 'qty', 0, 'grip_mm', NaN, 'mass_kg', wire * rho, 'source_tr', tr, 'source_en', en);
    end
    H(k).qty = H(k).qty + s.n;
    H(k + 1).qty = H(k + 1).qty + s.n;
end
M = gbd.cad.plan.madeOf(H([]), {}, '');
why = gbd.calc.shared.say('cadplan_hold_class');
for k = 1:2:numel(H)
    M = [M, gbd.cad.plan.madeOf(H(k:k + 1), {'bolt', 'other'}, H(k).class)]; %#ok<AGROW>
    [M(k).class_source_tr, M(k).class_source_en] = deal(why{:});
end
H = M;
end

function F = heldBy(liners)
% What keeps the liners that a four-point bearing pushes, and which rings meet.
F = struct('code', {}, 'msg_tr', {}, 'msg_en', {});
for s = liners([liners.push_kN] > 0)
    name = {s.name_tr, s.name_en};
    h = s.hold;
    if isempty(h) || ~h.ok
        weak = {'step', 'ring', 'screws', 'thread'};
        if ~isempty(h)
            weak = h.weak;
        end
        words = cellfun(@(w) gbd.calc.shared.say(['cadplan_liner_weak_' w]), weak, 'UniformOutput', false);
        words = vertcat(words{:});
        F(end + 1) = gbd.cad.plan.finding('liner_thrust', name, round(s.push_kN, 1), ...
            {strjoin(words(:, 1), ', '), strjoin(words(:, 2), ', ')}); %#ok<AGROW>
    else
        F(end + 1) = gbd.cad.plan.finding('liner_held', name, round(s.push_kN, 1), round(s.grip_kN, 1), round(h.step.t, 1), h.screw.n, ...
            [h.screw.thread ' ' h.screw.class], gbd.calc.shared.say(['cadplan_liner_to_' h.main])); %#ok<AGROW>
    end
end
H = [liners.hold];
for i = 1:numel(H)
    for j = i + 1:numel(H)
        between = H(j).xy - H(i).xy;
        room = norm(between) - reach(H(i).ring, between) - reach(H(j).ring, -between);
        if H(i).side == H(j).side && room < gbd.cad.rule('running_clearance') - 1e-6    % straight edges leave just that
            F(end + 1) = gbd.cad.plan.finding('retainers_meet', round(H(i).ring.D_o, 1), round(H(j).ring.D_o, 1), ...
                round(norm(H(i).xy - H(j).xy), 1)); %#ok<AGROW>
        end
    end
end
end

function r = reach(ring, to)
% How far a retaining ring stands out in the direction of another shaft.
r = ring.D_o / 2;
for f = ring.flats.'
    if abs(mod(atan2d(to(2), to(1)) - f(1) + 180, 360) - 180) < 1e-3
        r = min(r, f(2));
    end
end
end

function H = pins(parts)
% The pins that keep the outer rings from turning in their liners, bought and not modelled:
% each goes through the wall of the liner into the retaining slot of the ring beside it.
H = struct('id', {}, 'name_tr', {}, 'name_en', {}, 'size', {}, 'thread', {}, 'class', {}, 'standard', {}, 'qty', {}, ...
    'grip_mm', {}, 'mass_kg', {}, 'source_tr', {}, 'source_en', {});
for p = parts(strcmp({parts.kind}, 'liner'))
    value = @(id) p.params(strcmp({p.params.name}, id)).value;
    for n = find(ismember({'d_pin_1', 'd_pin_2'}, {p.params.name}))
        [d, L] = deal(value(sprintf('d_pin_%d', n)), value(sprintf('L_pin_%d', n)));
        size_ = sprintf('%g x %g mm', d, L);
        k = find(strcmp({H.size}, size_), 1);
        if isempty(k)
            [bore, gap] = deal(value(sprintf('seat_d_%d', n)), value(sprintf('gap_%d', n)));
            slot = gbd.cad.plan.ringSlot(bore - 2 * gap, (value('D_out') - bore) / 2, gap);
            if slot.from > L
                name = gbd.calc.shared.say('cadplan_brg_pin_cut', slot.from);
            else
                name = gbd.calc.shared.say('cadplan_brg_pin');
            end
            k = numel(H) + 1;
            H(k) = struct('id', sprintf('slot_pin%d', k), 'name_tr', name{1}, 'name_en', name{2}, 'size', size_, ...
                'thread', '', 'class', '', 'standard', 'ISO 8734', 'qty', 0, 'grip_mm', value('t'), ...
                'mass_kg', pi / 4 * d^2 * L * gbd.cad.material('carb_steel').rho, 'source_tr', slot.source_tr, 'source_en', slot.source_en);
        end
        H(k).qty = H(k).qty + p.qty;
    end
end
H = gbd.cad.plan.madeOf(H, repmat({'pin'}, size(H)), '');
end

function R = ringsIn(parts, t, L)
% [d D gap] of the bearings that stand in a liner of the length L with its rear end at t, gap the room round
% the outer ring.
R = zeros(0, 3);
for p = parts(strcmp({parts.kind}, 'bearing'))
    if any(arrayfun(@(q) norm(q.t(1:2) - t(1:2)) < 1e-6 && q.t(3) > t(3) - 1e-6 && q.t(3) < t(3) + L - 1e-6, p.instances))
        R(end + 1, :) = [p.bearing.d, p.bearing.D, gbd.cad.plan.ringGap(regexp(p.id, '[^_]+$', 'match', 'once'))]; %#ok<AGROW>
    end
end
end

function T = fitsOf(parts, res, holds, heat)
% The fits of the liners in the housing, as gbd.cad.partPlan describes them. A liner with the
% four-point bearing of a shaft passes on its axial load to the step and the ring of holds. heat:
% gbd.size.linerHeat of the design.
D = gbd.arch.parts(res);
T = struct('part', {}, 'name_tr', {}, 'name_en', {}, 't_mm', {}, 'D_mm', {}, 'hole', {}, 'shaft', {}, 'fit_um', {}, ...
    'hold_um', {}, 'p_hot_MPa', {}, 'p_cold_MPa', {}, 'sigma_MPa', {}, 'limit_MPa', {}, 'ring_gap_um', {}, 'T_hot_C', {}, 'ok', {}, 'rings_mm', {}, 'grip_kN', {}, 'push_kN', {}, 'hold', {}, 'ring', {}, ...
    'inside', {}, 'closed', {});
in = res.R.in;
in.liner_T = heat;
metal = gbd.cad.plan.linerMetal(in);
for p = parts(strcmp({parts.kind}, 'liner'))
    value = @(id) p.params(strcmp({p.params.name}, id)).value;
    rings = ringsIn(parts, p.instances(1).t, value('L'));
    s = gbd.cad.plan.linerSize(value('D_out') - 2 * value('t'), gbd.cad.rule('housing_wall'), value('t'), metal, rings);
    T(end + 1) = struct('part', p.id, 'name_tr', p.name_tr, 'name_en', p.name_en, 't_mm', s.t, 'D_mm', s.D_out, ...
        'hole', s.hole, 'shaft', s.shaft, 'fit_um', s.fit, 'hold_um', s.hold, 'p_hot_MPa', s.p_hot, 'p_cold_MPa', s.p_cold, ...
        'sigma_MPa', s.sigma, 'limit_MPa', s.limit, 'ring_gap_um', s.ring_gap, 'T_hot_C', s.T(1), 'ok', s.ok, 'rings_mm', rings, 'push_kN', 0, ...
        'hold', [], 'ring', '', 'inside', {{}}, 'closed', false, ...
        'grip_kN', gbd.cad.rule('liner_mu') * s.p_hot * pi * s.D_out * (value('L') - gbd.cad.rule('liner_drill')) / 1e3); %#ok<AGROW>
    shaft = char(extractBetween(p.id, 'liner_', '_'));
    ball = parts(strcmp({parts.id}, ['brg_' shaft '_qj']));
    t = p.instances(1).t;
    if ~isempty(ball) && any(arrayfun(@(q) norm(q.t(1:2) - t(1:2)) < 1e-6 && q.t(3) > t(3) - 1e-6 && q.t(3) < t(3) + value('L'), ball.instances))
        key = [strrep(shaft, 'pinion', 'inp') '_QJ'];
        T(end).push_kN = abs(D.bearings(strcmp({D.bearings.key}, key)).P0) / 1e3;
    end
    for h = holds
        ends = [h.pad.z(1), h.pad.z(2)];
        if norm(h.xy - t(1:2)) < 1e-6 && abs(ends(1 + (h.side > 0)) - t(3) - value('L') * (h.side > 0)) < 1e-6
            in = @(q) any(arrayfun(@(i) norm(i.t(1:2) - t(1:2)) < 1e-6 && i.t(3) > t(3) - 1e-6 && i.t(3) < t(3) + value('L') - 1e-6, q.instances));
            near = parts(strcmp({parts.kind}, 'bearing') | strcmp({parts.id}, ['spacer_' shaft]));
            T(end).inside = {near(arrayfun(in, near)).id};
            [T(end).hold, T(end).ring, T(end).closed] = deal(h, ['retainer_' shaft], h.side > 0);
        end
    end
end
end

function id = holderOf(p, parts)
% The part of the housing with the seat a liner fills; a retaining ring is bolted to the same.
id = '';
if strcmp(p.kind, 'retainer')
    p = besideRing(p, parts);
end
R = p.params(strcmp({p.params.name}, 'D_out')).value;
for h = parts(strcmp({parts.kind}, 'housing'))
    for s = h.surfaces(strcmp({h.surfaces.type}, 'bearing_seat_housing'))
        t = p.instances(1).t;
        if norm(s.center - t(1:2)) < 1e-6 && abs(s.d - R) < 1e-6 && t(3) > s.z0 - 1e-6 && t(3) < s.z1
            id = h.id;
        end
    end
end
end

function q = besideRing(p, parts)
% The liner whose end the retaining ring p stands at.
own = @(r, id) r.params(strcmp({r.params.name}, id)).value;
z = p.instances(1).t(3) + [0, own(p, 'L')];
for q = parts(strcmp({parts.kind}, 'liner'))
    t = q.instances(1).t;
    if norm(t(1:2) - p.instances(1).t(1:2)) < 1e-6 && (abs(t(3) - z(2)) < 1e-6 || abs(t(3) + own(q, 'L') - z(1)) < 1e-6)
        return
    end
end
end

function parts = joined(list)
% One struct array; the references of every part have their place center [x y].
for k = 1:numel(list)
    list{k} = reshape(list{k}, 1, []);
end
parts = [list{:}];
for k = 1:numel(parts)
    refs = reshape(parts(k).refs, 1, []);
    if ~isfield(refs, 'center')
        [refs.center] = deal([0 0]);
    end
    parts(k).refs = refs;
end
end

function s = spanOf(s, parts)
p = parts(strcmp({parts.id}, s.shaft));
s = struct('shaft', s.shaft, 'name_tr', p.name_tr, 'name_en', p.name_en, 'cad_mm', s.cad_mm, ...
    'design_mm', s.design_mm, 'rel', s.cad_mm / s.design_mm - 1);
end

function F = overlaps(parts)
% A finding for each planetary stage whose teeth run into each other. The sweep of a stage
% takes about a second, so its results are kept for the MATLAB session.
persistent kept
if isempty(kept)
    kept = containers.Map();
end
F = struct('code', {}, 'msg_tr', {}, 'msg_en', {});
for ring = parts(strcmp({parts.kind}, 'ring'))
    tag = ring.id(numel('ring') + 1:end);
    sun = parts(strcmp({parts.id}, ['sun' tag])).gear;
    planet = parts(strcmp({parts.id}, ['planet' tag]));
    stage = struct('zs', sun.z, 'zp', planet.gear.z, 'zr', ring.gear.z, 'N', planet.qty, 'm', sun.mn, ...
        'alpha_n', sun.alpha_n, 'x', [], 'dar', ring.gear.da);
    key = sprintf('%.12g ', stage.zs, stage.zp, stage.zr, stage.N, stage.m, stage.alpha_n, stage.dar);
    if ~isKey(kept, key)
        kept(key) = gbd.calc.planetary.meshSweep(stage);
    end
    r = kept(key);
    if ~r.ok
        F(end + 1) = gbd.cad.plan.finding('mesh_overlap', {ring.name_tr, ring.name_en}, r.area_mm2); %#ok<AGROW>
    end
end
end

function F = unknown(parts, opts)
% A finding for each selected bearing that belongs to no position of this design.
F = struct('code', {}, 'msg_tr', {}, 'msg_en', {});
if ~isfield(opts, 'bearings') || isempty(opts.bearings)
    return
end
known = {'prop_roller', 'prop_roller_in', 'prop_roller_out'};
for p = parts(startsWith({parts.id}, 'brg_'))
    known{end + 1} = p.bearing.position; %#ok<AGROW>
end
for s = reshape(opts.bearings, 1, [])
    if ~any(strcmp(s.position, known))
        F(end + 1) = gbd.cad.plan.finding('brg_unknown_position', char(s.designation)); %#ok<AGROW>
    end
end
end
