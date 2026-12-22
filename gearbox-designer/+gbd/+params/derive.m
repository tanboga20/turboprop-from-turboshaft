function S = derive(S)
%DERIVE The derived parameter values of a set of values, without a registry.
%   S = gbd.params.derive(S)
%
%   S holds parameter values under their ids, every input a derived value of
%   gbd.params.definitions depends on among them (gbd.params.Registry toStruct, a struct
%   of gbd.lib.studyCase). Each derived value is computed with the compute function of
%   its definition, in dependency order (every value after those it is computed from),
%   and written into S; a derived value S already holds is replaced. No range or rule is
%   checked: an input outside its static range is used as it is, where a registry would
%   mark it invalid and leave what depends on it NaN. The validation uses it for a case
%   that lies outside the ranges of the app on purpose: the first stage of the PT6
%   turboshaft, whose output speed of 6230 rpm is above the largest propeller speed the
%   app takes (gbd.validate.run).
%   An error of MATLAB when an input a derived value needs is missing from S.

defs = gbd.params.definitions();
todo = find(strcmp({defs.kind}, 'derived'));
known = setdiff({defs.id}, {defs(todo).id});
while ~isempty(todo)
    k = find(arrayfun(@(j) all(ismember(defs(j).depends, known)), todo), 1);
    d = defs(todo(k));
    S.(d.id) = d.compute(S);
    known{end + 1} = d.id; %#ok<AGROW>
    todo(k) = [];
end
end
