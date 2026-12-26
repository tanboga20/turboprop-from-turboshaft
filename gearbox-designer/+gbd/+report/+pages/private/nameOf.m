function t = nameOf(name)
%NAMEOF A quantity of a step as a reader sees it: the label of an input of the design, else
%   its symbol, which the report typesets (T_prop).
persistent D
if isempty(D)
    D = gbd.params.definitions();
end
d = D(strcmp({D.id}, name));
t = {name, name};
if ~isempty(d)
    t = {d.label_tr, d.label_en};
end
end
