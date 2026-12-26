function x = gearRows(res, parts)
%GEARROWS The vibration of the gear bodies as checks of the full check.
%   x = gbd.audit.gearRows(res, parts): res a design (gbd.run), parts those of its gbd.cad.partPlan. One
%   check (gbd.audit.result, tool 'design.audit', id 'gear_modes') per kind of gear: the lowest safety
%   against fatigue in a resonance, over the speeds the gearbox runs at for long and need beyond them
%   (gbd.calc.gearbody.compute). Below the limit in the most likely case too it is a finding. Below it
%   in the worst case only it is not evaluated: nobody has published the damping of a running gear body,
%   and the reason says how much of it would be enough. The same holds for a resonance beside these
%   speeds: neither the calculation of a frequency nor the speed is that exact. detail_tr and detail_en
%   hold the picture and what would help.

say = @gbd.calc.shared.say;
R = gbd.calc.gearbody.compute(res, parts);
x = gbd.audit.result();
for g = R.gears
    set = struct('k', g.part, 'label_tr', g.name_tr, 'label_en', g.name_en);
    m = g.M(g.worst.mode);
    state = 'finding';
    value = g.worst.safety;
    if g.worst.away >= R.need                          % they do not meet: the safety at the nearest speed
        value = g.worst.now;
    end
    if g.lowest > (1 + R.need / 100) * g.top
        why = say('audit_reason_gear_above', round(g.lowest), round(g.top));
    elseif g.worst.away >= R.need
        why = say('audit_reason_gear_away', round(g.worst.f_mode), short(g.worst.away));
    else
        n = {short(g.worst.safety), short(R.safe)};
        switch g.state
            case 'finding'
                value = g.worst.best;
                n{1} = short(value);
            case {'near', 'unsure'}
                n{3} = short(min(g.worst.best, 99));
        end
        why = say(['audit_reason_gear_' g.state], short(100 * g.worst.at), kindOf(m), round(g.worst.f_mode), n{:});
    end
    cures = gbd.calc.gearbody.cures(g, R);
    if strcmp(g.state, 'pass')
        state = 'pass';
    else
        why = strcat(why, {' '}, settled(g, cures));
    end
    c = gbd.calc.check('gear_modes', say('audit_check_gear_modes'), state, min(value, 99), R.safe, '–', why);
    y = gbd.audit.result('design.audit', set, '', c, repmat({'gear_modes'}, 1, any(strcmp(g.state, {'near', 'unsure'}))));
    [y.detail_tr, y.detail_en] = deal(shown(g, R, cures, 1), shown(g, R, cures, 2));
    x = [x, y]; %#ok<AGROW>
end
end

function s = shown(g, R, cures, j)
% The picture with a sentence that says how to read it, then the cures of this gear, each that an input
% of the design can take with the button that tries it (gbd.tools.design.AuditPage).
langs = {'tr', 'en'};
T = @(both) strrep(strrep(both{j}, '&', '&amp;'), '<', '&lt;');
s = '';
if ~isempty(g.worst) && g.lowest <= (1 + R.need / 100) * g.top
    s = ['<p class="line">' T(gbd.calc.shared.say('audit_gear_how')) '</p>' gbd.calc.gearbody.picture(g, R, langs{j})];
end
for c = cures
    button = '';
    if ~isempty(c.input)
        button = sprintf(' <button class="plain" data-try="gear_modes|%s|%.10g">%s</button>', c.input, c.value, ...
            T(gbd.calc.shared.say('audit_gear_try')));
    end
    s = [s '<p class="line">' T({c.text_tr, c.text_en}) button '</p>']; %#ok<AGROW>
end
without = cellfun(@isempty, {cures.input});
if any(without) && ~all(without)
    s = [s '<p class="line muted">' T(gbd.calc.shared.say('audit_gear_no_input')) '</p>'];
elseif any(without & strcmp({cures.id}, 'web'))              % the part editor takes the web of a wheel
    s = [s '<p class="line muted">' T(gbd.calc.shared.say('audit_gear_web_editor')) '</p>'];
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
k = find(ismember({cures.id}, {'rim', 'planet', 'web'}), 1);         % what the inputs of the design can take
c = cures(max([k, 1]));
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

function t = short(v)
t = {gbd.ui.fmtShort(v, 'tr'), gbd.ui.fmtShort(v, 'en')};
end
