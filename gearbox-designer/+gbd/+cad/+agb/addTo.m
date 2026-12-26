function P = addTo(res, opts)
%ADDTO The part plan of a reducer together with its accessory gearbox.
%   P = gbd.cad.agb.addTo(res, opts) for gbd.cad.partPlan, whose header describes P and opts;
%   it is called for opts.agb true. res carries the accessory gearbox as res.agb
%   (gbd.agb.run); lengths in mm in the frame of the assembly, masses in kg.
%
%   The parts of the reducer keep their order and numbers. The housing half the box is bolted to
%   and the shaft that drives it get what the box asks of them (gbd.cad.agb.rework), the parts
%   of the box follow in the group 6 (gbd.cad.agb.plan).
%   New in P:
%     layout.seats      also of the parts of the box
%     layout.hardware   also the bolts, nuts, washers and dowels of its parting plane, the
%                       mounting bolts and the studs and nuts of its pads: bought, not modelled
%     layout.agb        base (id of the housing part on the reducer), coupled (rows {part, part}
%                       that turn together without a mesh), mount (gbd.cad.agb.mount), take
%                       (the shaft that drives the box, gbd.cad.agb.layout), size (the size of
%                       the box, gbd.agb.run) and mass: cad_kg, the parts and the
%                       hardware of the box, hardware_kg, the hardware of it, model_kg, what gbd.agb.mass calculated, longer_kg,
%                       what the parts of the reducer got heavier, and unknown, the ids of the
%                       bought parts whose mass only their maker knows
%   P.mass (gbd.cad.partsMass): cad_kg counts the parts of the reducer, as without the box, agb_kg
%   those of the box; both_kg is what the calculation gives for the two gearboxes together.
%   Without a calculated box P is the plan of the reducer with the finding agb_missing.
%   With an oil system (opts.lube) the box is placed first: the tubes, the manifold, the pump and
%   the tank then keep clear of it (gbd.cad.agb.room).

plain = opts;
plain.agb = false;
plain.include = [];
if ~(isfield(res, 'agb') && isstruct(res.agb) && isfield(res.agb, 'found') && isequal(res.agb.found, true))
    if isfield(opts, 'include')
        plain.include = opts.include;
    end
    P = gbd.cad.partPlan(res, plain);
    P.findings = [reshape(P.findings, 1, []), finding('missing')];
    return
end
if isfield(opts, 'lube') && ~isempty(opts.lube) && ~isequal(opts.lube, false)
    bare = plain;                           % where the box stands, before the tubes look for
    bare.lube = false;                      % their way past it
    Q = gbd.cad.partPlan(res, bare);
    [parts, ~, L] = gbd.cad.agb.plan(Q, res);
    Q = gbd.cad.agb.rework(Q, L, res.agb);
    [plain.keep, plain.collar] = gbd.cad.agb.room([reshape(Q.parts, 1, []), parts]);
