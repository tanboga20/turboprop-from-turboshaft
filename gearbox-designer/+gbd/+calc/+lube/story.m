function Y = story(in, out)
%STORY What the lubrication system calculation does, step by step, for its report.
%   Y = gbd.calc.lube.story(in, out) for the inputs in and their result out
%   (gbd.calc.lube.compute), with the fields of gbd.calc.bolt.story: lead, purpose, steps,
%   meaning, limits, unused. The flow is shown for the item with the most heat; the table
%   of results has every item. gbd.report.calcDocument writes the report from it. The
%   texts: data/strings/storylube.csv.

none = {'', ''};
has = @(id) any(strcmp({out.rows.id}, id));
s = gbd.calc.step();
way = @(title, text, tpl, symbol, unit, label, values) gbd.calc.step(title, text, tpl, '', ...
    say('storylube_balance_source'), 'Symbol', symbol, 'Unit', unit, 'Label', say(['storylube_' label]), 'Values', values);

if has('Q_need')                                        % a valid system: every value is there
    t = in.lube_heat(in.lube_heat.count > 0, :);
    oil = gbd.calc.shared.oil(char(in.lube_oil), in.Tin_C + in.dT_K / 2);
    cp = {'c_p', oil.cp, 'J/(kg·K)', gbd.ui.str('storylube_cp', 'tr'), gbd.ui.str('storylube_cp', 'en')};

    % ---- the flow of the item with the most heat
    fed = find(t.kind <= 3);
    [~, k] = max(t.heat_W(fed));
    if ~isempty(k)
        k = fed(k);
        heat = {'P_k', t.heat_W(k), 'W', gbd.ui.str('storylube_heat', 'tr'), gbd.ui.str('storylube_heat', 'en')};
        s(end + 1) = way(say('storylube_1_title'), say('storylube_1_text', k), '60000 «P_k»/(«\rho» «c_p» «\Delta T»)', ...
            'Q_{k}', 'L/min', 'Qk', [heat; cp]);
    end
    s(end + 1) = gbd.calc.step(none, say('storylube_1_jet'), '«C_d» sqrt(2000 «\Delta p_{jet}»/«\rho»)', 'v_jet');

    % ---- the flow of the system
    ids = {out.rows.id};
    items = out.rows(~cellfun(@isempty, regexp(ids, '^Q_\d+$')));
    s(end + 1) = gbd.calc.step(say('storylube_2_title'), say('storylube_2_text'), ...
        strjoin(strcat('«', {items.symbol}, '»'), ' + '), 'Q_jets');
    s(end + 1) = gbd.calc.step(none, say('storylube_2_need'), '(«Q_{jet}» + «Q_{ext}») (1 + «s_{leak}»/100)', 'Q_need');
    s(end + 1) = gbd.calc.step(none, say('storylube_2_pump'), '«k_p» «Q»', 'Q_pump');

    % ---- the lines
    s(end + 1) = gbd.calc.step(say('storylube_3_title'), say('storylube_3_text'), speed('Q_p', 'd_s'), 'v_s');
    s(end + 1) = gbd.calc.step(none, none, speed('Q', 'd_p'), 'v_p');
    s(end + 1) = gbd.calc.step(none, none, speed('Q', 'd_r'), 'v_r');

    % ---- the pumps
    s(end + 1) = gbd.calc.step(say('storylube_4_title'), say('storylube_4_text'), ...
        '«\Delta p_{jet}» + «\Delta p_p» + «\Delta p_{comp}»', 'dp_pump', say('storylube_balance_source'));
    s(end + 1) = gbd.calc.step(none, say('storylube_4_size'), '1000 «Q_p»/(«n_p» «\eta_v»)', 'V_d');
    s(end + 1) = gbd.calc.step(none, say('storylube_4_power'), '«\Delta p» «Q_p»/(60000 «\eta_v» «\eta_{hm}»)', 'P_sup');
    s(end + 1) = gbd.calc.step(none, say('storylube_4_scavenge'), '«\Delta p_{sc}» «k_s» «Q_p»/(60000 «\eta_s»)', 'P_scav');

    % ---- the heat and the cooler
    if out.rows(strcmp(ids, 'Q_house')).value > 0
        s(end + 1) = gbd.calc.step(say('storylube_5_title'), say('storylube_5_house'), ...
            '«k» «A» («T_{in}» + «\Delta T»/2 - «T_{air}»)/1000', 'Q_house');
        s(end + 1) = gbd.calc.step(none, say('storylube_5_text'), '«Q_{heat}» + «P_{pumps}» - «Q_h»', 'Q_cool', ...
            say('storylube_balance_source'));
    else
        s(end + 1) = gbd.calc.step(say('storylube_5_title'), say('storylube_5_text'), ...
            '«Q_{heat}» + «P_{pumps}» - «Q_h»', 'Q_cool', say('storylube_balance_source'));
    end
    if has('eps') && out.rows(strcmp(ids, 'Q_cool')).value > 0
        s(end + 1) = way(none, say('storylube_5_mass'), '«Q» «\rho»/60000', 'm_{oil}', 'kg/s', 'moil', cell(0, 5));
        s(end + 1) = gbd.calc.step(none, say('storylube_5_hot'), '«T_{in}» + 1000 «Q_c»/(«m_{oil}» «c_p»)', 'T_hot', ...
            none, 'Values', cp);
        s(end + 1) = way(none, say('storylube_5_small'), 'min(«m_{oil}» «c_p», 1007 «m_{air}»)', 'C_{min}', 'W/K', 'Cmin', cp);
        s(end + 1) = gbd.calc.step(none, say('storylube_5_eps'), ...
            '1000 «Q_c»/(«C_{min}» («T_{hot}» - «T_{air}»))', 'eps');
        s(end + 1) = gbd.calc.step(none, say('storylube_5_UA'), '«NTU» «C_{min}»', 'UA');
    end

    % ---- the tank
    s(end + 1) = gbd.calc.step(say('storylube_6_title'), say('storylube_6_text'), '«Q_p» «t_{dw}»/60', 'V_dwell');
    s(end + 1) = gbd.calc.step(none, none, '«q_c» «t_f»', 'V_cons');
    s(end + 1) = gbd.calc.step(none, say('storylube_6_tank'), ...
        '(«V_{dw}» + «V_{line}» + «V_{cons}» + «V_h» + «V_{res}»)/(1 - «s_{exp}»/100)', 'V_tank');
