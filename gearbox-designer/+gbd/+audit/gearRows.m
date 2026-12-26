function [x, G] = gearRows(res, parts)
%GEARROWS The vibration of the gear bodies as checks of the full check.
%   x = gbd.audit.gearRows(res, parts): res a design (gbd.run), parts those of its gbd.cad.partPlan. One
%   check (gbd.audit.result, tool 'design.audit', id 'gear_modes') per kind of gear: the lowest safety
%   against fatigue in a resonance, over the speeds the gearbox runs at for long and need beyond them
%   (gbd.calc.gearbody.compute). Below the limit in the most likely case too it is a finding. Below it
%   in the worst case only it is not evaluated: nobody has published the damping of a running gear body,
%   and the reason says how much of it would be enough. The same holds for a resonance beside these
%   speeds: neither the calculation of a frequency nor the speed is that exact. detail_tr and detail_en
%   hold the picture, what would help, a table of all gears and the fields that try other thicknesses
%   (gbd.tools.design.AuditPage).
%   [x, G] = ... also gives the numbers of each kind of gear, for the comparison of two designs
%   (gbd.audit.changes), a struct array with the fields
%     id, name_tr, name_en   of the part
%     state      that of its check, 'pass', 'finding' or 'not_evaluated'
%     f          natural frequency of the resonance that decides [Hz]; the lowest one of a gear whose teeth
%                push at lower frequencies only
%     away       distance of that resonance from the speed range [%], 0 inside it; Inf for such a gear
%     safety     safety against fatigue there in the worst case [-]

say = @gbd.calc.shared.say;
DETAIL = {'detail_tr', 'detail_en'};
R = gbd.calc.gearbody.compute(res, parts);
x = gbd.audit.result();
G = struct('id', {}, 'name_tr', {}, 'name_en', {}, 'state', {}, 'f', {}, 'away', {}, 'safety', {});
every = arrayfun(@(g) gbd.calc.gearbody.cures(g, R), R.gears, 'UniformOutput', false);
chosen = cellfun(@advised, every, 'UniformOutput', false);
form = {formOf(res, R.gears, [chosen{:}], 'tr'), formOf(res, R.gears, [chosen{:}], 'en')};
for i = 1:numel(R.gears)
    [g, cures] = deal(R.gears(i), every{i});
    set = struct('k', g.part, 'label_tr', g.name_tr, 'label_en', g.name_en);
    m = g.M(g.worst.mode);
    state = 'finding';
    value = g.worst.safety;
    if g.worst.away >= R.need                          % they do not meet: the safety at the nearest speed
        value = g.worst.now;
    end
    n = struct('id', g.id, 'name_tr', g.name_tr, 'name_en', g.name_en, 'state', '', 'f', g.worst.f_mode, ...
        'away', g.worst.away, 'safety', value);
    if g.lowest > (1 + R.need / 100) * g.top
        why = say('audit_reason_gear_above', round(g.lowest), round(g.top));
        [n.f, n.away] = deal(g.lowest, Inf);
    elseif g.worst.away >= R.need
        why = say('audit_reason_gear_away', round(g.worst.f_mode), short(g.worst.away));
    else
        args = {short(g.worst.safety), short(R.safe)};
        switch g.state
            case 'finding'
                value = g.worst.best;
                args{1} = short(value);
            case {'near', 'unsure'}
                args{3} = capped(g.worst.best);
        end
        why = say(['audit_reason_gear_' g.state], short(100 * g.worst.at), kindOf(m), round(g.worst.f_mode), args{:});
    end
    if strcmp(g.state, 'pass')
        state = 'pass';
    else
        why = strcat(why, {' '}, settled(g, cures));
    end
    c = gbd.calc.check('gear_modes', say('audit_check_gear_modes'), state, min(value, 99), R.safe, '–', why);
    y = gbd.audit.result('design.audit', set, '', c, repmat({'gear_modes'}, 1, any(strcmp(g.state, {'near', 'unsure'}))));
    x = [x, y]; %#ok<AGROW>
    n.state = y.state;
    G(end + 1) = n; %#ok<AGROW>
end
for j = 1:2                                                % the same table and fields in the row of every gear
    common = [listed(G, chosen, R.safe, j), form{j}];
    for i = 1:numel(R.gears)
        x(i).(DETAIL{j}) = [shown(R.gears(i), R, every{i}, j), common];
    end
end
end

function s = shown(g, R, cures, j)
% The picture with a sentence that says how to read it, and the cures of this gear.
langs = {'tr', 'en'};
s = '';
if ~isempty(g.worst) && g.lowest <= (1 + R.need / 100) * g.top
    s = ['<p>' word('audit_gear_how', j) '</p>' gbd.calc.gearbody.picture(g, R, langs{j})];
end
for c = cures
    text = {c.text_tr, c.text_en};
    s = [s '<p>' gbd.ui.esc(text{j}) '</p>']; %#ok<AGROW>
end
end

