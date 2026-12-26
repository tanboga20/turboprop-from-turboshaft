function P = partPlan(res, opts)
%PARTPLAN Every part of a design as data: sizes, materials, volumes, features and places.
%   P = gbd.cad.partPlan(res)
%   P = gbd.cad.partPlan(res, opts)
%
%   res is a gbd.run result with a design. The plan reads the selected design
%   (res.R.best) and changes nothing in it. Lengths in mm, angles in degrees, masses in kg.
%   opts, every field optional:
%     include    ids of the parts to take, a cellstr; [] or left out for all
%     project    the project name of the part numbers; 'RGB' when empty
%     template   the template of the part numbers (gbd.cad.numbering)
%     bearings   the selected bearings (gbd.cad.bearingSelections): struct array with
%                position, designation, d, D, B, catalog_ref; the last one of a position
%                counts. Positions: '<shaft>_roller' (both rollers of a gear shaft) and
%                '<shaft>_qj' with the shafts 'pinion', 'mid', 'idler' and 'prop', and of the
%                propeller shaft also 'prop_roller_in' and 'prop_roller_out'. Left out: those chosen for the design
%                (res.detail.bearings, gbd.tools.cad.withDetail), without any the representative ones
%
%     wall_mm    the wall thickness of the housing [mm]; [] or left out: rule('housing_wall')
%     walls      a struct with the thickness of single zones of the housing [mm]
%                (gbd.cad.plan.thickness); what it leaves out has wall_mm
%     carriers   the plates of the planet carriers and the grinding of their planets, a struct array
%                with stage, t_mm and corr_um (gbd.calc.carrierfea.sizeCarriers)
%     ribs       the gussets round its noses, a struct with n, t and L [mm] (n = 0 for none; what
%                is left out or empty follows gbd.cad.plan.ribRule)
%     mount      how the planets of the last stage sit on their carrier: 'straddle', 'spherical'
%                or 'flexpin' (gbd.calc.housingfea.planetMount)
%     coupling   what joins their carrier with the propeller shaft: 'spline', crowned splines, or
%                'diaphragm', thin discs that flex (gbd.cad.plan.coupling)
%                Left out or [], walls, carriers, ribs, mount and coupling follow res.detail where the result has it
%                (gbd.cad.plan.choices), as does the diameter of the housing (gbd.cad.plan.widened).
%                The strength of mount and coupling is
%                checked with them (gbd.calc.housingfea.flexPin and .discChecks): the findings
%                flexpin_fails and disc_fails say what does not hold
%     liners     steel liners round the main bearings (gbd.cad.plan.linerSeat), true when left
%                out. false: the bearings stand in the bare housing, and nothing carries the
%                oil to their sides
%     crown      the crown of the planets that drive the propeller [µm], the field um of
%                gbd.calc.housingfea.planetCrown; [] or left out while it is not computed
%     lube       the oil system in the plan: true for the default inputs of the lubrication
%                calculation, or a struct with your own inputs of gbd.calc.lube.compute. The
%                housing, the carriers and the planet pins then have their oilways and the
%                parts of the oil system follow the others (gbd.cad.oil.addTo, which also
%                describes P.oil and the new fields of P.mass). Left out, [] or false: no
%                oil system, and the plan has none of these
%
%     edits      the inputs of the part editor (toolInputs of 'cad.partedit'): the edited parts
%                take the places of the design's ones (gbd.cad.edit.apply) before the oil system
%                and the accessory gearbox are fitted to them
%     agb        true: the parts of the accessory gearbox res.agb (gbd.agb.run) follow those
%                of the reducer, group 6, and the parts of the reducer it is bolted to and
%                driven from fit it (gbd.cad.agb.addTo, which also describes P.layout.agb).
%                Left out or false: the reducer alone, whatever res holds
%     keep       for gbd.cad.agb.addTo: the room of the accessory gearbox (gbd.cad.agb.room),
%                past which the oil system has to find its way; collar the second output of it
%
%     sweep      false leaves out the sweep of the teeth of each planetary stage (the finding
%                mesh_overlap), which no size and no mass reads and which takes longer than the
%                rest of the plan
%     weigh      true stops as soon as the parts and the bought hardware have their masses: only the
%                fields parts and layout.hardware count then (gbd.cad.designMass); for a search that
%                weighs many designs
%
%   Frame of the assembly: z is the propeller axis, z = 0 the rear face of the housing on
%   the engine side; x and y are y and z of the 3-D view, so an offset input axis lies at
%   y = a. The gears stand at the places of the 3-D view, the bearings where the shaft
%   calculation has them. That sets the length of the housing, which may differ from the one
%   the mass model estimates (L.env.L_g) and may reach behind z = 0. Every part has its own
%   frame about its Z axis, except the parts of the housing, which keep that of the assembly.
%
%   Fields of P:
%     version      1
%     arch, project, units ('mm')
%     design_line  the tooth counts and modules of the design, with a decimal point
%     parts        struct array of gbd.cad.newPart parts, in the order of the part list.
%                  An instance stands at x_assembly = R x_part + t; R is the turn by phase
%                  about Z, which puts the teeth in mesh, and its explode is the way to its
%                  place in the exploded view (gbd.cad.explode). The source of a parameter reads
%                  'L.<field>' (the design), 'in.<field>' (the inputs of the run,
%                  res.R.in), 'rule:<id>' (gbd.cad.rule), 'calc:<function>',
%                  'catalog:<designation>' or 'layout' (a place of this plan)
%     layout       walls (name, z: the outer face of an end wall, the middle plane of an
%                  inner one), joint (z of the parting plane, of the rear face of the plate
%                  where there is one) and joints (both its faces), axes (name, xy), spans
%                  (shaft, name_tr, name_en, cad_mm, design_mm, rel = cad/design - 1), housing
%                  (cad_mm and cad_kg beside estimate_mm and estimate_kg of the mass model),
%                  coupling (type 'coupling' for the crowned spline coupling between the last
%                  carrier and the propeller shaft, 'gear' for the crowned spline under the
%                  output gear of M3, 'none' for M0; text_tr and text_en what it does or why
%                  there is none; its sizes, gbd.cad.plan.coupling and crownedSpline),
%                  hardware (gbd.cad.plan.hardware), the bolts, nuts, washers and dowels of
%                  the housing joint, the pins and snap rings of the ring gears, the pins of
%                  the outer rings and the screws and wire inserts of the retaining rings,
%                  which are bought and not modelled; liners, the fit of each
%                  steel liner in the housing (part, name_tr, name_en, t_mm, D_mm, the classes
%                  hole and shaft, fit_um at 20 °C, hold_um the least interference left when
%                  hot, p_hot_MPa, p_cold_MPa, sigma_MPa and limit_MPa of the housing,
%                  ring_gap_um, T_hot_C the temperature hold_um is for, ok and rings_mm, [d D gap] of its bearings,
%                  gbd.cad.plan.linerSize; grip_kN, what
%                  the hot fit holds along the axis, and push_kN, the largest axial load of
%                  the four-point bearing in it; hold, what stops it there, the step in the
%                  bore and the bolted ring of gbd.cad.plan.linerHold, [] where nothing pushes;
%                  ring, the id of that ring; inside, the ids of the bearings and spacers in the
%                  liner; closed, whether its four-point bearing has to go in with it, as it
%                  stands between the liner and the step); sized, the sizes the plan has
%                  changed itself so that a condition holds (gbd.size.record); prop_flange
%                  (gbd.cad.plan.propFlange), the bolt holes for the propeller; crown
%                  (gbd.cad.plan.crownOn), that of the planets; cast (circles, zones, joint,
%                  walls, relief, ribs), what
%                  the parts of the housing are built from (gbd.cad.plan.housingParts), and
%                  seats (part, on): the part each part sits on. A shaft sits on the housing
%                  half with its QJ, which holds it along the axis, on the rear one without a QJ
%     findings     code, msg_tr, msg_en of the plan as a whole:
%                    brg_representative     no bearing selected for some positions
%                    brg_unknown_position   a selection for no bearing of this design
%                    brg_order, brg_ask, brg_fast   selected bearings too fast for a standard
%                                           one: to order, to ask a maker for, impossible
%                                           (gbd.cad.plan.orders)
%                    span_differs           a bearing span departs from that of the shaft
%                                           calculation by more than layout_span_tol
%                    gear_overhung          the gear of the propeller shaft sits behind its
%                                           bearings, not between them
%                    prop_flange_unknown    the bolt pattern of the propeller is not published
%                    prop_flange_tight      its bolts do not fit round the propeller shaft
%                    prop_flange_weak       its dowels do not carry the torque
%                    prop_flange_taken      the propeller brings no pattern that holds: the app took
%                                           that of another one
%                    prop_flange_own        no published pattern holds: the app sized one of its own
%                    joint_weak             no bolt up to M12 10.9 holds the joint of the
%                                           housing by friction (gbd.cad.plan.jointBolt)
%                    mount_unproven         spherical bearings in the planets: their life is short
%                    flexpin_fails, disc_fails   a part of the flexible pin or of the coupling with
%                                           diaphragms that does not hold
%                    planet_crown_open      the housing has not been computed, so the planets
%                                           have no crown yet
%                    mesh_overlap           sun, planets and ring run into each other
%                                           (gbd.calc.planetary.meshSweep)
%                    bearing_tight          a bearing wider than the room between two parts
%                    wall_closes_stage      a gear lies behind an inner wall of its half and
%                                           cannot be put in place (gbd.cad.plan.closedIn)
%                    housing_differs        length or mass of the housing depart from the
%                                           estimate by more than layout_span_tol
%                    thin_rim               a gear that has to be cut on its shaft cannot be
%                    liner_loose            no fit holds a liner hot and spares the housing cold
%                    liner_held             the step, the ring and the screws that keep a liner
%                                           from sliding along its axis, all within their limits
%                    liner_thrust           one of them is not
%                    retainers_meet         the retaining rings of two shafts touch
%                    idler_phase            the second idler of M3 does not meet both its mates
%                    and those of the numbering
%                  Those of one part are in its own field findings, brg_bore_mismatch (a
%                  selected bearing whose bore is not the shaft's diameter) and liner_left_out (no
%                  room for a liner beside a gear) among them
%     mass         cad_kg (sum of qty mass_kg), model_kg (the estimate of the search,
%                  L.mass.total)
%   Errors: gbd:cad:noDesign without a design, gbd:cad:arch for an architecture without a
%   part plan, gbd:cad:include for an id the plan does not have.

