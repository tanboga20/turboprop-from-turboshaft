function [inputs, outputs] = lifeRows(in, life, gears)
%LIFEROWS The rows of a stage entry that tell how long its gears run and at which torque.
%   [inputs, outputs] = lifeRows(in, life, gears) for the life factors life of the stage
%   (gbd.arch.stage.gearLife), whose gears the rows name gears ({'1', '2'}, {'sun',
%   'planet', 'ring'}); nx4 and nx3 cells.
%     with a mission: the steps t_i, τ_i, the life L_h and the factors Z_NT,full, Y_NT,full
%     of the full torque for the whole life as inputs; as outputs, for each gear, its load
%     cycles N_L, the cycles at the full torque that do the damage of the mission on the
%     flank (N_eq,H) and at the root (N_eq,F) and its factors Z_NT and Y_NT
%     without one: the life L_h and the factors Z_NT, Y_NT of every gear as inputs, the
%     load cycles N_L of each gear as outputs

mission = strcmp(life.basis, 'mission');
note = {[' (' gbd.ui.str('srcnote_60', 'tr') ')'], [' (' gbd.ui.str('srcnote_61', 'tr') ')']};
inputs = {
    'L_h',   life.hours,  'h',  'parametre: L10_req_h'
    'Z_NT',  life.Zfull,  '–',  ['varsayım: rgb_inputs.f.ZNT' note{1}]
    'Y_NT',  life.Yfull,  '–',  ['varsayım: rgb_inputs.f.YNT' note{2}]};
if mission
    inputs(2:3, 1) = {'Z_NT,full'; 'Y_NT,full'};
    inputs = [{
        't_i',  in.mission(:, 1).',  '–',  'parametre: mission_t'
        'τ_i',  in.mission(:, 2).',  '–',  'parametre: mission_T'}; inputs];
end
outputs = cell(0, 3);
for k = 1:numel(gears)
    g = gears{k};
    outputs(end + 1, :) = {['N_L,' g], life.n(k), '–'}; %#ok<AGROW>
    if mission
        outputs = [outputs; {
            ['N_eq,H,' g],  life.nH(k),  '–'
            ['N_eq,F,' g],  life.nF(k),  '–'
            ['Z_NT,' g],    life.Z(k),   '–'
            ['Y_NT,' g],    life.Y(k),   '–'}]; %#ok<AGROW>
    end
end
end
