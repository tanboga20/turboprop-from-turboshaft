function yes = typed(res, id)
%TYPED Whether the value of the input id of a run was typed, so that the app leaves it.
%   A value the user entered counts always. One from a script counts when it is not the default.

yes = false;
if ~isfield(res.params, id)
    return
end
source = '';
if isfield(res, 'sources') && isfield(res.sources, id)
    source = res.sources.(id);
end
if any(strcmp(source, {'', 'betik'}))
    d = gbd.params.definitions();
    yes = ~isequal(res.params.(id), d(strcmp({d.id}, id)).default);
else
    yes = strcmp(source, 'kullanıcı');
end
end