if nargin < 2 || isempty(opts)
    opts = struct();
end
if isfield(opts, 'agb') && isequal(opts.agb, true)
    P = gbd.cad.agb.addTo(res, opts);
    return
end
if ~(isstruct(res) && isscalar(res) && isfield(res, 'ok') && isequal(res.ok, true) ...
        && isfield(res, 'R') && isstruct(res.R) && isfield(res.R, 'best') && ~isempty(res.R.best))
    error('gbd:cad:noDesign', '%s', strjoin(gbd.calc.shared.say('cadplan_no_design'), ' / '));
end
res = gbd.cad.plan.widened(res);
if ~isfield(res, 'agb')                             % a dozen steps ask for the same list
    res.parts = gbd.arch.parts(res);
end
if ~isfield(opts, 'bearings') && isfield(res, 'detail') && isstruct(res.detail) && isfield(res.detail, 'bearings')
    opts.bearings = res.detail.bearings;
end
sel = [];
if isfield(opts, 'bearings')
    sel = opts.bearings;
end
lined = ~isfield(opts, 'liners') || isempty(opts.liners) || logical(opts.liners);
Q = gbd.cad.plan.places(res, sel, [], opts, lined);  % opts has the fields walls, ribs, mount and coupling
at = cellfun(@ischar, Q.parts);                     % the housing, drawn once its bolts are chosen
rest = Q;
rest.parts = Q.parts(~at);
[bolt, ~, holds] = gbd.cad.plan.jointBolt(res, gbd.cad.plan.finish(rest, res, struct('forJoint', true)));
if ~strcmp([bolt.thread bolt.class], 'M68.8')
    Q.cast.bolt = bolt;                             % wider flanges for the larger bolts
