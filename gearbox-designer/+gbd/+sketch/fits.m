function msg = fits(M, type, refs)
%FITS Whether places and pieces are what a type of constraint ties together.
%   msg = gbd.sketch.fits(M, type, refs), refs [id n] rows as gbd.sketch.constrain takes
%   them, is empty when they are (gbd.sketch.refusal). Error gbd:sketch:op for a type that
%   does not exist.

KINDS = struct('coincident', 'pp', 'on', 'pc', 'horizontal', 's', 'vertical', 's', 'parallel', 'ss', ...
    'perpendicular', 'ss', 'tangent', 'cc', 'equal', 'cc', 'concentric', 'rr', 'fixed', 'e');
if ~isfield(KINDS, type)
    error('gbd:sketch:op', 'Unknown constraint: %s.', char(type));
end
kinds = KINDS.(type);
if any(strcmp(type, {'horizontal', 'vertical'})) && size(refs, 1) == 2
    kinds = 'pp';
end
msg = gbd.sketch.refusal();
if size(refs, 1) ~= numel(kinds)
    msg = gbd.sketch.refusal('constraint_count', numel(kinds));
    return
end
round1 = false(1, numel(kinds));
for k = 1:numel(kinds)
    e = M.entities([M.entities.id] == refs(k, 1));
    if isempty(e)
        msg = gbd.sketch.refusal('gone');
        return
    end
    P = gbd.sketch.geom.pieces(e.type, e.geom);
    n = refs(k, 2);
    if kinds(k) == 'p'
        ok = ~strcmp(e.type, 'dim') && ~isempty(gbd.sketch.geom.featureAt(e, n));
        key = 'constraint_place';
    elseif kinds(k) == 'e'
        ok = ~strcmp(e.type, 'dim');
        key = 'constraint_place';
    else
        ok = n >= 1 && n <= size(P, 1);
        key = 'constraint_kind';
        if ok
            round1(k) = P(n, 7) > 0;
            ok = kinds(k) == 'c' || round1(k) == (kinds(k) == 'r');
        end
        if kinds(k) == 's'
            key = 'constraint_lines';
        elseif kinds(k) == 'r'
            key = 'constraint_rounds';
        end
    end
    if ~ok
        msg = gbd.sketch.refusal(key);
        return
    end
end
if (strcmp(type, 'tangent') && ~any(round1)) || (strcmp(type, 'equal') && round1(1) ~= round1(2))
    msg = gbd.sketch.refusal('constraint_kind');
elseif numel(kinds) == 2 && isequal(refs(1, :), refs(2, :)) && ~strcmp(type, 'on')
    msg = gbd.sketch.refusal('constraint_count', 2);
end
end
