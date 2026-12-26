function x = carrierTilt(res, id)
%CARRIERTILT Whether the planet pins stand straight enough in a carrier of the grade id.
%   x = gbd.mat.carrierTilt(res, id) for a gbd.run result with a design is a struct array, one element per
%   planetary stage: stage its name {tr, en}, tilt_um how far the pin leans over the face width [µm], q
%   what that does to the teeth, most the largest q the teeth stand, ok.
%
%   tilt = 1.7 windUp b (gbd.calc.carrierfea.windUp; 1.7 as in gbd.arch.stage.rollerCase). Along the
%   line of action, at the load the teeth are rated with, f = tilt cos(alpha_n) K_A K_v and
%   q = f c_gb/(2 w), w = F_t K_A K_g K_v/b (gbd.calc.carrierfea.compute, ISO 6336-1 Method C).
%   The tilt comes with every load in the same sense, so the teeth are ground with a correction p,
%   in the same unit as q. Two things have to hold with it, K being the K_Hb the teeth were
%   sized with:
%     at the full load what is left is within the rating:       1 + (q - p) <= K
%     at the part load l the correction is too large by p - l q, and the load at the
%     end of the tooth is l sqrt(4 (p - l q)/l), at most p/sqrt(q) at l = p/(2 q):   p/sqrt(q) <= K
%   Both together: sqrt(q) <= (K + sqrt(K^2 + 4 (K - 1)))/2. This is the closed form of what the
%   page of the planet carrier solves with finite elements. The posts fill the room between the planets
%   already, and most of the tilt is theirs, so thicker plates would not help much. The closed form
%   takes the plates as rigid.

m = [];
G = gbd.mat.data('grades');
if ~any(G.family(G.id == string(id)) == "steel")
    m = gbd.mat.physics(id);
end
x = struct('stage', {}, 'tilt_um', {}, 'q', {}, 'most', {}, 'ok', {});
for s = gbd.calc.carrierfea.designSets(res)
    v = s.values;
    F_t = 1000 * v.T_Nm / (v.Np * v.m_mm * (v.zs + v.zp));
    c = struct('N', v.Np, 'zs', v.zs, 'zp', v.zp, 'm', v.m_mm, 'b', v.b_mm, 'd_pin', v.dpin_mm, 'F', 2 * F_t * v.Kgam);
    if ~isempty(m)
        [c.E, c.nu] = deal(m.E, m.nu);
    end
    tilt = 1.7 * gbd.calc.carrierfea.windUp(c) * v.b_mm * 1000;
    w = F_t * v.KA * v.Kgam / v.b_mm;
    pairs = {gear_geometry(min(v.zs, v.zp), max(v.zs, v.zp), v.m_mm, 0, v.b_mm, false, v.alphan_deg), ...
        gear_geometry(v.zp, v.zs + 2 * v.zp, v.m_mm, 0, v.b_mm, true, v.alphan_deg)};
    q = 0;
    for g = [pairs{:}]
        q = max(q, tilt * cosd(v.alphan_deg) * v.KA * gbd.calc.shared.meshStiffness(g, w).c_gb / (2 * w));
    end
    most = ((v.KHb + sqrt(v.KHb^2 + 4 * (v.KHb - 1))) / 2)^2;
    x(end + 1) = struct('stage', {strtok({s.label_tr, s.label_en}, ':')}, 'tilt_um', tilt, 'q', q, 'most', most, ...
        'ok', q <= most); %#ok<AGROW>
end
end
