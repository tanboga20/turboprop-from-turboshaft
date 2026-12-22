function P = finish(Q, res, opts)
%FINISH The part plan from the parts and places of an architecture.
%   P = gbd.cad.plan.finish(Q, res, opts) for gbd.cad.partPlan, whose header describes P and
%   opts. Fields of Q, the output of gbd.cad.plan.m0 and its like:
%     parts     cell of struct arrays, in the order of the part list
%     on        rows {part, the part it sits on}; 'brg_<shaft>' stands for all the bearings
%               of a shaft
%     walls     gbd.cad.plan.wall; joint [mm], one plane or the two faces of the plate; ends,
%               the rear and the front face of the housing [mm]; axes (name, xy)
%     spans     gbd.cad.plan.span
%     coupling  how the propeller shaft drives the gears: gbd.cad.plan.coupling, or with type
%               'gear' the crowned spline under the output gear, or type 'none'
%     prop_flange   gbd.cad.plan.propFlange
%     cast      what gbd.cad.plan.housingParts has built the housing from
%     findings  those of the architecture, [] for none

[parts, notStandard] = gbd.cad.plan.orders(joined(Q.parts), res);
P = struct('version', 1, 'arch', res.arch, 'project', '', 'units', 'mm', 'design_line', '');
a = gbd.arch.byCode(gbd.arch.catalog(), res.arch);
line = a.describe(res.R.best, 'en');
P.design_line = line.line;
P.parts = parts;

seats = cell(numel(parts), 2);
for k = 1:numel(parts)
    seats{k, 1} = parts(k).id;
    r = strcmp(Q.on(:, 1), regexprep(parts(k).id, '^(brg_[a-z]+)_.*$', '$1'));
    if any(r)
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
P.layout.hardware = gbd.cad.plan.hardware(housing, Q.walls);
P.layout.prop_flange = Q.prop_flange;
P.layout.coupling = Q.coupling;
text = {'cadplan_coupling_', Q.coupling.type};
if strcmp(Q.coupling.type, 'none')
    text = gbd.calc.shared.say([text{:}]);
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
switch Q.prop_flange.state
    case 'unknown'
        F(end + 1) = gbd.cad.plan.finding('prop_flange_unknown');
    case 'tight'
        F(end + 1) = gbd.cad.plan.finding('prop_flange_tight', Q.prop_flange.model, Q.prop_flange.circle, ...
            res.R.best.prop.sh.d_o);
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
F = [F, overlaps(parts)];
F = [F, unknown(parts, opts), notStandard];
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
P.mass = struct('cad_kg', sum(q .* [P.parts.mass_kg]), 'model_kg', res.R.best.mass.total, ...
    'model_parts_kg', sum(q .* [P.parts.mass_model_kg]));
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
