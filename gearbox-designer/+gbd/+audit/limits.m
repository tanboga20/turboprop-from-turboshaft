function [own, lost] = limits(project)
%LIMITS The limits of the full check a user set in place of those of the table.
%   own = gbd.audit.limits(project) reads them from a project (gbd.project.decode), its field
%   design.limits: a struct with one field per criterion, each a struct of value and source,
%   the text of where the value comes from ('' when the user gave none). It is what
%   gbd.audit.criteria and gbd.audit.run take. A project without such limits, or [], gives a
%   struct without fields.
%   [own, lost] = gbd.audit.limits(project) also gives the names left out, a cellstr: a
%   criterion the app does not have, one whose limit is not the user's to set (field own of
%   gbd.audit.criteria), or a value that is no number.

own = struct();
lost = {};
if ~(isstruct(project) && isscalar(project) && isfield(project, 'design') && isfield(project.design, 'limits') ...
        && isstruct(project.design.limits))
    return
end
k = gbd.audit.criteria();
given = project.design.limits;
for id = reshape(fieldnames(given), 1, [])
    e = given.(id{1});
    j = find(strcmp({k.id}, id{1}), 1);
    if isempty(j) || ~k(j).own || ~isfield(e, 'value') || ~isnumeric(e.value) || ~isscalar(e.value) ...
            || ~isreal(e.value) || ~isfinite(e.value)
        lost{end + 1} = id{1}; %#ok<AGROW>
        continue
    end
    source = '';
    if isfield(e, 'source')
        source = char(e.source);
    end
    own.(id{1}) = struct('value', double(e.value), 'source', source);
end
end
