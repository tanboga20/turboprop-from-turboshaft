function beta = helixAngle(tooth)
%HELIXANGLE Helix angle of a parallel stage from the first-stage tooth choice.
%   beta = gbd.arch.stage.helixAngle(tooth)
%
%   tooth is the value of the parameter stage1_tooth: 'helical' gives 15 deg, the helix
%   angle of legacy rgb_inputs (beta1), 'spur' gives 0 deg. gbd.arch.m1.toLegacyInputs
%   sets the first stage of M1 with it and gbd.arch.stage.parallelSize sizes a parallel
%   stage with it.
%   Error gbd:arch:tooth for any other tooth.

switch char(tooth)
    case 'helical'
        beta = 15;                          % rgb_inputs.beta1
    case 'spur'
        beta = 0;
    otherwise
        error('gbd:arch:tooth', 'stage1_tooth must be ''helical'' or ''spur''; got ''%s''.', char(tooth));
end
end
