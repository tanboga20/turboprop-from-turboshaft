function s = tag(w)
%TAG The subscript of a shaft w of the train (gbd.agb.place): its accessory, 'i1' for an idler,
%   'd' for the drive shaft.

if strcmp(w.name, 'drive')
    s = 'd';
elseif w.acc > 0
    s = sprintf('%d', w.acc);
else
    s = ['i' extractAfter(w.name, 'idler_')];
end
end
