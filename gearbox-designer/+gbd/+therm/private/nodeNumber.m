function k = nodeNumber(N, id)
%NODENUMBER The number of a node; error gbd:therm:unknown, which names it, when there is none.

k = find(strcmp(N.id, id), 1);
if isempty(k)
    error('gbd:therm:unknown', 'The thermal network has no node %s.', char(id));
end
end
