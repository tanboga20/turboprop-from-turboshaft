classdef FoundDesigns < handle
%FOUNDDESIGNS The designs a search found, side by side: what each gains and loses, and what more mass buys.
%   V = gbd.tools.design.FoundDesigns(parent, onPress) puts the cards in parent, a grid layout;
%   V.Cards and V.Steps are the parts the page places (gbd.tools.HtmlPart): the cards of the
%   designs, and the table of the mass steps.
%
%   show(V, F, res, checkOf, lang)   the designs of F (gbd.goal.search, or gbd.goal.others); res
%        the design the app shows now, whose card is marked; checkOf(d) the full check of a
%        design of F ([] for none), whose state stands on its card
%   n = count(V)                     how many cards are shown
%   A card has the drawing of the arrangement, why it is on the list, its mass and its value for
%   the goal, the state of its check, what it gains and what it loses against the lightest design
%   in numbers, why it was chosen, and "Bu tasarımı seç". onPress(name) gets 'choose:<k>', k the
%   number of the design in F.designs. The Results page and the Goals page use it.

    properties (SetAccess = private)
        Cards
        Steps
    end

    properties (Access = private)
        F = []
    end

    methods
        function V = FoundDesigns(parent, onPress)
            V.Cards = gbd.tools.HtmlPart(parent, onPress);
            V.Steps = gbd.tools.HtmlPart(parent, onPress);
        end

        function n = count(V)
            n = 0;
            if ~isempty(V.F)
                n = numel(V.F.designs);
            end
        end

        function show(V, F, res, checkOf, lang)
            V.F = F;
            [cards, steps] = deal('');
            if ~isempty(F) && ~isempty(F.designs)
                now = '';
                if ~isempty(res) && isequal(res.ok, true)
                    now = gbd.audit.designKey(res, false);
                end
                parts = arrayfun(@(k) card(F, k, now, checkOf, lang), 1:numel(F.designs), 'UniformOutput', false);
                cards = ['<p class="muted">' gbd.ui.esc(gbd.ui.str('mass_list_estimate', lang)) '</p><div class="grid">' parts{:} '</div>'];
                if ~isempty(F.steps)
                    steps = stepsHtml(F, lang);
                end
            end
            n = count(V);
            show(V.Cards, cards, css(), @(w) 36 + 395 * ceil(n / max(1, floor(w / 268))));
            show(V.Steps, steps, css(), @(w) 60 + 36 * (numel(steps) > 0) * 5);
        end
    end
end

function s = card(F, k, now, checkOf, lang)
T = @(key) gbd.ui.str(key, lang);
esc = @gbd.ui.esc;
d = F.designs(k);
C = gbd.arch.catalog();
a = gbd.arch.byCode(C, d.arch);
w = a.describe(d.L, lang);
isNow = strcmp(now, gbd.audit.designKey(d, false));
img = '';
if any(strcmp({gbd.ui.choiceCards('architecture').options.drawing}, ['architecture_' d.arch]))
    img = ['<img alt="" src="' gbd.ui.choiceCards('architecture', ['architecture_' d.arch]) '">'];
end
roles = unique(cellfun(@(r) roleText(r, lang), d.roles, 'UniformOutput', false), 'stable');
v = gbd.audit.verdict(checkOf(d));
figures = figure_(gbd.ui.amountText(d.mass, 'kg', lang, 3), T('goal_measure_mass'));
if ~any(strcmp(F.goal.id, {'mass', 'mix'}))
    figures = [figure_(gbd.ui.amountText(d.value, F.goal.unit, lang, 3), T(['goal_measure_' F.goal.id])) figures];
end
if d.is_reference
    body = ['<p class="muted">' esc(T('goalpage_reference')) '</p>'];
else
    body = [tradeList(d.X.trade, 1, 'goalpage_gain', lang), tradeList(d.X.trade, -1, 'goalpage_lose', lang)];
end
why = ['<details><summary>' esc(T('goalpage_why')) '</summary><p>' gbd.ui.prose(d.X.(['why_' lang]), 'html') '</p></details>'];
if isNow
    button = ['<p class="now">' esc(T('goalpage_now')) '</p>'];
else
    button = sprintf('<button class="choose" data-click="choose:%d" title="%s">%s</button>', k, esc(T('goalpage_choose_tip')), ...
        esc(T('goalpage_choose')));
end
s = sprintf(['<div class="card%s">%s<p class="role">%s</p><p class="name">%s</p><p class="teeth">%s<br>%s</p>' ...
    '<div class="figures">%s</div><p><span class="badge %s" title="%s">%s</span></p>%s%s%s</div>'], ...
    repmat(' chosen', 1, isNow), img, esc(strjoin(roles, '. ')), gbd.ui.prose(w.name, 'html'), gbd.ui.prose(w.teeth, 'html'), ...
    gbd.ui.prose(w.modules, 'html'), figures, v.tone, esc(v.(['text_' lang])), esc(v.(['name_' lang])), body, why, button);
end

function s = figure_(value, name)
s = ['<div><b>' gbd.ui.esc(value) '</b><span>' gbd.ui.esc(name) '</span></div>'];
end

function s = roleText(role, lang)
T = @(key) gbd.ui.str(key, lang);
if startsWith(role, 'step_') && ~strcmp(role, 'step_free')
    s = sprintf(T('goalpage_role_step'), gbd.ui.amountText(str2double(role(6:end)), '%', lang));
