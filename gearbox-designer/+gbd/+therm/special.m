function y = special(x)
%SPECIAL The clearance of a roller bearing that is made to order, outside the classes.
%   class = gbd.therm.special([smallest, largest]) is what stands in the place of the clearance
%   class, for example '105–130 µm': the two limits a maker needs for the order.
%   S = gbd.therm.special(class) reads the two limits [µm] back, [] for a class of the catalogue.
%   The classes end with C5 (ISO 5753-1). gbd.size.running goes beyond it only where C5 does not
%   hold.

if isnumeric(x)
    y = sprintf('%d–%d µm', x);
    return
end
y = [];
k = regexp(char(x), '^(\d+)–(\d+) µm$', 'tokens', 'once');
if ~isempty(k)
    y = str2double(k);
end
end
