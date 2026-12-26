function in = studyInputs()
%STUDYINPUTS The sizing inputs the app gives for the study.
%   in = studyInputs() is exampleInputs with the differences of the app: without the mass
%   limit and the mass of the accessory drives (m_max, m_accessory),
%   with the load sharing factor 1.05 instead of 1.00 for three planets
%   (gbd.arch.stage.loadSharing names its source), with the materials of the parts (mat,
%   ring_steel), among them 4340 with a yield strength of 1080 MPa instead of 1100
%   (data/materials/values.csv names its source; no design of the study is sized by it),
%   and with the running conditions of the planet rollers (roller) and the propeller, whose
%   flange the mass of the drawn parts needs: diameter [m], mass [kg] and number of blades
%   (propeller). exampleInputs holds neither. The search for the propeller shaft starts at the
%   diameter gbd.arch.layout.propStart finds, as for every engine, and origin says that the
%   example enters every value of the engine, the propeller, the aircraft and the layout.
%
%   Shared helper of the tests (not a test itself).

in = rmfield(exampleInputs(), {'m_max', 'm_accessory'});
in.Kgam(in.N_list == 3) = 1.05;
in.shaft_sy = 1080;
in.mat = struct('gear', 'P53', 'ring', 'N13', 'pin', 'M50NiL', 'shaft', '4340', 'carrier', '4340', ...
    'housing', 'A357', 'race', '52100');
in.ring_steel = 'nitrided';
in.roller = struct('play_um', 5, 'tilt_mrad', 0.1, 'T_C', 120, 'clean', 'normal');
S = gbd.lib.studyCase();
in.propeller = [S.D_prop_m, S.prop_mass_kg, S.prop_blades];
in.shaft_d0_prop = 50;
for f = {'K_over', 'overspeed', 'n_cont_max', 'mission', 'thrust_spectrum', 'thrust', 'Ip_prop', ...
        'M_1P', 'prop_cg', 'prop_overhang', 'prop_span', 'span1_extra'}
    in.origin.(f{1}) = 'given';
end
end
