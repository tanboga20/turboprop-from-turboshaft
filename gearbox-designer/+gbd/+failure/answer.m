function t = answer(F)
%ANSWER Whether a single failure can endanger the aircraft, in a sentence.
%   t = gbd.failure.answer(F) for F of gbd.failure.analysis is {tr, en}: how many of the parts can do it
%   alone and which.

hit = F.single([F.single.critical]);
a = gbd.calc.shared.say('failure_answer', numel(hit));
b = gbd.calc.shared.say('failure_answer_parts', {strjoin({hit.name_tr}, ', '), strjoin({hit.name_en}, ', ')});
t = {[a{1} ' ' b{1}], [a{2} ' ' b{2}]};
end
