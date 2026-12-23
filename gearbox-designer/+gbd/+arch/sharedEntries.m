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
% The entry derived.ratio e of a run whose range bounds pairs of combinations: the
% meaning item of the range and its next item on teeth.rules speak of the two stages.
V = gbd.trace.guideValues(e.inputs, e.outputs);
for lang = {'tr', 'en'}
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
what = gbd.ui.byLang(lang, ['dişliler tasarım torkuna (T_design) göre boyutlandırılır. Statik kontrolde bu ' ...
    'tork K_tr ile çarpılır.'], ['the gears are sized for the design torque (T_design). In the static check ' ...
    'this torque is multiplied by K_tr.']);
if isempty(stages)
    s = gbd.ui.byLang(lang, ['Kademe adımları: ' what], ['The stage steps: ' what]);
    return
end
titles = arrayfun(@(e) shortTitle(e.(['title_' lang])), stages, 'UniformOutput', false);
s = sprintf('%s (%s): %s', listText({stages.id}, gbd.ui.byLang(lang, 've', 'and')), strjoin(titles, ', '), what);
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
note = struct('tr', '', 'en', '');           % the state and the notes of the engine's page
for lang = {'tr', 'en'}
    [~, notes] = gbd.ui.flatRatingRows(F, S, lang{1});
    state = sprintf(gbd.ui.byLang(lang{1}, 'Durum: %s.', 'State: %s.'), gbd.ui.str(['flat_status_' R.status], lang{1}));
    note.(lang{1}) = strjoin([{state}, notes], ' ');
end
V = gbd.trace.guideValues(inputs, outputs);
G = {flatRatingGuide(V, checks, F, bindingText(S, in, 'tr'), 'tr'), ...
    flatRatingGuide(V, checks, F, bindingText(S, in, 'en'), 'en')};
tex = ['\delta = \frac{p_{TO}}{p_0},\quad T_{hot} = T_{ISA} + \Delta T_{hot},\quad P_{th,hot} = \delta\,P_{TO}\,(1 ' ...
    '- k\,(T_{hot} - T_c)),\quad P_{avail,hot} = \min(P_{th,hot},\, P_{TO}),\quad r_{flat,min} = \max(0,\, 100\,(1 ' ...
    '- P_{avail,hot}/P_{TO})),\quad r_{flat,max} = 100\,(1 - P_{req}/P_{TO}),\quad P_{rated} = P_{TO}\,(1 - ' ...
    'r_{flat}/100),\quad \Delta T_{corner,new} = T_c + \frac{1 - P_{rated}/(\delta\,P_{TO})}{k} - T_{ISA}'];
e = gbd.trace.entry('derived.flat', 'Flat rating: kalkış gücü ne kadar kısılabilir?', ...
    'Flat rating: by how much can the take-off power be reduced?', tex, inputs, outputs, ...
    ['EASA TCDS IM.E.008, PDF s. 8, 10, 15 (k: PT6A-66 ve -67 serisindeki on bir modelin kalkış gücü ve köşe ' ...
     'sıcaklığı); W. Johnson, NDARC Theoretical Basis and Architecture, NASA, PDF s. 32–34 (gücün ' ...
     'basınç oranıyla ölçeklenmesi); ICAO standart atmosferi; Gudmundsson, General Aviation Aircraft ' ...
     'Design, 2. baskı, bölüm 7.1 (flat rating); bu uygulamanın kuralı (kısma oranı, en sıcak günü ve uçağın ' ...
     'istediği gücü karşılayan aralıkta olur)'], ...
    ['EASA TCDS IM.E.008, PDF p. 8, 10, 15 (k: take-off power and corner temperature of eleven ' ...
     'PT6A-66 and -67 series models); W. Johnson, NDARC Theoretical Basis and Architecture, NASA, PDF p. 32–34 ' ...
     '(the power scaled with the pressure ratio); ICAO standard atmosphere; Gudmundsson, General ' ...
     'Aviation Aircraft Design, 2nd edition, chapter 7.1 (flat rating); rule of this app (the reduction lies ' ...
     'in the range that meets the hottest day and the power the aircraft needs)'], ...
    checks, note.tr, note.en, G{:});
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
% why the propeller shaft torque here is not that of the engine's page
note_tr = {['Motor ve görev sayfasında da bir pervane mili torku yazar (T_prop). O değer kalkış gücünden, ' ...
    'buradaki T_prop,design ise tasarım torkundan gelir. Motorun tork sınırı kalkış torkundan büyükse buradaki ' ...
    'değer daha büyük çıkar.']};
note_en = {['The page Engine and mission also shows a propeller shaft torque (T_prop). That value comes from the ' ...
    'take-off power, while T_prop,design here comes from the design torque. If the torque limit of the engine is ' ...
    'above the take-off torque, the value here is the larger one.']};
if given && limit < S.T_TO_Nm
    note_tr{end + 1} = sprintf(['Motorun tork sınırı (%s) kalkış torkundan (T_TO) küçük. Motor bu sınırla kalkış ' ...
        'gücünü anma devrinde veremez. Bu iki girdi birbiriyle çelişir. Tasarım torku olarak kalkış torku ' ...
        'kullanıldı.'], lim);
    note_en{end + 1} = sprintf(['The torque limit of the engine (%s) is below the take-off torque (T_TO). Within ' ...
        'this limit the engine cannot deliver its take-off power at the rated speed. These two inputs contradict ' ...
        'each other. The take-off torque was used as the design torque.'], lim);
end
if flat
    n = @(x, lang) gbd.ui.fmt(x, lang);
    note_tr{end + 1} = [sprintf(['Flat rating uygulandı: kalkış gücü %%%s kısıldı (r_flat). Motorun kendi kalkış ' ...
        'gücü P_TO = %s kW, kısılmış güç P_rated = %s kW.'], n(S.flat_pct, 'tr'), n(S.P_TO_kW, 'tr'), ...
        n(S.P_rated_kW, 'tr')) ' ' bindingText(S, in, 'tr')];
    note_en{end + 1} = [sprintf(['A flat rating applies: the take-off power is reduced by %s %% (r_flat). The ' ...
        'take-off power of the engine itself is P_TO = %s kW, the reduced power P_rated = %s kW.'], ...
        n(S.flat_pct, 'en'), n(S.P_TO_kW, 'en'), n(S.P_rated_kW, 'en')) ' ' bindingText(S, in, 'en')];
