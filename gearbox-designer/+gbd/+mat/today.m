function id = today(kind)
%TODAY The material a kind of part is made of while nobody chooses another.
%   id = gbd.mat.today(kind): kind of gbd.cad.newPart ('gear', 'shaft', 'housing', ...), id the
%   grade that data/materials/components.csv names for it, '' for a kind without one.

C = gbd.mat.data('components');
id = '';
for k = 1:height(C)
    if any(strtrim(split(C.kind(k), ",")) == string(kind))
        id = char(C.today(k));
        return
    end
end
end
