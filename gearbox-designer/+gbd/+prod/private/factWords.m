function [words, flags, types] = factWords()
%FACTWORDS The words of the facts of a part (gbd.prod.facts, gbd.prod.matches).
%   words   struct: the words each fact with a name takes
%   flags   the facts that are true or false
%   types   the types of the surfaces of a part (gbd.cad.newPart, surfaces.type)

words = struct('kind', {{'gear', 'ring', 'shaft', 'pin', 'carrier', 'housing', 'bearing'}}, ...
    'make', {{'make', 'buy'}}, 'mfg', {{'forged', 'bar', 'casting', 'bought'}}, ...
    'heat', {{'carburize', 'nitride', 'through', 't6', 'none'}}, 'teeth', {{'external', 'internal', 'none'}});
flags = {'helical', 'deep_bore', 'flange', 'hob_clear'};
types = {'bearing_seat_shaft', 'bearing_seat_housing', 'gear_bore', 'gear_teeth', 'gear_face', ...
    'shoulder', 'pin_seat', 'pin_bore', 'raceway', 'spline_seat', 'seat', 'flange_face', ...
    'joint_face', 'outer_seat', 'ring_seat', 'seal_face', 'bolt_hole', 'dowel_hole'};
end
