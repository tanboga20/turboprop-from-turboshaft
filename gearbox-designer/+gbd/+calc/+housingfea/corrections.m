function T = corrections(H, A, SH_min, SF_min, crown)
%CORRECTIONS What corrections of the teeth make of the tilt of each mesh.
%   T = gbd.calc.housingfea.corrections(H, A, SH_min, SF_min, crown):
%   Per mesh what a correction of its teeth does (gbd.calc.housingfea.correction): planets,
%   whether it is one of the planets of a carrier, whose teeth have one crown for all of them;
%   worst, the number of the worst mesh of that crown; crown, K with it, the safety factors SH and
%   SF that are left with it (for a mesh of two shafts without it, which a helix correction then
%   makes good) and their score; for the group width and tilt. A crown that is given [µm] is taken for the planets
%   as it is. real, the K the teeth run with: with the crown for the planets, for the mesh of two shafts with what the
%   design gives it: its corrected helix (H.meshes.helix), which is in the tilt already, and its crown
%   (H.meshes.crown), which then stands in place of the best one. allowed, the K that uses up what the rating has over the safety factors asked
%   for, with the pitting safety as 1/sqrt(K) and the root safety as 1/K; without safety factors that of the sizing.
%   slope [mrad], the misalignment over the face width.

T = struct('planets', {}, 'worst', {}, 'crown', {}, 'K', {}, 'SH', {}, 'SF', {}, 'score', {}, 'width', {}, 'tilt', {}, ...
    'real', {}, 'allowed', {}, 'slope', {}, 'bare', {});
M = rmfield(H.meshes, setdiff(fieldnames(H.meshes), {'w', 'c', 'KHb', 'SH', 'SF'}));
for k = 1:numel(M)
    [M(k).f, M(k).over] = deal(A.f_um(k), H.over);
end
planets = ~isfinite([H.meshes.dir]);
allowed = gbd.calc.housingfea.allowedK([M.KHb], [M.SH], [M.SF], SH_min, SF_min);
for k = 1:numel(M)
    group = k;
    if planets(k)
        group = find(planets & strcmp({H.meshes.a}, H.meshes(k).a));
    end
    if planets(k) && ~isempty(A.X) && any(A.on == k)
        group = A.on;                                % in the order of the balance: the sun first
        of = @(C, s, q) gbd.calc.housingfea.planetTilt(A.X, C, s, q);
    else
        of = @(C, s, q) abs([M(group).f]) * s * q; %#ok<INUSD>
    end
    r = gbd.calc.housingfea.correction(M(group), SH_min, SF_min, of);
    if planets(k) && isfinite(crown)
        g = gbd.calc.housingfea.correction(M(group), SH_min, SF_min, of, crown);
        for x = {'crown', 'f', 'K', 'SH', 'SF', 'score'}
            r.(x{1}) = g.(x{1});
        end
    end
    ground = ~planets(k) && isfield(H.meshes, 'crown') && H.meshes(k).crown > 0;
    if ground
        g = gbd.calc.housingfea.correction(M(k), SH_min, SF_min, of, H.meshes(k).crown);
        for x = {'crown', 'f', 'K', 'SH', 'SF', 'score'}
            r.(x{1}) = g.(x{1});
        end
    end
    own = group == k;
    need = r.score;
    if all(isnan(need))
        need = -r.K;
    end
    [~, worst] = min(need);
    if planets(k) || ground
        [SH, SF, score, real] = deal(r.SH(own), r.SF(own), r.score(own), r.K(own));
    else
        [SH, SF, score, real] = deal(r.SH0, r.SF0, min(M(k).SH / SH_min, M(k).SF / SF_min), r.K0);
    end
    T(k) = struct('planets', planets(k), 'worst', group(worst), 'crown', r.crown, 'K', r.K(own), 'SH', SH, ...
        'SF', SF, 'score', score, 'width', r.width, 'tilt', r.tilt, 'real', real, 'allowed', allowed(k), ...
        'slope', abs(A.f_um(k)) / H.meshes(k).width, 'bare', min(r.bare));
end
end
