function g = grade(id)
%GRADE A material of the catalogue (data/production/grades.csv).
%   g = gbd.prod.grade(id) is a struct with the columns of the file as fields:
%     id, name, wnr (Werkstoff number), uns, ams, en   its names and numbers, '' for none
%     aliases      cellstr of other names; one that starts with '~' is a close steel, not
%                  the same one
%     heat_class   carburize, nitride, through (hard all through), t6 or none
%     C_pct        carbon of the steel [%]
%     Rm_MPa, Rp02_MPa, E_MPa, rho_kg_mm3   strength of the core, modulus, density
%     case_HV      hardness of a nitrided surface [HV]
%     case_HRC_lo, case_HRC_hi, core_HRC_lo, core_HRC_hi   hardness of a carburized surface
%                  and of the core, or of the whole part when it is hard all through [HRC]
%     Tmax_C       highest temperature in service [°C]
%     condition_tr/en, note_tr/en, source_tr/en, source_url, read_date
%   A value the maker does not give is NaN. The part plan keeps its own density
%   (gbd.cad.material); the one here is for information.
%   T = gbd.prod.grade() is the whole table, as gbd.prod.data gives it.
%   Error gbd:prod:grade for an id the catalogue does not have.

T = gbd.prod.data('grades');
if nargin == 0
    g = T;
    return
end
k = find(T.id == string(id));
if ~isscalar(k)
    error('gbd:prod:grade', 'The material catalogue has no grade ''%s''.', char(id));
end
g = table2struct(T(k, :));
for f = fieldnames(g).'
    if isstring(g.(f{1}))
        g.(f{1}) = char(g.(f{1}));
    end
end
g.aliases = strtrim(strsplit(g.aliases, ','));
g.aliases = g.aliases(~cellfun(@isempty, g.aliases));
end
