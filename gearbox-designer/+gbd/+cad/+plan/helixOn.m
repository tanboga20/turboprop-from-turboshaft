function P = helixOn(P, helix, carriers)
%HELIXON The helix correction of the gears whose shafts the housing tilts, as made parts.
%   P = gbd.cad.plan.helixOn(P, helix, carriers): P a plan of gbd.cad.plan.finish, helix the struct array a, b, um, crown of
%   res.detail.helix (gbd.calc.housingfea.sizeHousing), carriers that of res.detail.carriers
%   (gbd.calc.carrierfea.sizeCarriers); [] while they are not known.
%
%   Under load the housing tilts the shafts of a mesh against each other, and the load would gather at
%   one end of the teeth. One of the two gears is therefore ground with a slope over its face width: metal
%   goes off at the end where the shafts come closer. It is the gear that has no other mesh: the
%   pinion, or with idlers the gear of the first stage and the pinion of the second. Both idlers are
%   the same part, so they share the mean of their two sides.
%   Such a part gets gear.helix and the parameter helix_correction, both in mm: positive where the
%   metal goes off at the engine end, negative at the propeller end. Drawing, route and inspection
%   plan take it from there. The body in CATIA has straight teeth: a few µm cannot be seen on it.
%   The torque twists the carrier and tilts the planets on their pins. A planet runs with the sun and with the ring, one on each
%   flank, and both feel the same tilt. Its two flanks are therefore ground alike (gear.helix_both is true): the
%   tooth gets thinner towards one end.
%   What the slope leaves changes with the moment of the propeller. A crown makes both ends of the teeth lower for it:
%   gear.crown and the parameter lead_crown, both in mm.
%   P.layout.helix is a struct array with part and um.

P.layout.helix = struct('part', {}, 'um', {});
ids = {P.parts.id};
for c = reshape(carriers, 1, [])
    tag = '';
    if numel(carriers) > 1
        tag = sprintf('%d', c.stage);
    end
    k = find(strcmp(ids, ['planet' tag]));
    if isscalar(k) && isfinite(c.corr_um) && c.corr_um ~= 0
        P = marked(P, k, -c.corr_um, 'calc:gbd.calc.carrierfea.sizeCarriers');   % c.corr_um counts from the propeller
        P.parts(k).gear.helix_both = true;
    end
end
if isempty(helix)
    return
end
names = arrayfun(@(h) partOf(h), helix, 'UniformOutput', false);
for id = unique(names, 'stable')
    k = find(strcmp(ids, id{1}));
    um = round(mean([helix(strcmp(names, id{1})).um]));
    if ~isscalar(k)
        continue
    end
    if um ~= 0
        P = marked(P, k, um, 'calc:gbd.calc.housingfea.sizeHousing');
    end
    if isfield(helix, 'crown') && any([helix(strcmp(names, id{1})).crown] > 0)
        P.parts(k).gear.crown = max([helix(strcmp(names, id{1})).crown]) / 1000;
        P.parts(k).params(end + 1) = struct('name', 'lead_crown', 'value', P.parts(k).gear.crown, 'unit', 'mm', ...
            'source', 'calc:gbd.calc.housingfea.sizeHousing');
    end
end
end

function P = marked(P, k, um, source)
P.parts(k).gear.helix = um / 1000;
P.parts(k).params(end + 1) = struct('name', 'helix_correction', 'value', um / 1000, 'unit', 'mm', 'source', source);
P.layout.helix(end + 1) = struct('part', P.parts(k).id, 'um', um);
end

function id = partOf(h)
id = 'pinion';
if startsWith(h.b, 'idler')
    id = 'idler_gear';
elseif startsWith(h.a, 'idler')
    id = 'idler_pinion';
end
end
