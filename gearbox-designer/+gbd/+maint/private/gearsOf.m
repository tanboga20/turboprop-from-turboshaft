function G = gearsOf(P)
%GEARSOF The gears of a design with their names, mesh by mesh.
%   G = gearsOf(P), P = gbd.arch.parts(res), is a struct array with two elements for each
%   mesh, its gear 1 and gear 2:
%     key                 'stage1_pinion', 'stage1_gear', 'stage2_sun', 'stage2_planet' or
%                         'stage2_ring'; a planet comes twice, once for each of its meshes
%     mesh, side          the index of the mesh in P.meshes, and 1 or 2 (gear 1 the smaller)
%     label_tr, label_en  its name with its stage and tooth count
%     count               how many of it the box holds (the planets; two alike idler shafts)

G = struct('key', {}, 'mesh', {}, 'side', {}, 'label_tr', {}, 'label_en', {}, 'count', {});
idlers = any(strcmp({P.shafts.key}, 'idler'));
for k = 1:numel(P.meshes)
    m = P.meshes(k);
    count = [1 1];
    switch m.tag
        case 'sp'
            kind = {'sun', 'planet'};
            s = P.planetary(strcmp({P.planetary.key}, m.entry));
            if s.zs > s.zp
                kind = {'planet', 'sun'};
            end
            count(strcmp(kind, 'planet')) = s.N;
        case 'pr'
            kind = {'planet', 'ring'};
            count(1) = P.planetary(strcmp({P.planetary.key}, m.entry)).N;
        otherwise
            kind = {'pinion', 'gear'};
            if idlers
                % the idler shafts carry the gears of the first stage and the pinions of the second
                count(1 + strcmp(m.key, 'stage1')) = 2;
            end
    end
    z = [m.z1, m.z2];
    for side = 1:2
        label = gbd.calc.shared.say(['maint_part_' kind{side}], erase(m.entry, 'stage'), z(side));
        G(end + 1) = struct('key', [m.entry '_' kind{side}], 'mesh', k, 'side', side, ...
            'label_tr', label{1}, 'label_en', label{2}, 'count', count(side)); %#ok<AGROW>
    end
end
end
