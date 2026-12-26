function [v, src_tr, src_en] = rule(id)
%RULE A number of the part plans that the design does not give (data/cad/geometry.csv).
%   v = gbd.cad.rule(id)                     the value of the row id
%   [v, src_tr, src_en] = gbd.cad.rule(id)   and its source in Turkish and in English
%   T = gbd.cad.rule()                       the whole table
%
%   Columns of the table: id, value, unit ('mm', 's', '–' for a plain number, else the
%   dimension the value is a multiple of: mn the normal module, b the face width, d a
%   bore, D an outer diameter, do the outer and dpin the pin diameter, Lg the length of
%   the housing), source_tr, source_en, source_url and read_date (both empty for an
%   assumption that rests on no document). A source is a document with its subject, or
%   'uygulamanın varsayımı: ...' / 'app assumption: ...' with the reason.
%   Error gbd:cad:rule for an unknown id.

persistent T map value
if nargin == 1 && nargout < 2 && ischar(id) && isfield(value, id)
    v = value.(id);                         % a plan asks for hundreds of them
    return
end
if isempty(map)
    T = gbd.lib.readLibrary(fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), ...
        'data', 'cad', 'geometry.csv'), {'value'});
    % the limits among the rules stand with the others, in data/audit/criteria.csv
    T.value(T.id == "liner_hold") = gbd.audit.limit('liner_hold', 'W');
    T.value(T.id == "ring_pin_margin") = gbd.audit.limit('ring_pins', 'L');
    T.value(T.id == "casting_factor") = gbd.audit.limit('casting', 'L');
    map = containers.Map(cellstr(T.id), 1:height(T));
    value = cell2struct(num2cell(T.value), cellstr(T.id));
end
if nargin == 0
    v = T;
    return
end
if ~isKey(map, char(id))
    error('gbd:cad:rule', 'Unknown rule of the part plans: %s.', char(id));
end
k = map(char(id));
v = T.value(k);
src_tr = char(T.source_tr(k));
src_en = char(T.source_en(k));
end