end
Q.parts{at} = gbd.cad.plan.housingParts(Q.cast);
if isfield(opts, 'weigh')
    P = gbd.cad.plan.finish(Q, res, opts);
    return
end
if ~holds
    Q.findings = [reshape(Q.findings, 1, []), gbd.cad.plan.finding('joint_weak', bolt.thread, bolt.class)];
end
crown = [];
if isfield(opts, 'crown')
    crown = opts.crown;
elseif isfield(res, 'detail') && isstruct(res.detail) && isfield(res.detail, 'crown_um')
    crown = res.detail.crown_um;
end
helix = [];
if isfield(res, 'detail') && isstruct(res.detail) && isfield(res.detail, 'helix')
    helix = res.detail.helix;
end
carriers = gbd.cad.plan.choices(opts, res).carriers;
edits = [];
if isfield(opts, 'edits')
    edits = opts.edits;
end
if ~isfield(opts, 'lube') || isempty(opts.lube) || isequal(opts.lube, false)
    P = edited(gbd.cad.plan.helixOn(gbd.cad.plan.crownOn(gbd.cad.plan.finish(Q, res, opts), crown), helix, carriers), edits);
    return
end
whole = opts;
whole.include = [];                        % the oil system needs every part to find its way
P = edited(gbd.cad.plan.helixOn(gbd.cad.plan.crownOn(gbd.cad.plan.finish(Q, res, whole), crown), helix, carriers), edits);
own = [];
if isstruct(opts.lube)
    own = opts.lube;
end
if isfield(opts, 'keep')
    [P.layout.keep, P.layout.collar] = deal(opts.keep, opts.collar);     % the room of the accessory gearbox
end
Y = gbd.cad.oil.system(P, gbd.cad.oil.supply(res, own));
P.layout = rmfield(P.layout, intersect({'keep', 'collar'}, fieldnames(P.layout)));
P = gbd.cad.oil.addTo(P, Y, opts);
[P.oil.pins, F] = gbd.cad.oil.pinStress(P, res);
[P.oil.shaft, G] = gbd.cad.oil.shaftStress(P, res);
P.findings = [P.findings, F, G];
end

function P = edited(P, edits)
if ~isempty(edits)
    P = gbd.cad.edit.apply(P, edits);
end
end
