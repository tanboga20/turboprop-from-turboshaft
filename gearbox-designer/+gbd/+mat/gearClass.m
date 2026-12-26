function [sH, sF] = gearClass(id, quality)
%GEARCLASS The strength class of the teeth of a steel, ISO 6336-5 [MPa].
%   [sH, sF] = gbd.mat.gearClass(id, quality): the contact limit and the tooth root limit of the
%   class (data/materials/gear_classes.csv) of the heat treatment of the grade id and of the
%   quality 'MQ' or 'ML'. Nitrided steel has the one class MQ there and gets it for both. All
%   steels of one treatment have the same class: the tests that compare them contradict each
%   other. NaN for a grade whose teeth are neither carburized nor nitrided.

[sH, sF] = deal(NaN);
G = gbd.mat.data('grades');
C = gbd.mat.data('gear_classes');
C = C(C.treatment == G.treatment(G.id == string(id)), :);
if height(C) > 1
    C = C(C.quality == string(quality), :);
end
if height(C) == 1
    [sH, sF] = deal(C.sHlim_MPa, C.sFlim_MPa);
end
end
