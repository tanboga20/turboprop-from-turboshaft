function t = itemName(I)
%ITEMNAME The name of an item in the list and in the messages.
%   t = gbd.cad.edit.itemName(I) is {tr, en}, its kind with its number: 'Kademe 3' /
%   'Step 3'. The number is that of its id, so the name stays the same while the list
%   changes.

t = gbd.calc.shared.say('cadedit_name', ...
    {gbd.ui.str(['cadedit_type_' I.type], 'tr'), gbd.ui.str(['cadedit_type_' I.type], 'en')}, ...
    regexp(I.id, '\d+$', 'match', 'once'));
end
