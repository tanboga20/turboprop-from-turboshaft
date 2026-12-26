function i = item(id, name, what, value, need)
%ITEM One safety factor of a part in a special case.
%   i = gbd.calc.special.item(id, name, what, value)
%   i = gbd.calc.special.item(id, name, what, value, need)
%   i = gbd.calc.special.item()       the empty list
%     id      the case, the id of its check
%     name    {tr, en}, the part
%     what    the way it can fail: 'flank', 'root', 'yield', 'break', 'raceway', 'scuffing',
%             'scuffing_worst', 'pin', 'post', 'plate', 'burst' (words special_what_<what> of the dictionary)
%     value   its safety factor
%     need    the one required, 1 when left out
%   i has these fields and ratio, value over need: a part with a ratio of at least 1 passes.

if nargin == 0
    i = struct('id', {}, 'name', {}, 'what', {}, 'value', {}, 'need', {}, 'ratio', {});
    return
end
if nargin < 5
    need = 1;
end
i = struct('id', id, 'name', {name}, 'what', what, 'value', value, 'need', need, 'ratio', value / need);
end
