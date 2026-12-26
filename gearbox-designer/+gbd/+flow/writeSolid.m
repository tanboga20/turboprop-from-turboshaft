function writeSolid(S, file)
%WRITESOLID The mesh of gbd.flow.solid as commands of ANSYS Mechanical APDL.
%   gbd.flow.writeSolid(S, file). SI units. It defines the element SOLID186, the materials, nodes and
%   blocks; HELD, a group of the nodes on the face of the root; and the parameters R_ROOT (its radius),
%   FIRST (radius of the first section of the blade), TIP_1 to TIP_4 (nodes of the last section: nose,
%   tail, middle of the upper and of the lower side).
f = fopen(file, 'wt');                              % the line ends of Windows
if f < 0
    error('gbd:io:write', 'Cannot write %s.', file);
end
closes = onCleanup(@() fclose(f));
last = find(S.station == numel(S.r) & S.level == 0);
[~, order] = sort(S.loop(last));
last = last(order);
half = S.upper(round(end / 2));
fprintf(f, '! one propeller blade as solid blocks: m, kg, N, Pa; x along the blade, z along the shaft with the air\n');
fprintf(f, 'R_ROOT=%.9g\nFIRST=%.9g\n', S.r(1), S.r(S.first));
fprintf(f, 'TIP_1=%d\nTIP_2=%d\nTIP_3=%d\nTIP_4=%d\n', last([S.nose, 1, half, numel(last) + 2 - half]));
fprintf(f, 'ET,1,SOLID186\n');
for k = 1:height(S.materials)
    m = S.materials(k, :);
    fprintf(f, '! material %d: %s\n', m.number, strrep(m.source, '%', ''));
    v = [m.E_along, m.E_across, m.E_across, repmat(m.G, 1, 3), repmat(m.nu, 1, 3), m.rho];
    names = {'EX', 'EY', 'EZ', 'GXY', 'GYZ', 'GXZ', 'PRXY', 'PRYZ', 'PRXZ', 'DENS'};
    if m.E_along == m.E_across                      % the same in every direction
        names = {'EX', 'PRXY', 'DENS'};
        v = [m.E_along, m.nu, m.rho];
    end
    for q = 1:numel(names)
        fprintf(f, 'MP,%s,%d,%.6g\n', names{q}, m.number, v(q));
    end
end
fprintf(f, 'N,%d,%.9g,%.9g,%.9g\n', [1:size(S.node, 1); S.node']);
fprintf(f, 'TYPE,1\n');
E = S.block;
for a = find(diff([0; S.material]) ~= 0)'           % the blocks of one material stand together
    b = a - 1 + find([diff(S.material(a:end)); 1] ~= 0, 1);
    fprintf(f, 'MAT,%d\n', S.material(a));
    fprintf(f, 'E,%d,%d,%d,%d,%d,%d,%d,%d\nEMORE,%d,%d,%d,%d,%d,%d,%d,%d\nEMORE,%d,%d,%d,%d\n', E(a:b, :)');
end
root = find(S.station == 1);
fprintf(f, 'NSEL,NONE\n');
fprintf(f, 'NSEL,A,NODE,,%d\n', root);
fprintf(f, 'CM,HELD,NODE\nALLSEL\n');
end
