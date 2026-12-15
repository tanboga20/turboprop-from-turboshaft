function [sel, L, source, empty, speed] = apply(D, group, G, lim, plv, pruned)
%APPLY The selection of an architecture run and the design its trace describes.
%   [sel, L, source, empty, speed] = gbd.arch.select.apply(D, group, G, lim, plv)
%   [sel, L, source, empty, speed] = gbd.arch.select.apply(D, group, G, lim, plv, pruned)
%
%   D holds the valid designs of a run (at least one), each with its key
%   (gbd.arch.catalog), group(k) the group of design k (1 to G, such as the index of
%   its planet count) and lim the limits of gbd.arch.select.pick (m_max, select_band,
%   offset_min). The designs pass these limits and the selection rule of pick, over all
%   and for each group:
%     sel      pick's selection: best, best_N (1xG), keep and why
%     L        the design the entries of the run describe, pick's shown: the selected
%              one, or the lightest design of the set that the limit which left no
%              design received, whose check of that limit then fails
%     source   the source text of the tooth counts of L in those entries, a label_* row
%              of data/strings.csv in Turkish, the language of the trace sources (the
%              English page translates it through the same row): label_selected when a
%              design is selected; label_lightest when the mass limit removed every
%              design; the row plv when the pitch line speed limit removed those within
%              the mass limit, a row naming the stage entries that check it
%              ('label_lightest_plv': stage1 and stage2, 'label_lightest_plv_stage1':
%              stage1 alone); label_lightest_offset when the axis offset removed those
%              within both
%     empty    the message of a run whose selection is left without a design, a
%              function handle that returns [tr, en] (gbd.arch.select.emptyMessage), for
%              the entries whose check of a limit fails (gbd.arch.entries.record): the
%              mass entry (m_total <= m_max) and the select entry (n_keep >= 1)
%     speed    what the stage entries, which check the pitch line speed (v <= v_max),
%              give gbd.arch.entries.record for a failed check: empty; or false when the
%              mass limit removed every design. The design shown is then the lightest
%              valid one, which may run above its pitch line speed limit as well: that
%              check does not stop the run, which stops at the mass entry on the check
%              of the limit that removed the designs, with the message of the mass
%              limit (it counts the designs the later limits remove too)
%   pruned (optional) is what a pruned search left unevaluated (gbd.arch.select.prunedSearch),
%   a struct with n, their number, and noun, what it counts (as for
%   gbd.arch.select.causes): D then holds the designs evaluated, and the message of empty
%   says so and names them (gbd.arch.select.emptyMessage); without it, or with n = 0, D
%   is every valid design.
%   The architecture runs (gbd.arch.m1.run, gbd.arch.m2.run, gbd.arch.m4.run) select with it.

sel = struct('best', [], 'best_N', [], 'keep', [], 'why', []);
[sel.best, sel.best_N, sel.keep, sel.why, shown] = gbd.arch.select.pick(D, group, lim, G);
L = D(shown);
T = gbd.ui.str('tr');
why = sel.why;
n = numel(D);
if why.mass + why.plv + why.offset < n
    source = T.label_selected;
elseif why.mass == n
    source = T.label_lightest;
elseif why.mass + why.plv == n
    source = T.(plv);
else
    source = T.label_lightest_offset;
end
if nargin < 6
    pruned = [];
end
empty = @() gbd.arch.select.emptyMessage(D, why, lim, pruned);
speed = empty;
if why.mass == n
    speed = false;
end
end