end
% the inputs no sizing of this version reads, by their labels (gbd.params.definitions)
defs = gbd.params.definitions();
[~, k] = ismember(gbd.arch.unusedInputs(S), {defs.id});
if isscalar(k)
    unused = {'Şu girdi bu sürümde boyutlandırmayı etkilemez: %s.', ...
        'This input does not affect the sizing in this version: %s.'};
else
    unused = {'Şu girdiler bu sürümde boyutlandırmayı etkilemez: %s.', ...
        'These inputs do not affect the sizing in this version: %s.'};
end
note_tr{end + 1} = sprintf(unused{1}, strjoin({defs(k).label_tr}, ', '));
note_en{end + 1} = sprintf(unused{2}, strjoin({defs(k).label_en}, ', '));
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
    ['Bu uygulamanın tasarım kuralı: tasarım torku = ' rule ', kısa süreli tork = K_tr · tasarım torku' K_reference{1}], ...
    ['Design rule of this app: design torque = ' rule ', short-time torque = K_tr · design torque' K_reference{2}], ...
    gbd.trace.noChecks(), strjoin(note_tr, ' '), strjoin(note_en, ' '), G{:});
end

function [source, reference] = overloadSource(S)
% Where the overload factor K_tr of the design comes from: its source among the inputs
% (the input K_transient, the transient torque limit of the engine or the regulation) and
% what the reference of the entry says of it, in Turkish and in English: the requirement
% of the T700 study for that engine only.
source = 'parametre: K_transient';
reference = {'', ''};
if strcmp(char(S.engine_id), 'study_t700')
    reference = {'; K_tr: turboprop-from-turboshaft gereksinimler v1, LD-01 (kısa süreli tork %137,5, 20 s)', ...
        '; K_tr: turboprop-from-turboshaft requirements v1, LD-01 (short-time torque 137.5 %, 20 s)'};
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
% Under a flat rating, the sentences in lang that say which value sets the design torque,
% and so the power the gearbox is sized with, by the rule of T_design_Nm (max(T_TO,
% T_lim,rated), gbd.params.definitions), with both numbers: the flat-rated torque limit
% when it is above the take-off torque T_TO = 1000 P_rated/ω_out (the gearbox is then
% sized with the larger power P_design), T_TO otherwise (P_design = P_rated). '' without
% a rating. in holds the design power P [W] of the run (gbd.arch.baseInputs).
s = '';
if ~(isscalar(S.flat_pct) && ~isnan(S.flat_pct))
    return
end
n = @(x) gbd.ui.fmtShort(x, lang);
T_TO = S.T_TO_Nm;
limit = S.T_lim_rated_Nm;
given = isscalar(limit) && ~isnan(limit);
P_design = in.P / 1e3;
if given && limit > T_TO                     % the larger of the two: the limit
    s = sprintf(gbd.ui.byLang(lang, ['Tasarım torkunu motorun kısılmış tork sınırı belirler (T_lim,rated = %s N·m). ' ...
        'Kısılmış güçten gelen kalkış torku daha küçüktür (T_TO = %s N·m). Bu yüzden dişli kutusu, kısılmış güçten ' ...
        '(P_rated = %s kW) daha büyük bir güçle boyutlandırılır: P_design = %s kW. İki tork da sonraki adımda ' ...
        'hesaplanır.'], ...
        ['The design torque is the reduced torque limit of the engine (T_lim,rated = %s N·m). The take-off torque ' ...
        'from the reduced power is smaller (T_TO = %s N·m). The gearbox is therefore sized for more than the ' ...
        'reduced power (P_rated = %s kW): P_design = %s kW. The next step calculates both torques.']), n(limit), n(T_TO), n(S.P_rated_kW), n(P_design));
elseif given
    s = sprintf(gbd.ui.byLang(lang, ['Tasarım torkunu, kısılmış güçten gelen kalkış torku belirler (T_TO = %s N·m). ' ...
        'Motorun kısılmış tork sınırı bundan büyük değildir (T_lim,rated = %s N·m). Dişli kutusu kısılmış güçle ' ...
        'boyutlandırılır: P_design = P_rated = %s kW.'], ...
        ['The design torque is the take-off torque from the reduced power (T_TO = %s N·m). The reduced torque ' ...
        'limit of the engine is not above it (T_lim,rated = %s N·m). The gearbox is sized for the reduced power: ' ...
        'P_design = P_rated = %s kW.']), n(T_TO), n(limit), n(P_design));
else
    s = sprintf(gbd.ui.byLang(lang, ['Motorun tork sınırı girilmedi. Bu yüzden tasarım torku, kısılmış güçten gelen ' ...
        'kalkış torkudur (T_TO = %s N·m). Dişli kutusu kısılmış güçle boyutlandırılır: P_design = P_rated = %s kW.'], ...
        ['No torque limit was entered for the engine. The design torque is therefore the take-off torque from the ' ...
        'reduced power (T_TO = %s N·m). The gearbox is sized for the reduced power: P_design = P_rated = %s kW.']), ...
        n(T_TO), n(P_design));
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
e = gbd.trace.entry('derived.ratio', 'Gereken dişli oranı: izin verilen aralık', ...
    'Gear ratio needed: the allowed range', ...
    ['i_{target} = \frac{n_{out}}{n_{prop}},\quad i_{low} = (1 - i_{tol})\,i_{target},\quad ' ...
     'i_{high} = (1 + i_{tol})\,i_{target}'], ...
    inputs, outputs, ...
    ['turboprop-from-turboshaft gereksinimler v1, SYS-02 (devirler, toplam oran ve ±%0,5 ' ...
     'tolerans); turboprop-from-turboshaft final raporu (docs/final_report_tr.pdf), bölüm IV.C, ' ...
     's. 16, Tablo 7 (oran kuralı); Lynwander, Gear Drive Systems, bölüm 9 (planet dişli dizileri)'], ...
    ['turboprop-from-turboshaft requirements v1, SYS-02 (speeds, overall ratio and ±0.5 % ' ...
     'tolerance); turboprop-from-turboshaft final report (docs/final_report_en.pdf), Section ' ...
     'IV.C, p. 15, Table 7 (ratio rule); Lynwander, Gear Drive Systems, chapter 9 (planetary ' ...
     'gear trains)'], ...
    gbd.trace.noChecks(), '', '', G{:});
