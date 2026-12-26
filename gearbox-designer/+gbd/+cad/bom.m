function [T, S] = bom(P, C, lang)
%BOM The bill of materials of a part plan, one row per part and per kind of small part.
%   [T, S] = gbd.cad.bom(P, C, lang): P the part plan (parts, project, arch and
%   mass.model_kg), as made or as jsondecode gives it back; C the comparison of the parts
%   CATIA has built with it (gbd.cad.compare), [] for none; lang 'tr' or 'en'. Masses in kg.
%
%   Columns of T, texts in lang:
%     sira, part_no, name, qty, material (the name of its grade, by which CATIA and ANSYS
%                        know it too, gbd.cad.partMaterial), make_buy
%     mass_each_kg       planned volume x density x fill
%     mass_readback_kg   the same from the volume CATIA has; NaN without a comparison and for
%                        a part that could not be evaluated
%     mass_total_kg      qty x mass_each_kg
%     mfg_type, mfg_evidence, mfg_basis   the manufacturing type, the value, limit and source
%                        that decide it, and 'kural' / 'rule' or 'varsayım' / 'assumption'
%     source             bearings: the row of the catalogue, that they are made to order as
%                        aircraft bearings and with which cage, or that they are representative
%     file               name of the CAD files, without extension
%   After the parts come the bolts, nuts, washers and dowels of the housing joint and the
%   pins and snap rings of the ring gears (P.layout.hardware), when the housing is in the plan.
%   They are bought and not modelled: their part number is the standard with the size, their
%   mass that of their volume, and they have no file and no mass read back.
%   and the stable ids behind them: id (of the part), group (of gbd.cad.newPart),
%   make_buy_id ('make', 'buy'), mfg_id ('forged', 'bar', 'casting', 'bought') and mfg_rule
%   (gbd.cad.manufacturingType). T.Properties.VariableDescriptions holds the headings.
%
%   Fields of S:
%     lang, project, arch
%     pieces             sum of the quantities
%     cad_kg             sum of mass_total_kg
%     readback_kg        the same from the masses read back, the parts that are not modelled
%                        with their calculated mass; readback_missing, the number of parts
%                        without one
%     model_kg           the search estimate of the design, with an accessory gearbox in the
%                        plan that of both gearboxes (P.mass.both_kg)
%   The accessories, the pump and tank beside the gearbox (P.oil.beside) and the bought parts of
%   the accessory gearbox and the oil system whose mass is not known are left out of the sums;
%   the note names them.
%     difference_kg      cad_kg - model_kg
%     note_tr, note_en   why the two differ
%   A total is NaN unless every mass in it is known. cad_reason_tr, cad_reason_en and those
%   of readback, model and difference then say why, '' for a known total.
%   Errors: gbd:ui:lang, those of gbd.cad.partMaterial and gbd.cad.manufacturingType.

[names, heads] = bomColumns('list', lang);
lang = char(lang);
ids = {'id', 'group', 'make_buy_id', 'mfg_id', 'mfg_rule'};
numbers = {'sira', 'qty', 'mass_each_kg', 'mass_readback_kg', 'mass_total_kg', 'group'};
names = [names, ids];
types = repmat({'string'}, 1, numel(names));
types(ismember(names, numbers)) = {'double'};
n = numel(P.parts);
H = [];
if isfield(P, 'layout') && isfield(P.layout, 'hardware') && any(strcmp({P.parts.kind}, 'housing'))
    H = reshape(P.layout.hardware, 1, []);
