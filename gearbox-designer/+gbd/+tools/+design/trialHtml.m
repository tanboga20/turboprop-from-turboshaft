function s = trialHtml(T, lang)
%TRIALHTML The present design and the one on trial side by side, as HTML.
%   s = gbd.tools.design.trialHtml(T, lang) for the change on trial T (openTrial of the window): whether
%   every condition still holds (gbd.audit.changes), the thicknesses, the mass, the conditions in numbers and
%   the vibration of each kind of gear, all of both designs. T needs the fields check, why, before, after, mass,
%   res and from.

t = @(id, varargin) sprintf(gbd.ui.str(['comparepage_trial_' id], lang), varargin{:});
esc = @gbd.ui.esc;
D = gbd.audit.changes(T.before, T.after);
s = ['<div class="card">' answer(D, T, t, lang)];
why = T.why{1 + strcmp(lang, 'en')};
if isempty(why)
    s = [s '<p>' esc(t('same_teeth')) '</p>'];
else
    s = [s '<p>' esc(t('other_teeth', why)) '</p>'];
    symbol = char(regexp(why, '\S+(?= = )', 'match', 'once'));       % what the check stands for
    words = cell(1, 2);
    [words{:}] = gbd.diff.quantity(symbol);
    if ~isempty(words{1})
        s = [s '<p class="muted">' esc(t('symbol', symbol, words{1 + strcmp(lang, 'en')})) '</p>'];
    end
end

% the two designs in numbers
row = @(name, a, b, d) sprintf(['<tr><td>%s</td><td class="number">%s</td><td class="number">%s</td>' ...
    '<td class="number">%s</td></tr>'], esc(name), esc(a), esc(b), esc(d));
body = '';
[old, new] = deal(gbd.arch.gearBody(T.from.res.R.in), gbd.arch.gearBody(T.res.R.in));
for id = reshape(fieldnames(old), 1, [])
    [a, b] = deal(old.(id{1}), new.(id{1}));
    if abs(a - b) < 5e-4
        continue
    end
    unit = 'audit_gear_form_module';
    if strcmp(id{1}, 'web_ratio')
        unit = 'audit_gear_form_width';
    end
    both = strcat({gbd.ui.fmt(a, lang), gbd.ui.fmt(b, lang)}, {' '}, gbd.ui.str(unit, lang));
    body = [body row(gbd.ui.str(['audit_gear_form_' id{1}], lang), both{:}, '')]; %#ok<AGROW>
end
kg = @(x) gbd.ui.amountText(round(x, 2), 'kg', lang);
d = T.mass(2) - T.mass(1);
if isfinite(d)
    sign = '';
    if round(d, 2) > 0
        sign = '+';
    end
    body = [body row(t('mass'), kg(T.mass(1)), kg(T.mass(2)), [sign kg(d)])];
end
[was, now] = deal(rowOf(T.before, T.check), rowOf(T.after, T.check));
if ~isempty(was) && ~isempty(now)
    word = @(r) gbd.ui.str(['auditpage_word_' r.state], lang);
    body = [body row(now.(['name_' lang]), word(was), word(now), '')];
end
names = {'met', 'failed', 'open'};
for k = 1:3 * D.both
    n = D.counts(:, k);
    text = '';
    if diff(n) ~= 0
        text = sprintf('%+d', diff(n));
    end
    body = [body row(t(names{k}), sprintf('%d', n(1)), sprintf('%d', n(2)), strrep(text, '-', '−'))]; %#ok<AGROW>
end
s = [s sprintf(['<table><thead><tr><th></th><th class="number">%s</th><th class="number">%s</th><th class="number">%s</th></tr></thead>' ...
    '<tbody>%s</tbody></table>'], esc(t('old')), esc(t('new')), esc(t('difference')), body)];

% the gears
if ~isempty(D.gears)
    s = [s gears(D.gears, t, lang)];
end
s = [s '</div>'];
end

