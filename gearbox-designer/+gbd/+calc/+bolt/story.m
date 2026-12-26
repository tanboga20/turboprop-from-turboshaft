function Y = story(in, out)
%STORY What the bolted joint calculation does, step by step, for its report.
%   Y = gbd.calc.bolt.story(in, out) for the inputs in and their result out
%   (gbd.calc.bolt.compute) has the fields
%     lead_tr, lead_en         the answer in two or three sentences
%     purpose_tr, purpose_en   what the calculation answers, a paragraph per cell
%     steps      the steps with their formulas (gbd.calc.step)
%     meaning    per check id: pass_tr/en, finding_tr/en and next_tr/en
%     limits_tr, limits_en     what the reader must check besides
%     unused     the inputs this result does not use
%   gbd.report.calcDocument writes the report from it. The texts: data/strings/storybolt.csv.

flange = strcmp(char(in.bolt_mode), 'flange');
custom = strcmp(char(in.friction_class), 'custom');
none = {'', ''};
s = gbd.calc.step();

s(end + 1) = gbd.calc.step(say('storybolt_1_title'), say('storybolt_1_text'), '«d» - 0.6495 «P»', 'd2');
s(end + 1) = gbd.calc.step(none, none, '«d» - 1.2269 «P»', 'd3');
s(end + 1) = gbd.calc.step(none, none, '(«d_2» + «d_3»)/2', 'd0');
s(end + 1) = gbd.calc.step(none, none, 'π «d_0»^2/4', 'As');

s(end + 1) = gbd.calc.step(say('storybolt_2_title'), say('storybolt_2_text'), ...
    '«A_s» «\nu» «R_{p0.2}»/sqrt(1 + 3 (1.5 «d_2»/«d_0» («P»/(π «d_2») + 1.155 «\mu_G»))^2)', 'F_M');

VDI = say('storybolt_thread_source');
s(end + 1) = gbd.calc.step(say('storybolt_3_title'), say('storybolt_3_text'), ...
    'atan(«P»/(π «d_2»)) 180/π', '', VDI, 'Symbol', '\varphi', 'Unit', '°', 'Label', say('storybolt_phi'));
s(end + 1) = gbd.calc.step(none, none, 'atan(«\mu_G»/cos(30°)) 180/π', '', VDI, 'Symbol', '\rho''', ...
    'Unit', '°', 'Label', say('storybolt_rho'));
if isempty(in.DKm_mm)
    Th = gbd.calc.bolt.tables();
    row = Th(Th.size == string(in.thread), :);
    if ~isempty(row)
        dw = say('storybolt_dw');
        dh = say('storybolt_dh');
        s(end + 1) = gbd.calc.step(none, say('storybolt_3_head'), '(«d_{w,min}» + «D_h»)/2', 'DKm', none, 'Values', ...
            {'d_{w,min}', row.dw_min, 'mm', dw{:}; 'D_h', row.Dh_medium, 'mm', dh{:}});
    end
end
s(end + 1) = gbd.calc.step(none, say('storybolt_3_torque'), ...
    '«F_M»/1000 («d_2»/2 * tan(«\varphi»° + «\rho''»°) + «\mu_K» «D_{Km}»/2)', 'M_A');
s(end + 1) = gbd.calc.step(none, say('storybolt_3_short'), ...
    '«F_M»/1000 (0.16 «P» + 0.58 «d_2» «\mu_G» + «\mu_K» «D_{Km}»/2)', 'M_A_apx');

s(end + 1) = gbd.calc.step(say('storybolt_4_title'), say('storybolt_4_text'), '«F_M»/«\alpha_A»', 'F_Mmin');

s(end + 1) = gbd.calc.step(say('storybolt_5_title'), say('storybolt_5_text'), '«\Phi» «F_A»', 'F_SA');
s(end + 1) = gbd.calc.step(none, none, '0.1 «A_s» «R_{p0.2}»', 'F_SAlim');
s(end + 1) = gbd.calc.step(none, say('storybolt_5_total'), '«F_M» + «\Phi» «F_A»', 'F_S');

s(end + 1) = gbd.calc.step(say('storybolt_6_title'), say('storybolt_6_text'), ...
    '«F_{M,min}» - (1 - «\Phi») «F_A»', 'F_KR');
if flange
    s(end + 1) = gbd.calc.step(none, say('storybolt_6_flange'), '2000 «T» «S_H»/(«\mu_T» «n» «D_t»)', 'F_Kreq');
end

[tr, en] = pair(say('storybolt_purpose_1'), say(['storybolt_purpose_' char(ternary(flange, 'flange', 'axial'))]));
Y = struct('purpose_tr', {tr}, 'purpose_en', {en}, 'steps', s, 'meaning', struct(), 'limits_tr', '', ...
    'limits_en', '', 'unused', {{}});
t = leadOf(in, out, flange);
[Y.lead_tr, Y.lead_en] = t{:};
for id = {'bolt_load', 'separation', 'slip'}
    Y.meaning.(id{1}) = gbd.calc.meaning(['storybolt_' id{1}]);
end
[Y.limits_tr, Y.limits_en] = pair(say('storybolt_limit_1'), say('storybolt_limit_2'));
if ~flange
    Y.unused = {'Tf_Nm', 'nb', 'Dt_mm', 'muT', 'SH'};
end
if ~custom
    Y.unused = [{'muG', 'muK'}, Y.unused];
end
end

function t = leadOf(in, out, flange)
% How tight the bolt is made, and whether the joint holds then.
torque = out.headline.value;
if isnan(torque)
    t = say('storybolt_lead_none');
    return
end
thread = {gbd.ui.str(['choice_thread_' char(in.thread)], 'tr'), gbd.ui.str(['choice_thread_' char(in.thread)], 'en')};
t = say('storybolt_lead', thread, gbd.calc.shared.short(torque));
state = @(id) char([out.checks(strcmp({out.checks.id}, id)).state]);
grip = 'separation';
if flange
    grip = 'slip';
end
if any(strcmp({state('bolt_load'), state(grip)}, 'not_evaluated'))
    more = 'open';
elseif strcmp(state('bolt_load'), 'finding')
    more = 'load';
elseif strcmp(state(grip), 'finding')
    more = grip;
else
    more = ['good_' grip];
end
t = strcat(t, {' '}, say(['storybolt_lead_' more]));
end

function [tr, en] = pair(varargin)
% The texts {tr, en} as a list per language.
tr = cellfun(@(t) t{1}, varargin, 'UniformOutput', false);
en = cellfun(@(t) t{2}, varargin, 'UniformOutput', false);
end

function x = ternary(tf, a, b)
x = b;
if tf
    x = a;
end
end

function t = say(key, varargin)
t = gbd.calc.shared.say(key, varargin{:});
end
