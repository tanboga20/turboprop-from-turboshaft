function G = gearSteels()
%GEARSTEELS The gear steel grades of the input gear_steel, case-carburised steel of ISO 6336-5.
%   G = gbd.arch.gearSteels() is a 1x2 struct array, one element per choice of
%   gear_steel, with the fields
%     id      the choice: 'carb_1500' or 'carb_1300'
%     sHlim   the contact fatigue limit sigma_Hlim [MPa]
%     sFlim   the bending fatigue limit sigma_Flim [MPa]
%     grade   the quality grade of ISO 6336-5:2016 for case-carburised steel: 'MQ' or 'ML'
%   carb_1500 is grade MQ, 1500 and 500 MPa (the values of legacy rgb_inputs, a core
%   hardness of at least 30 HRC), carb_1300 grade ML, 1300 and 312 MPa. The sun and the
%   planets, and both gears of a parallel stage, take the grade (gbd.arch.baseInputs); the
%   nitrided ring keeps its own limits (rgb_inputs). The trace names the grade in the
%   source of sigma_Flim and in the assumptions of the stage entries
%   (gbd.arch.entries.parallelStage, gbd.arch.entries.planetaryStage).

G = struct('id', {'carb_1500', 'carb_1300'}, 'sHlim', {1500, 1300}, 'sFlim', {500, 312}, ...
    'grade', {'MQ', 'ML'});
end
