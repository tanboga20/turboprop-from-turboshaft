function n = pairNoun()
%PAIRNOUN What the messages of a search over pairs of tooth sets count: pairs of the sets of its two stages.
%   n = gbd.arch.select.pairNoun()
%
%   The noun of gbd.arch.select.causes, noSetMessage, emptyMessage and apply for a run
%   whose candidates are pairs of the tooth sets of its two stages: tr 'takım çifti', en
%   and en_one 'pairs of tooth sets' and 'pair of tooth sets', by_tr 'çift sayısıyla' and
%   by_en 'with the number of pairs'. gbd.arch.m2.run and gbd.arch.m3.run count pairs.

n = struct('tr', 'takım çifti', 'en', 'pairs of tooth sets', 'en_one', 'pair of tooth sets', ...
    'by_tr', 'çift sayısıyla', 'by_en', 'with the number of pairs');
end
