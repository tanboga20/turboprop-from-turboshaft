function m = assemble(rotors, links)
%ASSEMBLE The torsional model of a drive train: inertia and stiffness matrices, speed ratios.
%   m = gbd.calc.torsion.assemble(rotors, links) builds the model from two tables. Rotors
%   are numbered by their rows, the first the turbine and the last the propeller; each
%   angle is positive in the rotor's own running direction.
%     rotors   name, J_kgm2 [kg·m²]
%     links    name, kind, i, j, carrier, k, rb_i_mm, rb_j_mm: the elastic elements
%              between the rotors i and j, with the stretch δ of each kind
%       shaft      θ_i - θ_j                                  k [N·m/rad]
%       external   r_bi θ_i - r_bj θ_j                        k [N/m]
%       sun        r_bi θ_i - (r_bi + r_bj) θ_c - r_bj θ_j    sun i, planets j, carrier c
%       ring       r_bi θ_i - (r_bj - r_bi) θ_c               planets i, carrier c; the ring
%                  does not turn, so j is 0 and r_bj its base radius
%              Every stretch is positive while the turbine drives.
%              A mesh is a spring along the line of action, k that of all its parallel
%              meshes together; planets that move alike are one rotor.
%   m has the fields
%     M, K      inertia and stiffness matrices, K = A' diag(k) A
%     A, k      the stretch of every link, δ = A q, and its stiffness
%     arm       lever that turns the force of a link into the torque reported for it: 1
%               for a shaft, the base radius of gear j [m] for an external mesh, of the
%               sun and of the ring for the planetary meshes
%     motions   the number of motions without any stretch: 1 for a drive train that turns
%     ratio     speed of every rotor over that of the first (NaN unless motions is 1)
%   The method is that of the earlier project (turboprop-from-turboshaft,
%   calc/torsion/torsion_model.m), for any chain.

n = height(rotors);
e = height(links);
A = zeros(e, n);
arm = ones(e, 1);
for q = 1:e
    [i, j, c] = deal(links.i(q), links.j(q), links.carrier(q));
    ri = links.rb_i_mm(q) / 1000;
    rj = links.rb_j_mm(q) / 1000;
    switch char(links.kind{q})
        case 'shaft'
            A(q, [i j]) = [1 -1];
        case 'external'
            A(q, [i j]) = [ri -rj];
            arm(q) = rj;
        case 'sun'
            A(q, [i c j]) = [ri, -(ri + rj), -rj];
            arm(q) = ri;
        case 'ring'
            A(q, [i c]) = [ri, -(rj - ri)];
            arm(q) = rj;
        otherwise
            error('gbd:calc:torsion', 'No link is of the kind %s.', char(links.kind{q}));
    end
end
k = links.k(:);
free = null(A ./ max(abs(A), [], 2));
ratio = NaN(n, 1);
if size(free, 2) == 1
    ratio = free / free(1);
end
m = struct('M', diag(rotors.J_kgm2(:)), 'K', A' * (k .* A), 'A', A, 'k', k, 'arm', arm, ...
    'motions', size(free, 2), 'ratio', ratio);
end
