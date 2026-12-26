function K = searchInputs(S, code, in)
%SEARCHINPUTS The inputs S, in their sizing inputs in, as the search of the architecture code reads them.
%   K = gbd.arch.select.searchInputs(S, code, in)
%
%   Of the least diameters ('LeastBore' of gbd.run) it has only what every design feels: the planet bearings
%   (gbd.size.hotPlanets), the distance between the bearings of the propeller shaft and how much wider
%   the housing is for its oil. Of the
%   materials it has the numbers they give (gbd.arch.select.numbers) and the metal of the housing, the
%   only one the search looks up by its name. What an earlier design has shown of the materials,
%   and which of them it has, does not count beside these numbers. Nor does the goal: the search is
%   for the lightest design.

f = fieldnames(S);
S = rmfield(S, f(ismember(f, {'mat_seen', 'mat_held', 'objective'}) | startsWith(f, 'goal_')));
if isfield(S, 'least_bore')
    least = S.least_bore;
    S = rmfield(S, 'least_bore');
    if strcmp(least.arch, code)
        for f = reshape(intersect({'planets', 'span', 'sump'}, fieldnames(least)), 1, [])
            S.least_bore.arch = code;
            S.least_bore.(f{1}) = least.(f{1});
        end
    end
end
K = {S, gbd.arch.select.numbers(in), gbd.mat.physics(in, 'housing')};
end