end

function s = windowMeaning(V, lang, pairs)
% The meaning item of the range of derived.ratio in lang, for a combination of tooth
% counts or, when pairs, the combinations of two stages: what it bounds and the propeller
% speed it allows.
dn = gbd.ui.fmtShort(V('n_prop').x * V('i_tol').x, lang);
if pairs
    what = gbd.ui.byLang(lang, ['İki kademenin diş sayıları birlikte bu aralıkta bir oran vermelidir (i_low ile ' ...
        'i_high arasında).'], ...
        'The tooth counts of the two stages must together give a ratio in this range (between i_low and i_high).');
else
    what = gbd.ui.byLang(lang, 'Seçilecek diş sayıları bu aralıkta bir oran vermelidir (i_low ile i_high arasında).', ...
        'The tooth counts to be chosen must give a ratio in this range (between i_low and i_high).');
end
s = [what ' ' sprintf(gbd.ui.byLang(lang, 'Aralığın uçlarında pervane devri, istenen devirden yaklaşık %s rpm sapar.', ...
    'At the ends of the range the propeller speed is about %s rpm off the speed asked for.'), dn)];
end

function s = teethNext(lang, pairs)
% The next item of derived.ratio on teeth.rules in lang: the range of the combinations
% of tooth counts or, when pairs, of the combinations of two stages.
if pairs
    s = gbd.ui.byLang(lang, ['teeth.rules (Diş sayısı kuralları): iki kademenin birlikte verdiği oran i_low – ' ...
        'i_high aralığında olmalıdır.'], ['teeth.rules (Tooth-count rules): the ratio the two stages give together ' ...
        'must lie in the range i_low – i_high.']);
else
    s = gbd.ui.byLang(lang, ['teeth.rules (Diş sayısı kuralları): oranı i_low – i_high aralığında olmayan diş ' ...
        'sayıları çıkarılır.'], ['teeth.rules (Tooth-count rules): tooth counts whose ratio is not in the range ' ...
        'i_low – i_high are dropped.']);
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
e = gbd.trace.entry('derived.tip', 'Pervane ucunun Mach sayısı (seyirde ve yerde)', ...
    'Mach number of the propeller tip (in cruise and on the ground)', ...
    ['M_{tip} = \frac{\sqrt{(\pi D\,n_{prop}\,(n_{cr}/100)/60)^2 + (V_{cruise}/3.6)^2}}{a} \le M_{tip,max},\quad ' ...
     'M_{tip,0} = \frac{\pi D\,n_{prop}/60}{a_0} < 1,\quad M_{tip,0} \le M_{tip,0,max},\quad n_{prop,max} = ' ...
     '\frac{60\sqrt{(M_{tip,max}\,a)^2 - (V_{cruise}/3.6)^2}}{\pi D\,(n_{cr}/100)},\quad i_{min} = ' ...
     '\frac{n_{out}}{n_{prop,max}}'], ...
    inputs, outputs, ...
    ['ISA (ICAO standart atmosferi, troposfer); Gudmundsson, General Aviation Aircraft Design, ' ...
     '2. baskı, bölüm 15 (pervane itki modeli: uç hızı ve uç Mach sayısı); bu uygulamanın ' ...
     'kuralı (yerdeki uç Mach sayısı 1''den küçük olur)'], ...
    ['ISA (ICAO standard atmosphere, troposphere); Gudmundsson, General Aviation Aircraft ' ...
     'Design, 2nd edition, chapter 15 (thrust modelling for propellers: tip speed and tip ' ...
     'Mach number); rule of this app (the tip Mach number on the ground is below 1)'], ...
    checks, '', '', G{:});
end

function s = givenSource(id, x)
% Source text of an optional parameter, saying so when it is not given (NaN) in the
% words of the dictionary (src_not_given; the English page translates them).
s = ['parametre: ' id];
if isnan(x)
    s = [s ' ' gbd.ui.str('src_not_given', 'tr')];
end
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
item = @gbd.trace.guideItem;
n = @(name) gbd.ui.fmtShort(V(name).x, lang);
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
    [{'Tasarım torku ve pervane milinin torku.', 'Design torque and propeller shaft torque.'}, ...
    limit, {design, ...
    {'P_design', 'T_design·ω_out/1000', @(v) v('T_design') * v('ω_out') / 1000}, ...
    {'T_prop,design', '1000·P_design/ω_prop', @(v) 1000 * v('P_design') / v('ω_prop')}}], ...
    {'Kısa süreli torklar.', 'Short-time torques.', ...
    {'T_tr', 'K_tr·T_design', @(v) v('K_tr') * v('T_design')}, ...
    {'T_prop,tr', 'K_tr·T_prop,design', @(v) v('K_tr') * v('T_prop,design')}}};
