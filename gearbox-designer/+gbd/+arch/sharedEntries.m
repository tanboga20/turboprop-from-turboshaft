function E = sharedEntries(S, in, stages)
%SHAREDENTRIES The trace entries every run starts with: torque, ratio and tip Mach number.
%   E = gbd.arch.sharedEntries(S, in)
%   e = gbd.arch.sharedEntries('stages', e, stages)
%   e = gbd.arch.sharedEntries('pairs', e)
%
%   S holds the parameter values with the parameter ids as field names
%   (gbd.params.Registry toStruct), in the legacy-form inputs built from them
%   (gbd.arch.baseInputs); of in the entries read the fields T_PT, P, K_over,
%   T_prop, n_PT, n_prop, i_tol and i_target. gbd.run builds in and adds the entries to
%   the trace before the screening, whatever the catalog. E is the 1x3 array of the
%   entries, in this order (1x4 with derived.flat first):
%     derived.flat     only when the power the aircraft needs (P_req_kW) or a flat rating
%                      (flat_pct) is given: the flat rating of the engine for the
%                      aircraft (gbd.phys.flatRatingOf): the power on the hottest day, the
%                      allowed range of ratings, the flat-rated power and the hottest
%                      day it is held on, checked against the range; its note gives the
%                      state and the notes the engine's page shows
%     derived.torque   design torque and power, propeller shaft torque, transient torques
%     derived.ratio    target ratio and the ratio window of the tooth search
%     derived.tip      propeller tip Mach numbers against their limits: the cruise one
%                      against M_tip_max, the static one always below 1 and against
%                      M_tip_static_max when that is given
%   Their notes and references follow the rules of the trace (gbd.arch.m1.run): named
%   documents, numbers in the format of each language, names and units the same in both.
%   The note of derived.torque names the inputs no sizing of this version reads
%   (gbd.arch.unusedInputs). Each entry carries its guide (gbd.trace.guide) in both
%   languages: purpose, relations, this design's numbers (gbd.trace.guideCalc), what the
%   result means (its checks with their margins), the steps it feeds and its assumptions.
%   The steps an entry feeds are those whose rows cite it; arch.select, the ranking of an
%   automatic run, only when S.architecture is 'auto'.
%   The stage entries derived.torque feeds are those of the architecture the run shows,
%   which a run knows only once it shows one (after the ranking of an automatic run).
%   Built here, the first item of its part 'next' names the stage steps without ids;
%   e = gbd.arch.sharedEntries('stages', e, stages) completes it: e is the entry
%   derived.torque, stages the stage entries of the architecture shown (stage1, stage2,
%   ...: their ids and titles are read), and the item then names each by its id and its
%   short title, the title before its colon and parenthesis ("stage1 and stage2 (First
%   stage, Second stage)"), in the singular for one stage. gbd.run does so when it shows
%   an architecture, forced or ranked first.
%   The window of derived.ratio bounds the overall ratio of a tooth set; in an
%   architecture whose teeth.rules pairs the sets of two stages and counts the pairs
%   (n_pairs: gbd.arch.m2.run, gbd.arch.m3.run) it bounds that of a pair of tooth sets.
%   e = gbd.arch.sharedEntries('pairs', e) words the entry derived.ratio e so: its note,
%   the meaning item of the window and its next item on teeth.rules count pairs of tooth
%   sets. gbd.run does so when it shows such an architecture.

if ischar(S) && strcmp(S, 'stages')
    E = withStages(in, stages);
    return
end
if ischar(S) && strcmp(S, 'pairs')
    E = withPairs(in);
    return
end
auto = strcmp(char(S.architecture), 'auto');
E = [torqueEntry(S, in), ratioEntry(in, auto), tipEntry(S)];
if isGiven(S, 'P_req_kW') || isGiven(S, 'flat_pct')
    E = [flatEntry(S, in), E];
end
end

function tf = isGiven(S, id)
% Whether the optional parameter id has a value in S (a number, not NaN).
tf = ~isnan(gbd.params.numberOf(S, id));
end

function e = withStages(e, stages)
% The entry derived.torque e with the first item of its part 'next' naming stages.
e.guide_tr.next{1} = stageItem(stages, 'tr');
e.guide_en.next{1} = stageItem(stages, 'en');
end

function e = withPairs(e)
% The entry derived.ratio e of a run whose window bounds pairs of tooth sets: its note,
% the meaning item of the window and its next item on teeth.rules count pairs.
V = gbd.trace.guideValues(e.inputs, e.outputs);
for lang = {'tr', 'en'}
    e.(['note_' lang{1}]) = ratioNote(lang{1}, true);
    g = e.(['guide_' lang{1}]);
    g.meaning{2} = windowMeaning(V, lang{1}, true);
    k = find(startsWith(g.next, 'teeth.rules'), 1);
    g.next{k} = teethNext(lang{1}, true);
    e.(['guide_' lang{1}]) = g;
end
end

function s = stageItem(stages, lang)
% The item of the part 'next' of derived.torque on the stage steps: by id and short
% title when the stage entries are known, without ids before.
stages = reshape(stages, 1, []);
if isempty(stages)
    s = gbd.ui.byLang(lang, ['Kademe adımları: T_design kademelerin boyutlandırma torkudur, K_tr statik ' ...
        'kontrolün katsayısıdır.'], ['The stage steps: T_design is the sizing torque of the stages, K_tr the ' ...
        'factor of the static check.']);
    return
end
ids = {stages.id};
titles = arrayfun(@(e) shortTitle(e.(['title_' lang])), stages, 'UniformOutput', false);
word = gbd.ui.byLang(lang, 've', 'and');
if isscalar(stages)
    s = sprintf(gbd.ui.byLang(lang, ['%s (%s): T_design kademenin boyutlandırma torkudur, K_tr statik ' ...
        'kontrolünün katsayısıdır.'], ['%s (%s): T_design is the sizing torque of the stage, K_tr the factor ' ...
        'of its static check.']), ids{1}, titles{1});
else
    s = sprintf(gbd.ui.byLang(lang, ['%s (%s): T_design kademelerin boyutlandırma torkudur, K_tr statik ' ...
        'kontrolün katsayısıdır.'], ['%s (%s): T_design is the sizing torque of the stages, K_tr the factor ' ...
        'of the static check.']), listText(ids, word), strjoin(titles, ', '));
end
end

function t = shortTitle(title)
% The title of an entry before its colon, without the parenthesis that ends it:
% 'First stage' of 'First stage (offset helical): smallest passing module, ...'.
t = strtrim(regexprep(strtok(title, ':'), '\s*\([^()]*\)\s*$', ''));
end

function e = flatEntry(S, in)
% The flat rating of the engine for the aircraft (gbd.phys.flatRatingOf): the airfield
% and the hottest day, the power the engine gives on it, the allowed range of ratings
% and, with a rating, the flat-rated power and the hottest day it is held on. Checked:
% the power needed within what the engine gives on the hottest day, the rating within
% its range (the rules of the parameter model, gbd.params.definitions). With a rating
% its guide says which value sets the design torque (bindingText of in).
F = gbd.phys.flatRatingOf(S);
R = F.R;
D = gbd.phys.flatRatingData();
flat = ~isnan(F.pct);
req = isGiven(S, 'P_req_kW');
T_c = R.T_c;                                 % 15 °C when not given (gbd.phys.flatRating)
corner = 'parametre: T_corner_C';
if ismember('flat_corner_assumed', R.notes)  % ISA sea level: not flat rated today
    corner = [givenSource('T_corner_C', NaN) '; ' gbd.ui.str('srcnote_flat_corner', 'tr')];
end
[~, ~, ~, p] = gbd.phys.isa(S.h_TO_m);    % the pressure at the airfield [Pa]
inputs = gbd.trace.inTable({
    'P_TO',    S.P_TO_kW,    'kW',    'parametre: P_TO_kW'
    'T_c',     T_c,          '°C',    corner
    'P_req',   S.P_req_kW,   'kW',    givenSource('P_req_kW', S.P_req_kW)
    'ΔT_hot',  S.dT_hot_C,   '°C',    'parametre: dT_hot_C'
    'h_TO',    S.h_TO_m,     'm',     'parametre: h_TO_m'
    'r_flat',  S.flat_pct,   '%',     givenSource('flat_pct', S.flat_pct)
    'k',       D.k,          '1/°C',  'data/flat_rating_lapse.csv'
    'p_0',     D.p0,         'Pa',    'data/flat_rating_lapse.csv'
    });
