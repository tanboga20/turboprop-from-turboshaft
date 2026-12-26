function J = jointOf(in)
%JOINTOF The joint of the propeller shaft in the inputs of the housing tool.
%   J = gbd.calc.housingfea.jointOf(in) for a type other than 'none': type, T [N m], mu, k [N m/rad] of thin
%   discs (else NaN), n planets, z1 and z2 [mm], and P, the hold of the planets ([] for rigid ones), as
%   gbd.calc.housingfea.respond takes it.

J = struct('type', in.cpl_type, 'T', in.cpl_T_Nm, 'mu', in.cpl_mu, 'k', NaN, 'n', in.cpl_n, 'z1', in.cpl_z1_mm, ...
    'z2', in.cpl_z2_mm, 'P', []);
if strcmp(J.type, 'diaphragm')
    J.k = in.cpl_k;
end
if strcmp(J.type, 'gear')
    J.n = 1;
elseif ~strcmp(in.pl_mount, 'rigid')
    J.P = struct('k', [in.pl_k1, in.pl_k2], 'M', in.pl_M_Nm, 'alpha', 20);
end
end
