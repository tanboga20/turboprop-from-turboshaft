function u = unitOf(field)
%UNITOF The unit of a size of an item (gbd.cad.edit.types): 'mm', '°' for the angle a, '–' for
%   the number n.

switch field
    case 'a'
        u = '°';
    case 'n'
        u = '–';
    otherwise
        u = 'mm';
end
end
