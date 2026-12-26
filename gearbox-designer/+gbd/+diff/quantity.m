function [tr, en] = quantity(name, step, stages)
%QUANTITY A symbol of the calculation trace in words, Turkish and English.
%   [tr, en] = gbd.diff.quantity(name)
%   [tr, en] = gbd.diff.quantity(name, step, stages)
%
%   name is the name of a check or of a main row of a trace entry ('S_H,sp', 'n_f,mid',
%   'T_design'); tr and en name it as a reader without the symbols knows it ('güneş–planet
%   temasının yüzey emniyeti', 'surface safety of the sun–planet mesh'), in lower case and
%   without a value. step is the trace entry it stands in and stages the number of gear
%   stages of the design: with two or more, a quantity of an entry stage1 or stage2, or of
%   a planet bearing tagged ',1' or ',2', names its stage. A static check (',st') says that
%   it is taken at the short overload, and one of the lowest speed a stage may run at (',lo':
%   the second stage of M2) that it is taken there. Both texts are '' for a name this function does not
%   know, whose symbol then stands for it. The words are those of data/strings/diffwords.csv.

if nargin < 2
    step = '';
end
if nargin < 3
    stages = 1;
end
[key, subject, stage, static, slow] = parsed(char(name), char(step));
if isempty(key)
    [tr, en] = deal('');
    return
end
texts = {'', ''};
langs = {'tr', 'en'};
for k = 1:2
    lang = langs{k};
    s = gbd.ui.str(['diffwords_q_' key], lang);
    if ~isempty(subject)
        s = sprintf(s, gbd.ui.str(['diffwords_of_' subject], lang));
    end
    if static
        s = sprintf(gbd.ui.str('diffwords_static', lang), s);
    elseif slow
        s = sprintf(gbd.ui.str('diffwords_slow', lang), s);
    end
    if stages > 1 && ~isempty(stage)
        s = sprintf(gbd.ui.str('diffwords_in_stage', lang), s, gbd.arch.entries.stageName(stage, lang, 'loc'));
    end
    texts{k} = s;
end
[tr, en] = texts{:};
end

function [key, subject, stage, static, slow] = parsed(name, step)
% The dictionary key of the quantity ('' when it is not known), that of what it belongs to
% ('' for none), the number of its stage ('' when it belongs to none) and whether it is a
% static check, or one at the lowest speed.
one = @(text, pattern) char(regexp(text, pattern, 'match', 'once'));
[key, subject] = deal('');
stage = one(step, '(?<=stage)\d$');
static = ~isempty(regexp(name, '[,_]st(,\d)?$', 'once'));
slow = ~isempty(regexp(name, '[,_]lo(,\d)?$', 'once'));
bare = regexprep(name, '[,_](st|lo)(?=(,\d)?$)', '');
mesh = one(bare, '(?<=,)(sp|pr)$');
if isempty(mesh)
    mesh = 'pair';
end
if ~isempty(regexp(bare, '^S_H(,sp|,pr)?$', 'once'))
    [key, subject] = deal('S_H', mesh);
elseif ~isempty(regexp(bare, '^S_F,\d(,sp|,pr)?$', 'once'))
    gear = 2 - mod(str2double(one(bare, '\d')), 2);     % gears 3 and 4: the pinion and the gear of stage 2
    [key, subject] = deal('S_F', sprintf('%s_%d', mesh, gear));
elseif ~isempty(regexp(bare, '^(L_10,mis|L_nm|s_0|p_m|h_min|T_ex|Re|So|B/D)(,\d)?$', 'once'))
    key = regexprep(bare, {',\d$', ',mis', '/'}, '');
    stage = one(bare, '(?<=,)\d$');
elseif ~isempty(regexp(bare, '^(DN|n_crit|n_f|n_y|n_u|d_o)[,_](in|mid|prop)$', 'once'))
    subject = one(bare, '(in|mid|prop)$');
    [key, stage] = deal(bare(1:end - numel(subject) - 1), '');
elseif ~isempty(regexp(bare, '^[yψτ]_(in|mid|prop)$', 'once'))   % the final sizes of the shafts
    names = {'y', 'bend'; 'ψ', 'tilt'; 'τ', 'core'};
    [key, subject] = deal(names{strcmp(names(:, 1), bare(1)), 2}, extractAfter(bare, '_'));
elseif strcmp(bare, 'u_a')                  % the torsional vibration of the drive train
    key = 'vibration';
elseif ~isempty(stage) && ~isempty(regexp(bare, '^(m|m_n|[bav]_\d|v_sp)$', 'once'))
    key = bare(1);
else
    known = {'T_design', 'T_prop,design', 'n_out', 'n_prop', 'i_target', 'i', 'g_post', 'e', 'm_total', ...
        'c_2', 'c_3', 'c_14', 'c_2,prop', 'c_3,in', 'c_4,in', 'M_tip', 'M_tip,0', 'r_flat', 'P_req'};
    if any(strcmp(bare, known))
        key = strrep(bare, ',', '_');
    end
    if ~strcmp(bare, 'g_post')              % the one among them that belongs to a stage
        stage = '';
    end
end
end