times = gbd.ui.fmtShort(V('n_out').x / V('n_prop').x, lang);
if strcmp(lang, 'tr')
    purpose = ['Bu adım, dişli kutusunun hangi torka göre boyutlandırılacağını bulur. Önce motorun kalkışta verdiği ' ...
        'tork hesaplanır. Motor için girilen tork sınırı daha büyükse tasarım torku o sınırdır. Sonra pervane ' ...
        'milinin torku ve kısa süreli torklar bulunur. Dişliler ve miller tasarım torkuna göre boyutlandırılır. ' ...
        'Rulmanların yükü bu torktan ve görev profilinden bulunur.'];
    method = {
        item('Açısal hızlar devirlerden, kalkış torku (T_TO) kalkış gücünden bulunur.', ...
            'ω_out = 2·π·n_out/60,  ω_prop = 2·π·n_prop/60,  T_TO = 1000·P_TO/ω_out')
        item(['Tasarım torku (T_design), kalkış torku ile motorun tork sınırının (T_lim) büyük olanıdır. Bu, ' ...
            'uygulamanın tasarım kuralıdır. Tasarım gücü (P_design), bu torkun motorun çıkış devrindeki gücüdür.'], ...
            'T_design = max(T_TO; T_lim),  P_design = T_design·ω_out/1000')
        item(['Pervane milinin torku (T_prop,design), tasarım gücünün pervane devrindeki torkudur. Kayıplar hesaba ' ...
            'katılmaz.'], 'T_prop,design = 1000·P_design/ω_prop')
        item(['Kısa süreli tork, anma torkunu aşan ve en çok 20 saniye süren torktur. Tasarım torkunun K_tr ' ...
            'katıdır. Statik kontrollerde ve millerin limit yük hesabında kullanılır. Limit yük, uçağın hizmette ' ...
            'görmesi beklenen en büyük yüktür.'], 'T_tr = K_tr·T_design,  T_prop,tr = K_tr·T_prop,design')};
    if given
        why = sprintf(['Motorun tork sınırı girildi (%s = %s N·m). Tasarım torku, kalkış torku ile bu sınırın büyük ' ...
            'olanıdır: %s N·m.'], lim, n(lim), n('T_design'));
    else
        why = sprintf(['Motorun tork sınırı girilmedi. Bu yüzden tasarım torku kalkış torkuna eşittir: ' ...
            '%s N·m.'], n('T_design'));
    end
    meaning = {'Bu adımda bir sınırla karşılaştırılan değer yoktur.', why, sprintf(['Pervane mili, motorun çıkış ' ...
        'milinden %s kat daha yavaş döner. Torku bu yüzden aynı oranda büyür: %s N·m. En büyük torku pervane mili ' ...
        've son kademe taşır.'], times, n('T_prop,design'))};
    next = {
        stageItem([], 'tr')
        ['layout.shafts (Miller): miller bu adımın torklarıyla boyutlandırılır (T_design ve T_prop,design). Limit ' ...
         'yükte bu torklar K_tr ile çarpılır.']};
    assumptions = {
        ['Dişlilerin ve rulmanların kayıpları hesaba katılmaz, verim 1 alınır. Pervane milinin torku bu yüzden ' ...
         'gerçekte olandan biraz büyük çıkar.']
        ['Dişliler, tasarım torku hiç azalmadan 10¹⁰ çevrim boyunca etkiyormuş gibi hesaplanır. Görev profili ' ...
         'yalnız rulman ömründe kullanılır. Görev profili, uçuşun her bölümünün süresini ve torkunu verir.']
        ['Devirler sabittir. Kısa süreli aşırı devir yalnız rulmanların statik emniyet katsayısında ve DN değerinde ' ...
         'kullanılır.']};
    if plain
        assumptions{end} = ['Devirler sabittir. Kısa süreli aşırı devir ana rulmanların DN değerinde kullanılır. ' ...
            'Düzende planet varsa kaymalı planet yataklarının kısa süreli yükteki yağ filminde ve ortalama ' ...
            'basıncında da kullanılır.'];
    end
else
    purpose = ['This step finds the torque the gearbox is sized for. It first calculates the torque the engine ' ...
        'gives at take-off. If the torque limit entered for the engine is larger, that limit is the design torque. ' ...
        'Then the torque of the propeller shaft and the short-time torques follow. The gears and shafts are sized ' ...
        'for the design torque. The load of the bearings follows from this torque and the mission profile.'];
    method = {
        item('The angular speeds follow from the speeds, the take-off torque (T_TO) from the take-off power.', ...
            'ω_out = 2·π·n_out/60,  ω_prop = 2·π·n_prop/60,  T_TO = 1000·P_TO/ω_out')
        item(['The design torque (T_design) is the larger of the take-off torque and the torque limit of the engine ' ...
            '(T_lim). This is the design rule of the app. The design power (P_design) is the power of this torque ' ...
            'at the output speed.'], 'T_design = max(T_TO, T_lim),  P_design = T_design·ω_out/1000')
        item(['The torque of the propeller shaft (T_prop,design) is that of the design power at the propeller ' ...
            'speed. Losses are not taken into account.'], 'T_prop,design = 1000·P_design/ω_prop')
        item(['The short-time torque is a torque above the rated one that lasts at most 20 seconds. It is K_tr ' ...
            'times the design torque. It is used in the static checks and in the limit load of the shafts. The ' ...
            'limit load is the largest load the aircraft is expected to see in service.'], ...
            'T_tr = K_tr·T_design,  T_prop,tr = K_tr·T_prop,design')};
    if given
        why = sprintf(['A torque limit was entered for the engine (%s = %s N·m). The design torque is the larger of ' ...
            'the take-off torque and this limit: %s N·m.'], lim, n(lim), n('T_design'));
    else
        why = sprintf(['No torque limit was entered for the engine. The design torque therefore equals the take-off ' ...
            'torque: %s N·m.'], n('T_design'));
    end
    meaning = {'No value of this step is compared with a limit.', why, sprintf(['The propeller shaft turns %s times ' ...
        'slower than the output shaft of the engine. Its torque grows in the same proportion: %s N·m. The propeller ' ...
        'shaft and the last stage carry the largest torque.'], times, n('T_prop,design'))};
    next = {
        stageItem([], 'en')
        ['layout.shafts (Shafts): the shafts are sized for the torques of this step (T_design and T_prop,design). ' ...
         'At limit load these torques are multiplied by K_tr.']};
    assumptions = {
        ['The losses of the gears and bearings are not taken into account, the efficiency is 1. The torque of the ' ...
         'propeller shaft therefore comes out slightly larger than it really is.']
        ['The gears are rated as if the design torque acted for 10¹⁰ cycles without ever falling. The mission ' ...
         'profile is used only for the life of the bearings. It gives the time and the torque of each part of a ' ...
         'flight.']
        ['The speeds are constant. The short-time overspeed is used only in the static safety factor and the DN ' ...
         'value of the bearings.']};
    if plain
        assumptions{end} = ['The speeds are constant. The short-time overspeed is used in the DN value of the main ' ...
            'bearings. In an arrangement with planets it also affects their plain bearings: the oil film and the ' ...
            'mean pressure at the short-time load.'];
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
item = @gbd.trace.guideItem;
reduced = 'P_rated = P_TO·(1 − r_flat/100),  T_lim,rated = T_lim·(1 − r_flat/100)';
method{1} = strrep(method{1}, 'T_TO = 1000·P_TO/ω_out', 'T_TO = 1000·P_rated/ω_out');
method{2} = regexprep(method{2}, 'T_lim\)', 'T_lim,rated)');
if strcmp(lang, 'tr')
    purpose = [purpose ' Kalkış gücü kısıldıysa (flat rating) kısılmış güç ve kısılmış tork sınırı kullanılır.'];
    method = [{item(['Flat rating, kalkış gücünü ve motorun tork sınırını aynı oranda kısar. Dişli kutusu kısılmış ' ...
        'değerlere göre boyutlandırılır (P_rated ve T_lim,rated).'], reduced)}; method];
    assumptions{end + 1} = ['Motorun tork sınırı, kalkış gücüyle aynı oranda kısılır. Bu, uygulamanın kararıdır. ' ...
        'Böylece motorun gücü ile tork sınırı arasındaki oran değişmez.'];
