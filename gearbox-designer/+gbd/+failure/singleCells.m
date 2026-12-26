function C = singleCells(F, lang)
%SINGLECELLS What a single failure of each part can do, as a table of texts.
%   C = gbd.failure.singleCells(F, lang) for F of gbd.failure.analysis: the headings, then a row per part
%   with the four effects of gbd.failure.questions.

q = gbd.failure.questions();
C = [{gbd.ui.str('failure_col_part', lang)}, cellfun(@(k) gbd.ui.str(k, lang), {q.key}, 'UniformOutput', false)];
for p = F.single
    words = cellfun(@(id) p.(id), {q.id}, 'UniformOutput', false);
    words(cellfun(@isempty, words)) = {'none'};
    C(end + 1, :) = [{p.(['name_' lang])}, ...
        cellfun(@(w) gbd.ui.str(['failure_cell_' w], lang), words, 'UniformOutput', false)]; %#ok<AGROW>
end
end