outputs = {
    'p_TO',         p,              'Pa'
    'δ',            F.delta,        '–'
    'T_ISA',        F.T_isa,        '°C'
    'T_hot',        F.T_hot,        '°C'
    'P_th,hot',     F.P_th_hot,     'kW'
    'P_avail,hot',  R.P_avail_hot,  'kW'
    'r_flat,min',   R.pct_min,      '%'
    };
checks = gbd.trace.noChecks();
if req
    outputs = [outputs; {'r_flat,max', R.pct_max, '%'}];
    checks = gbd.trace.check('P_req', S.P_req_kW, '<=', R.P_avail_hot);
end
if ~isnan(R.pct_rec)
    outputs = [outputs; {'r_flat,rec', R.pct_rec, '%'}];
end
if flat
    outputs = [outputs; {'P_rated', R.P_rated, 'kW'; 'ΔT_corner,new', R.T_corner_new_dT, '°C'}];
    checks = [checks; gbd.trace.check('r_flat', F.pct, '>=', R.pct_min)];
    if req
        checks = [checks; gbd.trace.check('r_flat', F.pct, '<=', R.pct_max)];
    end
end
outputs = gbd.trace.outTable(outputs);
words = struct('tr', ['Durum: %s. δ, pist irtifasındaki ISA basıncının deniz seviyesindekine ' ...
    'oranıdır; T_c motorun bugünkü köşe sıcaklığı, P_th,hot doğrunun en sıcak günde verdiği güç, ' ...
    'P_avail,hot motorun o gün verdiği güçtür (anma gücünü aşmaz).'], ...
    'en', ['State: %s. δ is the ratio of the ISA pressure at the airfield to that at sea level; ' ...
    'T_c is the present corner temperature of the engine, P_th,hot the power of the line on the ' ...
    'hottest day and P_avail,hot the power the engine gives on that day (never above its rating).']);
note = struct('tr', '', 'en', '');
for lang = {'tr', 'en'}
    [~, notes] = gbd.ui.flatRatingRows(F, S, lang{1});
    text = sprintf(words.(lang{1}), gbd.ui.str(['flat_status_' R.status], lang{1}));
    note.(lang{1}) = strjoin([{text}, notes], ' ');
end
V = gbd.trace.guideValues(inputs, outputs);
G = {flatRatingGuide(V, checks, F, bindingText(S, in, 'tr'), 'tr'), ...
    flatRatingGuide(V, checks, F, bindingText(S, in, 'en'), 'en')};
tex = ['\delta = \frac{p_{TO}}{p_0},\quad T_{hot} = T_{ISA} + \Delta T_{hot},\quad ' ...
    'P_{th,hot} = \delta\,P_{TO}\,(1 - k\,(T_{hot} - T_c)),\quad ' ...
    'P_{avail,hot} = \min(P_{th,hot},\, P_{TO}),\quad ' ...
    'r_{flat,min} = \max(0,\, 100\,(1 - P_{avail,hot}/P_{TO})),\quad ' ...
    'r_{flat,max} = 100\,(1 - P_{req}/P_{TO}),\quad P_{rated} = P_{TO}\,(1 - r_{flat}/100),\quad ' ...
    '\Delta T_{corner,new} = T_c + \frac{1 - P_{rated}/(\delta\,P_{TO})}{k} - T_{ISA}'];
e = gbd.trace.entry('derived.flat', 'Flat rating: motorun uçak için anması', ...
    'Flat rating: the rating of the engine for the aircraft', tex, inputs, outputs, ...
    ['EASA TCDS IM.E.008, PDF s. 8, 10, 15 (k: PT6A-66 ve -67 serisinin on bir modelinin kalkış gücü ve köşe ' ...
     'sıcaklığı); W. Johnson, NDARC Theoretical Basis and Architecture, NASA, PDF s. 32–34 (gücün ' ...
     'basınç oranıyla ölçeklenmesi); ICAO standart atmosferi; Gudmundsson, General Aviation Aircraft ' ...
     'Design, 2. baskı, bölüm 7.1 (flat rating); bu uygulamanın kuralı (gbd.params.definitions, ' ...
     'flat_pct_min): oran, en sıcak günü ve uçağın istediği gücü karşılayan aralıkta'], ...
    ['EASA TCDS IM.E.008, PDF p. 8, 10, 15 (k: take-off power and corner temperature of eleven ' ...
     'PT6A-66 and -67 series models); W. Johnson, NDARC Theoretical Basis and Architecture, NASA, PDF p. 32–34 ' ...
     '(the power scaled with the pressure ratio); ICAO standard atmosphere; Gudmundsson, General ' ...
     'Aviation Aircraft Design, 2nd edition, chapter 7.1 (flat rating); rule of this app ' ...
     '(gbd.params.definitions, flat_pct_min): the rating within the range that meets the hottest ' ...
     'day and the power the aircraft needs'], checks, note.tr, note.en, G{:});
end

function e = torqueEntry(S, in)
% A flat rating (flat_pct given) adds its rating r_flat to the inputs and the flat-rated
% power P_rated and torque limit T_lim,rated to the outputs: T_TO and T_design come from
% them. Without one the entry is that of the engine's own rating.
flat = isscalar(S.flat_pct) && ~isnan(S.flat_pct);
given = isscalar(S.T_lim_Nm) && ~isnan(S.T_lim_Nm);
[K_source, K_reference] = overloadSource(S);
inputs = {
    'P_TO',    S.P_TO_kW,      'kW',   'parametre: P_TO_kW'
    'n_out',   S.n_out_rpm,    'rpm',  'parametre: n_out_rpm'
    'n_prop',  S.n_prop_rpm,   'rpm',  'parametre: n_prop_rpm'
    'T_lim',   S.T_lim_Nm,     'N·m',  givenSource('T_lim_Nm', S.T_lim_Nm)
    'K_tr',    in.K_over,      '–',    K_source
    };
outputs = {
    'ω_out',          in.n_PT * 2 * pi / 60,    'rad/s'
    'ω_prop',         in.n_prop * 2 * pi / 60,  'rad/s'
    'T_TO',           S.T_TO_Nm,                'N·m'
    'T_design',       in.T_PT,                  'N·m'
    'P_design',       in.P / 1e3,               'kW'
    'T_prop,design',  in.T_prop,                'N·m'
    'T_tr',           in.K_over * in.T_PT,      'N·m'
    'T_prop,tr',      in.K_over * in.T_prop,    'N·m'
    };
lim = 'T_lim';
limit = S.T_lim_Nm;
if flat
    inputs = [inputs(1, :); {'r_flat', S.flat_pct, '%', 'parametre: flat_pct'}; inputs(2:end, :)];
    rated = {'P_rated', S.P_rated_kW, 'kW'};
    if given
        rated = [rated(1, :); {'T_TO', S.T_TO_Nm, 'N·m'}; {'T_lim,rated', S.T_lim_rated_Nm, 'N·m'}];
    else
        rated = [rated(1, :); {'T_TO', S.T_TO_Nm, 'N·m'}];
    end
    outputs = [outputs(1:2, :); rated; outputs(4:end, :)];
    lim = 'T_lim,rated';
    limit = S.T_lim_rated_Nm;
end
inputs = gbd.trace.inTable(inputs);
outputs = gbd.trace.outTable(outputs);
note_tr = ['T_design parametre modelinin tasarım torkudur (T_lim verilmediyse T_TO). Dişliler, ' ...
    'miller ve rulmanlar bu torkla ve P_design gücüyle boyutlandırılır. T_prop,design tasarım ' ...
    'torkundan gelen pervane mili torkudur (T_design n_out/n_prop); parametre modelindeki ' ...
    'T_prop ise kalkış gücünden gelir (1000 P_TO/ω_prop) ve T_lim > T_TO olduğunda ' ...
    'T_prop,design''dan küçüktür. T_tr ve T_prop,tr statik kontrollerin ve sınır yükün ' ...
    'torklarıdır.'];
