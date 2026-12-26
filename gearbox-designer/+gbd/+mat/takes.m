function [x, s] = takes(id, user)
%TAKES The values of a material that one part of the app calculates with, and their sources.
%   [x, s] = gbd.mat.takes(id, user): id a grade of gbd.mat.data('grades'), user a word of the
%   column used of data/materials/values.csv: production, cad, mass, thermal or elastic.
%     x   struct with a field for each property (gbd.mat.data('properties')), NaN when it is not
%         known, and alpha_lo, alpha_hi, the temperatures of the mean thermal expansion [°C]
%     s   source_tr, source_en, source_url and read_date of these values, as chars
%   A grade with rows of this user gives those and nothing else. Any other grade gives its
%   values near room temperature (gbd.mat.value). The words of the part plan stand for their grades
%   too: 'a357' for A357, 'stainless' for 321, 'steel_304' for 304 and 'al6061' for 6061.
%   Error gbd:mat:grade for an id the library does not have.

persistent kept of
[V, stamp] = gbd.mat.data('values');
if isempty(kept) || ~strcmp(of, stamp)
    [kept, of] = deal(containers.Map(), stamp);
end
id = char(id);
plan = struct('a357', 'A357', 'stainless', '321', 'steel_304', '304', 'al6061', '6061');
if isfield(plan, id)
    id = plan.(id);
end
key = [char(user) '/' id];
if ~isKey(kept, key)
    kept(key) = read(V, string(id), string(user));
end
[x, s] = deal(kept(key).x, kept(key).s);
end

function r = read(V, id, user)
if ~any(gbd.mat.data('grades').id == id)
    error('gbd:mat:grade', 'The material library has no grade ''%s''.', char(id));
end
V = V(V.grade == id & V.role == "app", :);
own = arrayfun(@(u) any(strtrim(split(u, ",")) == user), V.used);
if any(own)
    V = V(own, :);
end
names = string.empty(1, 0);
for p = reshape(cellstr(gbd.mat.data('properties').id), 1, [])
    k = find(V.property == p{1});
    [~, first] = min(abs(fillmissing(V.T_C(k), 'constant', 20) - 20));
    k = k(first);
    x.(p{1}) = NaN;
    if ~isempty(k)
        x.(p{1}) = V.value(k);
        names = [names, reshape(strtrim(split(V.source(k), ",")), 1, [])]; %#ok<AGROW>
        if strcmp(p{1}, 'alpha')
            [x.alpha_lo, x.alpha_hi] = deal(V.lo_C(k), V.T_C(k));
        end
    end
end
if ~isfield(x, 'alpha_lo')
    [x.alpha_lo, x.alpha_hi] = deal(NaN);
end
names = unique(names, 'stable');
if any(own)                                  % a value two of them share names both sources
    mine = names(startsWith(names, "src_" + extractBefore(user, 2) + "_"));
    if ~isempty(mine)
        names = mine;
    end
end
S = gbd.mat.data('sources');
[~, at] = ismember(names, S.id);
dates = sort([""; S.read_date(at)]);
web = unique(S.source_url(at), 'stable');
web = web(web ~= "");                          % an assumption has no address
s = struct('source_tr', char(strjoin(S.source_tr(at).', "; ")), 'source_en', char(strjoin(S.source_en(at).', "; ")), ...
    'source_url', strjoin(cellstr(web.'), ' | '), ...
    'read_date', char(dates(end)));
r = struct('x', x, 's', s);
end
