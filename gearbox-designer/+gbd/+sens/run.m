function R = run(src, ids, opt)
%RUN The sensitivity of a design: its inputs changed one at a time, the design made again.
%   R = gbd.sens.run(src, ids)
%   R = gbd.sens.run(src, ids, opt)
%
%   src is a gbd.run result (the base design, not run again) or the inputs of one (a
%   gbd.params.Registry or a struct of values, which is run first). ids is a cellstr of ids
%   of gbd.sens.variables. opt is a struct with any of the fields
%     delta     the change of a number, a fraction: 0.1 (default) tries -10 % and +10 %
%     RunFcn    what runs a design, res = f(reg), of a held design res = f(reg, 'Choice', ch):
%               @gbd.size.run by default
%     way       how the design of an ordinary run is made again for a variant: 'search' (default),
%               a new search over all tooth sets, or 'teeth', the tooth counts of the base with
%               everything else found again (gbd.sens.sameTeeth), in a part of the time. Where the
%               second has no answer that can stand beside the base, that variant is searched
%     TeethFcn  what makes designs with the teeth of the base, f = TeethFcn(base), res = f(reg):
%               @gbd.sens.sameTeeth by default
%     Progress  stop = f(k, K, v, value), called before variant k of K with its variable v
%               (an element of gbd.sens.variables) and the value tried; true stops the sweep.
%               A run under way is not interrupted
%   Each variant is a new registry with the values and sources of the base, the architecture
%   forced to that of the base design, and one variable entered as a user enters it: the
%   derived values follow and the conflicts are found anew. src is never changed.
%   An ordinary run is made again for each variant as way asks. A design chosen by hand or for a goal
%   is held instead (gbd.goal.held): its tooth counts, modules and face widths stay, and the
%   shafts, bearings and housing are sized anew. A variant it does not carry has no design,
%   and the reason names the check.
%
%   R is a struct with the fields
%     ok, message_tr, message_en   false with the message when src gives no design
%     arch, params   the architecture and the input values of the base (gbd.sens.isCurrent)
%     delta          the fraction used
%     held           the design was held, not searched again
%     way            how the variants were asked for: 'search', 'teeth', or 'gears' for a held design
%     example        the id of the library example the inputs were loaded from, when that
%                    gearbox has published stage ratios for this architecture; else ''
%     base           the base design: mass [kg], eta (efficiency at the maximum continuous
%                    power, 0..1), ratios and N (1xS: ratio and planet count of each stage, NaN
%                    for a parallel stage), teeth (text), deviation (1xS, below)
%     rows           1xK struct array, one per variant: id, side ('minus', 'plus', or 'other'
%                    for another value of a choice), value (tried: a number, a text, or a row
%                    for inputs changed together), the fields of base, dMass_pct (mass change
%                    against the base [%]), changed ('same': same teeth and mass, 'size': same
%                    teeth, 'teeth', '' without a design), way (how this variant was made: 'search',
%                    'teeth' or 'gears', '' when it was not run), status and reason_tr, reason_en:
%                      'ok'         a design was found
%                      'no_design'  the run gave none; the reason is its message
%                      'conflict'   the value conflicts with another input: not run
%                      'cancelled'  the sweep was stopped before it
%                    Without a design the numbers are NaN
%     not_given      the chosen variables the design has no value of its own for, with the
%                    reason (gbd.sens.notGiven); they have no rows
%     order          the ids by their largest |dMass_pct|, those without a design last
%     cancelled      the sweep was stopped
%     seconds        mean time of a variant [s], with the search that took the place of the same teeth;
%                    NaN when none was run
%   deviation is that of each stage ratio from the published one [%] (data/gearboxes.csv,
%   gbd.validate.compare), NaN where none is published. It is no validation: the validation
%   runs an example with the inputs of the library (gbd.validate.run).

o = struct('delta', 0.1, 'RunFcn', @gbd.size.run, 'way', 'search', 'TeethFcn', @gbd.sens.sameTeeth, ...
    'Progress', @(varargin) false);
if nargin > 2
    for f = reshape(fieldnames(opt), 1, [])
        o.(f{1}) = opt.(f{1});
    end
end
o.way = validatestring(o.way, {'search', 'teeth'}, 'gbd.sens.run', 'way');
base = src;
if ~(isstruct(src) && all(isfield(src, {'ok', 'params', 'sources', 'R'})))
    base = o.RunFcn(src);
end
R = struct('ok', false, 'message_tr', '', 'message_en', '', 'arch', base.arch, 'params', base.params, ...
    'delta', o.delta, 'held', false, 'way', o.way, 'example', '', 'base', [], 'rows', [], 'not_given', [], 'order', {{}}, 'cancelled', false, ...
    'seconds', NaN);