note_en = ['T_design is the design torque of the parameter model (T_TO when T_lim is not given). ' ...
    'The gears, shafts and bearings are sized with it and with the power P_design. ' ...
    'T_prop,design is the propeller shaft torque from the design torque (T_design ' ...
    'n_out/n_prop); T_prop of the parameter model comes from the take-off power ' ...
    '(1000 P_TO/ω_prop) and is smaller than T_prop,design when T_lim > T_TO. T_tr and ' ...
    'T_prop,tr are the torques of the static checks and of the limit load.'];
if flat                                      % the relations of the flat-rated power
    note_tr = strrep(strrep(note_tr, '1000 P_TO/ω_prop', '1000 P_rated/ω_prop'), 'T_lim > T_TO', ...
        'T_lim,rated > T_TO');
    note_en = strrep(strrep(note_en, '1000 P_TO/ω_prop', '1000 P_rated/ω_prop'), 'T_lim > T_TO', ...
        'T_lim,rated > T_TO');
end
if given && limit < S.T_TO_Nm
    note_tr = [note_tr sprintf([' %s, T_TO''dan küçük: motor bu tork sınırıyla kalkış gücünü anma ' ...
        'devrinde veremez, yani girdiler birbiriyle çelişir; tasarım torku T_TO''dur.'], lim)];
    note_en = [note_en sprintf([' %s is below T_TO: within this torque limit the engine cannot ' ...
        'deliver the take-off power at its rated speed, so the inputs contradict each other; ' ...
        'the design torque is T_TO.'], lim)];
end
if flat
    note_tr = [note_tr sprintf([' Flat rating uygulandı (r_flat = %%%s): motorun kendi anma gücü ' ...
        'P_TO = %s kW, flat-rated kalkış gücü P_rated = P_TO (1 − r_flat/100) = %s kW (T_TO ' ...
        'bundan gelir); verildiyse tork sınırı da aynı oranla iner, T_lim,rated = T_lim ' ...
        '(1 − r_flat/100).'], ...
        gbd.ui.fmt(S.flat_pct, 'tr'), gbd.ui.fmt(S.P_TO_kW, 'tr'), gbd.ui.fmt(S.P_rated_kW, 'tr')) ...
        ' ' bindingText(S, in, 'tr')];
    note_en = [note_en sprintf([' A flat rating applies (r_flat = %s %%): the engine''s own rating ' ...
        'is P_TO = %s kW, the flat-rated take-off power P_rated = P_TO (1 − r_flat/100) = %s kW ' ...
        '(T_TO comes from it); a torque limit, when given, falls by the same share, T_lim,rated = ' ...
        'T_lim (1 − r_flat/100).'], ...
        gbd.ui.fmt(S.flat_pct, 'en'), gbd.ui.fmt(S.P_TO_kW, 'en'), gbd.ui.fmt(S.P_rated_kW, 'en')) ...
        ' ' bindingText(S, in, 'en')];
end
% the inputs no sizing of this version reads, by their labels (gbd.params.definitions)
defs = gbd.params.definitions();
[~, k] = ismember(gbd.arch.unusedInputs(S), {defs.id});
unused = {lower({defs(k).label_tr}), lower({defs(k).label_en})};
note_tr = [note_tr sprintf(' %s bu sürümde boyutlandırmaya girmez; sonraki aşamalarda kullanılır.', ...
    upperFirst(listText(unused{1}, 've')))];
enters = ' %s do not enter the sizing in this version; later stages use them.';
if isscalar(k)
    enters = ' %s does not enter the sizing in this version; later stages use it.';
end
note_en = [note_en sprintf(enters, upperFirst(listText(unused{2}, 'and')))];
V = gbd.trace.guideValues(inputs, outputs);
plain = gbd.arch.stage.isPlain(in);
G = {torqueGuide(V, 'tr', plain), torqueGuide(V, 'en', plain)};
tex = ['\omega_{out} = \frac{2\pi\,n_{out}}{60},\quad \omega_{prop} = \frac{2\pi\,n_{prop}}{60},\quad ' ...
     'T_{TO} = \frac{1000\,P_{TO}}{\omega_{out}},\quad T_{design} = \max(T_{TO},\, T_{lim}),\quad ' ...
     'P_{design} = \frac{T_{design}\,\omega_{out}}{1000},\quad T_{prop,design} = ' ...
     '\frac{1000\,P_{design}}{\omega_{prop}},\quad T_{tr} = K_{tr}\,T_{design},\quad ' ...
     'T_{prop,tr} = K_{tr}\,T_{prop,design}'];
if flat
    tex = ['P_{rated} = P_{TO}\,(1 - r_{flat}/100),\quad T_{lim,rated} = T_{lim}\,(1 - r_{flat}/100),' ...
        '\quad ' strrep(strrep(tex, 'P_{TO}', 'P_{rated}'), 'T_{lim})', 'T_{lim,rated})')];
end
rule = 'max(P/ω, T_lim)';
if flat                                      % the rule of the flat-rated values
    rule = 'max(P_rated/ω, T_lim,rated)';
end
e = gbd.trace.entry('derived.torque', 'Tasarım torku, tasarım gücü ve pervane mili torku', ...
    'Design torque, design power and propeller shaft torque', tex, ...
    inputs, outputs, ...
    ['Bu uygulamanın tasarım kuralı (gbd.params.definitions, T_design_Nm): tasarım torku = ' ...
     rule ', anlık aşırı yük torku = K_tr · tasarım torku' K_reference{1}], ...
    ['Design rule of this app (gbd.params.definitions, T_design_Nm): design torque = ' ...
     rule ', transient overload torque = K_tr · design torque' K_reference{2}], ...
    gbd.trace.noChecks(), note_tr, note_en, G{:});
end

function [source, reference] = overloadSource(S)
% Where the overload factor K_tr of the design comes from: its source among the inputs
% (the input K_transient, the transient torque limit of the engine or the regulation) and
% what the reference of the entry says of it, in Turkish and in English: the requirement
% of the T700 study for that engine only.
source = 'parametre: K_transient';
reference = {'', ''};
if strcmp(char(S.engine_id), 'study_t700')
    reference = {'; K_tr: turboprop-from-turboshaft gereksinimler v1, LD-01 (geçici tork %137,5, 20 s)', ...
        '; K_tr: turboprop-from-turboshaft requirements v1, LD-01 (transient torque 137.5 %, 20 s)'};
end
if isnan(S.K_transient)
    reference = {gbd.ui.str('input_K_reference_limit', 'tr'), gbd.ui.str('input_K_reference_limit', 'en')};
    source = 'parametre: T_transient_Nm';
    if isnan(S.T_transient_Nm)
        reference = {gbd.ui.str('input_K_reference_rule', 'tr'), gbd.ui.str('input_K_reference_rule', 'en')};
        source = '14 CFR 23.361(c)(1)';
    end
end
end

function s = bindingText(S, in, lang)
% Under a flat rating, the sentence in lang that says which value sets the design torque,
% and so the power the gearbox is sized with, by the rule of T_design_Nm (max(T_TO,
% T_lim,rated), gbd.params.definitions), with both numbers: the flat-rated torque limit
% when it is above the take-off torque T_TO = 1000 P_rated/ω_out (the gearbox is then
% sized with the larger power P_design), T_TO otherwise (P_design = P_rated). '' without
% a rating. in holds the design power P [W] of the run (gbd.arch.baseInputs).
s = '';
if ~(isscalar(S.flat_pct) && ~isnan(S.flat_pct))
    return
end
n = @(x) gbd.ui.fmt(x, lang);
T_TO = S.T_TO_Nm;
limit = S.T_lim_rated_Nm;
given = isscalar(limit) && ~isnan(limit);
P_design = in.P / 1e3;
if given && limit > T_TO                     % the larger of the two: the limit
    s = gbd.ui.byLang(lang, sprintf(['Tasarım torkunu T_lim,rated = %s N·m belirler (T_TO = ' ...
        '1000 P_rated/ω_out = %s N·m''den büyük): dişli kutusu P_rated = %s kW ile değil, ' ...
        'P_design = %s kW ile boyutlandırılır.'], n(limit), n(T_TO), n(S.P_rated_kW), n(P_design)), ...
        sprintf(['The design torque is set by T_lim,rated = %s N·m (above T_TO = 1000 ' ...
        'P_rated/ω_out = %s N·m): the gearbox is sized with P_design = %s kW, not with ' ...
        'P_rated = %s kW.'], n(limit), n(T_TO), n(P_design), n(S.P_rated_kW)));
