function L = list(res)
%LIST The sizes of a design that the app set itself so that a condition holds.
%   L = gbd.size.list(res) for a gbd.run result with a design is a struct array, one element per
%   part whose size changed, in the order teeth, shafts, housing, propeller flange, splined hubs, oil lines,
%   bearings, oil:
%     group              'teeth', 'shaft', 'housing', 'flange', 'hub', 'ring', 'line', 'bearing', 'planet' or 'oil'
%     what_tr, what_en   the part and the size
%     change_tr, change_en   the size before and now
%     why_tr, why_en     the condition that asked for it, with its value before, now and its limit
%   The sizes come from gbd.size.apply (shafts), the part plan (P.layout.sized and prop_flange),
%   gbd.calc.lube.lineBores, and for a result of gbd.size.withRunning from its bearings and its
%   oil. A size no value of which holds is not in the list: the check names it among what is not
%   met. 1x0 without a design. Texts: data/strings/size.csv.

L = struct('group', {}, 'what_tr', {}, 'what_en', {}, 'change_tr', {}, 'change_en', {}, 'why_tr', {}, 'why_en', {});
L = reshape(L, 1, 0);
if ~isfield(res, 'R') || isempty(gbd.arch.parts(res).arch)
    return
end
z = struct();
if isfield(res.R, 'sized') && isstruct(res.R.sized)
    z = res.R.sized;
end
P = gbd.calc.shared.designPlan(res);

if isfield(z, 'teeth') && ~isempty(z.teeth)
    [~, ~, a] = gbd.size.heatSentences(z, 'tr');
    [~, ~, b] = gbd.size.heatSentences(z, 'en');
    said = {strjoin(a, ' '), strjoin(b, ' ')};
    add('teeth', @(w, n, i) w('item_teeth'), @(w, n, i) w('change_to', teethOf(z.teeth.from, n), teethOf(z.teeth.to, n)), ...
        @(w, n, i) said{i});
end
if isfield(z, 'table')
    for t = reshape(z.table, 1, [])
        if any(t.from ~= t.to)
            add('shaft', @(w, n, i) w('item_shaft', t.name{i}), ...
                @(w, n, i) w('change_shaft', n(t.from(1)), n(t.to(1)), n(t.from(2)), n(t.to(2))), ...
                @(w, n, i) strjoin(cellfun(@(c) gbd.size.why(c, t.values.(c), lang(i)), gbd.size.reasons(t), 'UniformOutput', false), ' '));
        end
    end
end

if isfield(z, 'span') && ~isempty(z.span)
    add('shaft', @(w, n, i) w('item_span'), @(w, n, i) w('change_mm', n(z.span(2)), n(z.span(1))), ...
        @(w, n, i) w('why_span', n(z.span(2))));
end
if isfield(z, 'sump') && z.sump > 0
    D = res.R.best.env.D_z;
    add('housing', @(w, n, i) w('item_sump'), @(w, n, i) w('change_mm', n(D - z.sump), n(D)), @(w, n, i) w('why_sump'));
end

F = P.layout.prop_flange;
if any(strcmp(F.state, {'known', 'own'})) && ~isempty(F.class)
    add('flange', @(w, n, i) w('item_flange'), ...
        @(w, n, i) w('change_flange', n(F.n), bolt(F, n), F.class, n(F.dowels), n(F.d_dowel)), @(w, n, i) w(['why_flange_' F.state]));
end

for r = reshape(P.layout.sized, 1, [])
    at = strcmp({P.parts.id}, r.part);
    add('hub', @(w, n, i) w(['item_' r.id], P.parts(at).(['name_' lang(i)])), ...
        @(w, n, i) w('change_mm', n(r.from), n(r.to)), @(w, n, i) w(['why_' r.cond], n(r.was), n(r.is), n(r.limit)));
end

for p = P.parts(~cellfun(@isempty, regexp({P.parts.id}, '^spacer_[a-z]+_[a-z]$')))     % those of gbd.cad.plan.spacers
    v = @(id) p.params(strcmp({p.params.name}, id)).value;
    add('ring', @(w, n, i) p.(['name_' lang(i)]), @(w, n, i) w('change_ring', n(v('D_out')), n(v('W'))), ...
        @(w, n, i) w('why_ring'));
