function d = dimRow(view, kind, dir, a, b, before, after, exact, ruleId, source, ids, place, at, lang)
%DIMROW One dimension of a sheet, with the fields gbd.cad.drw.dimsOf describes, not yet placed.
%   source is the text of the field; a radius and a hole are measured from a to b, the others
%   along dir.

k = 1 + strcmp(dir, 'v');
nominal = b(1, k) - a(1, k);
if any(strcmp(kind, {'radius', 'hole'}))
    nominal = norm(b(1, :) - a(1, :)) * (1 + strcmp(kind, 'hole'));
end
d = struct('id', '', 'view', view, 'kind', kind, 'dir', dir, 'a', a, 'b', b, 'nominal', nominal, ...
    'before', before, 'after', after, 'basic', exact, ...
    'text', [before gbd.cad.drw.fmtValue(round(nominal, 2 + exact), lang) after], 'ruleId', ruleId, ...
    'source', source, 'surfaceId', {reshape(ids, 1, [])}, 'place', {place}, 'at', at, 'offset', NaN, ...
    'line', [], 'tips', [], 'ext', [], 'textAt', [], 'turned', false, 'inside', true);
end