if ~base.ok
    [R.message_tr, R.message_en] = deal(base.message, base.message_en);
    return
end
R.arch = base.arch;
R.held = ~isempty(gbd.goal.held(base));
if R.held
    R.way = 'gears';
end
[R.example, published] = publishedRatios(base);
R.base = measured(base, published);
R.ok = true;

[V, unknown] = chosen(ids);
if ~isempty(unknown)
    error('gbd:sens:variable', 'The sensitivity has no variable %s.', strjoin(unknown, ', '));
end
R.not_given = gbd.sens.notGiven(base);
R.not_given = R.not_given(ismember({R.not_given.id}, {V.id}));
V = V(~ismember({V.id}, {R.not_given.id}));
all_ = gbd.sens.variables();
rows = variants(all_(1), base.params, o.delta, R.base);
rows = rows(1:0);                                   % the fields, no row yet
for v = V
    rows = [rows, variants(v, base.params, o.delta, R.base)]; %#ok<AGROW>
end
[seconds, sameTeeth] = deal([]);
for k = 1:numel(rows)
    v = V(strcmp({V.id}, rows(k).id));
    R.cancelled = R.cancelled || o.Progress(k, numel(rows), v, rows(k).value);
    if R.cancelled
        rows(k).status = 'cancelled';
        rows(k) = because(rows(k), gbd.ui.str('sensitivity_reason_cancelled', 'tr'), ...
            gbd.ui.str('sensitivity_reason_cancelled', 'en'));
        continue
    end
    reg = registryOf(base);
    enter(reg, v, rows(k).value);
    C = reg.conflicts();
    if ~isempty(C)
        rows(k).status = 'conflict';
        rows(k) = because(rows(k), conflictText(C, 'tr'), conflictText(C, 'en'));
        continue
    end
    t = tic;
    rows(k).way = R.way;
    if R.held
        res = o.RunFcn(reg, 'Choice', gbd.goal.held(base, reg));
    else
        res = [];
        if strcmp(R.way, 'teeth')
            if isempty(sameTeeth)
                sameTeeth = o.TeethFcn(base);
            end
            res = sameTeeth(reg);
        end
        if isempty(res)
            rows(k).way = 'search';
            res = o.RunFcn(reg);
        end
    end
    seconds(end + 1) = toc(t); %#ok<AGROW>
    if ~res.ok
        rows(k).status = 'no_design';
        [tr, en] = stopText(res);
        rows(k) = because(rows(k), tr, en);
        continue
    end
    rows(k) = compared(rows(k), measured(res, published), R.base);
end
R.rows = rows;
if ~isempty(seconds)
    R.seconds = mean(seconds);
end
R.order = ordered({V.id}, rows);
end

% ---------------------------------------------------------------- the variants

function [V, unknown] = chosen(ids)
% The variables of ids, in the order of ids.
V = gbd.sens.variables();
ids = unique(reshape(cellstr(ids), 1, []), 'stable');
[known, at] = ismember(ids, {V.id});
unknown = ids(~known);
V = V(at(known));
end

function rows = variants(v, params, delta, base)
% The variants of variable v, without their results.
if strcmp(v.kind, 'choice')
    values = setdiff(v.choices, {params.(v.id)}, 'stable');
    sides = repmat({'other'}, size(values));
else
    now = cellfun(@(id) usedValue(id, params), v.inputs);
    values = arrayfun(@(s) round(now * (1 + s * delta), 12, 'significant'), [-1 1], 'UniformOutput', false);
    sides = {'minus', 'plus'};
end
none = NaN(size(base.ratios));
rows = struct('id', v.id, 'side', sides, 'value', values, 'mass', NaN, 'dMass_pct', NaN, 'eta', NaN, ...
    'ratios', none, 'N', none, 'teeth', '', 'deviation', none, 'changed', '', 'way', '', 'status', '', ...
    'reason_tr', '', 'reason_en', '');
end

function x = usedValue(id, params)
% The value of input id the design took: its own, or, not given, the estimate that stood
% in for it (gbd.params.definitions: K_use, thrust_use_N).
x = params.(id);
used = struct('K_transient', 'K_use', 'thrust_N', 'thrust_use_N');
if isnan(x) && isfield(used, id)
    x = params.(used.(id));
end
end

function reg = registryOf(res)
% A new registry with the inputs of the run res, its architecture the one res shows.
reg = gbd.params.Registry();
for d = gbd.params.definitions()
    if strcmp(d.kind, 'derived') || ~isfield(res.params, d.id)
        continue
    end
    reg.set(d.id, res.params.(d.id), res.sources.(d.id));
