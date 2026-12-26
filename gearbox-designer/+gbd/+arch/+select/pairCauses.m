function c = pairCauses(ids, P, ok, whyOf, cand, why)
%PAIRCAUSES The causes that stop the pairs of tooth sets of a two-stage search, each pair counted once.
%   c = gbd.arch.select.pairCauses(ids, P, ok, whyOf, cand, why)
%
%   The count of the causes (gbd.arch.select.countCause, as gbd.arch.select.causes words
%   them) of a search over the pairs P (Kx2: the index of a first-stage and of a
%   second-stage set) that found no valid design. ids are its causes; ok{s} (1xn_s) says
%   whether each set of stage s passes its sizing, and whyOf{s}(k) why set k of stage s
%   passes with no module: the struct (cause, reading) of its sizing block, asked once for
%   each such set, when the count needs it; cand holds the pairs whose two stages pass,
%   in the order of the candidates of the search, and why{q} what stops candidate q, the
%   arguments {id, reading} or {id} of countCause.
%   Each pair counts once, at the first step it fails: its first stage when no module
%   passes it (the cause stage1_<cause>), else its second (stage2_<cause>), else the cause
%   of its candidate. A cause of a stage gets the field sets, the distinct sets of that
%   stage it stopped, and those of a plain planet bearing the field only of
%   gbd.arch.select.countOnly, each set counted once. gbd.arch.m2.run and gbd.arch.m3.run
%   count with it.

c = gbd.arch.select.countCause(ids);
w = {cell(1, numel(ok{1})), cell(1, numel(ok{2}))};
hit = struct();                             % the sets of a stage each stage cause stopped
at = zeros(1, size(P, 1));
at(cand) = 1:numel(cand);
for p = 1:size(P, 1)
    s = find(~[ok{1}(P(p, 1)), ok{2}(P(p, 2))], 1);
    if isempty(s)
        c = gbd.arch.select.countCause(c, why{at(p)}{:});
        continue
    end
    k = P(p, s);
    if isempty(w{s}{k})
        w{s}{k} = whyOf{s}(k);
        c = gbd.arch.select.countOnly(c, sprintf('stage%d', s), w{s}{k});
    end
    id = sprintf('stage%d_%s', s, w{s}{k}.cause);
    c = gbd.arch.select.countCause(c, id, w{s}{k}.reading);
    if ~isfield(hit, id)
        hit.(id) = false(1, numel(ok{s}));
    end
    hit.(id)(k) = true;
end
for id = reshape(fieldnames(hit), 1, [])
    c.(id{1}).sets = nnz(hit.(id{1}));
end
end