function s = listed(G, chosen, safe, j)
% All gears of the design with their safety, result and lightest cure: the row shows only one of them.
STATES = struct('pass', 'pass', 'finding', 'fail', 'not_evaluated', 'not_evaluated');
s = '';
for i = 1:numel(G)
    [safety, help] = deal(word('comparepage_trial_no_resonance', j), '—');
    if isfinite(G(i).away)
        v = capped(G(i).safety);
        safety = v{j};
    end
    if ~strcmp(G(i).state, 'pass')
        help = word('audit_reason_gear_no_cure', j);
        if ~isempty(chosen{i})
            text = {chosen{i}.text_tr, chosen{i}.text_en};
            help = gbd.ui.esc(text{j});
        end
    end
    names = {G(i).name_tr, G(i).name_en};
    s = [s sprintf('<tr><td>%s</td><td>%s</td><td>%s</td><td>%s</td></tr>', gbd.ui.esc(names{j}), safety, ...
        word(['auditpage_word_' STATES.(G(i).state)], j), help)]; %#ok<AGROW>
end
heads = cellfun(@(id) ['<th>' word(id, j) '</th>'], {'comparepage_trial_gear', 'comparepage_trial_safety', 'comparepage_trial_result', ...
    'audit_gear_all_advice'}, 'UniformOutput', false);
s = ['<p><b>' word('audit_gear_all_head', j) '</b> ' word('audit_gear_all_note', j, short(safe)) '</p><table class="all"><thead><tr>' ...
    strjoin(heads, '') '</tr></thead><tbody>' s '</tbody></table>'];
end

function s = formOf(res, gears, cures, lang)
% The thicknesses the user can set, each with a field, and the button that calculates the design anew
% with them. A field holds the largest value the advice of any gear asks for, else the present one.
% data-mm has what one unit of the field is in this design [mm]: the modules, or the face widths.
j = 1 + strcmp(lang, 'en');
now = structfun(@(v) round(v, 3), gbd.arch.gearBody(res.R.in), 'UniformOutput', false);
B = [gears.body];
unit = struct('planet_rim_m', [B(startsWith({gears.id}, 'planet')).m], 'ring_rim_m', [B(startsWith({gears.id}, 'ring')).m], ...
    'web_ratio', [B(~cellfun(@isempty, {B.web})).width]);
[s, some] = deal('', false);
for id = reshape(fieldnames(now), 1, [])
    mm = unique(round(unit.(id{1}), 3), 'stable');
    if isempty(mm)
        continue                                       % the design has no such part
    end
    v = [cures(strcmp({cures.input}, id{1})).value];
    some = some || ~isempty(v);
    kind = 'module';
    if strcmp(id{1}, 'web_ratio')
        kind = 'width';
    end
    s = [s sprintf(['<p class="line"><span>%s</span><span><input class="num" data-in="%s" data-mm="%s" value="%s" aria-label="%s"> %s ' ...
        '<span class="mm"></span> <span class="muted">%s</span></span></p>'], word(['audit_gear_form_' id{1}], j), id{1}, ...
        strjoin(compose('%.10g', mm), '|'), gbd.ui.fmt(max([v, now.(id{1}) * isempty(v)]), lang), word(['audit_gear_form_' id{1}], j), ...
        word(['audit_gear_form_' kind], j), word('audit_gear_form_now', j, gbd.ui.fmt(now.(id{1}), lang)))]; %#ok<AGROW>
end
if isempty(s)
    return
end
from = {'audit_gear_form_present', 'audit_gear_form_advised'};
s = [sprintf('<div class="try" data-lang="%s"><p><b>%s</b> %s</p>', lang, word('audit_gear_form_head', j), word(from{1 + some}, j)) s ...
    sprintf('<p><button class="apply" data-trial="gear_modes">%s</button></p><p class="muted">%s</p></div>', ...
    word('audit_gear_try', j), word('audit_gear_form_hint', j))];
end

function s = word(id, j, varargin)
% A text of the page in language j as HTML.
both = gbd.calc.shared.say(id, varargin{:});
s = gbd.ui.esc(both{j});
end

function c = advised(cures)
% The cure the row names: the lightest one. Another number of teeth adds no mass here, but the mate and the ratio
% have to be calculated again, so it comes last.
body = cures(~strcmp({cures.id}, 'teeth'));
c = cures(1:min(1, end));
if ~isempty(body)
    [~, k] = min([body.mass_kg]);
    c = body(k);
end
end

function t = settled(g, cures)
% What is not known, which size would be safe and what it costs.
say = @gbd.calc.shared.say;
if g.damping < 1
    t = say('audit_reason_gear_damping', short(100 * g.damping));
else
    t = say('audit_reason_gear_undamped');
end
if isempty(cures)
    t = strcat(t, {' '}, say('audit_reason_gear_no_cure'));
    return
end
c = advised(cures);
args = {short(c.from), short(c.size), short(c.mass_kg)};
args([strcmp(c.id, 'ring'), false, strcmp(c.id, 'teeth')]) = [];
t = strcat(t, {' '}, say(['audit_reason_gear_advice_' c.id], args{:}));
if numel(cures) > 1
    t = strcat(t, {' '}, say('audit_reason_gear_more'));
end
end

function t = kindOf(m)
% The kind of wave in words.
if m.D < 2
    t = gbd.calc.shared.say(sprintf('audit_gear_waves_%d', m.D));
else
    t = gbd.calc.shared.say('audit_gear_waves', {sprintf('%d', m.D), sprintf('%d', m.D)});
end
end

function t = capped(v)
% A safety in both languages; above 99 it only means that no resonance counts.
t = short(v);
if v >= 99
    t = gbd.calc.shared.say('audit_gear_cure_above');
end
end

function t = short(v)
t = {gbd.ui.fmtShort(v, 'tr'), gbd.ui.fmtShort(v, 'en')};
end
