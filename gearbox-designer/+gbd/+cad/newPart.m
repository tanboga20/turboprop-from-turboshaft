function p = newPart(id, kind)
%NEWPART An empty part of the part plan, with every field a part has.
%   p = gbd.cad.newPart(id, kind): id is the part's stable name in the plan (small ASCII
%   letters, digits and '_', starting with a letter), kind one of 'gear', 'ring', 'shaft',
%   'pin', 'carrier', 'housing', 'bearing', 'liner' (steel, in a bearing seat of the housing),
%   'spacer' (a ring on a shaft that holds its bearings apart or stands for a shoulder),
%   'retainer' (the ring that is bolted before the end of a liner), and of the oil system
%   'nozzle' (an oil jet), 'tube', 'block' (the manifold), 'sleeve' (between housing and
%   carrier), 'plug' and 'equipment' (a bought part, shown as its envelope); 'blade' (of the
%   propeller, gbd.blade.part, in no plan of a gearbox). Lengths in mm,
%   angles in degrees, masses in kg.
%   Text fields are '', numbers NaN and lists 0x0 until the part's builder fills them; set
%   here are id, kind, the names of the dictionary (cad_part_<id>; an id that ends in the
%   digit of a stage, 'sun1', adds '(1. kademe)' / '(stage 1)'; '' for an id without a
%   row), fill 1 and representative false.
%
%   Fields:
%     id, kind, name_tr, name_en
%     group           1 first (only) stage, 2 second stage, 3 shafts, 4 housing, 5 oil system,
%                     6 accessory gearbox, 9 bought
%     make_buy        'make' or 'buy'
%     material        id of gbd.cad.material, the density of the mass model
%     grade           id of gbd.cad.grade, '' for the grade of its kind
%     qty             number of instances
%     profile         path (r, z) of a revolved part, as gbd.cad.profileArea takes it
%     params          name, value, unit, source ('L.s2.dp' or 'rule:hub_ratio')
%     features        name, type (CATIA TypeName), body ('PartBody' or 'Tool'), count, args.
%                     The oil system adds 'Rib' and 'Slot' (a circle of the diameter args.d
%                     drawn along the rows [x y z] of args.path, whose corners are rounded with
%                     the radii args.r; a Slot takes material away), 'Drill' (a hole of the
%                     diameter args.d with flat ends from args.from to args.to [x y z]) and
%                     'Rod' (a round bar of the same args that adds material)
%     volume_mm3      planned volume
%     refs            name, type ('line' or 'plane'), z, use ('axis' or 'axial')
%     bearing         bearings: position, d, D, B, source ('catalog' or
%                     'representative'), designation, catalog_ref, order (the cage of an
%                     aircraft bearing made to order, '' for a standard one); else []
%     representative  true for a part that comes from the mass model, not from a selection
%     fill            mass of the part over that of its volume
%     mass_kg         volume_mm3 rho fill
%     mass_model_kg   the mass of the design's mass model, NaN where it has none
%     gear            gears: z, mn, alpha_n, beta, hand ('right', 'left' or 'none'), x, b,
%                     d, da, df, db, internal, mate; crown, the crown at both ends of the teeth,
%                     where it is known (gbd.cad.plan.crownOn); else []
%     surfaces        id, type, d, z0, z1, center [x y]
%     instances       name, R (3x3), t [x y z], explode [dx dy dz], phase
%     partNo, file    from the numbering
%     findings        code, msg_tr, msg_en
%   Errors: gbd:cad:kind (unknown kind), gbd:cad:partId (id not as above).

KINDS = {'gear', 'ring', 'shaft', 'pin', 'carrier', 'housing', 'bearing', ...
    'liner', 'spacer', 'retainer', 'nozzle', 'tube', 'block', 'sleeve', 'plug', 'equipment', 'blade'};
if ~any(strcmp(kind, KINDS))
    error('gbd:cad:kind', 'Unknown kind of part: %s.', char(kind));
end
if isempty(regexp(char(id), '^[a-z][a-z0-9_]*$', 'once'))
    error('gbd:cad:partId', 'A part id holds small ASCII letters, digits and _ only: %s.', char(id));
end
p = struct('id', char(id), 'kind', char(kind), 'group', NaN, ...
    'name_tr', partName(char(id), 'tr'), 'name_en', partName(char(id), 'en'), ...
    'make_buy', '', 'material', '', 'grade', '', 'qty', NaN, 'profile', [], ...
    'params', list('name', 'value', 'unit', 'source'), ...
    'features', list('name', 'type', 'body', 'count', 'args'), ...
    'volume_mm3', NaN, 'refs', list('name', 'type', 'z', 'use'), ...
    'bearing', [], 'representative', false, 'fill', 1, 'mass_kg', NaN, 'mass_model_kg', NaN, ...
    'gear', [], 'surfaces', list('id', 'type', 'd', 'z0', 'z1', 'center'), ...
    'instances', list('name', 'R', 't', 'explode', 'phase'), 'partNo', '', 'file', '', ...
    'findings', list('code', 'msg_tr', 'msg_en'));
end

function s = list(varargin)
% An empty struct array with these fields.
s = cell2struct(cell(numel(varargin), 0), varargin, 1);
s = reshape(s, 0, 0);
end

function s = partName(id, lang)
T = gbd.ui.str(lang);
stage = regexp(id, '\d$', 'match', 'once');
key = ['cad_part_' id(1:end - numel(stage))];
s = '';
if isfield(T, key)
    s = T.(key);
    if ~isempty(stage)
        s = [s ' ' sprintf(T.cad_stage_suffix, str2double(stage))];
    end
end
end
