function in = exampleInputs()
%EXAMPLEINPUTS The inputs of the sizing functions for the example study_t700.
%   in = exampleInputs() is rgb_inputs(), whose values of the engine, the propeller, the
%   aircraft and the layout are NaN, with those of the example written in. The numbers stand
%   here and are not read from the library, so that a test which compares both notices a
%   change of either. SizingFunctionsTest compares them with the engine of legacy/ while that
%   folder is there.
%
%   Shared helper of the tests (not a test itself).

in = rgb_inputs();
in.P = 895e3;                               % W
in.n_PT = 22000;                            % rpm
in.n_prop = 1700;                           % rpm
in.i_target = in.n_PT / in.n_prop;
in.T_PT = in.P / (in.n_PT * 2 * pi / 60);
in.T_prop = in.P / (in.n_prop * 2 * pi / 60);
in.K_over = 1.375;
in.overspeed = 1.10;
in.mission = [1/30 1.0; 28/30 0.5; 1/30 0.3];
in.L10_req = 12000;                         % h
in.m_prop = 76.4;                           % kg
in.Ip_prop = 15;                            % kg m^2
in.thrust = 20e3;                           % N
in.M_gyro = in.Ip_prop * (in.n_prop * 2 * pi / 60) * hypot(2.5, 1.0);
in.n_cont_max = 1.01;
in.shaft_d0_prop = 60;                      % mm
in.span1_extra = 50;                        % mm
in.prop_span = 300;                         % mm
in.prop_overhang = 250;                     % mm
in.M_1P = 2000;                             % N m
in.thrust_spectrum = [1/30 18e3; 28/30 3e3; 1/30 2e3];
in.m_accessory = 6;                         % kg
in.m_max = 100;                             % kg
end