elseif given
    s = gbd.ui.byLang(lang, sprintf(['Tasarım torkunu T_TO = 1000 P_rated/ω_out = %s N·m ' ...
        'belirler (T_lim,rated = %s N·m bundan büyük değil): dişli kutusu P_design = P_rated = ' ...
        '%s kW ile boyutlandırılır.'], n(T_TO), n(limit), n(P_design)), ...
        sprintf(['The design torque is set by T_TO = 1000 P_rated/ω_out = %s N·m (T_lim,rated = ' ...
        '%s N·m is not above it): the gearbox is sized with P_design = P_rated = %s kW.'], ...
        n(T_TO), n(limit), n(P_design)));
else
    s = gbd.ui.byLang(lang, sprintf(['Tork sınırı verilmediği için tasarım torkunu T_TO = ' ...
        '1000 P_rated/ω_out = %s N·m belirler: dişli kutusu P_design = P_rated = %s kW ile ' ...
        'boyutlandırılır.'], n(T_TO), n(P_design)), ...
        sprintf(['As no torque limit is given, the design torque is set by T_TO = 1000 ' ...
        'P_rated/ω_out = %s N·m: the gearbox is sized with P_design = P_rated = %s kW.'], ...
        n(T_TO), n(P_design)));
end
end

function e = ratioEntry(in, auto)
inputs = gbd.trace.inTable({
    'n_out',   in.n_PT,    'rpm',  'parametre: n_out_rpm'
    'n_prop',  in.n_prop,  'rpm',  'parametre: n_prop_rpm'
    'i_tol',   in.i_tol,   '–',    'varsayım: rgb_inputs.i_tol (SYS-02)'
    });
outputs = gbd.trace.outTable({
    'i_target',  in.i_target,                   '–'
    'i_low',     (1 - in.i_tol) * in.i_target,  '–'
    'i_high',    (1 + in.i_tol) * in.i_target,  '–'
    });
V = gbd.trace.guideValues(inputs, outputs);
G = {ratioGuide(V, auto, 'tr'), ratioGuide(V, auto, 'en')};
e = gbd.trace.entry('derived.ratio', 'Hedef dişli oranı ve oran penceresi', ...
    'Target gear ratio and ratio window', ...
    ['i_{target} = \frac{n_{out}}{n_{prop}},\quad i_{low} = (1 - i_{tol})\,i_{target},\quad ' ...
     'i_{high} = (1 + i_{tol})\,i_{target}'], ...
    inputs, outputs, ...
    ['turboprop-from-turboshaft gereksinimler v1, SYS-02 (hızlar, toplam oran ve ±%0,5 ' ...
     'tolerans); turboprop-from-turboshaft final raporu (docs/final_report_tr.pdf), bölüm IV.C, ' ...
     's. 16, Tablo 7 (oran kuralı); Lynwander, Gear Drive Systems, bölüm 9 (planet dişli dizileri)'], ...
    ['turboprop-from-turboshaft requirements v1, SYS-02 (speeds, overall ratio and ±0.5 % ' ...
     'tolerance); turboprop-from-turboshaft final report (docs/final_report_en.pdf), Section ' ...
     'IV.C, p. 15, Table 7 (ratio rule); Lynwander, Gear Drive Systems, chapter 9 (planetary ' ...
     'gear trains)'], ...
    gbd.trace.noChecks(), ratioNote('tr', false), ratioNote('en', false), G{:});
end

function s = ratioNote(lang, pairs)
% The note of derived.ratio in lang: the window bounds the overall ratio of a tooth set,
% or of a pair of tooth sets when pairs.
if pairs
    s = gbd.ui.byLang(lang, ['Bir diş takımı çiftinin toplam oranı i_low ile i_high arasında olmalıdır ' ...
        '(teeth.rules, oran penceresi).'], ['The overall ratio of a pair of tooth sets must lie between i_low ' ...
        'and i_high (teeth.rules, ratio window).']);
else
    s = gbd.ui.byLang(lang, ['Bir diş takımının toplam oranı i_low ile i_high arasında olmalıdır (teeth.rules, ' ...
        'oran penceresi).'], 'The overall ratio of a tooth set must lie between i_low and i_high (teeth.rules, ratio window).');
end
end

function s = windowMeaning(V, lang, pairs)
% The meaning item of the window of derived.ratio in lang, for a tooth set or, when
% pairs, a pair of tooth sets: what it bounds and the propeller speed it allows.
dn = gbd.ui.fmt(V('n_prop').x * V('i_tol').x, lang);
if strcmp(lang, 'tr')
    what = 'Bir takımın';
    if pairs
        what = 'Bir takım çiftinin';
    end
    s = sprintf(['%s toplam oranı i_low ile i_high arasında olmalıdır; bu, pervane devrinde yaklaşık ±%s ' ...
        'rpm''lik bir sapmaya karşılık gelir.'], what, dn);
else
    what = 'a tooth set';
    if pairs
        what = 'a pair of tooth sets';
    end
    s = sprintf(['The overall ratio of %s must lie between i_low and i_high; this is a deviation of about ' ...
        '±%s rpm in the propeller speed.'], what, dn);
end
end

function s = teethNext(lang, pairs)
% The next item of derived.ratio on teeth.rules in lang: the window of the tooth sets
% or, when pairs, of the pairs of tooth sets.
if pairs
    s = gbd.ui.byLang(lang, 'teeth.rules (Diş sayısı kuralları): i_low–i_high, diş takımı çiftlerinin oran penceresidir.', ...
        'teeth.rules (Tooth-count rules): i_low–i_high is the ratio window of the pairs of tooth sets.');
else
    s = gbd.ui.byLang(lang, 'teeth.rules (Diş sayısı kuralları): i_low–i_high, diş takımlarının oran penceresidir.', ...
        'teeth.rules (Tooth-count rules): i_low–i_high is the ratio window of the tooth sets.');
end
end

function e = tipEntry(S)
inputs = gbd.trace.inTable({
    'D',            S.D_prop_m,          'm',     'parametre: D_prop_m'
    'n_prop',       S.n_prop_rpm,        'rpm',   'parametre: n_prop_rpm'
    'n_cr',         S.n_cruise_pct,      '%',     'parametre: n_cruise_pct'
    'V_cruise',     S.V_cruise_kmh,      'km/h',  'parametre: V_cruise_kmh'
    'h',            S.h_cruise_m,        'm',     'parametre: h_cruise_m'
    'n_out',        S.n_out_rpm,         'rpm',   'parametre: n_out_rpm'
    'M_tip,max',    S.M_tip_max,         '–',     'parametre: M_tip_max'
    'M_tip,0,max',  S.M_tip_static_max,  '–',     givenSource('M_tip_static_max', S.M_tip_static_max)
    'a_0',          gbd.phys.isa(0),     'm/s',   gbd.ui.str('srcnote_1', 'tr')
    });
outputs = gbd.trace.outTable({
    'a',           S.a_cruise_ms,     'm/s'
    'M_tip',       S.M_tip_cruise,    '–'
    'M_tip,0',     S.M_tip_static,    '–'
    'n_prop,max',  S.n_prop_max_rpm,  'rpm'
    'i_min',       S.i_min,           '–'
    });
checks = [gbd.trace.check('M_tip', S.M_tip_cruise, '<=', S.M_tip_max)
          gbd.trace.check('M_tip,0', S.M_tip_static, '<', 1)];
if ~isnan(S.M_tip_static_max)
    checks = [checks; gbd.trace.check('M_tip,0', S.M_tip_static, '<=', S.M_tip_static_max)];
