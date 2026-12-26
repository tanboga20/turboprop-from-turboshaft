function c = generalChoice(field)
%GENERALCHOICE What a general choice of the app is, and why (data/general_choices.csv).
%   c = gbd.lib.generalChoice(field) describes a value the app takes for every engine: a
%   field of the inputs rgb_inputs ('s0_min', a member of f as 'f.KA') or a measure
%   of the rough mass model ('rgb_mass.pinion', 'rgb_layout.prop_room'). c has the fields
%     field        as asked
%     kind         'rule' (a regulation or a rating standard), 'material', 'criterion',
%                  'search' (search ranges and proportions) or 'mass_model'
%     text_tr/en   what it is and why, in words
%     source_url   the page that gives it; read_date the day it was read
%   Any other field gives an empty c with these fields: an input of the project, or a
%   value of one engine (gbd.lib.engineData), is no general choice.

file = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'data', 'general_choices.csv');
T = gbd.lib.readLibrary(file, {});
T = T(T.field == string(field), {'field', 'kind', 'text_tr', 'text_en', 'source_url', 'read_date'});
c = cell2struct(cellstr(fillmissing(table2array(T), 'constant', "")), T.Properties.VariableNames, 2);
end
