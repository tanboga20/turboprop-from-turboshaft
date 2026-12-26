function [v, src_tr, src_en] = rule(id)
%RULE A limit of the part editor (data/cad/edit_rules.csv).
%   v = gbd.cad.edit.rule(id)                     the value of the row id
%   [v, src_tr, src_en] = gbd.cad.edit.rule(id)   and its source in Turkish and in English
%   T = gbd.cad.edit.rule()                       the whole table
%
%   The columns are those of gbd.cad.rule: id, value, unit ('mm', or the dimension the value
%   is a multiple of: d a diameter, b the face width, h the tooth height, d_hole the diameter
%   of a hole), source_tr, source_en, source_url and read_date, both empty for an assumption
%   that rests on no document.
%   Error gbd:cad:rule for an unknown id.

T = gbd.lib.readLibrary(fullfile(fileparts(fileparts(fileparts(fileparts(mfilename('fullpath'))))), ...
    'data', 'cad', 'edit_rules.csv'), {'value'});
if nargin == 0
    v = T;
    return
end
k = find(T.id == string(id));
if ~isscalar(k)
    error('gbd:cad:rule', 'Unknown rule of the part editor: %s.', char(id));
end
v = T.value(k);
src_tr = char(T.source_tr(k));
src_en = char(T.source_en(k));
end