end
V = gbd.trace.guideValues(inputs, outputs);
G = {tipGuide(V, checks, 'tr'), tipGuide(V, checks, 'en')};
e = gbd.trace.entry('derived.tip', 'Pervane uç Mach sayısı (seyirde ve statik)', ...
    'Propeller tip Mach number (cruise and static)', ...
    ['M_{tip} = \frac{\sqrt{(\pi D\,n_{prop}\,(n_{cr}/100)/60)^2 + (V_{cruise}/3.6)^2}}{a} ' ...
     '\le M_{tip,max},\quad M_{tip,0} = \frac{\pi D\,n_{prop}/60}{a_0} < 1,\quad ' ...
     'M_{tip,0} \le M_{tip,0,max},\quad ' ...
     'n_{prop,max} = \frac{60\sqrt{(M_{tip,max}\,a)^2 - (V_{cruise}/3.6)^2}}{\pi D\,(n_{cr}/100)},\quad ' ...
     'i_{min} = \frac{n_{out}}{n_{prop,max}}'], ...
    inputs, outputs, ...
    ['ISA (ICAO standart atmosferi, troposfer); Gudmundsson, General Aviation Aircraft Design, ' ...
     '2. baskı, bölüm 15 (pervane itki modeli: uç hızı ve uç Mach sayısı); bu uygulamanın ' ...
     'kuralı (gbd.params.definitions, n_prop_rpm): statik uç Mach sayısı 1''in altında'], ...
    ['ISA (ICAO standard atmosphere, troposphere); Gudmundsson, General Aviation Aircraft ' ...
     'Design, 2nd edition, chapter 15 (thrust modelling for propellers: tip speed and tip ' ...
     'Mach number); rule of this app (gbd.params.definitions, n_prop_rpm): static tip Mach ' ...
     'number below 1'], checks, ...
    ['a, h irtifasında ISA ses hızıdır; a_0 = a(h = 0) (gbd.phys.isa). Bu değerleri parametre ' ...
     'modeli hesaplar (gbd.params.definitions). M_tip,0 < 1 her zaman denetlenir (statik uç ' ...
     'hızı ses altında kalır, gbd.params.definitions); M_tip,0,max verilirse o da.'], ...
    ['a is the ISA speed of sound at the altitude h; a_0 = a(h = 0) (gbd.phys.isa). The ' ...
     'parameter model computes these values (gbd.params.definitions). M_tip,0 < 1 is always ' ...
     'checked (the static tip speed stays subsonic, gbd.params.definitions); M_tip,0,max as ' ...
     'well when it is given.'], G{:});
end

function s = givenSource(id, x)
% Source text of an optional parameter, saying so when it is not given (NaN) in the
% words of the dictionary (src_not_given; the English page translates them).
s = ['parametre: ' id];
if isnan(x)
    s = [s ' ' gbd.ui.str('src_not_given', 'tr')];
end
end

function s = upperFirst(s)
% s with its first letter in upper case
s = [upper(s(1)) s(2:end)];
end

function s = listText(c, word)
% 'a', 'a ve b', 'a, b ve c' (word 've'; 'and' in English)
if numel(c) < 2
    s = strjoin(c, '');
else
    s = [strjoin(c(1:end-1), ', ') ' ' word ' ' c{end}];
end
end

% ---------------------------------------------------------------- the guides

function g = torqueGuide(V, lang, plain)
% The guide of derived.torque in lang; with a flat rating (a row r_flat) the take-off
% torque comes from the flat-rated power P_rated and the design torque from the
% flat-rated torque limit T_lim,rated. plain: the run asks for plain planet bearings, whose
% transient film and pressure the overspeed enters.
n = @(name) gbd.ui.fmt(V(name).x, lang);
given = ~isnan(V('T_lim').x);
flat = isKey(V, 'r_flat');
lim = 'T_lim';
if flat
    lim = 'T_lim,rated';
end
if given
    design = {'T_design', sprintf('max(T_TO, %s)', lim), @(v) max(v('T_TO'), v(lim))};
else
    design = {'T_design', 'T_TO', @(v) v('T_TO')};
end
torque = {'T_TO', '1000·P_TO/ω_out', @(v) 1000 * v('P_TO') / v('ω_out')};
limit = {};
if flat
    torque = {{'P_rated', 'P_TO·(1 − r_flat/100)', @(v) v('P_TO') * (1 - v('r_flat') / 100)}, ...
        {'T_TO', '1000·P_rated/ω_out', @(v) 1000 * v('P_rated') / v('ω_out')}};
    if given
        limit = {{'T_lim,rated', 'T_lim·(1 − r_flat/100)', @(v) v('T_lim') * (1 - v('r_flat') / 100)}};
    end
else
    torque = {torque};
end
items = {[{'Açısal hızlar ve kalkış torku.', 'Angular speeds and take-off torque.', ...
    {'ω_out', '2·π·n_out/60', @(v) 2 * pi * v('n_out') / 60}, ...
    {'ω_prop', '2·π·n_prop/60', @(v) 2 * pi * v('n_prop') / 60}}, torque], ...
    [{'Tasarım torku ve gücü, pervane mili torku.', 'Design torque and power, propeller shaft torque.'}, ...
    limit, {design, ...
    {'P_design', 'T_design·ω_out/1000', @(v) v('T_design') * v('ω_out') / 1000}, ...
    {'T_prop,design', '1000·P_design/ω_prop', @(v) 1000 * v('P_design') / v('ω_prop')}}], ...
    {'Kısa süreli torklar.', 'Short-time torques.', ...
    {'T_tr', 'K_tr·T_design', @(v) v('K_tr') * v('T_design')}, ...
    {'T_prop,tr', 'K_tr·T_prop,design', @(v) v('K_tr') * v('T_prop,design')}}};
if strcmp(lang, 'tr')
    purpose = ['Bu adım hesabın kullandığı torkları bulur: motorun kalkış gücünden ve çıkış devrinden ' ...
        'kalkış torku T_TO; bundan ve verildiyse motorun tork sınırından tasarım torku T_design; pervane ' ...
        'milinin torku ve kısa süreli (geçici) torklar. Dişliler, miller ve rulmanlar T_design ile ' ...
        'boyutlandırılır; geçici torklar statik kontrollerin ve sınır yükün torkudur.'];
    method = {
        ['Açısal hızlar devirlerden (rpm), kalkış torku güçten (kW) bulunur:' newline ...
         'ω_out = 2·π·n_out/60,  ω_prop = 2·π·n_prop/60,  T_TO = 1000·P_TO/ω_out']
        ['Tasarım torku kalkış torku ile motorun tork sınırının büyüğüdür (bu uygulamanın tasarım ' ...
         'kuralı); tasarım gücü bu torkun çıkış devrindeki gücüdür:' newline ...
         'T_design = max(T_TO; T_lim),  P_design = T_design·ω_out/1000']
        ['Pervane mili torku, tasarım gücünün pervane devrindeki torkudur (kayıpsız aktarım):' newline ...
         'T_prop,design = 1000·P_design/ω_prop']
        ['Kısa süreli tork, geçici tork katsayısı K_tr ile (LD-01: %137,5 tork; 20 s); statik ' ...
         'kontrollere ve millerin sınır yüküne girer:' newline ...
         'T_tr = K_tr·T_design,  T_prop,tr = K_tr·T_prop,design']};
    if given
        why = sprintf('%s = %s N·m verildiği için T_design kalkış torku ile bu sınırın büyüğüdür: %s N·m.', ...
            lim, n(lim), n('T_design'));
    else
        why = sprintf('T_lim verilmediği için T_design kalkış torkuna eşittir: %s N·m.', n('T_design'));
    end
    meaning = {'Bu adımda kontrol yok.', why, sprintf(['Pervane mili torku tasarım torkunun n_out/n_prop = %s ' ...
        'katıdır: %s N·m; bu yüzden en büyük torku pervane mili ve son kademe taşır.'], ...
        gbd.ui.fmt(V('n_out').x / V('n_prop').x, lang), n('T_prop,design'))};
    next = {
        stageItem([], 'tr')
        ['layout.shafts (Miller): T_design ve T_prop,design millerin torkudur; K_tr ile sınır yükteki ' ...
         'torkları verir.']};
    assumptions = {
        ['Torklar kayıpsızdır: dişli ve rulman kayıpları ihmal edilir (verim 1); pervane mili torku bu ' ...
         'yüzden biraz yüksek, yani tutucudur.']
        ['Tasarım torku sürekli çalışmanın torkudur: dişliler bu torkta 10¹⁰ çevrime göre ' ...
         'hesaplanır; görev profili (A-05) yalnız rulman ömrüne uygulanır.']
        'Devirler sabittir: %110 aşırı hız yalnız rulmanların statik emniyetine ve DN değerine girer.'};
    if plain
        assumptions{end} = ['Devirler sabittir: %110 aşırı hız yalnız ana rulmanların DN değerine ve ' ...
            'mimaride planet varsa kaymalı planet yataklarının geçici yükteki filmine ve ortalama basıncına girer.'];
    end
