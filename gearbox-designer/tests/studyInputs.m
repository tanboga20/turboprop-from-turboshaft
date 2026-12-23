function in = studyInputs()
%STUDYINPUTS The legacy-form inputs the app gives for the study.
%   in = studyInputs() is legacy rgb_inputs with the three differences of the app: without the
%   mass limit of the earlier project (m_max), with the load sharing factor 1.05 instead of
%   1.00 for three planets (gbd.arch.stage.loadSharing names its source), and with the running
%   conditions of the planet rollers (roller), which the earlier project does not know.
%
%   Shared helper of the tests (not a test itself).

in = rmfield(rgb_inputs(), 'm_max');
in.Kgam(in.N_list == 3) = 1.05;
in.roller = struct('play_um', 5, 'tilt_mrad', 0.1, 'T_C', 120, 'clean', 'normal');
end
