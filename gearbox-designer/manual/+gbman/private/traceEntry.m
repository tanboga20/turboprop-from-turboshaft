function [e, item] = traceEntry(res, name)
%TRACEENTRY The entry of a run's trace a name starts with, and the rest of the name.
%   [e, item] = traceEntry(res, 'layout.shafts.n_f,in') is the entry layout.shafts and
%   'n_f,in'; e is [] when no entry has that name. The longest id wins.

e = [];
item = '';
ids = {res.trace.id};
k = find(cellfun(@(id) strcmp(name, id) || startsWith(name, [id '.']), ids));
if isempty(k)
    return
end
[~, m] = max(cellfun(@numel, ids(k)));
e = res.trace(k(m));
item = name(numel(e.id) + 2:end);
end