else
    purpose = ['This step finds the torques the run uses: the take-off torque T_TO from the take-off ' ...
        'power and output speed of the engine; then the design torque T_design from it and, when given, ' ...
        'the engine torque limit; the propeller shaft torque and the short-time (transient) torques. ' ...
        'The gears, shafts and bearings are sized with T_design; the transient torques are those of the ' ...
        'static checks and of the limit load.'];
    method = {
        ['The angular speeds follow from the speeds (rpm), the take-off torque from the power (kW):' newline ...
         'ω_out = 2·π·n_out/60,  ω_prop = 2·π·n_prop/60,  T_TO = 1000·P_TO/ω_out']
        ['The design torque is the larger of the take-off torque and the torque limit of the engine (the ' ...
         'design rule of this app); the design power is the power of this torque at the output speed:' newline ...
         'T_design = max(T_TO, T_lim),  P_design = T_design·ω_out/1000']
        ['The propeller shaft torque is the torque of the design power at the propeller speed (lossless ' ...
         'transmission):' newline 'T_prop,design = 1000·P_design/ω_prop']
        ['The short-time torque, with the transient torque factor K_tr (LD-01: 137.5 % torque, 20 s); it ' ...
         'enters the static checks and the limit load of the shafts:' newline ...
         'T_tr = K_tr·T_design,  T_prop,tr = K_tr·T_prop,design']};
    if given
        why = sprintf(['As %s = %s N·m is given, T_design is the larger of the take-off torque and this ' ...
            'limit: %s N·m.'], lim, n(lim), n('T_design'));
    else
        why = sprintf('As T_lim is not given, T_design equals the take-off torque: %s N·m.', n('T_design'));
    end
    meaning = {'This step has no checks.', why, sprintf(['The propeller shaft torque is n_out/n_prop = %s ' ...
        'times the design torque: %s N·m; this is why the propeller shaft and the last stage carry the ' ...
        'largest torque.'], gbd.ui.fmt(V('n_out').x / V('n_prop').x, lang), n('T_prop,design'))};
    next = {
        stageItem([], 'en')
        ['layout.shafts (Shafts): T_design and T_prop,design are the torques of the shafts; with K_tr they ' ...
         'give the torques at limit load.']};
    assumptions = {
        ['The torques are lossless: gear and bearing losses are neglected (efficiency 1); the propeller ' ...
         'shaft torque is therefore slightly high, that is conservative.']
        ['The design torque is the torque of continuous running: the gears are rated at it for 10¹⁰ ' ...
         'cycles; the mission profile (A-05) is applied to the bearing life only.']
        'The speeds are constant: the 110 % overspeed enters only the static safety and the DN value of the bearings.'};
    if plain
        assumptions{end} = ['The speeds are constant: the 110 % overspeed enters only the DN value of the main ' ...
            'bearings and, where the architecture has planets, the film and the mean pressure of their plain ' ...
            'bearings at the transient load.'];
    end
end
if flat
    [purpose, method, assumptions] = flatGuide(purpose, method, assumptions, lang);
end
g = gbd.trace.guide(purpose, method, gbd.trace.guideCalc(V, items, lang), meaning, next, assumptions);
end

function [purpose, method, assumptions] = flatGuide(purpose, method, assumptions, lang)
% The parts of the guide of derived.torque under a flat rating, in lang: the purpose
% names the flat-rated power and torque limit, the method opens with them and its
% relations take them, and an assumption states the decision on the torque limit.
method{1} = strrep(method{1}, 'T_TO = 1000·P_TO/ω_out', 'T_TO = 1000·P_rated/ω_out');
method{2} = regexprep(method{2}, 'T_lim\)', 'T_lim,rated)');
if strcmp(lang, 'tr')
    purpose = [purpose ' Flat rating verildiğinde kalkış gücünün yerini flat-rated güç P_rated, tork ' ...
        'sınırının yerini T_lim,rated alır.'];
    method = [{['Flat rating motorun kalkış gücünü ve tork sınırını aynı oranla indirir; dişli kutusu ' ...
        'indirilmiş değerlerle boyutlandırılır:' newline ...
        'P_rated = P_TO·(1 − r_flat/100),  T_lim,rated = T_lim·(1 − r_flat/100)']}; method];
    assumptions{end + 1} = ['Flat rating tork sınırını kalkış gücüyle aynı oranla indirir (bu uygulamanın ' ...
        'kararı): motorun anma gücü ile tork sınırı arasındaki pay korunur.'];
else
    purpose = [purpose ' With a flat rating the flat-rated power P_rated takes the place of the take-off ' ...
        'power, and T_lim,rated that of the torque limit.'];
    method = [{['The flat rating lowers the take-off power and the torque limit of the engine by the same ' ...
        'share; the gearbox is sized with the lowered values:' newline ...
        'P_rated = P_TO·(1 − r_flat/100),  T_lim,rated = T_lim·(1 − r_flat/100)']}; method];
    assumptions{end + 1} = ['The flat rating lowers the torque limit by the same share as the take-off ' ...
        'power (a decision of this app): the margin between the rating of the engine and its torque limit ' ...
        'stays.'];
end
end

function g = flatRatingGuide(V, checks, F, binding, lang)
% The guide of derived.flat in lang: the flat rating F (gbd.phys.flatRatingOf) of the
% values whose rows V holds, with its checks (those of the rating in percentage points)
% and, with a rating, binding: which value sets the design torque (bindingText); when the
% rating input's upper bound caps the recommended rating, that bound and the margin it
% leaves (gbd.ui.flatCapText).
R = F.R;
n = @(x) gbd.ui.fmt(x, lang);
items = {
    {'Pist irtifası ve en sıcak gün.', 'The airfield and the hottest day.', ...
     {'δ', 'p_TO/p_0', @(v) v('p_TO') / v('p_0')}, ...
     {'T_hot', 'T_ISA + ΔT_hot', @(v) v('T_ISA') + v('ΔT_hot')}}
    {'Motorun en sıcak günde verdiği güç.', 'The power the engine gives on the hottest day.', ...
     {'P_th,hot', 'δ·P_TO·(1 − k·(T_hot − T_c))', @(v) v('δ') * v('P_TO') * (1 - v('k') * (v('T_hot') - v('T_c')))}, ...
     {'P_avail,hot', 'min(P_th,hot, P_TO)', @(v) min(v('P_th,hot'), v('P_TO'))}}
    {'İzinli oran aralığı.', 'The allowed range of ratings.', ...
     {'r_flat,min', 'max(0, 100·(1 − P_avail,hot/P_TO))', @(v) max(0, 100 * (1 - v('P_avail,hot') / v('P_TO')))}, ...
     {'r_flat,max', '100·(1 − P_req/P_TO)', @(v) 100 * (1 - v('P_req') / v('P_TO'))}}
    {'Flat-rated güç ve gücün korunduğu en sıcak gün.', 'The flat-rated power and the hottest day it is held on.', ...
     {'P_rated', 'P_TO·(1 − r_flat/100)', @(v) v('P_TO') * (1 - v('r_flat') / 100)}, ...
     {'ΔT_corner,new', 'T_c + (1 − P_rated/(δ·P_TO))/k − T_ISA', ...
      @(v) v('T_c') + (1 - v('P_rated') / (v('δ') * v('P_TO'))) / v('k') - v('T_ISA')}}};
meaning = {};
if ~isempty(checks)
    meaning = gbd.trace.guideChecks(checks, lang, {}, 'Units', V, 'Points', {'r_flat'});