end

oil = gbd.calc.lube.designSets(res);
if ~isempty(oil)
    for b = gbd.calc.lube.lineBores(rmfield(oil(1).values, intersect(fieldnames(oil(1).values), {'ds_mm', 'dp_mm', 'dr_mm'})))
        if b.from ~= b.to
            add('line', @(w, n, i) w(['item_' b.field(1:2)]), @(w, n, i) w('change_line', n(b.from), n(b.to), b.size), ...
                @(w, n, i) w('why_line', n(b.v0), n(b.v), n(b.limit)));
        end
    end
end

if isfield(z, 'running')
    for x = reshape(z.running, 1, [])
        if ~isempty(x.class) && ~strcmp(x.class, x.from)
            special = ~isempty(gbd.therm.special(x.class));
            ids = {'change_class', 'change_special'};
            add('bearing', @(w, n, i) x.name{i}, @(w, n, i) w(ids{1 + special}, x.from, x.class), ...
                @(w, n, i) strjoin([{w('why_play', n(ceil(x.needed)), n(floor(x.S(1))), n(floor(x.S(2))))}, ...
                repmat({w('why_play_special')}, 1, special), ...
                repmat({w('why_play_open')}, 1, x.needed >= x.S(2))], ' '));
        elseif isempty(x.class) && x.S(2) > x.S(1)
            add('planet', @(w, n, i) w('item_planet', x.name{i}), @(w, n, i) w('change_play', n(x.S(1)), n(x.S(2))), ...
                @(w, n, i) w('why_planet', n(ceil(x.needed))));
        end
    end
end
if isfield(z, 'planets')
    for x = reshape(z.planets, 1, [])
        add('planet', @(w, n, i) w('item_planet_life', x.name{i}), ...
            @(w, n, i) w('change_teeth', sprintf('%d/%d/%d', x.from(1:3)), sprintf('%d/%d/%d', x.to(1:3)), ...
            n(x.from(4)), n(x.to(4)), n(x.from(5)), n(x.to(5))), ...
            @(w, n, i) w('why_planet_life', n(x.life(1)), n(x.life(3)), n(x.life(2))));
    end
end
if isfield(z, 'oil') && ~isempty(z.oil)
    said = {'tr', 'en'};
    for i = 1:2
        [~, said{i}] = gbd.size.heatSentences(z, lang(i));
    end
    add('oil', @(w, n, i) w('item_oil'), @(w, n, i) strjoin(said{i}(1:end - 2), ' '), @(w, n, i) strjoin(said{i}(end - 1:end), ' '));
end

    function add(group, what, change, why)
        e = struct('group', group);
        f = {what, change, why};
        names = {'what_', 'change_', 'why_'};
        for q = 1:3
            for j = 1:2
                e.([names{q} lang(j)]) = f{q}(@(id, varargin) sprintf(gbd.ui.str(['size_' id], lang(j)), varargin{:}), ...
                    @(v) gbd.ui.fmt(v, lang(j), 'Significant', 4), j);
            end
        end
        L(end + 1) = orderfields(e, L);
    end
end

function s = teethOf(t, n)
% The teeth and modules of a design in one line: 'M1, z₁ 33 · z₂ 100, m 2.5 mm'.
s = cellfun(@(f) sprintf('%s %d', gbd.ui.symbolText(f), t.teeth.(f)), fieldnames(t.teeth)', 'UniformOutput', false);
s = sprintf('%s, %s, m %s mm', t.arch, strjoin(s, ' · '), strjoin(arrayfun(@(x) n(x.mn), t.stage(:)', 'UniformOutput', false), ' / '));
end

function s = lang(i)
s = 'tr';
if i == 2
    s = 'en';
end
end

function t = bolt(F, n)
% The size of the bolts: the thread, or the diameter of a published pattern, whose holes are in inches.
t = F.thread;
if isempty(t)
    t = [n(F.d_bolt) ' mm'];
end
end
