function t = nodeTexts(D, lang)
%NODETEXTS The texts of the nodes of the FEA (T700) tree.
%   t = gbd.fea.nodeTexts(D, lang)    D of gbd.fea.load, lang 'tr' or 'en'
%
%   t is a 1x(N+1) cell row: 'k. id · head' for item k, whose head is its title up to the
%   first ':', '(' or ',' (as a node of the calculation trace; the card gives the whole
%   title), e.g. '7. FE-06 · Planet kademesi', then the results not shown with their
%   number, 'Gösterilmeyen sonuçlar (18)': the node the cards' "(see Results not shown)"
%   refers to.

excluded = gbd.ui.str('ui_fea_excluded', lang);         % gbd:ui:lang for another language
titles = D.items.(['title_' char(lang)]);
t = cell(1, numel(titles) + 1);
for k = 1:numel(titles)
    t{k} = sprintf('%d. %s · %s', k, D.items.id(k), regexprep(titles(k), '\s*[:(,].*$', ''));
end
t{end} = sprintf('%s (%s)', excluded, gbd.ui.fmt(height(D.excluded), lang));
end