else
    purpose = [purpose ' If the take-off power is reduced (flat rating), the reduced power and the reduced torque ' ...
        'limit are used.'];
    method = [{item(['A flat rating reduces the take-off power and the torque limit of the engine by the same ' ...
        'share. The gearbox is sized for the reduced values (P_rated and T_lim,rated).'], reduced)}; method];
    assumptions{end + 1} = ['The torque limit of the engine is reduced by the same share as the take-off power. ' ...
        'This is a decision of the app. The proportion between the power of the engine and its torque limit then ' ...
        'stays the same.'];
end
end

function g = flatRatingGuide(V, checks, F, binding, lang)
% The guide of derived.flat in lang: the flat rating F (gbd.phys.flatRatingOf) of the
% values whose rows V holds, with its checks (those of the rating in percentage points)
% and, with a rating, binding: which value sets the design torque (bindingText); when the
% rating input's upper bound caps the recommended rating, that bound and the margin it
% leaves (gbd.ui.flatCapText).
item = @gbd.trace.guideItem;
R = F.R;
short = @(x) gbd.ui.fmtShort(x, lang);
items = {
    {'Pistin basınç oranı, en sıcak gün.', 'Pressure ratio at the airfield and the hottest day.', ...
     {'δ', 'p_TO/p_0', @(v) v('p_TO') / v('p_0')}, ...
     {'T_hot', 'T_ISA + ΔT_hot', @(v) v('T_ISA') + v('ΔT_hot')}}
    {'Motorun en sıcak günde verebildiği güç.', 'The power the engine can give on the hottest day.', ...
     {'P_th,hot', 'δ·P_TO·(1 − k·(T_hot − T_c))', @(v) v('δ') * v('P_TO') * (1 - v('k') * (v('T_hot') - v('T_c')))}, ...
     {'P_avail,hot', 'min(P_th,hot, P_TO)', @(v) min(v('P_th,hot'), v('P_TO'))}}
    {'Kısma oranının alt ve üst sınırı.', 'The lower and upper bound of the reduction.', ...
     {'r_flat,min', 'max(0, 100·(1 − P_avail,hot/P_TO))', @(v) max(0, 100 * (1 - v('P_avail,hot') / v('P_TO')))}, ...
     {'r_flat,max', '100·(1 − P_req/P_TO)', @(v) 100 * (1 - v('P_req') / v('P_TO'))}}
    {'Kısılmış güç ve yeni köşe sıcaklığı.', 'The reduced power and the new corner temperature.', ...
     {'P_rated', 'P_TO·(1 − r_flat/100)', @(v) v('P_TO') * (1 - v('r_flat') / 100)}, ...
     {'ΔT_corner,new', 'T_c + (1 − P_rated/(δ·P_TO))/k − T_ISA', ...
      @(v) v('T_c') + (1 - v('P_rated') / (v('δ') * v('P_TO'))) / v('k') - v('T_ISA')}}};
meaning = {};
if ~isempty(checks)
    meaning = gbd.trace.guideChecks(checks, lang, {}, 'Units', V, 'Points', {'r_flat'});