end
reg.set('architecture', res.arch);
end

function enter(reg, v, value)
% The value of variable v entered as a user enters it.
if strcmp(v.kind, 'choice')
    reg.set(v.id, value);
    return
end
for k = 1:numel(v.inputs)
    reg.set(v.inputs{k}, value(k));
end
end

function order = ordered(ids, rows)
% ids by their largest mass change, those without one last (sort is stable).
size_ = -ones(size(ids));
for k = 1:numel(ids)
    d = abs([rows(strcmp({rows.id}, ids{k})).dMass_pct]);
    size_(k) = max([d(~isnan(d)), -1]);
end
[~, at] = sort(size_, 'descend');
order = ids(at);
end

% ---------------------------------------------------------------- what a design is measured by

function D = measured(res, published)
% The mass, efficiency, stage ratios, planet counts and teeth of the design of res, and
% the deviation of its ratios from the published ones.
L = res.R.best;
[ratios, N] = stages(gbd.arch.parts(res));
text = gbd.arch.byCode(res.catalog, res.arch).describe(L, 'en');
deviation = NaN(size(ratios));
for k = 1:min(numel(ratios), numel(published))
    deviation(k) = gbd.validate.compare('ratio', ratios(k), published(k));
end
D = struct('mass', gbd.arch.massOf(L), 'eta', gbd.calc.efficiency.designLosses(res).eta, 'ratios', ratios, ...
    'N', N, 'teeth', text.teeth, 'deviation', deviation);
end

function [ratios, N] = stages(P)
% The ratio of each stage, 1 + z_r/z_s for a planetary one (fixed ring, carrier output) and
% z_2/z_1 for a parallel one, and its planet count (NaN for a parallel stage).
[ratios, N] = deal([]);
for k = 1:9
    key = sprintf('stage%d', k);
    p = P.planetary(strcmp({P.planetary.key}, key));
    m = P.meshes(strcmp({P.meshes.key}, key));
    if ~isempty(p)
        ratios(k) = 1 + p(1).zr / p(1).zs; %#ok<AGROW>
        N(k) = p(1).N; %#ok<AGROW>
    elseif ~isempty(m)
        ratios(k) = m(1).z2 / m(1).z1; %#ok<AGROW>
        N(k) = NaN; %#ok<AGROW>
    else
        return
    end
end
end

function r = compared(r, D, base)
% Row r with the design D against the base design.
for f = {'mass', 'eta', 'ratios', 'N', 'teeth', 'deviation'}
    r.(f{1}) = D.(f{1});
end
r.status = 'ok';
r.dMass_pct = 100 * (D.mass - base.mass) / base.mass;
if ~strcmp(D.teeth, base.teeth)
    r.changed = 'teeth';
elseif abs(D.mass - base.mass) > 1e-9 * base.mass
    r.changed = 'size';
else
    r.changed = 'same';
    r.dMass_pct = 0;
end
end

function [id, ratios] = publishedRatios(res)
% The example res was loaded from (gbd.lib.applyExample writes it in the source of
% engine_id) and the published stage ratios of that gearbox; '' and [] without any, or
% when its architecture is not that of res.
[id, ratios] = deal('', []);
t = regexp(char(res.sources.engine_id), '^örnek: (\w+)', 'tokens', 'once');
if isempty(t)
    return
end
G = gbd.lib.gearboxes();
G = G(G.example == t{1} & G.arch == res.arch & G.quantity == "ratio" & ~isnan(G.stage), :);
if isempty(G)
    return
end
id = t{1};
ratios = NaN(1, max(G.stage));
ratios(G.stage) = G.value;
end

% ---------------------------------------------------------------- why there is no design

function r = because(r, tr, en)
[r.reason_tr, r.reason_en] = deal(tr, en);
end

function s = conflictText(C, lang)
% The conflicts of a variant, whose messages start with the input and its value.
s = strjoin(arrayfun(@(c) gbd.ui.readableText(c.(['msg_' lang]), lang), C, 'UniformOutput', false), ' ');
end

function [tr, en] = stopText(res)
% Why the run res gave no design, on one line: its message, or the check that failed.
[tr, en] = deal(res.message, res.message_en);
if isempty(tr)
    for e = reshape(res.trace, 1, [])
        if ~all([e.checks.pass])
            [tr, en] = gbd.trace.checkMessage(e);
            break
        end
    end
end
line = @(s) char(strjoin(strtrim(splitlines(string(s))), ' '));
[tr, en] = deal(line(tr), line(en));
end