end
T = table('Size', [n + numel(H), numel(names)], 'VariableTypes', types, 'VariableNames', names);
T.Properties.VariableDescriptions = [heads, repmat({''}, 1, numel(ids))];
label = cell(n + numel(H), 2);
for k = 1:n
    p = P.parts(k);
    label(k, :) = {p.name_tr, p.name_en};
    T.sira(k) = k;
    T.part_no(k) = p.partNo;
    T.name(k) = p.(['name_' lang]);
    T.qty(k) = p.qty;
    g = gbd.cad.partMaterial(p);
    if isempty(g)
        T.material(k) = "–";                             % a bought part of the oil system
    else
        T.material(k) = gbd.cad.grade(g.grade).name;
    end
    T.make_buy(k) = gbd.ui.str(['cadbom_make_' p.make_buy], lang);
    T.mass_each_kg(k) = known(p.mass_kg);
    T.mass_readback_kg(k) = readback(C, p.id);
    T.mass_total_kg(k) = p.qty * T.mass_each_kg(k);
    m = gbd.cad.manufacturingType(p);
    made = m.type;
    if strcmp(p.kind, 'tube')
        made = 'tube';                                   % from stock as well, but no bar
    end
    T.mfg_type(k) = gbd.ui.str(['cadbom_type_' made], lang);
    T.mfg_evidence(k) = m.(['evidence_' lang]);
    basis = {'rule', 'assumption'};
    T.mfg_basis(k) = gbd.ui.str(['cadbom_basis_' basis{1 + m.assumed}], lang);
    T.source(k) = sourceOf(p, lang);
    T.file(k) = p.file;
    T.id(k) = p.id;
    T.group(k) = p.group;
    T.make_buy_id(k) = p.make_buy;
    T.mfg_id(k) = m.type;
    T.mfg_rule(k) = m.ruleId;
end
for j = 1:numel(H)                         % bought and not modelled
    [k, h] = deal(n + j, H(j));
    label(k, :) = {h.name_tr, h.name_en};
    T.sira(k) = k;
    T.part_no(k) = strtrim([h.standard ' ' h.size]);
    T.name(k) = boltName(h, lang);
    T.qty(k) = h.qty;
    T.material(k) = h.(['material_' lang]);
    T.make_buy(k) = gbd.ui.str('cadbom_make_buy', lang);
    T.mass_each_kg(k) = known(h.mass_kg);
    T.mass_readback_kg(k) = NaN;
    T.mass_total_kg(k) = h.qty * T.mass_each_kg(k);
    T.mfg_type(k) = gbd.ui.str('cadbom_type_bought', lang);
    T.mfg_evidence(k) = sprintf(gbd.ui.str('cadbom_hardware_evidence', lang), h.(['source_' lang]), h.(['class_source_' lang]));
    basis = {'rule', 'assumption'};
    T.mfg_basis(k) = gbd.ui.str(['cadbom_basis_' basis{1 + startsWith(h.source_tr, 'uygulamanın varsayımı')}], lang);
    T.source(k) = gbd.ui.str('cadbom_hardware_source', lang);
    [T.file(k), T.mfg_rule(k)] = deal("");
    T.id(k) = h.id;
    T.group(k) = 9;
    T.make_buy_id(k) = 'buy';
    T.mfg_id(k) = 'bought';
end
modelled = (1:height(T)).' <= n;
readKg = T.mass_readback_kg;
readKg(~modelled) = T.mass_each_kg(~modelled);
% what is bought for the accessory gearbox and the oil system: the accessories, the pump and the
% tank are no part of a gearbox, and the mass of a seal or a valve is its maker's
apart = startsWith(T.id, "agb_unit_") | ismember(T.id, string(fieldOr(fieldOr(P, 'oil', struct()), 'beside', {})));
counts = ~(ismember(T.group, [5 6]) & T.make_buy_id == "buy" & (isnan(T.mass_each_kg) | apart));
mass = fieldOr(P, 'mass', struct());

S = struct('lang', lang, 'project', fieldOr(P, 'project', 'RGB'), 'arch', fieldOr(P, 'arch', ''), ...
    'pieces', sum(T.qty), 'cad_kg', sum(T.mass_total_kg(counts)), ...
    'readback_kg', sum(T.qty(counts) .* readKg(counts)), 'readback_missing', nnz(isnan(readKg(counts))), ...
    'model_kg', known(fieldOr(mass, 'both_kg', fieldOr(mass, 'model_kg', NaN))), 'difference_kg', NaN);