end
state = gbd.ui.str(['flat_status_' R.status], lang);
if strcmp(lang, 'tr')
    purpose = ['Flat rating, motorun kalkış gücünü bilerek kısmaktır. Motor bu düşük gücü sıcak günde de verebilir. ' ...
        'Bu adım, gücün en az ve en çok yüzde kaç kısılabileceğini bulur. Bir oran seçildiyse kısılmış kalkış ' ...
        'gücünü de hesaplar. Sonraki adım tasarım torkunu bu güçten ve motorun tork sınırından bulur.'];
    method = {
        item(['Pistteki hava basıncı ve sıcaklığı standart atmosferden (ISA) gelir. Motorun gücü hava basıncıyla ' ...
            'aynı oranda azalır (Johnson, NDARC, PDF s. 32–34). Basınç oranı (δ), pistteki basıncın deniz ' ...
            'seviyesindekine bölümüdür.'], 'δ = p_TO/p_0,  T_hot = T_ISA + ΔT_hot')
        item(['Köşe sıcaklığı (T_c), motorun deniz seviyesinde kalkış gücünü koruyabildiği en yüksek hava ' ...
            'sıcaklığıdır. Hava daha sıcaksa güç doğrusal olarak düşer. Düşüşün eğimi (k), PT6A-66 ve -67 ' ...
            'serisindeki on bir modelin kalkış gücünden ve köşe sıcaklığından bulundu (EASA TCDS IM.E.008, PDF s. ' ...
            '8, 10, 15). Bu doğrunun verdiği güç (P_th,hot) motorun kendi kalkış gücünü aşarsa kalkış gücü alınır.'], ...
            'P_th,hot = δ·P_TO·(1 − k·(T_hot − T_c)),  P_avail,hot = min(P_th,hot; P_TO)')
        item(['Alt sınır (r_flat,min), motorun kısılmış gücü en sıcak günde de verebildiği en küçük orandır. Üst ' ...
            'sınırda (r_flat,max) güç, uçağın istediği güce iner. Uygulama izin verilen en büyük oranı önerir. ' ...
            'Dişli kutusu böyle en hafif, motorun sıcak bölümü en uzun ömürlü olur. Flat rating girdisinin üst ' ...
            'sınırı daha küçükse uygulama onu önerir.'], ...
            'r_flat,min = max(0; 100·(1 − P_avail,hot/P_TO)),  r_flat,max = 100·(1 − P_req/P_TO)')
        item(['Seçilen oran kısılmış gücü (P_rated) verir. Motor bu gücü yeni bir köşe sıcaklığına kadar korur. ' ...
            'ΔT_corner,new, bu sıcaklığın standart gününkinden farkıdır.'], ...
            'P_rated = P_TO·(1 − r_flat/100),  ΔT_corner,new = T_c + (1 − P_rated/(δ·P_TO))/k − T_ISA')};
    meaning{end + 1} = sprintf('Durum: %s.', state);
    if ~isnan(R.T_corner_new_dT)
        meaning{end + 1} = sprintf(['Seçilen oranla kalkış gücü %s kW olur. Motor bu gücü %s gününe kadar ' ...
            'korur (ISA standart gündür). %s'], short(R.P_rated), gbd.ui.isaText(R.T_corner_new_dT, short), binding);
    end
    if F.capped
        meaning{end + 1} = gbd.ui.flatCapText(F, lang, 3);
    end
    next = {['derived.torque (Tasarım torku): bir oran seçildiyse tork, kısılmış güçten ve aynı oranda kısılmış ' ...
        'tork sınırından hesaplanır. Seçilmediyse motorun kendi kalkış gücü kullanılır.']};
    assumptions = {
        ['Köşe sıcaklığının üstünde güç, sıcaklıkla doğrusal düşer. Eğimi veren modellerin aynı gaz üretecini ' ...
         'paylaştığı bir çıkarımdır. Tip sertifikası bunu söylemez.']
        ['Motorun pistte, basınç dışında, deniz seviyesindeki gibi çalıştığı varsayılır (aynı boyutsuz çalışma ' ...
            'noktası). Bu yüzden gücü basınç oranıyla çarpılır.']
        ['Flat rating yalnız kalkış gücüne uygulanır. Tek motorla uçuş ve otomatik güç yedeği için verilen güçler ' ...
         'ayrıca hesaplanmaz.']};
    if ismember('flat_corner_assumed', R.notes)
        assumptions{end + 1} = ['Köşe sıcaklığı girilmedi. Uygulama 15 °C kullanır (standart atmosferde deniz ' ...
            'seviyesi). Yani motorun gücünün bugün kısılmamış olduğu varsayılır.'];
    end
else
    purpose = ['A flat rating reduces the take-off power of the engine on purpose. The engine can also give this ' ...
        'lower power on a hot day. This step finds the smallest and the largest reduction in percent. If a ' ...
        'reduction is chosen, it also calculates the reduced take-off power. The next step finds the design torque ' ...
        'from this power and the torque limit of the engine.'];
    method = {
        item(['The air pressure and temperature at the airfield are those of the standard atmosphere (ISA). The ' ...
            'power of the engine falls in proportion to this pressure (Johnson, NDARC, PDF p. 32–34). The pressure ' ...
            'ratio (δ) is the pressure at the airfield divided by that at sea level.'], ...
            'δ = p_TO/p_0,  T_hot = T_ISA + ΔT_hot')
        item(['The corner temperature (T_c) is the highest air temperature at which the engine holds its take-off ' ...
            'power at sea level. In hotter air the power falls linearly. The slope (k) was found from the take-off ' ...
            'power and the corner temperature of eleven PT6A-66 and -67 series models (EASA TCDS IM.E.008, PDF p. ' ...
            '8, 10, 15). The power on this line (P_th,hot) can exceed the take-off power. The take-off power is ' ...
            'then used.'], 'P_th,hot = δ·P_TO·(1 − k·(T_hot − T_c)),  P_avail,hot = min(P_th,hot, P_TO)')
        item(['The lower bound (r_flat,min) is the smallest reduction with which the engine gives the reduced power ' ...
            'on the hottest day too. At the upper bound (r_flat,max) the power is just what the aircraft needs. The ' ...
            'app recommends the largest allowed reduction. The gearbox is then lightest. The hot section of the ' ...
            'engine then lasts longest. If the upper limit of the flat rating input is lower, the app recommends ' ...
            'that limit.'], ...
            'r_flat,min = max(0, 100·(1 − P_avail,hot/P_TO)),  r_flat,max = 100·(1 − P_req/P_TO)')
        item(['The chosen reduction gives the reduced power (P_rated). The engine holds it up to a new corner ' ...
            'temperature. ΔT_corner,new is the difference between this temperature and that of a standard day.'], ...
            'P_rated = P_TO·(1 − r_flat/100),  ΔT_corner,new = T_c + (1 − P_rated/(δ·P_TO))/k − T_ISA')};
    meaning{end + 1} = sprintf('State: %s.', state);
    if ~isnan(R.T_corner_new_dT)
        meaning{end + 1} = sprintf(['With the chosen reduction the take-off power is %s kW. The engine holds this ' ...
            'power up to a day of %s (ISA is the standard day). %s'], short(R.P_rated), ...
            gbd.ui.isaText(R.T_corner_new_dT, short), binding);
    end
    if F.capped
        meaning{end + 1} = gbd.ui.flatCapText(F, lang, 3);
    end
    next = {['derived.torque (Design torque): if a reduction is chosen, the torque comes from the reduced power and ' ...
        'from the torque limit reduced by the same share. Otherwise the take-off power of the engine itself is ' ...
        'used.']};
    assumptions = {
        ['Above the corner temperature the power falls linearly with the temperature. That the models behind the ' ...
         'slope share one gas generator is an inference. The type certificate does not say so.']
        ['At the altitude of the airfield the engine runs at the same dimensionless operating point. The power ' ...
         'therefore scales with the pressure ratio.']
        ['The flat rating applies to the take-off power only. The powers for flight on one engine and for the ' ...
         'automatic power reserve are not calculated separately.']};
    if ismember('flat_corner_assumed', R.notes)
        assumptions{end + 1} = ['No corner temperature was entered. The app uses 15 °C (sea level in the standard ' ...
            'atmosphere). This assumes that the power of the engine is not reduced today.'];
    end
