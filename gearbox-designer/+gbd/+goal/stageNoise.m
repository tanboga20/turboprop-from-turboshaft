function q = stageNoise(in, st, G, op)
%STAGENOISE What every variant of many stages adds to the noise index of its design.
%   q = gbd.goal.stageNoise(in, st, G, op)
%
%   st are the stage sets of gbd.goal.grid, G its result for them and op the torques of
%   gbd.calc.noise.point. q has the size of G.ok, Inf for a variant that is not ok. The index of
%   a design is 10 lg(q_1 + q_2) dB with the q of its stages, exactly that of
%   gbd.calc.noise.index: the index adds the sound powers of the meshes, and what a mesh gives
%   follows from its own stage. So the least q of each stage bounds the index of a tooth set.
%   A stage whose index cannot be calculated (a contact ratio below 1 or above 3) is Inf too:
%   a design with it is not measured and so never the quietest.
%
%   A stage of spur gears with 100 N/mm or more on its teeth in cruise is calculated once for
%   all its modules and widths: its tooth stiffness and its contact ratio follow from the teeth
%   alone, the swing of the tooth force then goes with the force, 1/m_n, and the sound power
%   with its power 0.98 (gbd.calc.noise.index, 9.8 lg F).

q = Inf(size(G.ok));
helical = strcmp(st.kind, 'parallel') && st.beta ~= 0;
for r = reshape(find(any(G.ok, 2)), 1, [])
    known = NaN;                            % q m_n^0.98 of a spur stage
    for j = find(G.ok(r, :))
        M = meshesOf(in, st, r, G.mn(j), G.b(r, j), op.mc);
        w = arrayfun(@(m) 2000 * m.T1 / (m.g.d1 * m.g.b), M) * min(1, op.cruise / op.mc);
        alike = ~helical && all(w >= 100);
        if alike && ~isnan(known)
            q(r, j) = known * G.mn(j)^-0.98;
            continue
        end
        x = 10^(gbd.calc.noise.index(M, op.cruise / op.mc) / 10);
        if isnan(x)
            x = Inf;
        end
        q(r, j) = x;
        if alike
            known = x * G.mn(j)^0.98;
        end
    end
end
end

function M = meshesOf(in, st, r, mn, b, mc)
% The meshes of one stage as gbd.calc.noise.meshes gives them for a design with it.
if strcmp(st.kind, 'parallel')
    M = mesh(gear_geometry(st.z1(r), st.z2(r), mn, st.beta, b, false, in.alpha_n), mc * st.T(r), st.n(r), st.paths, 0);
    return
end
[zs, zp, zr, N] = deal(st.zs(r), st.zp(r), st.zr(r), st.N(r));
n_s = st.n(r) - st.n(r) / (1 + zr / zs);    % against the carrier
n_p = n_s * zs / zp;
T_p = mc * st.T(r) / N * zp / zs;
if zs <= zp                                 % gear 1 is the smaller one
    M = mesh(gear_geometry(zs, zp, mn, 0, b, false, in.alpha_n), mc * st.T(r) / N, n_s, N, zs);
else
    M = mesh(gear_geometry(zp, zs, mn, 0, b, false, in.alpha_n), T_p, n_p, N, zs);
end
M(2) = mesh(gear_geometry(zp, zr, mn, 0, b, true, in.alpha_n), T_p, n_p, N, zr);
end

function m = mesh(g, T1, n1, count, z_c)
m = struct('g', g, 'T1', T1, 'n1', n1, 'count', count, 'z_c', z_c, 'C_a', NaN, 'L', NaN);
end
