function [C, k] = classes(by, values)
%CLASSES The classes the lists of the libraries are sorted by, and the class of every entry.
%   C = gbd.lib.classes(by) are the classes of one property, in the order the lists show them
%   (data/library_classes.csv): by is 'power', 'blades', 'material' (blade material), 'turbine'
%   or 'real' (what is published of the real gearbox). C is a table with the columns class, from,
%   to, tr and en.
%   [C, k] = gbd.lib.classes(by, values) gives the row of C each value belongs to. A number
%   belongs to the class with from < value <= to, a text to the class of its name. A value that
%   is not given belongs to the class 'unknown'.
%   Error gbd:lib:unknown for a property without classes, or a text that is no class of it.

file = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'data', 'library_classes.csv');
C = gbd.lib.readLibrary(file, {'from', 'to'});
C = C(C.by == string(by), 2:end);
if isempty(C)
    error('gbd:lib:unknown', 'No classes by %s.', by);
end
if nargin < 2
    return
end
k = zeros(numel(values), 1);
for j = 1:numel(values)
    if isnumeric(values)
        at = find(values(j) > C.from & values(j) <= C.to, 1);
        given = ~isnan(values(j));
    else
        at = find(C.class == string(values(j)), 1);
        given = ~ismissing(string(values(j))) && strlength(string(values(j))) > 0;
    end
    if ~given
        at = find(C.class == "unknown", 1);
    end
    if isempty(at)
        error('gbd:lib:unknown', 'No class %s for %s.', by, string(values(j)));
    end
    k(j) = at;
end
end