function s = answer(D, T, t, lang)
% Whether the new design still meets what the present one meets, in a sentence, with the conditions
% that changed below it.
esc = @gbd.ui.esc;
if ~D.both
    s = ['<p><b>' esc(t('unchecked')) '</b></p>'];
    return
end
if ~isempty(D.worse)
    s = ['<p><b>' esc(t('worse', numel(D.worse))) '</b></p>' list(D.worse, lang)];
elseif D.unread > 0
    s = ['<p><b>' esc(t('none_worse_yet')) '</b></p>'];
else
    s = ['<p><b>' esc(t('none_worse')) '</b></p>'];
end
if D.unread > 0
    s = [s '<p>' esc(t('unread', D.unread)) '</p>'];
end
stay = D.counts(2, 2) - nnz(strcmp({D.worse.now}, 'fail'));
if stay > 0 && ~isempty(D.worse)
    s = [s '<p>' esc(t('stay_beside', stay)) '</p>'];
elseif stay > 0
    s = [s '<p>' esc(t('stay', stay)) '</p>'];
end
if ~isempty(D.better)
    s = [s '<p><b>' esc(t('better', numel(D.better))) '</b></p>' list(D.better, lang)];
end
if isfield(T.from.res, 'agb') && ~isempty(T.from.res.agb)
    s = [s '<p>' esc(t('box')) '</p>'];
end
end

function s = list(C, lang)
% Conditions with their two results.
item = @(c) sprintf('<li>%s: %s → %s</li>', gbd.ui.esc(c.(['name_' lang])), ...
    gbd.ui.esc(gbd.ui.str(['auditpage_word_' c.was], lang)), gbd.ui.esc(gbd.ui.str(['auditpage_word_' c.now], lang)));
s = ['<ul>' strjoin(arrayfun(item, C, 'UniformOutput', false), '') '</ul>'];
end

function s = gears(G, t, lang)
% A row per kind of gear: natural frequency, distance from the speed range, safety and result, of both designs.
esc = @gbd.ui.esc;
heads = strjoin(cellfun(@(id) ['<th>' esc(t(id)) '</th>'], {'gear', 'frequency', 'away', 'safety', 'result'}, 'UniformOutput', false), '');
body = '';
for g = G
    [a, b] = deal(cells(g.old, t, lang), cells(g.new, t, lang));
    text = cell(1, 4);
    for k = 1:4
        text{k} = [esc(a{k}) ' → <b>' esc(b{k}) '</b>'];
        if strcmp(a{k}, b{k})
            text{k} = esc(a{k});
        end
    end
    body = [body '<tr><td>' esc(g.(['name_' lang])) sprintf('</td><td>%s</td><td>%s</td><td>%s</td><td>%s</td></tr>', text{:})]; %#ok<AGROW>
end
s = ['<h3 class="next">' esc(t('gears')) '</h3><table><thead><tr>' heads '</tr></thead><tbody>' body ...
    '</tbody></table><p class="note">' esc(t('gears_note')) '</p>'];
end

function c = cells(g, t, lang)
% The numbers of one gear of one design as texts.
c = repmat({'—'}, 1, 4);
if isempty(g)
    return
end
states = {'pass', 'pass'; 'finding', 'fail'; 'not_evaluated', 'not_evaluated'};
c{1} = gbd.ui.amountText(round(g.f), 'Hz', lang);
c{4} = gbd.ui.str(['auditpage_word_' states{strcmp(states(:, 1), g.state), 2}], lang);
if isinf(g.away)
    c{2} = t('no_resonance');
    return
end
c{2} = t('inside');
if g.away > 0
    c{2} = gbd.ui.withUnit(gbd.ui.fmtShort(g.away, lang), '%', lang);
end
c{3} = gbd.ui.fmtShort(g.safety, lang);
if g.safety >= 99
    c{3} = gbd.ui.str('audit_gear_cure_above', lang);
end
end

function r = rowOf(A, id)
% The row of condition id in the full check A, [] without one.
r = [];
if ~isempty(A)
    r = A.rows(strcmp({A.rows.id}, id));
end
end
