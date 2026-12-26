function W = columns(name)
%COLUMNS The tables of a production plan and their columns.
%   W = gbd.prod.columns()       the tables in their order: a 1xN struct array with id,
%                                label_tr and label_en, the names of the sheets of the workbook
%   W = gbd.prod.columns(name)   the columns of the table name: id, label_tr, label_en and
%                                type: 'text', 'number' or 'state'
%
%   The tables: summary (a row per part and a last one for the total), materials, heat,
%   route, dfm (the checks of the heat treatment, the route and the manufacturability),
%   inspection, cost, missing (the items without a price), sources. Sheet, workbook, pages
%   and reader use these columns, gbd.prod.rows fills them. In a file the labels are the
%   first row, the data start in the second; a number is a cell of numbers, empty when it is
%   not known; a state is written with its word, production_state_<state>.
%   Error gbd:prod:columns for an unknown table.

ID = {'part_no', 'name'};
BASED = {'source', 'basis'};
if nargin == 0
    id = {'summary', 'materials', 'heat', 'route', 'dfm', 'inspection', 'cost', 'missing', 'sources'};
    W = struct('id', id, 'label_tr', texts('production_sheet_', id, 'tr'), ...
        'label_en', texts('production_sheet_', id, 'en'));
    return
end
switch char(name)
    case 'summary'
        id = [ID, {'qty', 'grade', 'mfg', 'heat', 'n_ops', 'n_finding', 'n_not_evaluated', 'mass_kg', ...
            'time_min', 'time_lo', 'time_hi', 'cost', 'cost_lo', 'cost_hi', 'currency', 'state'}];
        numbers = {'qty', 'n_ops', 'n_finding', 'n_not_evaluated', 'mass_kg', 'time_min', 'time_lo', ...
            'time_hi', 'cost', 'cost_lo', 'cost_hi'};
    case 'materials'
        numbers = {'Rm_MPa', 'Rp02_MPa', 'E_MPa', 'rho_kg_mm3', 'case_HRC_lo', 'case_HRC_hi', ...
            'core_HRC_lo', 'core_HRC_hi', 'Tmax_C'};
        id = [ID, {'grade', 'wnr', 'uns', 'ams', 'en', 'condition'}, numbers, {'note'}, BASED];
    case 'heat'
        numbers = {'depth_lo', 'depth_hi', 'limit_HV_lo', 'limit_HV_hi', 'stock', 'before_lo', 'before_hi', ...
            'case_HRC_lo', 'case_HRC_hi', 'core_HRC_lo', 'core_HRC_hi', 'time_h'};
        id = [ID, {'heat'}, numbers, {'iso_grade', 'state'}, BASED];
    case 'route'
        id = [ID, {'no', 'op', 'machine', 'why', 'gate', 'spec', 'origin', 'state'}, BASED];
        numbers = {'no'};
    case 'dfm'
        id = [ID, {'group', 'check', 'value', 'limit', 'unit', 'formula', 'state', 'evidence', 'action'}, BASED];
        numbers = {'value', 'limit'};
    case 'inspection'
        id = [ID, {'no', 'group', 'check', 'symbol', 'lo', 'hi', 'unit', 'method', 'sample', 'after_op', ...
            'spec', 'state', 'reason'}, BASED];
        numbers = {'no', 'lo', 'hi'};
    case 'cost'
        id = [ID, {'op', 'machine', 'item', 'amount', 'unit', 'price', 'cost', 'currency', 'main_min', ...
            'aux_min', 'setup_min', 'lo_min', 'hi_min', 'state'}, BASED];
        numbers = {'amount', 'price', 'cost', 'main_min', 'aux_min', 'setup_min', 'lo_min', 'hi_min'};
    case 'missing'
        id = [ID, {'item', 'unit'}];
        numbers = {};
    case 'sources'
        id = [ID, {'group'}, BASED];
        numbers = {};
    otherwise
        error('gbd:prod:columns', 'Unknown table of the production plan: %s.', char(name));
end
type = repmat({'text'}, size(id));
type(ismember(id, numbers)) = {'number'};
type(strcmp(id, 'state')) = {'state'};
W = struct('id', id, 'label_tr', texts('production_col_', id, 'tr'), ...
    'label_en', texts('production_col_', id, 'en'), 'type', type);
end

function t = texts(prefix, id, lang)
t = cellfun(@(x) gbd.ui.str([prefix x], lang), id, 'UniformOutput', false);
end
