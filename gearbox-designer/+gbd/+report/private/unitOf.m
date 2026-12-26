function u = unitOf(e, quantity)
%UNITOF Unit of the quantity of a check of trace entry e.
%   u = unitOf(e, quantity) is the unit of the same name in the outputs of e, else in
%   its inputs, also with a trailing remark in parentheses removed ('n_gap (tooth_sets.m)'
%   is n_gap); '–' when neither table has it. The HTML report labels every check with
%   it and the safety factor figure picks its rows by it (the dimensionless checks), so
%   both follow this one rule.

names = {quantity, strtrim(regexprep(quantity, '\s*\(.*\)$', ''))};
for n = names
    for t = {e.outputs, e.inputs}
        k = find(strcmp(t{1}.name, n{1}), 1);
        if ~isempty(k)
            u = t{1}.unit{k};
            return
        end
    end
end
u = '–';
end
