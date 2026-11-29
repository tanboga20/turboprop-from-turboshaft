function s = parallelSize(z1, z2, T, n, in, tooth)
%PARALLELSIZE Smallest module a parallel (external) stage passes with.
%   s = gbd.arch.stage.parallelSize(z1, z2, T, n, in, tooth)
%
%   z1 and z2 are the tooth counts of the pinion and the gear, T [N·m] and n [rpm] the
%   torque and speed of the pinion, in the legacy-form inputs (gbd.arch.baseInputs) and
%   tooth 'helical' (helix angle 15 deg, rgb_inputs.beta1) or 'spur' (0 deg). The stage
%   is sized by legacy size_stage1 on a copy of in with T_PT = T, n_PT = n and that helix
%   angle: the first module of in.modules at which both gears meet SH_min and SF_min at
%   T and in the static check at K_over T, with the face width ceil(psi1 d1).
%   s is the size_stage1 output (mn, b, g, r, rs); [] when no module passes.
%   Error gbd:arch:tooth for any other tooth.

switch tooth
    case 'helical'
        beta = 15;
    case 'spur'
        beta = 0;
    otherwise
        error('gbd:arch:tooth', 'tooth must be ''helical'' or ''spur''; got ''%s''.', char(tooth));
end
in.T_PT = T;
in.n_PT = n;
in.beta1 = beta;
s = size_stage1(z1, z2, in);
end