end
state = gbd.ui.str(['flat_status_' R.status], lang);
if strcmp(lang, 'tr')
    purpose = ['Bu adım motorun uçak için flat rating hesabını yapar: motorun pist irtifasında en sıcak ' ...
        'günde verdiği güç, izinli oran aralığı ve seçilen oranla flat-rated kalkış gücü; dişli ' ...
        'kutusunu boyutlandıran tasarım torku sonraki adımda bundan ve aynı oranla inen tork ' ...
        'sınırından bulunur. Flat rating motorun kalkış gücünü verebileceğinden düşük bir değerde sabitler; ' ...
        'motor bu gücü daha yüksek bir köşe sıcaklığına kadar korur.'];
    method = {
        ['Pistteki basınç ve sıcaklık ISA''dandır (ICAO standart atmosferi); güç basınç oranıyla ' ...
         'ölçeklenir (W. Johnson, NDARC, PDF s. 32–34):' newline 'δ = p_TO/p_0,  T_hot = T_ISA + ΔT_hot']
        ['Köşenin üstünde motorun gücü doğrusal düşer; k, PT6A-66 ve -67 serisinin on bir modelinin kalkış gücü ve ' ...
         'köşe sıcaklığından bulunur (EASA TCDS IM.E.008, PDF s. 8, 10, 15). Motor anma gücünün ' ...
         'üstüne çıkmaz:' newline 'P_th,hot = δ·P_TO·(1 − k·(T_hot − T_c)),  P_avail,hot = min(P_th,hot; P_TO)']
        ['En küçük oran gücü en sıcak günde korur, en büyük oran uçağın istediği güce iner; önerilen ' ...
         'oran, oran girdisinin izin verdiği en büyük orandır (en hafif dişli kutusu, sıcak bölümün en ' ...
         'uzun ömrü): bu en büyük oran ya da, daha küçükse, girdinin üst sınırı:' newline ...
         'r_flat,min = max(0; 100·(1 − P_avail,hot/P_TO)),  r_flat,max = 100·(1 − P_req/P_TO)']
        ['Seçilen oranla flat-rated güç ve bu gücün korunduğu en sıcak gün (yeni köşe):' newline ...
         'P_rated = P_TO·(1 − r_flat/100),  ΔT_corner,new = T_c + (1 − P_rated/(δ·P_TO))/k − T_ISA']};
    meaning{end + 1} = sprintf('Durum: %s.', state);
    if ~isnan(R.T_corner_new_dT)
        meaning{end + 1} = sprintf(['Seçilen oranla flat-rated kalkış gücü %s kW; motor bu ' ...
            'gücü %s''ye kadar korur. %s'], n(R.P_rated), gbd.ui.isaText(R.T_corner_new_dT, n), binding);
    end
    if F.capped
        meaning{end + 1} = gbd.ui.flatCapText(F, lang, 3);
    end
    next = {['derived.torque (Tasarım torku): kalkış torku ve tasarım torku bir oran seçildiyse ' ...
        'flat-rated güçten ve aynı oranla inen tork sınırından, seçilmediyse motorun kendi anma ' ...
        'gücünden gelir.']};
    assumptions = {
        ['Köşenin üstünde güç sıcaklıkla doğrusal düşer. k''nın dayandığı modellerin aynı gaz üretecini ' ...
         'paylaştığı bir çıkarımdır; tip sertifikası bunu söylemez.']
        'Pist irtifasında motor aynı boyutsuz çalışma noktasındadır: güç basınç oranıyla ölçeklenir.'
        'Flat rating yalnız kalkış anmasına uygulanır; tek motorla uçuş ve otomatik güç yedeği anmaları ayrı ele alınmaz.'};
    if ismember('flat_corner_assumed', R.notes)
        assumptions{end + 1} = ['Köşe sıcaklığı verilmediği için 15 °C (ISA deniz seviyesi) alınır: ' ...
            'motorun bugün flat-rated olmadığı kabulü.'];
    end
else
    purpose = ['This step finds the flat rating of the engine for the aircraft: the power the engine ' ...
        'gives on the hottest day at the airfield, the allowed range of ratings and, with the chosen ' ...
        'rating, the flat-rated take-off power; the design torque that sizes the gearbox comes ' ...
        'from it and from the torque limit lowered by the same share in the next step. A flat rating fixes the take-off power ' ...
        'of the engine below what it could give; the engine then holds this power up to a higher ' ...
        'corner temperature.'];
    method = {
        ['The pressure and temperature at the airfield are those of the ISA (ICAO standard atmosphere); ' ...
         'the power scales with the pressure ratio (W. Johnson, NDARC, PDF p. 32–34):' newline ...
         'δ = p_TO/p_0,  T_hot = T_ISA + ΔT_hot']
        ['Above the corner the power of the engine falls linearly; k comes from the take-off power and ' ...
         'corner temperature of eleven PT6A-66 and -67 series models (EASA TCDS IM.E.008, PDF p. 8, 10, 15). ' ...
         'The engine does not go above its rating:' newline ...
         'P_th,hot = δ·P_TO·(1 − k·(T_hot − T_c)),  P_avail,hot = min(P_th,hot, P_TO)']
        ['The smallest rating holds the power on the hottest day, the largest one comes down to the ' ...
         'power the aircraft needs; the recommended rating is the largest the rating input allows (the ' ...
         'lightest gearbox, the longest life of the hot section): that largest rating or, when it is ' ...
         'lower, the upper bound of the input:' newline ...
         'r_flat,min = max(0, 100·(1 − P_avail,hot/P_TO)),  r_flat,max = 100·(1 − P_req/P_TO)']
        ['With the chosen rating, the flat-rated power and the hottest day it is held on (the new ' ...
         'corner):' newline ...
         'P_rated = P_TO·(1 − r_flat/100),  ΔT_corner,new = T_c + (1 − P_rated/(δ·P_TO))/k − T_ISA']};
    meaning{end + 1} = sprintf('State: %s.', state);
    if ~isnan(R.T_corner_new_dT)
        meaning{end + 1} = sprintf(['With the chosen rating the flat-rated take-off power is %s kW; ' ...
            'the engine holds this power up to %s. %s'], n(R.P_rated), gbd.ui.isaText(R.T_corner_new_dT, n), ...
            binding);
    end
    if F.capped
        meaning{end + 1} = gbd.ui.flatCapText(F, lang, 3);
    end
    next = {['derived.torque (Design torque): the take-off and the design torque come from the ' ...
        'flat-rated power and the torque limit lowered by the same share when a rating is chosen, from ' ...
        'the rating of the engine otherwise.']};
    assumptions = {
        ['Above the corner the power falls linearly with the temperature. That the models k rests on ' ...
         'share one gas generator is an inference; the type certificate does not state it.']
        'At the airfield the engine runs at the same dimensionless operating point: the power scales with the pressure ratio.'
        'The flat rating applies to the take-off rating only; the one-engine and automatic power reserve ratings are not treated apart.'};
    if ismember('flat_corner_assumed', R.notes)
        assumptions{end + 1} = ['As the corner temperature is not given, 15 °C (ISA sea level) is taken: ' ...
            'the engine is taken as not flat rated today.'];
    end
end
g = gbd.trace.guide(purpose, method, gbd.trace.guideCalc(V, items, lang), meaning, next, assumptions);
end

function g = ratioGuide(V, auto, lang)
% The guide of derived.ratio in lang.
n = @(name) gbd.ui.fmt(V(name).x, lang);
items = {{'Hedef oran ve oran penceresi.', 'Target ratio and ratio window.', ...
    {'i_target', 'n_out/n_prop', @(v) v('n_out') / v('n_prop')}, ...
    {'i_low', '(1 − i_tol)·i_target', @(v) (1 - v('i_tol')) * v('i_target')}, ...
    {'i_high', '(1 + i_tol)·i_target', @(v) (1 + v('i_tol')) * v('i_target')}}};
if strcmp(lang, 'tr')
    purpose = ['Bu adım hedef dişli oranını ve diş takımı aramasının oran penceresini bulur: motor ' ...
        'çıkış devrini pervane devrine indiren toplam oran ve gereksinimin izin verdiği tolerans.'];
    method = {['Hedef oran devirlerin oranıdır; pencere onun bağıl toleransla iki yanıdır (SYS-02):' newline ...
        'i_target = n_out/n_prop,  i_low = (1 − i_tol)·i_target,  i_high = (1 + i_tol)·i_target']};
    meaning = {'Bu adımda kontrol yok.', windowMeaning(V, lang, false)};
    next = {'arch.screen (Mimari elemesi): i_target her mimarinin oran penceresiyle karşılaştırılır.'
        teethNext(lang, false)
        'select (Tasarım seçimi): i_target, seçilen tasarımın oran hatasının ölçüsüdür.'};
    if auto
        next{end + 1} = 'arch.select (Mimari seçimi): mimarilerin oran hataları da i_target ile ölçülür.';
    end
    assumptions = {sprintf(['Tolerans i_tol = %s gereksinimin (SYS-02) değeridir; devirler sabit çalışma ' ...
        'noktalarıdır ve dişli kutusunun tek, sabit bir oranı vardır.'], n('i_tol'))};
