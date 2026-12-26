function r = rules()
%RULES The clearances, walls and limits of the accessory gearbox as a struct.
%   r = gbd.agb.rules() has one field per row of data/agb/rules.csv (gbd.agb.data 'rules'),
%   its value in the unit of the row, and the field modules [mm]: those of 1.5, 2, 2.5, 3, 4
%   (ISO 54, series I) between module_min and module_max.

T = gbd.agb.data('rules');
r = cell2struct(num2cell(T.value), cellstr(T.id), 1);
m = [1 1.25 1.5 2 2.5 3 4 5 6 8];
r.modules = m(m >= r.module_min & m <= r.module_max);
end
