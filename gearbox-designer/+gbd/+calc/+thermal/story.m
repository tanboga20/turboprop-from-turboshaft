function Y = story(in, out)
%STORY What the temperature calculation does, step by step, for its report.
%   Y = gbd.calc.thermal.story(in, out) for the inputs in and their result out
%   (gbd.calc.thermal.compute), with the fields of gbd.calc.bolt.story: lead, purpose, steps,
%   meaning, limits, unused. The clearance is shown for the bearing or gear pair of the headline, the
%   contact for the hottest gear pair; the table of results has every other one.
%   gbd.report.calcDocument writes the report from it. The texts: data/strings/storythermal.csv.

s = gbd.calc.step();
ids = {out.rows.id};
row = @(id) out.rows(strcmp(ids, id));
lead = say('storythermal_lead_none');
if any(strcmp(ids, 'Q_loss'))                            % a network that was solved
    causes = out.rows(startsWith(ids, 'Q_') & ~ismember(ids, {'Q_loss', 'Q_oil'}));
    s(end + 1) = gbd.calc.step(say('storythermal_1_title'), say('storythermal_1_text'), ...
        strjoin(strcat('«', {causes.symbol}, '»'), ' + '), 'Q_loss');
    s(end + 1) = gbd.calc.step(say('storythermal_2_title'), say('storythermal_2_text'), ...
        '«T_{in}» + «q_{oil}»/100 «P_V»/«w»', '', say('storythermal_balance_source'), 'Symbol', 'T_{sump}', 'Unit', '°C', ...
        'Label', say('storythermal_2_label'));
    s(end + 1) = gbd.calc.step(say('storythermal_3_title'), say('storythermal_3_text'));

    terms = out.rows(startsWith(ids, 'term'));
    main = find(startsWith(ids, {'play', 'backlash'}));
    if ~isempty(terms)
        kind = 'play';
        sign = ' - ';
        if startsWith(terms(1).symbol, 'j')
            [kind, sign] = deal('backlash', ' + ');
        end
        total = terms(1).value + (1 - 2 * strcmp(kind, 'play')) * sum([terms(2:end).value]);
        main = main(startsWith(ids(main), kind));
        [~, k] = min(abs([out.rows(main).value] - total));
        q = out.rows(main(k));
        name = {extractAfter(q.label_tr, ', '), extractAfter(q.label_en, ', ')};
        s(end + 1) = gbd.calc.step(say(['storythermal_4_title_' kind]), say(['storythermal_4_text_' kind], name), ...
            strjoin(strcat('«', {terms.symbol}, '»'), sign), q.id);
        h = out.headline;
        if isfinite(h.value)
            key = ['storythermal_lead_' kind];
            if h.value < 0
                key = [key '_gone'];
            end
            lead = say(key, name, gbd.calc.shared.short(abs(h.value)), h.unit);
        end
    end

    contact = out.rows(startsWith(ids, 'contact'));
    if ~isempty(contact)
        [~, k] = max([contact.value]);
        q = contact(k);
        flash = row(strrep(q.id, 'contact', 'flash'));
        tooth = say('storythermal_5_tooth');
        s(end + 1) = gbd.calc.step(say('storythermal_5_title'), say('storythermal_5_text'), ['«T_M» + «' flash.symbol '»'], q.id, ...
            say('storythermal_5_source'), 'Values', [{'T_M', q.value - flash.value, '°C'}, tooth]);
    end
end

[tr, en] = pair(say('storythermal_purpose_1'), say('storythermal_purpose_2'));
Y = struct('lead_tr', lead{1}, 'lead_en', lead{2}, 'purpose_tr', {tr}, 'purpose_en', {en}, 'steps', s, 'meaning', struct(), 'limits_tr', '', 'limits_en', '', ...
    'unused', {{}});
for id = {out.checks.id}
    Y.meaning.(id{1}) = gbd.calc.meaning(['storythermal_' id{1}]);
end
[Y.limits_tr, Y.limits_en] = pair(say('storythermal_limit_1'), say('storythermal_limit_2'), say('storythermal_limit_3'));
if isequal(in.liner_mm, 0)
    Y.unused = {'liner_pm'};
end
end

function [tr, en] = pair(varargin)
% The texts {tr, en} as a list per language.
tr = cellfun(@(t) t{1}, varargin, 'UniformOutput', false);
en = cellfun(@(t) t{2}, varargin, 'UniformOutput', false);
end

function t = say(key, varargin)
t = gbd.calc.shared.say(key, varargin{:});
end
