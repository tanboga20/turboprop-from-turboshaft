function s = groupNote(res, j, lang)
%GROUPNOTE Why the best design of a planet count is heavier, when the planets lack room.
%   s = gbd.report.groupNote(res, j, lang)
%
%   res is a result of gbd.run with a design and j one of its groups (res.R.groups) with a
%   selected design (res.R.best_N{j}). Between two planets a post of the carrier needs the gap
%   in.post_gap_min [mm]. Many planets around a small sun leave little room, and the gap then
%   asks for a larger module than the teeth do. s says so in lang 'tr' or 'en' when that is
%   what makes a stage of the design larger: the next smaller module gives less than the gap,
%   and without the gap the stage would pass with it (gbd.arch.stage.variant).
%   Where the design shown was sized for its temperatures and this one was not (res.R.found), s says that
%   too. '' otherwise.

s = '';
[L, in] = deal(res.R.best_N{j}, res.R.in);
ch = gbd.arch.choice(res, L, '');
if isfield(L, 't')
    t = L.t;
else
    t = struct('t1', L.t1, 't2', L.t2);
end
a = gbd.arch.byCode(res.catalog, res.arch);
p = a.points(in, t);
free = in;
free.post_gap_min = 0;
for k = 1:numel(p)
    m = max(in.modules(in.modules < ch.stage(k).mn * (1 - 1e-9)));
    if ~isfield(p(k).t, 'gap') || isempty(m) || m * p(k).t.gap >= in.post_gap_min
        continue
    end
    v = struct('mn', m, 'psi', ch.stage(k).psi, 'KHb', ch.stage(k).KHb);
    if ~isempty(gbd.arch.stage.variant(p(k).t, p(k).T, p(k).n, free, v, p(k).n_lo))
        s = sprintf(gbd.ui.str('sum_group_gap', lang), gbd.ui.fmt(in.post_gap_min, lang));
        break
    end
end
if isfield(res.R, 'found') && ~isequaln(L, res.R.best)
    s = strjoin([cellstr(s), {gbd.ui.str('sum_group_found', lang)}], '. ');
    s = regexprep(s, '^\. ', '');
end
end
