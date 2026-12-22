function S = dataSchema(name)
%DATASCHEMA The columns of a file of data/production (gbd.prod.data).
%   S = dataSchema(name): [] for a name that is no such file, else a struct with
%     columns    the columns before the four of the source, in their order
%     key        the columns that tell the rows apart
%     numbers    the columns of numbers
%     optional   the columns whose cells may be empty (a price nobody publishes, a value
%                the maker does not give)
%     words      {column, the words it may hold}; several words separated by commas
%     refers     {column, file, column of that file} it must be found in
%   A condition ('when') is always optional: an empty one always holds.

KINDS = {'gear', 'ring', 'shaft', 'pin', 'carrier', 'housing', 'bearing', 'any'};
S = struct('columns', {{}}, 'key', {{'id'}}, 'numbers', {{}}, 'optional', {{'when'}}, 'words', {{}}, ...
    'refers', {{}});
switch name
    case 'operations'
        S.columns = {'op', 'name_tr', 'name_en', 'machine', 'time_model', 'stage'};
        S.key = {'op'};
        S.words = {{'time_model', {'service', 'fixed', 'rough', 'area', 'bore', 'hob', 'shape', ...
            'gear_grind', 'heat'}}, {'stage', {'raw', 'soft', 'heat', 'hard', 'check', 'finish'}}};
        S.refers = {{'machine', 'machines', 'id'}};
    case 'machines'
        S.columns = {'id', 'name_tr', 'name_en'};
    case 'allowances'
        S.columns = {'mfg', 'radial_mm', 'axial_mm', 'bore_mm'};
        S.key = {'mfg'};
        S.numbers = S.columns(2:4);
        S.words = {{'mfg', {'forged', 'bar', 'casting'}}};
    case 'hobs'
        S.columns = {'mn_lo', 'mn_hi', 'D_mm', 'starts'};
        S.key = {'mn_lo'};
        S.numbers = S.columns;
    case 'facts'
        S.columns = {'id', 'limit', 'unit'};
        S.numbers = {'limit'};
    case 'grades'
        S.columns = {'id', 'name', 'aliases', 'wnr', 'uns', 'ams', 'en', 'heat_class', 'C_pct', ...
            'Rm_MPa', 'Rp02_MPa', 'E_MPa', 'rho_kg_mm3', 'case_HV', 'case_HRC_lo', 'case_HRC_hi', ...
            'core_HRC_lo', 'core_HRC_hi', 'Tmax_C', 'condition_tr', 'condition_en', 'note_tr', 'note_en'};
        S.numbers = S.columns(9:19);
        S.optional = S.columns([3:7, 9:23]);
        S.words = {{'heat_class', {'carburize', 'nitride', 'through', 't6', 'none'}}};
    case 'default_grades'
        S.columns = {'kind', 'grade'};
        S.key = {'kind'};
        S.words = {{'kind', KINDS(1:end - 1)}};
        S.refers = {{'grade', 'grades', 'id'}};
    case 'routes'
        S.columns = {'id', 'version', 'kind', 'seq', 'when', 'op', 'action', 'why_tr', 'why_en', ...
            'gate_tr', 'gate_en', 'spec'};
        S.numbers = {'seq'};
        S.optional = {'when', 'gate_tr', 'gate_en', 'spec'};
        S.words = {{'kind', KINDS}, {'action', {'do', 'skip'}}};
        S.refers = {{'op', 'operations', 'op'}};
    case 'route_order'
        S.columns = {'id', 'version', 'rule', 'before', 'after', 'when', 'why_tr', 'why_en'};
        S.words = {{'rule', {'order', 'then', 'ahead', 'first', 'once', 'never'}}};
        S.refers = {{'before', 'operations', 'op'}, {'after', 'operations', 'op'}};
    case 'dfm'
        S.columns = {'id', 'version', 'kinds', 'when', 'quantity', 'op', 'limit', 'limit_model', ...
            'unit', 'formula', 'explain_tr', 'explain_en', 'action_tr', 'action_en'};
        S.numbers = {'limit'};
        S.optional = {'when', 'limit', 'limit_model'};
        S.words = {{'kinds', KINDS}, {'op', {'>=', '<=', '>', '<'}}};
    case 'bearing_chamfers'
        S.columns = {'designation', 'r_min_mm', 'fillet_max_mm'};
        S.key = {'designation'};
        S.numbers = {'r_min_mm', 'fillet_max_mm'};
    case 'inspection'
        S.columns = {'id', 'version', 'when', 'group', 'name_tr', 'name_en', 'tol_model', 'limit', ...
            'unit', 'why_tr', 'why_en', 'method_tr', 'method_en', 'sample_tr', 'sample_en', 'after_op', 'spec'};
        S.numbers = {'limit'};
        S.optional = {'when', 'tol_model', 'limit', 'method_tr', 'method_en', 'after_op', 'spec'};
        S.words = {{'group', {'teeth', 'hardness', 'ndt', 'size', 'gdt', 'surface'}}};
        S.refers = {{'after_op', 'operations', 'op'}};
    case 'rates'
        S.columns = {'item', 'kind', 'name_tr', 'name_en', 'unit', 'price'};
        S.key = {'item'};
        S.numbers = {'price'};
        S.optional = {'price'};
        S.words = {{'kind', {'machine', 'service', 'material', 'purchase'}}, {'unit', {'h', 'kg', 'piece', 'sample'}}};
    case 'cutting'
        S.columns = {'op', 'family', 'pass', 'vc_m_min', 'f_mm', 'ap_mm', 'Qw_mm2_s'};
        S.key = {'op', 'family', 'pass'};
        S.numbers = S.columns(3:7);
        S.optional = S.columns(4:7);
        S.words = {{'family', {'steel', 'aluminium'}}};
        S.refers = {{'op', 'operations', 'op'}};
    case 'times'
        S.columns = {'op', 'setup_min', 'main_min', 'aux_min', 'per'};
        S.key = {'op'};
        S.numbers = S.columns(2:4);
        S.optional = {'main_min'};
        S.words = {{'per', {'piece', 'load'}}};
        S.refers = {{'op', 'operations', 'op'}};
    case 'time_constants'
        S.columns = {'id', 'value', 'unit'};
        S.numbers = {'value'};
    otherwise
        S = [];
end
end