else
    purpose = ['This step finds the target gear ratio and the ratio window of the tooth-count search: the ' ...
        'overall ratio that brings the engine output speed down to the propeller speed, and the ' ...
        'tolerance the requirement allows.'];
    method = {['The target ratio is the ratio of the speeds; the window lies on both sides of it by the ' ...
        'relative tolerance (SYS-02):' newline ...
        'i_target = n_out/n_prop,  i_low = (1 − i_tol)·i_target,  i_high = (1 + i_tol)·i_target']};
    meaning = {'This step has no checks.', windowMeaning(V, lang, false)};
    next = {'arch.screen (Architecture screening): i_target is compared with the ratio window of each architecture.'
        teethNext(lang, false)
        'select (Design selection): i_target is the measure of the ratio error of the selected design.'};
    if auto
        next{end + 1} = 'arch.select (Architecture selection): the ratio errors of the architectures are against i_target too.';
    end
    assumptions = {sprintf(['The tolerance i_tol = %s is the value of the requirement (SYS-02); the speeds ' ...
        'are fixed operating points and the gearbox has one fixed ratio.'], n('i_tol'))};
end
g = gbd.trace.guide(purpose, method, gbd.trace.guideCalc(V, items, lang), meaning, next, assumptions);
end

function g = tipGuide(V, checks, lang)
% The guide of derived.tip in lang.
items = {{'Uç Mach sayıları, en yüksek pervane devri ve en küçük oran.', ...
    'Tip Mach numbers, highest propeller speed and smallest ratio.', ...
    {'M_tip', '√((π·D·n_prop·(n_cr/100)/60)² + (V_cruise/3.6)²)/a', ...
     @(v) sqrt((pi * v('D') * v('n_prop') * (v('n_cr') / 100) / 60)^2 + (v('V_cruise') / 3.6)^2) / v('a')}, ...
    {'M_tip,0', 'π·D·n_prop/(60·a_0)', @(v) pi * v('D') * v('n_prop') / (60 * v('a_0'))}, ...
    {'n_prop,max', '60·√((M_tip,max·a)² − (V_cruise/3.6)²)/(π·D·n_cr/100)', ...
     @(v) 60 * sqrt((v('M_tip,max') * v('a'))^2 - (v('V_cruise') / 3.6)^2) / (pi * v('D') * v('n_cr') / 100)}, ...
    {'i_min', 'n_out/n_prop,max', @(v) v('n_out') / v('n_prop,max')}}};
[meaning, k, margin] = gbd.trace.guideChecks(checks, lang, {}, 'Units', V);
pct = gbd.ui.fmt(100 * margin, lang, 'Significant', 2);
if strcmp(lang, 'tr')
    purpose = ['Bu adım pervane ucunun Mach sayısını seyirde ve yerde (statik) bulur ve sınırlarıyla ' ...
        'karşılaştırır: uç Mach sayısı yükseldikçe pervane verimi düşer ve gürültü artar. Pervane devrinin ' ...
        'üst sınırı ve onunla en küçük toplam oran da buradan gelir.'];
    method = {
        ['Seyirde uç hızı dönme hızı ile uçuş hızının bileşkesidir; ses hızı a, seyir irtifası h''de ISA''dan ' ...
         '(ICAO standart atmosferi; Gudmundsson, General Aviation Aircraft Design, bölüm 15):' newline ...
         'M_tip = √((π·D·n_prop·(n_cr/100)/60)² + (V_cruise/3,6)²)/a ≤ M_tip,max']
        ['Yerde (statik) uç hızı yalnız dönme hızıdır; deniz seviyesi ses hızı a_0 ile ses altında ' ...
         'kalmalıdır:' newline 'M_tip,0 = π·D·n_prop/(60·a_0) < 1']
        ['En yüksek pervane devri, seyirde M_tip = M_tip,max yapan devirdir; en küçük oran motor çıkış ' ...
         'devrinin bu devre oranıdır:' newline ...
         'n_prop,max = 60·√((M_tip,max·a)² − (V_cruise/3,6)²)/(π·D·n_cr/100),  i_min = n_out/n_prop,max']};
    if k > 0 && strcmp(checks(k).quantity, 'M_tip,0')
        meaning{end + 1} = sprintf(['Belirleyici kontrol M_tip,0 (pay %%%s): yerdeki (statik) uç hızı ' ...
            'sınırına en yakındır; daha düşük bir pervane devri n_prop ya da daha küçük bir çap D onu ' ...
            'düşürür.'], pct);
    elseif k > 0
        meaning{end + 1} = sprintf(['Belirleyici kontrol %s (pay %%%s): seyirde pervane devri n_prop,max''ı ' ...
            'aşamaz; daha düşük bir pervane devri (daha büyük oran) ya da daha küçük bir çap uç Mach ' ...
            'sayısını düşürür.'], checks(k).quantity, pct);
    end
    next = {['arch.screen (Mimari elemesi): koşu ona ancak bu kontroller sağlanınca geçer; bu adımın ' ...
        'çıktıları sonraki hesaplara girmez. i_min, parametre modelinin pervane devrine koyduğu üst ' ...
        'sınırın karşılığıdır.']};
    assumptions = {
        'Atmosfer ISA''dır (standart gün); seyir hızı ve irtifası tek bir tasarım noktasıdır.'
        ['Statik uç Mach sayısının 1''in altında kalması her zaman denetlenir; ayrı bir statik sınır ' ...
         'verilirse o da.']};
else
    purpose = ['This step finds the Mach number of the propeller tip in cruise and on the ground (static) ' ...
        'and compares them with their limits: as the tip Mach number rises, the propeller efficiency falls ' ...
        'and the noise grows. The upper limit of the propeller speed, and with it the smallest overall ' ...
        'ratio, come from here as well.'];
    method = {
        ['In cruise the tip speed combines the rotational and the flight speed; the speed of sound a at ' ...
         'the cruise altitude h is that of the ISA (ICAO standard atmosphere; Gudmundsson, General ' ...
         'Aviation Aircraft Design, chapter 15):' newline ...
         'M_tip = √((π·D·n_prop·(n_cr/100)/60)² + (V_cruise/3.6)²)/a ≤ M_tip,max']
        ['On the ground (static) the tip speed is the rotational speed alone; with the sea-level speed of ' ...
         'sound a_0 it must stay subsonic:' newline 'M_tip,0 = π·D·n_prop/(60·a_0) < 1']
        ['The highest propeller speed is the one at which M_tip = M_tip,max in cruise; the smallest ratio ' ...
         'is the engine output speed over it:' newline ...
         'n_prop,max = 60·√((M_tip,max·a)² − (V_cruise/3.6)²)/(π·D·n_cr/100),  i_min = n_out/n_prop,max']};
    if k > 0 && strcmp(checks(k).quantity, 'M_tip,0')
        meaning{end + 1} = sprintf(['The check that governs is M_tip,0 (margin %s %%): the static tip speed ' ...
            'on the ground is nearest its limit; a lower propeller speed n_prop or a smaller diameter D ' ...
            'lowers it.'], pct);
    elseif k > 0
        meaning{end + 1} = sprintf(['The check that governs is %s (margin %s %%): in cruise the propeller ' ...
            'speed cannot exceed n_prop,max; a lower propeller speed (a larger ratio) or a smaller diameter ' ...
            'lowers the tip Mach number.'], checks(k).quantity, pct);
    end
    next = {['arch.screen (Architecture screening): the run goes on to it only when these checks hold; the ' ...
        'outputs of this step enter no later calculation. i_min matches the upper limit the parameter ' ...
        'model puts on the propeller speed.']};
    assumptions = {
        'The atmosphere is the ISA (standard day); the cruise speed and altitude are one design point.'
        'The static tip Mach number staying below 1 is always checked, and a separate static limit when it is given.'};
end
g = gbd.trace.guide(purpose, method, gbd.trace.guideCalc(V, items, lang), meaning, next, assumptions);
end
