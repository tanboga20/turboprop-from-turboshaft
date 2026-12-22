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
%                propeller shaft also 'prop_roller_in' and 'prop_roller_out'
%
%     lube       the oil system in the plan: true for the default inputs of the lubrication
%                calculation, or a struct with your own inputs of gbd.calc.lube.compute. The
%                housing, the carriers and the planet pins then have their oilways and the
%                parts of the oil system follow the others (gbd.cad.oil.addTo, which also
%                describes P.oil and the new fields of P.mass). Left out, [] or false: no
%                oil system, and the plan has none of these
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
%                  the housing joint and the pins and snap rings of the ring gears, which are
%                  bought and not modelled; prop_flange (gbd.cad.plan.propFlange), the bolt
%                  holes for the propeller; cast (circles, zones, joint, walls, relief), what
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
%                    mesh_overlap           sun, planets and ring run into each other
%                                           (gbd.calc.planetary.meshSweep)
%                    bearing_tight          a bearing wider than the room between two parts
%                    wall_closes_stage      a gear lies behind an inner wall of its half and
%                                           cannot be put in place (gbd.cad.plan.closedIn)
%                    housing_differs        length or mass of the housing depart from the
%                                           estimate by more than layout_span_tol
%                    thin_rim               a gear that has to be cut on its shaft cannot be
%                    idler_phase            the second idler of M3 does not meet both its mates
%                    and those of the numbering
%                  Those of one part are in its own field findings, brg_bore_mismatch (a
%                  selected bearing whose bore is not the shaft's diameter) among them
%     mass         cad_kg (sum of qty mass_kg), model_kg (the mass model's total, L.mass),
%                  model_parts_kg (the share of the parts listed here)
%   Errors: gbd:cad:noDesign without a design, gbd:cad:arch for an architecture without a
%   part plan, gbd:cad:include for an id the plan does not have.

if nargin < 2 || isempty(opts)
    opts = struct();
end
if ~(isstruct(res) && isscalar(res) && isfield(res, 'ok') && isequal(res.ok, true) ...
        && isfield(res, 'R') && isstruct(res.R) && isfield(res.R, 'best') && ~isempty(res.R.best))
    error('gbd:cad:noDesign', '%s', strjoin(gbd.calc.shared.say('cadplan_no_design'), ' / '));
end
L = res.R.best;
in = res.R.in;
in.prop_flange = gbd.cad.plan.propFlange(res.params, L.prop.sh.d_o);
sel = [];
if isfield(opts, 'bearings')
    sel = opts.bearings;
end
switch res.arch
    case 'M0'
        Q = gbd.cad.plan.m0(L, in, sel);
    case 'M1'
        Q = gbd.cad.plan.m1(L, in, sel);
    case 'M2'
        Q = gbd.cad.plan.m2(L, in, sel);
    case 'M3'
        Q = gbd.cad.plan.m3(L, in, sel);
    case 'M4'
        Q = gbd.cad.plan.m4(L, in, sel);
    otherwise
        error('gbd:cad:arch', '%s', strjoin(gbd.calc.shared.say('cadplan_no_arch', char(res.arch)), ' / '));
end
Q.prop_flange = in.prop_flange;
if ~isfield(opts, 'lube') || isempty(opts.lube) || isequal(opts.lube, false)
    P = gbd.cad.plan.finish(Q, res, opts);
    return
end
whole = opts;
whole.include = [];                        % the oil system needs every part to find its way
P = gbd.cad.plan.finish(Q, res, whole);
own = [];
if isstruct(opts.lube)
    own = opts.lube;
end
Y = gbd.cad.oil.system(P, gbd.cad.oil.supply(res, own));
P = gbd.cad.oil.addTo(P, Y, opts);
[P.oil.pins, F] = gbd.cad.oil.pinStress(P, res);
P.findings = [P.findings, F];
end
