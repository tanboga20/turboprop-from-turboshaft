function [kind, t] = inputOrigin(d, v, origins)
%INPUTORIGIN Where the value of an input of a calculator comes from.
%   [kind, t] = inputOrigin(d, v, origins) for the input d of the page definition, its
%   value v and the origins a page keeps, a struct by input id with kind and, for a value
%   of a design, title_tr and title_en of the step it was taken from: kind is 'default',
%   'user' or 'design', t its words {tr, en}, the step of a design by the first words of
%   its title ('Miller: en küçük çap, ...' is 'Miller'). An input origins does not hold is the user's
%   when it differs from its default. Shared by gbd.report.calcDocument and calcDatasets.

kind = 'default';
if ~isequaln(v, d.default)
    kind = 'user';
end
if isfield(origins, d.id)
    kind = origins.(d.id).kind;
end
t = gbd.calc.shared.say(['calcdoc_origin_' kind]);
if strcmp(kind, 'design')
    name = regexprep({origins.(d.id).title_tr, origins.(d.id).title_en}, '\s*[:;(,].*$', '');
    if ~any(cellfun(@isempty, name))
        t = gbd.calc.shared.say('calcdoc_origin_step', name);
    end
end
end
