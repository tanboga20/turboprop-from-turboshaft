function g = grade(id)
%GRADE A material of the catalogue: the material library, as the production pages take it.
%   g = gbd.prod.grade(id), id a grade of gbd.mat.data('grades'), is a struct with the fields:
%     id, name, wnr (Werkstoff number), uns, ams, en   its names and numbers, '' for none
%     aliases      cellstr of other names; one that starts with '~' is a close steel, not
%                  the same one
%     heat_class   carburize, nitride, through (hard all through), t5, t6, t7 or none
%     C_pct        carbon of the steel [%]
%     Rm_MPa, Rp02_MPa, E_MPa, rho_kg_mm3   strength of the core, modulus, density
%     case_HV      hardness of a nitrided surface [HV]
%     case_HRC_lo, case_HRC_hi, core_HRC_lo, core_HRC_hi   hardness of a carburized surface
%                  and of the core, or of the whole part when it is hard all through [HRC]
%     Tmax_C       highest temperature in service [°C]
%     condition_tr/en, note_tr/en, source_tr/en, source_url, read_date
%   A value the maker does not give is NaN. The part plan keeps its own density
%   (gbd.cad.material); the one here is for information.
%   T = gbd.prod.grade() is the table of the grades the pages list, with the same columns: those
%   the library marks as used by the production pages.
%   A grade is kept until its file changes.
%   Error gbd:prod:grade for an id the catalogue does not have.

persistent kept of                          % the grades read before, and of which state of the files
if nargin == 0
    g = whole();
    return
end
[G, a] = gbd.mat.data('grades');
[~, b] = gbd.mat.data('values');
state = [a ' ' b];
if ~strcmp(of, state)
    [kept, of] = deal(containers.Map(), state);
end
id = char(id);
if isKey(kept, id)
    g = kept(id);
    return
end
k = find(G.id == string(id) & G.family ~= "class");
if ~isscalar(k)
    error('gbd:prod:grade', 'The material catalogue has no grade ''%s''.', id);
end
[x, s] = gbd.mat.takes(id, 'production');
g = struct('id', char(id), 'name', char(G.name_en(k)), 'aliases', char(G.aliases(k)), 'wnr', char(G.wnr(k)), ...
    'uns', char(G.uns(k)), 'ams', char(G.ams(k)), 'en', char(G.en(k)), 'heat_class', char(G.treatment(k)), ...
    'C_pct', x.C, 'Rm_MPa', x.Rm, 'Rp02_MPa', x.Rp02, 'E_MPa', x.E, 'rho_kg_mm3', x.rho, 'case_HV', x.case_HV, ...
    'case_HRC_lo', x.case_HRC_lo, 'case_HRC_hi', x.case_HRC_hi, 'core_HRC_lo', x.core_HRC_lo, ...
    'core_HRC_hi', x.core_HRC_hi, 'Tmax_C', x.Tmax, 'condition_tr', char(G.condition_tr(k)), ...
    'condition_en', char(G.condition_en(k)), 'note_tr', char(G.note_tr(k)), 'note_en', char(G.note_en(k)), ...
    'source_tr', s.source_tr, 'source_en', s.source_en, 'source_url', s.source_url, 'read_date', s.read_date);
g.aliases = strtrim(strsplit(g.aliases, ','));
g.aliases = g.aliases(~cellfun(@isempty, g.aliases));
kept(id) = g;
end

function T = whole()
% The grades with a value of the production pages, one row each, texts as strings.
persistent kept of
[V, stamp] = gbd.mat.data('values');
if isempty(kept) || ~strcmp(of, stamp)
    ids = gbd.mat.data('grades').id;
    ids = ids(ismember(ids, V.grade(contains(V.used, "production"))));
    rows = arrayfun(@(id) gbd.prod.grade(id), ids);
    for k = 1:numel(rows)
        rows(k).aliases = strjoin(rows(k).aliases, ', ');
    end
    kept = struct2table(rows, 'AsArray', true);
    for c = kept.Properties.VariableNames
        if iscell(kept.(c{1}))
            kept.(c{1}) = string(kept.(c{1}));
        end
    end
    of = stamp;
end
T = kept;
end
