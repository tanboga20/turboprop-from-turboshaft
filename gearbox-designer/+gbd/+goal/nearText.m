function T = nearText(N)
%NEARTEXT What the page and the report say about the designs of nearly equal mass.
%   T = gbd.goal.nearText(N) for N of gbd.goal.nearEqual has the fields, each text a {tr, en}:
%     lead    how many designs there are and why the mass does not decide between them; that there is
%             no other one; or why there is no list
%     table   whether there is something to compare, more than one design
%     asked   the bearing life asked for, a line above the table
%     marks   of each row what is to be said beside its life, {'', ''} for a life that is long enough
%     notes   cell of texts under the table: which designs do not last, why the design shown is not the
%             lightest, on what the values
%             rest, the mass of the design shown with its temperatures, which designs the table leaves
%             out, what the two last measures mean
%     gaps    cell of texts, why a value is not there
say = @gbd.calc.shared.say;
T = struct('lead', {N.why}, 'table', numel(N.rows) > 1, 'asked', {{'', ''}}, 'marks', {cell(1, numel(N.rows))}, ...
    'notes', {{}}, 'gaps', {{}});
if isempty(N.rows)
    return
end
state = arrayfun(@(r) r.life.state, N.rows, 'UniformOutput', false);
short = strcmp(state, 'short');
within = nnz(~short & [N.rows.pct] <= N.limit_pct);
T.lead = say('near_one', N.limit_pct);
if within > 1
    T.lead = say('near_lead', N.limit_pct, within);
elseif N.short.planet + N.short.place + N.short.steel + sum([N.short.checks.n]) > 0
    T.lead = say('near_only');
end
T.asked = say('near_asked', both(@(lang) gbd.ui.fmt(N.asked, lang, 'Decimals', 0)));
for k = 1:numel(N.rows)
    T.marks{k} = {'', ''};
    if ~isempty(state{k})
        T.marks{k} = say(['near_mark_' state{k}]);
    end
end
if N.short.planet > 0
    T.notes{end + 1} = say('near_short_planet', N.short.planet);
end
if N.short.place > 0
    T.notes{end + 1} = say('near_short_place', N.short.place);
end
if N.short.steel > 0
    T.notes{end + 1} = say('near_short_steel', N.short.steel);
end
K = gbd.audit.criteria([]);
for c = reshape(N.short.checks, 1, [])
    k = K(strcmp({K.id}, c.id));
    T.notes{end + 1} = say('near_short_check', c.n, {k.name_tr, k.name_en});
end
if any(short)                               % only the design shown stays in the table then
    T.notes{end + 1} = say('near_short_shown');
end
shown = N.rows([N.rows.is_shown]);
if ~isempty(shown) && shown(1).pct > N.limit_pct
    T.notes{end + 1} = say('near_outside', both(@(lang) gbd.ui.fmt(shown(1).pct, lang, 'Decimals', 1)));
end
if ~isempty(N.left)
    T.notes{end + 1} = say('near_left', N.rows(N.left.row).teeth, both(@(lang) gbd.ui.fmt(N.left.mass, lang, 'Decimals', 1)));
elseif N.moved
    T.notes{end + 1} = say('near_moved');
end
if T.table
    t = say('near_basis');
    if ~isempty(shown) && ~isnan(N.settled)
        t = join_(t, say('near_settled', both(@(lang) gbd.ui.fmt(N.settled, lang, 'Decimals', 1))), say('near_others'));
    end
    T.notes{end + 1} = t;
end
if N.more > 0
    T.notes{end + 1} = say('near_more', N.more);
end
if N.open > 0
    T.notes{end + 1} = say('near_open', N.open);
end
if ~T.table
    return
end
if N.warm
    T.notes{end + 1} = join_(say('near_life_note'), say('near_warm'));
else
    T.notes{end + 1} = say('near_life_note');
end
if any(strcmp(state, 'edge'))
    T.notes{end + 1} = say('near_edge');
end
T.notes{end + 1} = say('near_margin_note');
for m = {'efficiency', 'ui_arch_col_eta'; 'life', 'near_col_life'; 'parts', 'near_col_parts'; 'margin', 'near_col_margin'}'
    v = [N.rows.(m{1})];
    open = isnan([v.value]);
    why = arrayfun(@(x) x.why{1}, v, 'UniformOutput', false);
    name = both(@(lang) regexprep(gbd.ui.str(m{2}, lang), '\s*\[[^\]]*\]$', ''));
    for k = find(open)
        same = open & strcmp(why, why{k});      % one text for all rows with the same reason
        if k == find(same, 1)
            of = arrayfun(@(r) r.teeth{1}, N.rows(same), 'UniformOutput', false);
            en = arrayfun(@(r) r.teeth{2}, N.rows(same), 'UniformOutput', false);
            T.gaps{end + 1} = say('near_gap', name, v(k).why, {strjoin(of, '; '), strjoin(en, '; ')});
        end
    end
end
end

function t = both(f)
t = {f('tr'), f('en')};
end

function t = join_(varargin)
t = {strjoin(cellfun(@(x) x{1}, varargin, 'UniformOutput', false), ' '), ...
    strjoin(cellfun(@(x) x{2}, varargin, 'UniformOutput', false), ' ')};
end
