function V = variables()
%VARIABLES The inputs the sensitivity tool can change, one at a time.
%   V = gbd.sens.variables() is a 1xK struct array in the order of the page, with the fields
%     id                  its id, that of the (first) input it changes
%     inputs              the inputs of gbd.params.definitions it changes together (cellstr)
%     label_tr, label_en  a short name (data/strings/sensitivity.csv)
%     unit                the unit of its value, '' for a choice
%     kind                'number': the value is lowered and raised by a percentage;
%                         'choice': every other value of the choice is tried
%     choices             the values of a choice, {} for a number
%   The take-off power and the maximum continuous power move together, by the same share, as
%   two ratings of one engine. An input the definitions do not have is left out.

rows = {
    'P_TO_kW',        {'P_TO_kW', 'P_MC_kW'}
    'n_prop_rpm',     {'n_prop_rpm'}
    'K_transient',    {'K_transient'}
    'SH_min',         {'SH_min'}
    'SF_min',         {'SF_min'}
    'L10_req_h',      {'L10_req_h'}
    'prop_mass_kg',   {'prop_mass_kg'}
    'thrust_N',       {'thrust_N'}
    'M_tip_max',      {'M_tip_max'}
    'gear_steel',     {'gear_steel'}
    'planet_bearing', {'planet_bearing'}
    };
defs = gbd.params.definitions();
V = struct('id', {}, 'inputs', {}, 'label_tr', {}, 'label_en', {}, 'unit', {}, 'kind', {}, 'choices', {});
for k = 1:size(rows, 1)
    [id, inputs] = rows{k, :};
    if ~all(ismember(inputs, {defs.id}))
        continue
    end
    d = defs(strcmp({defs.id}, id));
    V(end + 1) = struct('id', id, 'inputs', {inputs}, ...
        'label_tr', gbd.ui.str(['sensitivity_var_' id], 'tr'), ...
        'label_en', gbd.ui.str(['sensitivity_var_' id], 'en'), ...
        'unit', d.unit, 'kind', d.type, 'choices', {d.choices}); %#ok<AGROW>
end
end
