function t = fieldName(type, field)
%FIELDNAME The name of a size of an item, {tr, en}.
key = ['cadedit_f_' type '_' field];
t = {gbd.ui.str(key, 'tr'), gbd.ui.str(key, 'en')};
end
