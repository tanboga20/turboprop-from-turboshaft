function s = shape(name)
%SHAPE An empty list (0x0 struct) with the fields of one of the production structures.
%   s = gbd.prod.shape(name): the tools of the group build and read these structures, so
%   their fields are written in this one place. Texts are char, a pair _tr/_en in both
%   languages, a missing number NaN.
%     'blank'       gbd.prod.blank
%     'heat'        gbd.prod.heat: process (carburize nitride through t6 none); depths after
%                   grinding, stock and depths before it [mm]; limit_HV the hardness the depth
%                   is measured to [lo hi]; case_HRC, core_HRC [lo hi]; iso_grade (ML MQ ME); time_h;
%                   checks (gbd.calc.check)
%     'route'       gbd.prod.route: ops, skipped, checks, version
%     'ops'         its operations; no 10, 20, ...; origin 'kural' or 'kullanıcı'
%     'skipped'     the operations left out, with the reason
%     'dfm'         gbd.prod.dfm: the fields of gbd.calc.check first; basis of gbd.prod.basis
%     'inspection'  gbd.prod.inspection; group teeth hardness ndt size gdt surface, state
%                   planned, finding or not_evaluated; reason why it is measured, what is
%                   found or what is missing
%     'cost'        gbd.prod.cost: lines, time_min and cost of one piece, each with the ends _lo
%                   and _hi of its range, missing, assumed
%     'lines'       its lines: an operation (op, machine) or a material or purchase (op '');
%                   item the row of the price list; cost = amount * price, amount in unit
%                   (h, kg, piece or sample; shown with the word production_unit_<unit>);
%                   price and cost NaN and missing true without a price; lo_min and hi_min
%                   the range of the sum of its three times
%     'missing'     the items without a price
%     'item'        one part of a plan; grade, heat and blank [] where a bought part has none
%     'plan'        gbd.prod.plan
%     'total'       of a plan: missing has the fields of 'missing' after part, the id
%     'versions'    the rule files and their versions
%     'uncovered'   what the plan does not judge, with the reason
%     'settings'    of a plan: tables grades (part, grade), edits (part, op, seq, action
%                   add or remove), manual (id, name, kind, qty and the sizes of
%                   gbd.prod.manualPart), rates (item, price, source) and times (op, setup_min,
%                   main_min, aux_min), furnace (width_mm, length_mm, height_mm, mass_kg, one row or
%                   none) and helix (part, um: the helix correction of a planet);
%                   accuracy (ISO 1328 class, NaN for that of the drawing), rate_mode
%                   ('general' or 'shop'), currency, batch, proposals ([] or a containers.Map
%                   from part id to the output of gbd.cad.drw.proposals)
%   Error gbd:prod:shape for another name.

SOURCE = {'source_tr', 'source_en'};
switch name
    case 'blank'
        f = [{'shape', 'D', 'd', 'L', 'V_blank', 'V_part', 'V_teeth', 'V_chip', 'mass_kg', 'steps', 'section'}, SOURCE];
    case 'heat'
        f = [{'process', 'depth_lo', 'depth_hi', 'limit_HV', 'stock', 'before_lo', 'before_hi', ...
            'case_HRC', 'core_HRC', 'iso_grade', 'time_h', 'checks'}, SOURCE];
    case 'route'
        f = {'ops', 'skipped', 'checks', 'version'};
    case 'ops'
        f = [{'no', 'op', 'name_tr', 'name_en', 'machine', 'why_tr', 'why_en', 'gate_tr', 'gate_en', ...
            'spec', 'ruleId', 'origin'}, SOURCE];
    case 'skipped'
        f = [{'op', 'why_tr', 'why_en', 'ruleId'}, SOURCE];
    case 'dfm'
        f = [fieldnames(gbd.calc.check())', {'ruleId', 'formula', 'basis', 'evidence_tr', 'evidence_en', ...
            'action_tr', 'action_en'}, SOURCE];
    case 'inspection'
        f = [{'no', 'group', 'name_tr', 'name_en', 'symbol', 'lo', 'hi', 'unit', 'method_tr', 'method_en', ...
            'sample_tr', 'sample_en', 'after_op', 'spec', 'ruleId', 'state', 'reason_tr', 'reason_en'}, SOURCE];
    case 'cost'
        f = {'lines', 'time_min', 'time_lo', 'time_hi', 'cost', 'cost_lo', 'cost_hi', 'missing', 'assumed', 'label_tr', 'label_en'};
    case 'lines'
        f = [{'op', 'machine', 'main_min', 'aux_min', 'setup_min', 'lo_min', 'hi_min', 'item', 'item_tr', 'item_en', 'amount', ...
            'unit', 'price', 'cost', 'missing', 'basis'}, SOURCE];
    case 'missing'
        f = {'item', 'item_tr', 'item_en', 'unit'};
    case 'item'
        f = {'part', 'grade', 'mfg', 'blank', 'heat', 'route', 'dfm', 'inspection', 'cost'};
    case 'plan'
        f = {'project', 'arch', 'design_line', 'items', 'total', 'versions', 'settings', 'uncovered'};
    case 'total'
        f = {'time_min', 'time_lo', 'time_hi', 'cost', 'cost_lo', 'cost_hi', 'missing', 'assumed', 'label_tr', 'label_en'};
    case 'versions'
        f = {'file', 'version'};
    case 'uncovered'
        f = {'part', 'group', 'name_tr', 'name_en', 'reason_tr', 'reason_en'};
    case 'settings'
        f = {'grades', 'edits', 'manual', 'accuracy', 'helix', 'rate_mode', 'rates', 'currency', 'batch', ...
            'times', 'furnace', 'proposals'};
    otherwise
        error('gbd:prod:shape', 'Unknown structure of the production data: %s.', char(name));
end
s = reshape(cell2struct(cell(numel(f), 0), f, 1), 0, 0);
end
