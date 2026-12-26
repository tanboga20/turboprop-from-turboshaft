function Y = story(in, out)
%STORY What the calculation of the warm housing does, step by step, for its report.
%   Y = gbd.calc.housingtherm.story(in, out) for the inputs in and their result out
%   (gbd.calc.housingtherm.compute), with the fields of gbd.calc.bolt.story: lead, purpose,
%   steps, meaning, limits, unused. The simple rule is shown for the first seat, the share of the
%   allowance for the gear pair of the headline; the table of results has every other one.
%   gbd.report.calcDocument writes the report from it. The texts:
%   data/strings/storyhousingtherm.csv.

s = gbd.calc.step();
ids = {out.rows.id};
row = @(id) out.rows(strcmp(ids, id));
if any(strcmp(ids, 'Tmean'))                             % a housing that was solved
    s(end + 1) = gbd.calc.step(say('storyhousingtherm_1_title'), say('storyhousingtherm_1_text'));
    seat = in.seats(find(~cellfun(@isempty, in.seats.part) & ~ismember(in.seats.role, {'pass', 'relief'}), 1), :);
    k = sscanf(ids{find(startsWith(ids, 'grow'), 1)}, 'grow%d');
    T = row(sprintf('T%d', k));
    D = say('storyhousingtherm_D');
    s(end + 1) = gbd.calc.step(say('storyhousingtherm_2_title'), say('storyhousingtherm_2_text'), ...
        ['1000 «\alpha» «D» («' T.symbol '» - «T_{0}»)'], '', say('storyhousingtherm_2_source'), 'Symbol', ...
        sprintf('\\Delta D_{%d,0}', k), 'Unit', 'µm', 'Label', say('storyhousingtherm_2_label'), ...
        'Values', [{'D', seat.D_mm, 'mm'}, D]);
    n = numel(find(startsWith(ids, 'share')));
    if n > 0
        [~, k] = max([out.rows(startsWith(ids, 'share')).value]);
        m = in.meshes(~cellfun(@isempty, in.meshes.a) & ~startsWith(in.meshes.b, 'ring') & isfinite(in.meshes.dir_deg), :);
        f = row(sprintf('f%d', k));
        q = f.value * m.c_gb(k) / (2 * m.w_Nmm(k));
        [w, c, K] = deal(say('storyhousingtherm_w'), say('storyhousingtherm_c'), say('storyhousingtherm_K'));
        values = {'w', m.w_Nmm(k), 'N/mm', w{:}; 'c_{\gamma\beta}', m.c_gb(k), 'N/(mm·µm)', c{:}; 'K_{H\beta}', m.KHb(k), '–', K{:}};
        tpl = ['100 «' f.symbol '» «c_{\gamma\beta}»/(2 «w»)/(«K_{H\beta}» - 1)'];
        if q >= 1
            tpl = ['100 (sqrt(4 «' f.symbol '» «c_{\gamma\beta}»/(2 «w»)) - 1)/(«K_{H\beta}» - 1)'];
        end
        s(end + 1) = gbd.calc.step(say('storyhousingtherm_3_title'), say('storyhousingtherm_3_text'), tpl, sprintf('share%d', k), ...
            {'', ''}, 'Values', values);
    end
end

lead = say('storyhousingtherm_lead_none');
if isfinite(out.headline.value)
    key = 'storyhousingtherm_lead';
    if out.headline.value > 100
        key = 'storyhousingtherm_lead_over';
    end
    lead = say(key, gbd.calc.shared.short(out.headline.value));
end

[tr, en] = pair(say('storyhousingtherm_purpose_1'), say('storyhousingtherm_purpose_2'));
Y = struct('lead_tr', lead{1}, 'lead_en', lead{2}, 'purpose_tr', {tr}, 'purpose_en', {en}, 'steps', s, 'meaning', struct(), 'limits_tr', '', 'limits_en', '', ...
    'unused', {{}});
for id = {out.checks.id}
    Y.meaning.(id{1}) = gbd.calc.meaning(['storyhousingtherm_' id{1}]);
end
[Y.limits_tr, Y.limits_en] = pair(say('storyhousingtherm_limit_1'), say('storyhousingtherm_limit_2'));
end

function [tr, en] = pair(varargin)
% The texts {tr, en} as a list per language.
tr = cellfun(@(t) t{1}, varargin, 'UniformOutput', false);
en = cellfun(@(t) t{2}, varargin, 'UniformOutput', false);
end

function t = say(key, varargin)
t = gbd.calc.shared.say(key, varargin{:});
end
