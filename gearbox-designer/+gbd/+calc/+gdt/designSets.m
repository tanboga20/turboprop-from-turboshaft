function sets = designSets(res)
%DESIGNSETS The input sets of the tolerance page from the drawings of a design.
%   sets = gbd.calc.gdt.designSets(res) is a struct array with the tolerance frames the
%   drawing rules give the parts of the design (gbd.cad.drw.proposals on the CAD part plan,
%   gbd.calc.shared.designPlan), part by part. Alike surfaces of a part with the same frame
%   and size share a set, which then names their numbers, or none where it stands for all of
%   them. Each set has the fields
%     label_tr, label_en   the part, the surface and the characteristic
%     values               the inputs of gbd.calc.gdt.spec: the frame (characteristic, value,
%                          zone, material condition, datums), the kind of feature and, where the
%                          rules give the surface a fit, its limits of size by ISO 286. What is
%                          measured on the part ([]: size, offsets, deviation) no design can
%                          hold: the page asks for it
%     entry                empty: the trace holds no tolerance, so the source of a value is
%                          the set
%   An empty result or a run without a design gives a 0x0 array with these fields. The sets
%   of the last design are kept.

persistent key kept
sets = struct('label_tr', {}, 'label_en', {}, 'values', {}, 'entry', {});
Q = gbd.calc.shared.designPlan(res);
if isempty(Q)
    return
end
k = {res.arch, res.R.best, res.R.in, Q.layout.mount, Q.layout.coupling, Q.layout.cast};    % what the plan chose itself
if ~isempty(key) && isequaln(key, k)
    sets = kept;
    return
end
R = gbd.cad.drw.rules();
for part = Q.parts(strcmp({Q.parts.make_buy}, 'make'))
    part = gbd.cad.drw.seatBearings(part, Q, res); %#ok<FXSET>
    T = gbd.cad.drw.proposals(part, R);
    group = struct('v', {}, 'type', {}, 'surfaces', {});
    for f = reshape(T.frames, 1, [])
        s = part.surfaces(strcmp({part.surfaces.id}, f.surfaceId));
        datums = [strrep(reshape(f.datumRefs, 1, []), '-', '_'), {'none', 'none', 'none'}];
        [kind, sizes] = featureOf(part, s, T.fits);
        v = struct('gdt_characteristic', f.characteristic, 'gdt_t_mm', f.value_mm, 'gdt_zone', f.zone, ...
            'gdt_modifier', f.modifier, 'gdt_datum1', datums{1}, 'gdt_datum2', datums{2}, 'gdt_datum3', datums{3}, ...
            'gdt_feature', kind, 'gdt_dmin_mm', sizes(1:end / 2), 'gdt_dmax_mm', sizes(end / 2 + 1:end), ...
            'gdt_d_mm', [], 'gdt_dx_mm', [], 'gdt_dy_mm', [], 'gdt_dev_mm', []);
        same = find(strcmp({group.type}, s.type) & cellfun(@(w) isequal(w, v), {group.v}), 1);
        if isempty(same)
            group(end + 1) = struct('v', v, 'type', s.type, 'surfaces', {{s}}); %#ok<AGROW>
        else
            group(same).surfaces{end + 1} = s;
        end
    end
    for g = group
        label = gbd.calc.shared.say('gdt_set_label', {part.name_tr, part.name_en}, nameOf(part, g, group), ...
            gbd.calc.shared.say(['choice_gdt_characteristic_' g.v.gdt_characteristic]));
        sets(end + 1) = struct('label_tr', label{1}, 'label_en', label{2}, 'values', g.v, 'entry', struct()); %#ok<AGROW>
    end
end
[key, kept] = deal(k, sets);
end

function name = nameOf(part, g, group)
% The surfaces of a group in words, {tr, en}: one by its own name, several by their type,
% with their numbers where others of the type have this characteristic with other values.
if isscalar(g.surfaces)
    name = gbd.cad.drw.surfaceName(part, g.surfaces{1});
    return
end
name = gbd.calc.shared.say(['drwtol_surface_' g.type]);
alike = strcmp({group.type}, g.type) & arrayfun(@(q) strcmp(q.v.gdt_characteristic, g.v.gdt_characteristic), group);
numbers = cellfun(@(s) regexp(s.id, '(?<=_)\d+$', 'match', 'once'), g.surfaces, 'UniformOutput', false);
if nnz(alike) > 1 && ~any(cellfun(@isempty, numbers))
    name = strcat(name, {' '}, strjoin(numbers, ', '));
end
end

function [kind, sizes] = featureOf(part, s, fits)
% 'hole', 'shaft' or 'surface' for a surface of a part, and its limits of size [mm] as
% [least, largest], [] where the rules give it no fit.
kind = 'surface';
sizes = [];
inside = strcmp(s.type, 'seat') && strcmp(part.kind, 'carrier') || strcmp(s.type, 'raceway') && ~strcmp(part.kind, 'pin');
if inside || any(strcmp(s.type, {'bearing_seat_housing', 'ring_gap', 'liner_bore', 'ring_seat', 'gear_bore', 'pin_bore', ...
        'bolt_hole', 'dowel_hole'}))
    kind = 'hole';
elseif any(strcmp(s.type, {'bearing_seat_shaft', 'seat', 'raceway', 'pin_seat', 'outer_seat', 'liner_outer'}))
    kind = 'shaft';
end
fit = fits(strcmp({fits.surfaceId}, s.id));
if strcmp(kind, 'surface') || isempty(fit)
    return
end
try
    [upper, lower] = gbd.std.iso286.limits(fit(1).d, fit(1).class);
catch err
    if ~startsWith(err.identifier, 'gbd:iso286:')
        rethrow(err);
    end
    return                              % a size or class the standard does not define
end
sizes = fit(1).d + [lower, upper] / 1000;
end