end
g = gbd.trace.guide(purpose, method, gbd.trace.guideCalc(V, items, lang), meaning, next, assumptions);
end

function g = ratioGuide(V, auto, lang)
% The guide of derived.ratio in lang.
item = @gbd.trace.guideItem;
relation = 'i_target = n_out/n_prop,  i_low = (1 − i_tol)·i_target,  i_high = (1 + i_tol)·i_target';
tol = gbd.trace.guideNumber(100 * V('i_tol').x, lang, 'Unit', '%', 'Attach', true);
items = {{'Gereken oran ve izin verilen aralığı.', 'The ratio needed and its allowed range.', ...
    {'i_target', 'n_out/n_prop', @(v) v('n_out') / v('n_prop')}, ...
    {'i_low', '(1 − i_tol)·i_target', @(v) (1 - v('i_tol')) * v('i_target')}, ...
    {'i_high', '(1 + i_tol)·i_target', @(v) (1 + v('i_tol')) * v('i_target')}}};
if strcmp(lang, 'tr')
    purpose = ['Bu adım, dişli kutusunun devri kaç kat düşürmesi gerektiğini bulur. Diş sayıları tam sayıdır, bu ' ...
        'yüzden oran çoğu zaman tam tutturulamaz. Uygulama gereken oranın çevresinde dar bir aralığa izin verir.'];
    method = {item(['Gereken oran (i_target), motorun çıkış devrinin pervane devrine bölümüdür. İzin verilen aralık ' ...
        'bu değerin iki yanındadır. Genişliğini bağıl tolerans (i_tol) belirler.'], relation)};
    meaning = {'Bu adımda bir sınırla karşılaştırılan değer yoktur.', windowMeaning(V, lang, false)};
    next = {'arch.screen (Uygun düzenler): gereken oran, her düzenin verebileceği oran aralığıyla karşılaştırılır.'
        teethNext(lang, false)
        'select (Tasarım seçimi): oran hatası, seçilen tasarımın oranının gereken orandan ne kadar saptığıdır.'};
    if auto
        next{end + 1} = 'arch.select (Düzen seçimi): düzenlerin oran hataları da gereken orana göre bulunur.';
    end
    assumptions = {sprintf(['Oran, gereken değerden en çok %s sapabilir (i_tol). Devirler sabittir ve dişli ' ...
        'kutusunun tek bir oranı vardır.'], tol)};
else
    purpose = ['This step finds how many times the gearbox must reduce the speed. Tooth counts are whole numbers, ' ...
        'so this ratio can rarely be met exactly. The app accepts a narrow range around the ratio needed.'];
    method = {item(['The ratio needed (i_target) is the output speed of the engine divided by the propeller speed. ' ...
        'The allowed range lies on both sides of this value. Its width is set by the relative tolerance (i_tol).'], ...
        relation)};
    meaning = {'No value of this step is compared with a limit.', windowMeaning(V, lang, false)};
    next = {['arch.screen (Suitable arrangements): the ratio needed is compared with the range of ratios each ' ...
        'arrangement can give.']
        teethNext(lang, false)
        ['select (Design selection): the ratio error is how far the ratio of the selected design is from the ratio ' ...
        'needed.']};
    if auto
        next{end + 1} = ['arch.select (Choice of the arrangement): the ratio errors of the arrangements are also ' ...
            'found against the ratio needed.'];
    end
    assumptions = {sprintf(['The ratio may be off the value needed by at most %s (i_tol). The speeds are constant, ' ...
        'and the gearbox has one ratio.'], tol)};
end
g = gbd.trace.guide(purpose, method, gbd.trace.guideCalc(V, items, lang), meaning, next, assumptions);
end

function g = tipGuide(V, checks, lang)
% The guide of derived.tip in lang.
item = @gbd.trace.guideItem;
items = {{'Uç Mach sayıları ve devrin sınırı.', ...
    'Tip Mach numbers and the limit of the speed.', ...
    {'M_tip', '√((π·D·n_prop·(n_cr/100)/60)² + (V_cruise/3.6)²)/a', ...
     @(v) sqrt((pi * v('D') * v('n_prop') * (v('n_cr') / 100) / 60)^2 + (v('V_cruise') / 3.6)^2) / v('a')}, ...
    {'M_tip,0', 'π·D·n_prop/(60·a_0)', @(v) pi * v('D') * v('n_prop') / (60 * v('a_0'))}, ...
    {'n_prop,max', '60·√((M_tip,max·a)² − (V_cruise/3.6)²)/(π·D·n_cr/100)', ...
     @(v) 60 * sqrt((v('M_tip,max') * v('a'))^2 - (v('V_cruise') / 3.6)^2) / (pi * v('D') * v('n_cr') / 100)}, ...
    {'i_min', 'n_out/n_prop,max', @(v) v('n_out') / v('n_prop,max')}}};