S.difference_kg = S.cad_kg - S.model_kg;
note = gbd.calc.shared.say('cadbom_note');
if ~all(counts)
    note = strcat(note, {' '}, gbd.calc.shared.say('cadbom_note_bought', listed(~counts)));
end
oil = T.group == 5;
if any(oil)
    kg = sum(T.mass_total_kg(oil & counts));            % what is bought has no mass here
    note = strcat(note, {' '}, {sprintf(gbd.ui.str('cadbom_note_oil', 'tr'), gbd.ui.fmt(kg, 'tr', 'Decimals', 1)), ...
        sprintf(gbd.ui.str('cadbom_note_oil', 'en'), gbd.ui.fmt(kg, 'en', 'Decimals', 1))});
end
[S.note_tr, S.note_en] = note{:};
if isempty(C)
    explain('readback', 'cadbom_reason_no_readback');
else
    explain('readback', 'cadbom_reason_readback', S.readback_missing, listed(isnan(readKg) & counts));
end
unknown = isnan(T.mass_total_kg) & counts;
explain('cad', 'cadbom_reason_cad', nnz(unknown), listed(unknown));
explain('model', 'cadbom_reason_model');
explain('difference', 'cadbom_reason_difference');

    function t = listed(rows)
        % The names of these rows as {tr, en}.
        t = {strjoin(label(rows, 1), ', '), strjoin(label(rows, 2), ', ')};
    end

    function explain(total, key, varargin)
        % The reason of a total that is not known.
        t = {'', ''};
        if isnan(S.([total '_kg']))
            t = gbd.calc.shared.say(key, varargin{:});
        end
        S.([total '_reason_tr']) = t{1};
        S.([total '_reason_en']) = t{2};
    end
end

function t = boltName(h, lang)
% The name of a bought part; a bolt with a plain shank (ISO 4014) also says how long its thread is.
t = h.(['name_' lang]);
if strcmp(h.standard, 'ISO 4014')
    s = sscanf(h.size, 'M%f x %f');
    b = gbd.cad.plan.boltThread(s(1), s(2));
    if b < s(2)
        t = sprintf(gbd.ui.str('cadbom_bolt_thread', lang), t, b);
    end
end
end

function m = readback(C, id)
% The mass of a part from the volume CATIA has.
m = NaN;
if isempty(C)
    return
end
c = C.parts(strcmp({C.parts.id}, id));
if isscalar(c) && ~strcmp(c.state, 'not_evaluated')
    m = known(c.mass_cad_kg);
end
end

function s = sourceOf(p, lang)
% Where a bearing or a bought part of the oil system comes from, '' for any other part.
s = '';
if startsWith(p.id, 'oil_clamp')
    s = gbd.ui.str('cadbom_source_clamp', lang);
    return
elseif strcmp(p.kind, 'equipment')
    s = gbd.ui.str('cadbom_source_equipment', lang);
    return
elseif isempty(p.bearing)
    return
end
b = p.bearing;
if strcmp(b.source, 'catalog') && ~isempty(fieldOr(b, 'order', ''))
    kind = 'cadbom_source_ask';
    if startsWith(b.designation, 'RU')
        kind = 'cadbom_source_order';
    end
    s = sprintf(gbd.ui.str(kind, lang), b.designation, gbd.ui.str(['bearing_cage_' b.order], lang), b.catalog_ref);
elseif strcmp(b.source, 'catalog')
    s = sprintf(gbd.ui.str('cadbom_source_catalog', lang), b.designation, b.catalog_ref);
elseif startsWith(b.position, 'planet')
    s = gbd.ui.str('cadbom_source_planet', lang);
else
    s = gbd.ui.str('cadbom_source_representative', lang);
end
s = strjoin([{s}, gbd.cad.plan.wantsText(b, lang)], '; ');
end

function v = fieldOr(s, name, other)
v = other;
if isfield(s, name) && ~isempty(s.(name))
    v = s.(name);
end
end

function x = known(x)
% A number that JSON may have turned from NaN into [].
if isempty(x)
    x = NaN;
end
end