end

Y = struct();
t = say('storylube_lead_none');
if has('Q_need')
    value = @(id) gbd.calc.shared.short(out.rows(strcmp({out.rows.id}, id)).value);
    t = say('storylube_lead', value('Q_need'), value('Q_cool'));
    failed = {out.checks(strcmp({out.checks.state}, 'finding')).id};
    if any(startsWith(failed, 'v_'))
        t = strcat(t, {' '}, say('storylube_lead_pipe'));
    end
    if ~strcmp(out.checks(strcmp({out.checks.id}, 'cooler')).state, 'pass')
        t = strcat(t, {' '}, say('storylube_lead_cooler'));
    end
end
[Y.lead_tr, Y.lead_en] = t{:};
[Y.purpose_tr, Y.purpose_en] = pair(say('storylube_purpose_1'), say('storylube_purpose_2'));
Y.steps = s;
for id = {'v_suction', 'v_pressure', 'v_return', 'cooler'}
    Y.meaning.(id{1}) = gbd.calc.meaning(['storylube_' id{1}]);
end
[Y.limits_tr, Y.limits_en] = pair(say('storylube_limit_1'), say('storylube_limit_2'));
Y.unused = {};
end

function tpl = speed(Q, d)
% The mean speed [m/s] of the flow Q [L/min] in a pipe of the bore d [mm].
tpl = sprintf('4*10^6 «%s»/(60000 π «%s»^2)', Q, d);
end

function [tr, en] = pair(varargin)
% The texts {tr, en} as a list per language.
tr = cellfun(@(t) t{1}, varargin, 'UniformOutput', false);
en = cellfun(@(t) t{2}, varargin, 'UniformOutput', false);
end

function t = say(key, varargin)
t = gbd.calc.shared.say(key, varargin{:});
end
