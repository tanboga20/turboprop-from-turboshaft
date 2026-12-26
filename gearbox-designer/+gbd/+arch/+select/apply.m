function [sel, L, source, empty, D, group] = apply(D, group, G, lim, plv, by)
%APPLY The selection of an architecture run and the design its trace describes.
%   [sel, L, source, empty] = gbd.arch.select.apply(D, group, G, lim, plv)
%   [sel, L, source, empty, D, group] = gbd.arch.select.apply(D, group, G, lim, plv, by)
%
%   D holds the valid designs of a run (at least one; of a pruned search those it
%   evaluated, gbd.arch.select.prunedSearch), each with its key (gbd.arch.catalog),
%   group(k) the group of design k (1 to G, such as the index of its planet count) and
%   lim the limits of gbd.arch.select.pick (offset_min). The designs pass
%   these limits and the selection rule of pick, over all and for each group:
%     sel      pick's selection: best, best_N (1xG), keep and why; and weighed. With by (the
%              functions of gbd.arch.select.weigher; none or [] leaves it out) the lightest designs
%              are then weighed by their drawn parts, with their final shafts: best and best_N
%              are the lightest by them, still with the shafts of the search (gbd.size.apply puts
%              the final ones in), and weighed tells it (gbd.arch.select.weigh; n = 0 without the
%              weighing)
%     L        the design the entries of the run describe, pick's shown: the selected
%              one, or the lightest design of the set that the limit which left no
%              design received, whose check of that limit then fails
%     source   the source text of the tooth counts of L in those entries, a label_* row
%              of data/strings in Turkish, the language of the trace sources (the
%              English page translates it through the same row): label_selected when a
%              design is selected; the row plv when the pitch line speed limit removed
%              every design, a row naming the stage entries that check it
%              ('label_lightest_plv': stage1 and stage2, 'label_lightest_plv_stage1':
%              stage1 alone); label_lightest_offset when the axis offset removed those
%              within that limit
%     empty    the message of a run whose selection is left without a design, a
%              function handle that returns [tr, en] (gbd.arch.select.emptyMessage), for
%              the entries whose check of a limit fails (gbd.arch.entries.record): the
%              stage entries (v <= v_max) and the select entry (n_keep >= 1)
%     D        the designs, the weighed ones with their drawn mass (mass.drawn), and at their end those
%              that the search had passed over and the weighing found lighter; group, their groups
%   The architecture runs (gbd.arch.m0.run to gbd.arch.m4.run) select with it.

sel = struct('best', [], 'best_N', [], 'keep', [], 'why', [], 'weighed', []);
[sel.best, sel.best_N, sel.keep, sel.why, shown] = gbd.arch.select.pick(D, group, lim, G);
sel.weighed = struct('n', 0, 'first', shown, 'changed', false, 'undrawn', 0, ...
    'passed', 0, 'failed', [], 'holds', true, 'proof', [], 'added', zeros(1, G), 'made', []);
if nargin > 5 && ~isempty(by)
    [D, sel, shown, sel.weighed, group] = gbd.arch.select.weigh(D, group, sel, shown, by);
end
L = D(shown);
T = gbd.ui.str('tr');
why = sel.why;
if any(sel.keep)
    source = T.label_selected;
elseif why.plv == numel(D)
    source = T.(plv);
else
    source = T.label_lightest_offset;
end
empty = @() gbd.arch.select.emptyMessage(D, why, lim);
end
