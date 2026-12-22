function [v, src_tr, src_en] = size(id)
%SIZE A size of the oil system that no calculation gives (data/cad/oil.csv).
%   v = gbd.cad.oil.size(id)                     the value of the row id
%   [v, src_tr, src_en] = gbd.cad.oil.size(id)   and its source in Turkish and in English
%   T = gbd.cad.oil.size()                       the whole table
%
%   Columns: id, value, unit ('mm', 'm/s', 'MPa', 'deg', '–' for a plain number, 'd' and 'mn'
%   for a multiple of a diameter and of a module), source_tr, source_en, source_url and
%   read_date (both empty for an assumption that rests on no document).
%   Error gbd:cad:oil:size for an unknown id.

persistent T map
if isempty(map)
    T = gbd.lib.readLibrary(fullfile(fileparts(fileparts(fileparts(fileparts(mfilename('fullpath'))))), ...
        'data', 'cad', 'oil.csv'), {'value'});
    map = containers.Map(cellstr(T.id), 1:height(T));
end
if nargin == 0
    v = T;
    return
end
if ~isKey(map, char(id))
    error('gbd:cad:oil:size', 'Unknown size of the oil system: %s.', char(id));
end
k = map(char(id));
v = T.value(k);
src_tr = char(T.source_tr(k));
src_en = char(T.source_en(k));
end
