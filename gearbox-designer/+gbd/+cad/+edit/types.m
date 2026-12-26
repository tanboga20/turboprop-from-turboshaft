function T = types(body)
%TYPES The kinds of items an editable part is made of.
%   T = gbd.cad.edit.types('shaft')   those of a shaft, a planet pin or a gear shaft
%   T = gbd.cad.edit.types('disc')    those of the blank of a disc gear
%
%   One element per kind:
%     type     'step', 'groove', ...
%     fields   the sizes it has, names of the numeric fields of an item. Every item has
%                d      diameter: of the step, of the bottom of a groove or a relief, of a
%                       hole, of the pilot of a centre hole
%                d2     second diameter: the cone of a centre hole, the pitch circle of the
%                       lightening holes
%                L, z   length along the axis; distance from the start of its step to its
%                       start (of a cross hole: to its axis)
%                c, r   chamfer (c x 45°), fillet radius
%                n      number of holes, of walls a cross hole goes through or of teeth
%                a      angle about the axis [deg], anticlockwise from +X
%                b, t   width of a keyway; depth of a keyway or a centre hole, thickness of
%                       a rim or a web
%                m, p   module of a spline, pitch of a thread
%              in mm, NaN where the kind has no such size
%     forms    the texts its field form may hold, {} for none (keyway 'A' round, 'B'
%              square ends)
%     host     the kinds it can sit on (its field on), {} for a kind that stands alone
%     sided    whether it sits at an end of its host or of the part: side 'start' or 'end'
%     locked   whether the design sets it (the teeth), so that it cannot be edited
%     single   whether a part has at most one
%   Error gbd:cad:editBody for another body.

switch body
    case 'shaft'
        rows = {
            'step',        {'d', 'L'},                {},         {},       false, false, false
            'teeth',       {'d', 'L'},                {},         {},       false, true,  true
            'bore',        {'d'},                     {},         {},       false, false, true
            'chamfer',     {'c'},                     {},         {'step'}, true,  false, false
            'fillet',      {'r'},                     {},         {'step'}, true,  false, false
            'groove',      {'z', 'd', 'L'},           {},         {'step'}, false, false, false
            'relief',      {'p', 'd', 'L', 'r'},      {},         {'step'}, true,  false, false
            'keyway',      {'z', 'L', 'b', 't', 'a'}, {'A', 'B'}, {'step'}, false, false, false
            'cross_hole',  {'z', 'd', 'n', 'a'},      {},         {'step'}, false, false, false
            'centre_hole', {'d', 'd2', 't'},          {},         {},       true,  false, false
            'spline',      {'z', 'L', 'm', 'n'},      {},         {'step'}, false, false, false};
    case 'disc'
        rows = {
            'gear',        {'d', 'L'},                {},         {},       false, true,  true
            'bore',        {'d'},                     {},         {},       false, false, true
            'hub',         {'d', 'L'},                {},         {},       false, false, true
            'rim',         {'t'},                     {},         {},       false, false, true
            'web',         {'t'},                     {},         {},       false, false, true
            'holes',       {'n', 'd', 'd2', 'a'},     {},         {},       false, false, true
            'keyway',      {'b', 't', 'a'},           {},         {'bore'}, false, false, false
            'chamfer',     {'c'},                     {},         {'bore'}, true,  false, false};
    otherwise
        error('gbd:cad:editBody', 'Unknown body of an editable part: %s.', char(body));
end
T = cell2struct(rows, {'type', 'fields', 'forms', 'host', 'sided', 'locked', 'single'}, 2).';
end