end
P = gbd.cad.partPlan(res, plain);
before = sum([P.parts.qty] .* [P.parts.mass_kg], 'omitnan');
[parts, seats, L, F] = gbd.cad.agb.plan(P, res);
P = gbd.cad.agb.rework(P, L, res.agb);
own = P.parts;
P.parts = [reshape(own, 1, []), parts];
P.layout.seats = [reshape(P.layout.seats, 1, []), cell2struct(seats, {'part', 'on'}, 2).'];
H = hardware(parts, L);
P.layout.hardware = [reshape(P.layout.hardware, 1, []), H];

B = res.agb;
M = L.mount;                                % gbd.agb.run found some that hold: only bearings the
if strcmp(M.state, 'none')                  % user chose for the reducer can take their places
    F(end + 1) = finding('mount_none');
elseif ~strcmp(M.state, 'ok')
    F(end + 1) = finding('mount_weak', round(M.S, 2), round(M.S_boss, 2), M.S_min);
end
F = [F, stacked(parts)];
q = [parts.qty] .* [parts.mass_kg];
unit = startsWith({parts.id}, 'agb_unit_');
hw_kg = sum([H.qty] .* [H.mass_kg]);
box_ = struct('cad_kg', sum(q(~unit), 'omitnan') + hw_kg, 'hardware_kg', hw_kg, 'model_kg', B.mass.total, ...
    'longer_kg', sum([own.qty] .* [own.mass_kg], 'omitnan') - before, 'unknown', {{parts(isnan(q)).id}});
P.layout.agb = struct('base', 'agb_base', 'coupled', {L.coupled}, 'mount', M, 'take', L.take, ...
    'size', B.size, 'mass', box_);

% ---- the parts asked for, numbers, masses, findings
[template, project] = deal([], P.project);
if isfield(opts, 'template') && ~isempty(opts.template)
    template = opts.template;
end
P = gbd.cad.explode(P);
if isfield(opts, 'include') && ~isempty(opts.include)
    odd = setdiff(cellstr(opts.include), {P.parts.id});
    if ~isempty(odd)
        error('gbd:cad:include', 'The part plan has no part %s.', strjoin(odd, ', '));
    end
    P.parts = P.parts(ismember({P.parts.id}, cellstr(opts.include)));
end
P = gbd.cad.numbering(P, template, project);
P = gbd.cad.partsMass(P);
P.mass.both_kg = B.mass.both;
P.findings = [reshape(P.findings, 1, []), F];
end

function H = hardware(parts, L)
% The bought pieces of the box, as gbd.cad.plan.hardware lists those of the reducer.
root = fileparts(fileparts(fileparts(fileparts(mfilename('fullpath')))));
T = gbd.lib.readLibrary(fullfile(root, 'data', 'cad', 'fasteners.csv'), ...
    {'d', 'P', 's', 'k', 'm', 'washer_d1', 'washer_d2', 'washer_h'});
f = table2struct(T(T.size == "M6", :));
rho = gbd.cad.material('carb_steel').rho;
bar = @(d, l) pi / 4 * d^2 * l * rho;
hex = @(s, h) sqrt(3) / 2 * s^2 * h * rho;
base = parts(strcmp({parts.id}, 'agb_base'));
value = @(name) base.params(strcmp({base.params.name}, name)).value;
grip = 2 * gbd.cad.rule('housing_flange_t');
[n, long] = deal(value('n_bolts'), gbd.cad.plan.boltLength(grip + 2 * f.washer_h + f.m + 2 * f.P));
[b, standard] = gbd.cad.plan.boltThread(f.d, long);
core = f.d - 0.6495 * f.P;
own = {char(f.source_tr), char(f.source_en)};
dowel = gbd.cad.plan.pinLengths(6);
dowel = max(dowel(dowel <= grip + 1e-9));
H = [row('joint_bolt', sprintf('M6 x %g', long), standard, n, grip, hex(f.s, f.k) + bar(f.d, long - b) + bar(core, b), own)
    row('joint_nut', 'M6', 'ISO 4032', n, NaN, hex(f.s, f.m) - bar(core, f.m), own)
    row('joint_washer', 'M6', 'ISO 7089', 2 * n, NaN, bar(f.washer_d2, f.washer_h) - bar(f.washer_d1, f.washer_h), own)
    row('joint_dowel', sprintf('6 x %g mm', dowel), 'ISO 8734', 2, grip, bar(6, dowel), own)].';
H = gbd.cad.plan.madeOf(H, {'bolt', 'nut', 'washer', 'pin'}, '');
M = L.mount;
for g = unique(M.grip)
    k = find(M.grip == g);
    text = gbd.calc.shared.say('cadagb_hw_mount_source');
    class = strrep(M.class(2:end), '_', '.');
    steel = gbd.calc.shared.say('cadagb_hw_mount_material', class);
    h = row('mount', sprintf('%s x %g - %s', M.thread, M.long(k(1)), class), 'ISO 4014', ...
        numel(k), g, boltMass(M.d, M.long(k(1))), text);
    [h.thread, h.class] = deal(M.thread, class);
    [h.material_tr, h.material_en, h.class_source_tr, h.class_source_en] = deal(steel{1}, steel{2}, text{1}, text{2});
    H(end + 1) = h; %#ok<AGROW>
end
if ~isempty(M.bolts)                        % a wire insert in every hole of the reducer's casting
    wire = pi * M.d * 0.65 * M.P * M.insert * gbd.cad.material('carb_steel').rho;
    h = row('mount_insert', sprintf('%s x %g mm', M.thread, M.insert), 'DIN 8140', size(M.bolts, 1), NaN, wire, text);
    H(end + 1) = gbd.cad.plan.madeOf(h, {'other'}, '');
end
q = M.pins;
if ~strcmp(q.state, 'none')
    h = row('mount_pin', sprintf('%g x %g mm', q.d, q.l), 'ISO 8734', 2, q.l, q.kg, {'ISO 8734', 'ISO 8734'});
    H(end + 1) = gbd.cad.plan.madeOf(h, {'pin'}, '');
end
if strcmp(L.take.drive, 'shaft')            % it keeps the drive gears against their spacer
    G = gbd.lib.readLibrary(fullfile(root, 'data', 'cad', 'ring_grooves.csv'), {'d1', 's'});
    g = G(G.d1 == L.take.d_o, :);
    thick = 0.05 * L.take.d_o;
    if ~isempty(g)
        thick = g.s(1);
    end
    h = row('snap', sprintf('%g x %g mm', L.take.d_o, thick), 'DIN 471', 1, NaN, ...
        0.5 * (bar(1.2 * L.take.d_o, thick) - bar(L.take.d_o, thick)), {'DIN 471', 'DIN 471'});
    H(end + 1) = gbd.cad.plan.madeOf(h, {'ring'}, '');
end
pads = L.shaft([L.shaft.acc] > 0);
for x = pads
    q = x.pad.f;
    if isnan(q.stud_out)                    % not published: that of the same thread in AND20002
        q.stud_out = 25.9;
    end
    long = 1.5 * q.d_stud + q.stud_out;
    text = {q.standard, q.standard};
    h = row(['stud_' x.name], sprintf('%s x %.3g mm', q.thread, long), q.standard, size(q.studs, 1), NaN, ...
        bar(0.92 * q.d_stud, long), text);
    H(end + 1) = gbd.cad.plan.madeOf(h, {'other'}, ''); %#ok<AGROW>
end
end

function r = row(id, size_, standard, qty, grip, mass, source)
name = gbd.calc.shared.say(['cadagb_hw_' regexprep(id, '^stud_.*$', 'stud')]);
r = struct('id', ['agb_' id], 'name_tr', name{1}, 'name_en', name{2}, 'size', size_, 'thread', '', 'class', '', 'standard', standard, 'qty', qty, ...
    'grip_mm', grip, 'mass_kg', mass, 'source_tr', source{1}, 'source_en', source{2});
end

function F = stacked(parts)
% A finding for every two shafts that cannot be put into the open base one after the other:
% each has a gear under one of the other.
F = struct('code', {}, 'msg_tr', {}, 'msg_en', {});
base = parts(strcmp({parts.id}, 'agb_base'));
joint = base.surfaces(strcmp({base.surfaces.type}, 'joint_face')).z0;
down = sign(joint - base.features(1).args.z0 - 1e-6);   % 1 where the base opens to larger z
G = struct('shaft', {}, 'xy', {}, 'R', {}, 'z', {}, 'names', {});
for p = parts(~cellfun(@isempty, {parts.gear}))
    t = p.surfaces(strcmp({p.surfaces.type}, 'gear_teeth'));
    q = p.instances(1);
    G(end + 1) = struct('shaft', regexprep(p.id, '_gear\d+$', ''), 'xy', q.t(1:2), 'R', p.gear.da / 2, ...
        'z', q.t(3) + [t.z0, t.z1], 'names', {{p.name_tr, p.name_en}}); %#ok<AGROW>
end
under = zeros(numel(G));
for i = 1:numel(G)
    for j = 1:numel(G)
        if ~strcmp(G(i).shaft, G(j).shaft) && norm(G(i).xy - G(j).xy) < G(i).R + G(j).R
            under(i, j) = down * (mean(G(j).z) - mean(G(i).z)) > (diff(G(i).z) + diff(G(j).z)) / 2;
        end
    end
end
ids = unique({G.shaft}, 'stable');
for a = 1:numel(ids)
    for b = a + 1:numel(ids)
        [i, j] = deal(strcmp({G.shaft}, ids{a}), strcmp({G.shaft}, ids{b}));
        if any(under(i, j), 'all') && any(under(j, i), 'all')
            F(end + 1) = finding('together', G(find(i, 1)).names, G(find(j, 1)).names); %#ok<AGROW>
        end
    end
end
end

function f = finding(code, varargin)
msg = gbd.calc.shared.say(['cadagb_f_' code], varargin{:});
f = struct('code', ['agb_' code], 'msg_tr', msg{1}, 'msg_en', msg{2});
end
