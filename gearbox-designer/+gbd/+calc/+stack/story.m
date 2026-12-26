function Y = story(in, out)
%STORY What the tolerance stack calculation does, step by step, for its report.
%   Y = gbd.calc.stack.story(in, out) for the inputs in and their result out
%   (gbd.calc.stack.compute), with the fields of gbd.calc.tell, for the chosen chain. The
%   sums of the half tolerances are read back from the rows they give. The texts:
%   data/strings/storystack.csv.

none = {'', ''};
kind = char(in.stack_template);
ids = {out.rows.id};
has = @(id) any(strcmp(ids, id));
value = @(id) out.rows(strcmp(ids, id)).value;
s = gbd.calc.step();
if has('mean')
    s(end + 1) = gbd.calc.step(say('1_title'), say(['1_' kind]));
    if strcmp(kind, 'backlash')
        s(end + 1) = gbd.calc.step(none, say('1_teeth'));
    elseif strcmp(kind, 'axial')
        s(end + 1) = gbd.calc.step(none, none, '«L_H» - «L_S» - 2 «B» + «\Delta g»', 'nominal', none, 'Values', ...
            warm(out));
    elseif strcmp(kind, 'shim')
        s(end + 1) = gbd.calc.step(none, none, '«L_H» - «L_S» - 2 «B» - «g_{set}»', 'nominal');
    end
    s(end + 1) = gbd.calc.step(none, say('1_mean', gbd.calc.shared.short(value('mean'))));
    half = [{'H_{sum}', (value('wc_max') - value('wc_min')) / 2, 'mm'}, say('half_sum')
        {'H_{root}', (value('rss_max') - value('rss_min')) / 2, 'mm'}, say('half_root')];
    s(end + 1) = gbd.calc.step(say('2_title'), say('2_text'), '«\mu» - «H_{sum}»', 'wc_min', none, 'Values', half);
    s(end + 1) = gbd.calc.step(none, none, '«\mu» + «H_{sum}»', 'wc_max', none, 'Values', half);
    s(end + 1) = gbd.calc.step(say('3_title'), say('3_text'), '«\mu» - «H_{root}»', 'rss_min', none, 'Values', half);
    s(end + 1) = gbd.calc.step(none, none, '«\mu» + «H_{root}»', 'rss_max', none, 'Values', half);
    s(end + 1) = gbd.calc.step(say('4_title'), say('4_text', in.nMC, value('mc_ppm')));
    if strcmp(kind, 'shim')
        s(end + 1) = gbd.calc.step(say('5_title'), say('5_text', value('shim_min'), value('shim_max'), value('shim_n')));
    end
end

own = struct('backlash', {{'pair_type', 'z1', 'z2', 'mn_mm', 'alphan_deg', 'beta_deg', 'x1', 'x2', 'Esns1_um', 'Tsn1_um', ...
    'Esns2_um', 'Tsn2_um', 'Aa_um', 'Fr1_um', 'Fr2_um', 'TH_C', 'TG_C', 'alphaH', 'alphaG'}}, ...
    'axial', {{'LH_mm', 'tLH_mm', 'LS_mm', 'tLS_mm', 'B_mm', 'tB_mm', 'TH_C', 'TG_C', 'alphaH', 'alphaG'}}, ...
    'shim', {{'LH_mm', 'tLH_mm', 'LS_mm', 'tLS_mm', 'B_mm', 'tB_mm', 'gset_mm', 'step_mm'}}, 'custom', {{'chain'}});
every = struct2cell(own);
unused = setdiff(unique([every{:}], 'stable'), own.(kind), 'stable');
Y = gbd.calc.tell('storystack', leadOf(in, out, kind), s, {'lower', 'lower'; 'upper', 'upper'}, unused);
end

function V = warm(out)
% The change with temperature, zero when the result has no such row.
V = gbd.calc.shared.valuesOf(out, {'thermal'}, {'\Delta g'});
if isempty(V)
    V = [{'\Delta g', 0, 'mm'}, say('warm')];
end
end

function t = leadOf(in, out, kind)
% The range of the result and whether it stays inside the one asked for.
value = @(id) out.rows(strcmp({out.rows.id}, id)).value;
if ~any(strcmp({out.rows.id}, 'wc_min'))
    t = say('lead_none');
    return
elseif strcmp(kind, 'shim')
    t = say('lead_shim', value('shim_n'), gbd.calc.shared.short(value('shim_min')), gbd.calc.shared.short(value('shim_max')));
else
    way = {'wc', 'rss'};
    way = way{1 + strcmp(char(in.stack_criterion), 'rss')};
    t = say(['lead_' kind], gbd.calc.shared.short(value([way '_min'])), gbd.calc.shared.short(value([way '_max'])));
end
states = {out.checks.state};
word = 'lead_good';
if any(strcmp(states, 'finding'))
    word = 'lead_bad';
end
t = strcat(t, {' '}, say(word));
end

function t = say(key, varargin)
t = gbd.calc.shared.say(['storystack_' key], varargin{:});
end