elseif strcmp(role, 'step_free')
    s = T('goalpage_role_free');
else
    s = T(['goalpage_role_' role]);
end
end

function s = tradeList(trade, sign, key, lang)
% What a design gains (sign 1) or loses (-1) against the lightest one, a line per measure.
T = @(k) gbd.ui.str(k, lang);
mine = trade([trade.better] == sign);
if isempty(mine)
    items = ['<li class="muted">' gbd.ui.esc(T([key '_none'])) '</li>'];
else
    items = arrayfun(@(t) sprintf('<li>%s: %s</li>', gbd.ui.esc(t.(['name_' lang])), gbd.ui.esc(sprintf(T('goalpage_instead'), ...
        gbd.ui.amountText(t.(orderOf(lang, 1)), t.unit, lang, 3), gbd.ui.amountText(t.(orderOf(lang, 2)), t.unit, lang, 3)))), ...
        mine, 'UniformOutput', false);
    items = [items{:}];
end
class = {'lose', '', 'gain'};
s = sprintf('<p class="head %s">%s</p><ul class="%s">%s</ul>', class{sign + 2}, gbd.ui.esc(T(key)), class{sign + 2}, items);
end

function f = orderOf(lang, k)
% "%1,13 yerine %0,91" names the old value first, "0.91 % instead of 1.13 %" the new one.
f = {'reference', 'value'};
if strcmp(lang, 'en')
    f = flip(f);
end
f = f{k};
end

% ---------------------------------------------------------------- what more mass buys

function s = stepsHtml(F, lang)
T = @(key) gbd.ui.str(key, lang);
esc = @gbd.ui.esc;
[heads, rows, picks] = gbd.tools.design.stepRows(F, lang);
head = cellfun(@(h) ['<th>' esc(h) '</th>'], heads, 'UniformOutput', false);
body = '';
for k = 1:size(rows, 1)
    cells = cellfun(@(c) ['<td>' esc(c) '</td>'], rows(k, 2:end), 'UniformOutput', false);
    button = '';
    if picks(k) > 0
        button = sprintf('<button class="small" data-click="choose:%d">%s</button>', picks(k), esc(T('goalpage_choose')));
    end
    body = [body '<tr><td class="main">' esc(rows{k, 1}) '</td>' cells{:} '<td>' button '</td></tr>']; %#ok<AGROW>
end
s = ['<table><thead><tr>' head{:} '<th></th></tr></thead><tbody>' body '</tbody></table>'];
end

function s = css()
s = ['p{margin:0}.grid{display:grid;gap:12px;grid-template-columns:repeat(auto-fill,minmax(248px,1fr))}' ...
    '.card{position:relative;background:#fff;border:1px solid #cfd6df;border-radius:9px;padding:9px 13px 12px;display:flex;flex-direction:column}' ...
    '.card.chosen{border-color:#1b5ca8;box-shadow:0 0 0 1px #1b5ca8}.card img{display:block;width:150px;aspect-ratio:8/5;margin:0 auto 2px}' ...
    '.role{color:#1b5ca8;font-weight:600;font-size:12.5px}.name{font-weight:650;font-size:14.5px;margin:1px 0}.teeth{color:#5b6675;font-size:12px}' ...
    '.figures{display:flex;gap:18px;margin:7px 0 6px}.figures b{display:block;font-size:19px;font-weight:650;line-height:1.2}.figures span{color:#5b6675;font-size:12px}' ...
    '.badge{font-weight:600;font-size:12px;border-radius:9px;padding:2px 9px;background:#eef0f3;color:#5b6675;display:inline-block}' ...
    '.badge.ok{background:#e3f6ea;color:#16794a}.badge.warn{background:#fff4d9;color:#9a6700}.badge.fail{background:#fdecea;color:#b42318}' ...
    '.head{font-weight:600;margin-top:7px}.head.gain{color:#16794a}.head.lose{color:#b42318}ul{margin:1px 0 0;padding-left:16px}' ...
    'details{margin-top:7px}summary{color:#1b5ca8;font-weight:600;cursor:pointer}details p{color:#3c4858;margin-top:3px}' ...
    'button.choose,button.small{font:600 13px "Segoe UI",Arial,sans-serif;color:#fff;background:#1b5ca8;border:1px solid #1b5ca8;border-radius:6px;cursor:pointer}' ...
    'button.choose{margin-top:auto;padding:7px 12px}button.choose:hover,button.small:hover{background:#164d8d}details+button.choose{margin-top:10px}' ...
    'button.small{padding:3px 10px;font-size:12px;background:#fff;color:#1b5ca8}button.small:hover{color:#fff}' ...
    '.now{color:#1b5ca8;font-weight:600;margin-top:10px;padding:7px 0}.now:before{content:"\2713  "}' ...
    'table{border-collapse:collapse;width:100%;background:#fff;border:1px solid #dfe4ea}th{text-align:left;font-weight:600;color:#5b6675;' ...
    'border-bottom:1px solid #d5dae1;padding:6px 9px;font-size:12px}td{padding:6px 9px;border-bottom:1px solid #eef0f3;color:#3b4654}td.main{color:#1d2733;font-weight:600}'];
end