[meaning, k, margin] = gbd.trace.guideChecks(checks, lang, {}, 'Units', V);
pct = gbd.ui.fmt(100 * margin, lang, 'Significant', 2);
if strcmp(lang, 'tr')
    purpose = ['Bu adım, pervane ucunun ses hızına ne kadar yaklaştığını kontrol eder. Mach sayısı, hızın ses ' ...
        'hızına oranıdır. Uç Mach sayısı büyüdükçe pervane verimi düşer ve gürültü artar. Hesap iki durum için ' ...
        'yapılır: uçak seyirdeyken ve yerde dururken. Pervanenin en yüksek devri de buradan çıkar.'];
    method = {
        item(['Seyirde pervane ucu hem döner hem uçakla birlikte ilerler. Uç hızı bu iki hızın bileşkesidir ' ...
            '(Gudmundsson, General Aviation Aircraft Design, bölüm 15). Ses hızı (a), seyir irtifasındaki standart ' ...
            'atmosferin değeridir (ICAO). D pervane çapı [m] · V_cruise seyir hızı [km/h] · n_cr seyirdeki devrin ' ...
            'kalkıştakine oranı [%].'], ...
            'M_tip = √((π·D·n_prop·(n_cr/100)/60)² + (V_cruise/3,6)²)/a ≤ M_tip,max')
        item(['Uçak yerde dururken (statik durum) pervane ucu yalnız döner. Uç hızı, deniz seviyesindeki ses ' ...
            'hızından (a_0) küçük kalmalıdır.'], 'M_tip,0 = π·D·n_prop/(60·a_0) < 1')
        item(['Pervanenin en yüksek devri (n_prop,max), seyirdeki sınıra tam ulaşan devirdir. Motorun çıkış devri ' ...
            'buna bölününce en küçük dişli oranı (i_min) bulunur.'], ...
            'n_prop,max = 60·√((M_tip,max·a)² − (V_cruise/3,6)²)/(π·D·n_cr/100),  i_min = n_out/n_prop,max')};
    if k > 0 && strcmp(checks(k).quantity, 'M_tip,0')
        meaning{end + 1} = sprintf(['Sınırına en yakın değer yerdeki uç Mach sayısıdır (M_tip,0, pay %%%s). Pervane ' ...
            'devri düşerse ya da pervane çapı küçülürse bu statik değer azalır.'], pct);
    elseif k > 0
        meaning{end + 1} = sprintf(['Sınırına en yakın değer seyirdeki uç Mach sayısıdır (M_tip, pay %%%s). Pervane ' ...
            'devri düşerse ya da pervane çapı küçülürse bu değer azalır. Bu çapla pervane devri en çok n_prop,max ' ...
            'olabilir.'], pct);
    end
    next = {['arch.screen (Uygun düzenler): hesap ancak buradaki kontroller geçerse bu adıma ulaşır. Bulunan ' ...
        'değerler sonraki hesaplarda kullanılmaz. En küçük oran (i_min), Motor ve görev sayfasında pervane devri ' ...
        'için gösterilen üst sınırın karşılığıdır.']};
    assumptions = {
        ['Atmosfer standarttır (ISA). Seyir hızı ve irtifası tek bir çalışma noktasıdır. Kontrol, girilen pervane ' ...
            'devriyle yapılır. Seçilen dişli oranı bu devri, oranın toleransı kadar değiştirebilir.']
        ['Yerdeki uç Mach sayısının 1''den küçük olması her zaman kontrol edilir. Bunun için ayrı bir sınır ' ...
         'girildiyse o da kontrol edilir.']};
else
    purpose = ['This step checks how close the propeller tip comes to the speed of sound. The Mach number is the ' ...
        'speed divided by the speed of sound. As the tip Mach number grows, the propeller becomes less efficient ' ...
        'and louder. Two cases are calculated: the aircraft in cruise and standing on the ground. The highest ' ...
        'propeller speed also follows from this step.'];
    method = {
        item(['In cruise the propeller tip turns and also moves forward with the aircraft. The tip speed combines ' ...
            'these two speeds (Gudmundsson, General Aviation Aircraft Design, chapter 15). The speed of sound (a) ' ...
            'is that of the standard atmosphere at the cruise altitude (ICAO). D propeller diameter [m] · V_cruise ' ...
            'cruise speed [km/h] · n_cr propeller speed in cruise as a share of that at take-off [%].'], ...
            'M_tip = √((π·D·n_prop·(n_cr/100)/60)² + (V_cruise/3.6)²)/a ≤ M_tip,max')
        item(['While the aircraft stands on the ground (the static case), the propeller tip only turns. Its speed ' ...
            'must stay below the speed of sound at sea level (a_0).'], 'M_tip,0 = π·D·n_prop/(60·a_0) < 1')
        item(['The highest propeller speed (n_prop,max) is the one that just reaches the limit in cruise. The ' ...
            'output speed of the engine divided by it is the smallest gear ratio (i_min).'], ...
            'n_prop,max = 60·√((M_tip,max·a)² − (V_cruise/3.6)²)/(π·D·n_cr/100),  i_min = n_out/n_prop,max')};
    if k > 0 && strcmp(checks(k).quantity, 'M_tip,0')
        meaning{end + 1} = sprintf(['The value closest to its limit is the tip Mach number on the ground (M_tip,0, ' ...
            'margin %s %%). A lower propeller speed or a smaller propeller diameter lowers this static value.'], pct);
    elseif k > 0
        meaning{end + 1} = sprintf(['The value closest to its limit is the tip Mach number in cruise (M_tip, margin ' ...
            '%s %%). A lower propeller speed or a smaller propeller diameter lowers it. With this diameter the ' ...
            'propeller speed can be at most n_prop,max.'], pct);
    end
    next = {['arch.screen (Suitable arrangements): the calculation reaches this step only if the checks here pass. ' ...
        'The values found are not used in later calculations. The smallest ratio (i_min) corresponds to the upper ' ...
        'limit shown for the propeller speed on the page Engine and mission.']};
    assumptions = {
        'The atmosphere is the standard one (ISA). The cruise speed and altitude are one operating point.'
        ['The app always checks that the tip Mach number on the ground is below 1. If a separate limit was entered ' ...
         'for it, that limit is checked too.']};
end
g = gbd.trace.guide(purpose, method, gbd.trace.guideCalc(V, items, lang), meaning, next, assumptions);
end
