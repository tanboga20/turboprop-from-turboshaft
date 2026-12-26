function [R, ok, msg, msg_en] = run(S, rec, varargin)
%RUN M1 preliminary design (offset first stage, helical or spur, + planetary stage) with its trace.
%   [R, ok, msg, msg_en] = gbd.arch.m1.run(S, rec)
%   [R, ok, msg, msg_en] = gbd.arch.m1.run(S, rec, 'Choice', ch)
%
%   The architecture run of M1 (gbd.arch.catalog). S holds the parameter values with the
%   parameter ids as field names (gbd.params.Registry toStruct). rec is the
%   gbd.trace.Recorder that receives the calculation trace of M1 (a new one if left out;
%   it must not hold these ids yet, as a recorder takes each id once), one entry per
%   step, in this order:
%     teeth.rules      (z1, z2, zs, zp, N) sets passing each tooth-count rule in turn
%     stage1           first stage of the design (helical or spur; ISO 6336)
%     stage2           planetary stage of the design (ISO 6336)
%     layout.shafts    shaft diameters, Goodman fatigue and limit-load safeties
%     layout.bearings  planet bearing life, main bearing loads and ratings (ISO 281), DN
%     layout.critical  bending critical speeds
%     mass             mass breakdown
%     select           the selection among the valid designs within the limits
%   gbd.run writes the entries every run starts with (derived.torque, derived.ratio,
%   derived.tip: gbd.arch.sharedEntries) and the screening (arch.screen: gbd.arch.screen)
%   before these into its own trace, and runs M1 only when the screening passes it: a
%   target ratio within its window and a propeller axis it gives.
%   The input stage1_tooth makes the first stage helical (the example's, helix angle
%   15 deg) or spur (0 deg; gbd.arch.m1.toLegacyInputs). A spur stage keeps every other
%   factor of the helical one, which the note of stage1 says; the title and the note of
%   stage1, the notes of layout.bearings and select and the pitch line speed limit of the
%   first stage follow the tooth (toothTexts below).
%   The search runs once: sized (below) on gbd.arch.m1.toLegacyInputs(S). With the
%   smallest axis offset offset_min_mm given, the same search runs in the arch layer
%   instead (search below): each first stage is sized from the first
%   module whose centre distance reaches offset_min_mm (gbd.arch.stage.parallelSize),
%   so that a heavier first stage gives the offset; a set no module lifts to it is sized
%   as rgb_search sizes it, and the offset limit of the selection removes its design.
%   The gears of each design are then checked on their shafts as those of M0, M2, M3 and
%   M4 are (gbd.arch.layout.gearFit, search below: the first-stage pinion on the input
%   shaft, its gear and the sun on the intermediate shaft): a design with a root circle
%   inside its shaft (d_f < d_o) is not valid (cause fit), a rim under the root below
%   1.2 h_t, the bound of Y_B = 1 of ISO 6336-3:2019, (68), makes the gear an integral
%   pinion, a note of the guide of layout.shafts. No design of the T700 example fails it or
%   is an integral pinion: its thinnest rim is 2.75 m_n (the sun of 9 designs of 4
%   planets), above 1.2 h_t = 2.7 m_n. Every valid
%   design then gets its key (below), and gbd.arch.select.apply (pick) selects among the
%   designs that pass two limits, in this order: the pitch line speed limit of each stage
%   and the smallest axis offset offset_min_mm (optional: NaN is not given), as S_H,min
%   and S_F,min filter each design in the sizing; the lightest of the designs
%   left is selected. The entries stage1 to mass describe the selected design; when no
%   design passes the limits they describe the lightest design of the set the emptying
%   limit received (pick's shown), whose check of that limit fails: v <= v_max in stage1
%   or stage2 (the lightest valid design) or n_keep >= 1 in select (the lightest within
%   the speed limits). The run stops on that check.
%   The entries are recorded in turn by gbd.arch.entries.record,
%   their tables, checks and guides built by gbd.arch.entries; their titles, formulas,
%   references and notes are M1's and stand here, but for those every stage entry
%   shares: the gear rating reference (gbd.arch.entries.gearReference) and the texts of
%   the parallel stage (gbd.arch.entries.parallelTexts, with the sentences of its tooth)
%   and of the planetary stage (gbd.arch.entries.planetaryTexts, the sun driven through
%   the first stage). What M1 adds to the guide of a shared step stands here too (ownGuide
%   below: the relations of its own moments, spans and first-stage part masses, the
%   loads of its shafts, the hunting meshes of its selection, its own next steps and
%   assumptions; the planetary part masses, the ratios of the selected design and the
%   undercut statement come from the shared gbd.arch.entries.planetaryMass, ratioItems
%   and undercut); teeth.rules has a guide of its own (teethGuide, its funnel by
%   gbd.arch.entries.teethFunnel). Every number of an entry comes from the parameters,
%   rgb_inputs, the output of a sizing function or the adapter's own steps (mapping, rule
%   counts, selection); a symbol the sizing functions compute but does not return is
%   defined in the entry note (note_tr, note_en) with its file and line. The reference
%   of each entry (reference_tr, reference_en) names its documents: standards, books
%   and published reports. Notes and
%   references write their numbers in the format of their language (Turkish 2,5 m,
%   English 2.5 m); the names and units of the tables are symbols, the same in both.
%   With 'Choice' (gbd.arch.readChoice) the run does not search: it builds the design of the
%   choice with the same blocks (gbd.arch.select.chosenDesign: each stage at the module, the
%   face width and the face load factor of the choice) and writes the same entries for it.
%   R.in then has the field stage, the stages of the choice; the groups are the one of the
%   design. A choice that fails a criterion gives no design, and the message says which.
%
%   ok is true only when every check of every entry passes. R is then the result of an
%   architecture run (gbd.arch.catalog): arch 'M1'; in, n_sets and n_designs of the
%   search (rgb_search; the counts per planet count); designs, its valid designs, each
%   with its key; groups, one per planet count of in.N_list (key N, label 'N = <N>');
%   n_pruned zero for each (M1 prunes nothing); best_N and best selected among the
%   designs within the limits. The key of a design: mass, ratio i, ratio_err =
%   |i/i_target - 1|, hunt = hunt_sp && hunt_pr (both planet meshes), v = [v_1, v_sp] (the
%   pitch line speed of the first stage and the sun-planet speed of the planetary
%   stage), v_max = [200 100] with a helical and [100 100] with a spur first stage (the
%   limits of a helical and of a spur stage: NASA RP-1152, Table 1, PDF p. 9, footnote
%   a, aircraft and high precision; the planetary stage is spur) and offset = a_1, the
%   centre distance of the first stage [mm]. msg and msg_en are then ''.
%   Otherwise ok is false, R is [], the trace ends with the entry that stopped the run,
%   and msg (Turkish) and msg_en (English) say why with the same numbers, each in the
%   number format of its language (gbd.ui.fmt: Turkish 2,5 and 1.234, English 2.5 and
%   1,234; ratios and masses with two decimals, the window with three, check values
%   with five significant digits):
%     - no tooth set meets the rules (gbd.arch.select.noSetMessage: the sets passing
%       each rule, with the allowed ratio range of M1, gbd.arch.m1.ratioRange);
%     - no set gives a valid design (gbd.arch.select.causes: the sets each cause stops,
%       the most frequent first, and the best value that one reaches against its limit;
%       only then the sets are sized once more to count them, causeCounts below);
%     - no design within the pitch line speed limits or offset_min_mm
%       (gbd.arch.select.emptyMessage: each limit with the designs it removed);
%     - any other failed check (named, gbd.trace.checkMessage);
%     - any error: run never throws, the error text is in the message.

if nargin < 2 || isempty(rec)
    rec = gbd.trace.Recorder();
end
R = [];
ok = false;
try
    o = gbd.arch.select.runOptions('gbd.arch.m1.run', varargin{:});
    in = gbd.size.hotPlanets(gbd.arch.m1.toLegacyInputs(S), S, 'M1');
    in = gbd.arch.select.staged(in, o);
    tooth = toothTexts(strcmp(char(S.stage1_tooth), 'spur'));
    [lo, hi] = gbd.arch.m1.ratioRange(in);
    n = ruleCounts(in);
    if n.gap == 0
        [~, msg, msg_en] = gbd.arch.entries.record(rec, {@() teethEntry(in, n, []), ...
            @() gbd.arch.select.noSetMessage('M1', in.i_target, in.N_list, toothRules(), ...
            [n.ratio, n.hunt, n.assembly, n.gap], [lo, hi])});
        return
    end
    if ~isempty(o.wide)
        found = struct('in', in, 'n_sets', n.per_N, 'n_designs', accumarray(o.wide.group.', 1, [numel(in.N_list) 1]).', ...
            'designs', o.wide.designs);
        [passed, msg, msg_en] = gbd.arch.entries.record(rec, {@() teethEntry(in, n, []), []});
    elseif isempty(o.choice)
        % the last searches are kept: more room in a bore, another oil or a steel with the same values
        % (gbd.arch.select.numbers) changes the inputs of none
        key = {gbd.arch.select.numbers(in), char(S.stage1_tooth), S.offset_min_mm};
        found = gbd.calc.shared.remember('search_M1', key, @() search(key{:}), 2);
        found.in = in;                      % with the names of its steels
        [passed, msg, msg_en] = gbd.arch.entries.record(rec, {@() teethEntry(in, n, found), []});
    else
        [found, c] = chosen(in, o.choice.teeth, n);
        found.designs = gbd.arch.select.asListed('M1', S, in, found.designs, @built);
        [passed, msg, msg_en] = gbd.arch.entries.record(rec, {@() teethEntry(in, n, []), []});
    end
    if ~passed
        return
    end
    if isempty(found.designs) && ~isempty(o.choice)
        [msg, msg_en] = gbd.arch.select.chosenText(c);
        return
    end
    if isempty(found.designs)
        [msg, msg_en] = gbd.arch.select.causes('M1', causeCounts(in, char(S.stage1_tooth), S.offset_min_mm), ...
            [lo, hi]);
        return
    end
    D = found.designs;
    group = arrayfun(@(d) find(in.N_list == d.t.N), D);
    lim = struct('offset_min', S.offset_min_mm);
    [sel, L, who, empty, D, group] = gbd.arch.select.apply(D, group, numel(in.N_list), lim, 'label_lightest_plv', ...
        gbd.arch.select.weigher(o, 'M1', S, in, @built));
    [shown, L, own, sized] = gbd.size.apply('M1', S, in, sel, L, @(x) built(x, L));
    auto = isempty(o.choice) && strcmp(char(S.architecture), 'auto');   % arch.select ranks the selected design
    [passed, msg, msg_en] = gbd.arch.entries.record(rec, {
        @() stage1Entry(in, L, who, tooth, lim.offset_min), empty
        @() stage2Entry(in, L, who),                     empty
        @() shaftEntry(own, L),                           []
        @() bearingEntry(own, L, tooth),                  []
        @() criticalEntry(own, L),                        []
        @() gbd.size.entry(own, L, sized),                []
        @() massEntry(own, L, who),                       []
        @() selectEntry(in, D, group, lim, sel, tooth, auto), empty});
    if passed
        R = gbd.arch.select.found(result(found, D, shown, in), o, group);
        R.sized = sized;
        ok = true;
    end
catch err
    R = [];
    ok = false;
    msg = sprintf('M1 hesabı tamamlanamadı: %s', err.message);
    msg_en = sprintf('The M1 calculation could not be completed: %s', err.message);
end
end

% ---------------------------------------------------------------- trace entries

% The tables and checks of the entries stage1 to select are built by gbd.arch.entries
% from the rows worded here; gbd.arch.entries.texts gathers the title, formula,
% reference and note of an entry in the struct those builders take.

function e = teethEntry(in, n, found)
% found is the rgb_search output, or [] when the rules leave no set to search.
inputs = gbd.trace.inTable({
    'i_target',  in.i_target,                                '–',      'iz: derived.ratio'
    'i_tol',     in.i_tol,                                   '–',      'varsayım: rgb_inputs.i_tol'
    'z_1',       gbd.arch.entries.searchRange(in.z1_range),  '–',      ['varsayım: rgb_inputs.z1_range (' gbd.ui.str('srcnote_2', 'tr') ')']
    'u_1,min',   min(in.u1_range),                           '–',      'varsayım: rgb_inputs.u1_range'
    'u_1,max',   max(in.u1_range),                           '–',      'varsayım: rgb_inputs.u1_range'
    'z_s',       gbd.arch.entries.searchRange(in.zs_range),  '–',      ['varsayım: rgb_inputs.zs_range (' gbd.ui.str('srcnote_2', 'tr') ')']
    'z_p',       gbd.arch.entries.searchRange(in.zp_range),  '–',      ['varsayım: rgb_inputs.zp_range (' gbd.ui.str('srcnote_2', 'tr') ')']
    'N',         in.N_list,                                  '–',      ['parametre: planet_counts (' gbd.ui.str('srcnote_3', 'tr') ')']
    'c_min',     in.tip_clear_min,                           '–',      'varsayım: rgb_inputs.tip_clear_min'
    });
rows = {
    'n_space',     n.space,     '–'
    'n_ratio',     n.ratio,     '–'
    'n_hunt_1',    n.hunt,      '–'
    'n_assembly',  n.assembly,  '–'
    'n_gap',       n.gap,       '–'
    };
for j = 1:numel(in.N_list)
    rows(end + 1, :) = {sprintf('n_sets,N=%d', in.N_list(j)), n.per_N(j), '–'}; %#ok<AGROW>
end
checks = gbd.trace.check('n_gap', n.gap, '>=', 1);
if ~isempty(found)
    checks = [checks; gbd.trace.check('n_gap (tooth_sets)', n.gap, '==', sum(found.n_sets))];
end
outputs = gbd.trace.outTable(rows);
G = {teethGuide(inputs, outputs, checks, in, 'tr'), teethGuide(inputs, outputs, checks, in, 'en')};
e = gbd.trace.entry('teeth.rules', ...
    'Diş sayısı kuralları: kurallara uyan bileşimler (z_1, z_2, z_s, z_p, N)', ...
    'Tooth-count rules: combinations that meet them (z_1, z_2, z_s, z_p, N)', ...
    ['\lceil u_{1,min} z_1 \rceil \le z_2 \le \lfloor u_{1,max} z_1 \rfloor,\quad z_r = z_s + 2 z_p,\quad ' ...
     'i = \frac{z_2}{z_1}\left(1 + \frac{z_r}{z_s}\right):\quad \left|\frac{i}{i_{target}} - 1\right| ' ...
     '\le i_{tol},\quad \gcd(z_1, z_2) = 1,\quad \frac{z_s + z_r}{N} \in \mathbf{Z},\quad ' ...
     '(z_s + z_p)\sin\frac{\pi}{N} - (z_p + 2) \ge c_{min}'], ...
    inputs, outputs, ...
    ['Lynwander, Gear ' ...
     'Drive Systems, bölüm 9 (planet diş sayısı koşulları); ' ...
     'aralarında asal diş sayıları ve oranın izin verilen sapması: uygulamanın varsayımı'], ...
    ['Lynwander, Gear ' ...
     'Drive Systems, chapter 9 (planetary tooth-count conditions); ' ...
     'tooth counts without a common factor and allowed deviation of the ratio: assumption of the app'], checks, ...
    ['Sayılar (z_1, z_2, z_s, z_p, N) bileşimlerini sayar. Aynı diş sayıları her planet sayısı (N) için bir ' ...
     'kez sayılır. Oran kuralı ve birinci kademenin aralarında asal olma kuralı planet sayısına bağlı ' ...
     'değildir. Bu yüzden ilk üç sayı (n_space ile n_hunt,1 arası) aynı diş sayılarını her planet ' ...
     'sayısında yeniden sayar. ' ...
     'Montaj kuralı ve planet boşluğu kuralı ise planet sayısına bağlıdır. Bütün kurallardan n_gap bileşim ' ...
     'geçer. Burada modül daha belli değildir, bu yüzden planet boşluğu ve sınırı (c_min) modülün katı olarak ' ...
     'yazılır. İkinci kademenin adımı (stage2) boşluğu milimetre olarak da kontrol eder (g_post).'], ...
    ['The numbers count combinations (z_1, z_2, z_s, z_p, N). The same tooth counts are counted once for each ' ...
     'planet count (N). The ratio rule and the hunting rule of the first stage do not depend on the planet ' ...
     'count. So the first three numbers (n_space to n_hunt,1) count the same tooth counts again for each ' ...
     'planet count. The ' ...
     'assembly rule and the planet gap rule do depend on it. All the rules together leave n_gap combinations. ' ...
     'The module is not known here yet, so the planet gap and its limit (c_min) are written as multiples of ' ...
     'the module. The step of the second stage (stage2) also checks the gap in millimetres (g_post).'], G{:});
end

function e = stage1Entry(in, L, who, tooth, e_min)
% e_min is offset_min_mm (NaN: not given): the stage shows the module list it was sized
% from (gbd.arch.stage.offsetModules).
t = L.t;
p = gbd.arch.m1.points(in, t);
in = gbd.arch.stage.shown(in, 1, p(1).t, p(1).T, p(1).n);
lead = {
    'z_1',         t.z1,         '–',    who
    'z_2',         t.z2,         '–',    who
    'T_design',    in.T_PT,      'N·m',  'iz: derived.torque'
    'n_out',       in.n_PT,      'rpm',  'parametre: n_out_rpm'
    };
opt = struct('stage', '1', 'gear', {{'1', '2'}}, 'beta', in.beta1, ...
    'beta_src', tooth.beta_src, 'v_max', L.key.v_max(1), 'v_max_src', gbd.arch.entries.plvSource(), ...
    'floor', struct('name', 'z_1', 'value', t.z1, 'min', min(in.z1_range)));
if ~isfield(in, 'chosen')                   % a chosen module is not sized to reach the offset
    opt.modules = gbd.arch.stage.offsetModules(t.z1, t.z2, in.beta1, in.modules, e_min, L.s1);
end
txt = gbd.arch.entries.parallelTexts(struct('stage', '1', 'name_tr', ['Birinci kademe (kaçık ' tooth.tr ')'], ...
    'name_en', ['First stage (offset ' tooth.en ')'], 'drive_tr', '', 'drive_en', '', ...
    'tail_tr', tooth.stage1_tr, 'tail_en', tooth.stage1_en));
txt.guide = ownGuide('stage1', in, t, tooth);
e = gbd.arch.entries.parallelStage('stage1', txt, lead, L.s1, in, opt);
end

function e = stage2Entry(in, L, who)
t = L.t;
p = gbd.arch.m1.points(in, t);
in = gbd.arch.stage.shown(in, 2, p(2).t, p(2).T, p(2).n);
lead = {
    'z_s',           t.zs,                       '–',    who
    'z_p',           t.zp,                       '–',    who
    'z_r',           t.zr,                       '–',    who
    'N',             t.N,                        '–',    who
    'u_1',           t.u1,                       '–',    who
    'T_design',      in.T_PT,                    'N·m',  'iz: derived.torque'
    'n_out',         in.n_PT,                    'rpm',  'parametre: n_out_rpm'
    };
opt = struct('stage', '2', 'v_max', L.key.v_max(2), 'v_max_src', gbd.arch.entries.plvSource(), 'ratio', 'u_1');
txt = gbd.arch.entries.planetaryTexts(struct('stage', '2', 'name_tr', 'İkinci kademe (planet)', ...
    'name_en', 'Second stage (planetary)', 'sun_n', '\frac{n_{out}}{u_1}', 'sun_T', 'T_{design}\,u_1', ...
    'sun_tr', '', 'sun_en', '', 'speed', false));
txt.guide = ownGuide('stage2', in, t, []);
e = gbd.arch.entries.planetaryStage('stage2', txt, lead, t, L.s2, L.mid.n, in, opt);
end

function e = shaftEntry(in, L)
s1 = L.s1;  r = s1.r;
lead = {
    'F_t1',           r.Ft,                                    'N',     'iz: stage1'
    'F_r1',           r.Fr,                                    'N',     'iz: stage1'
    'F_a1',           r.Fa,                                    'N',     'iz: stage1'
    'd_1',            s1.g.d1,                                 'mm',    'iz: stage1'
    'd_2',            s1.g.d2,                                 'mm',    'iz: stage1'
    'b_1',            s1.b,                                    'mm',    'iz: stage1'
    'ΔL_1',           in.span1_extra,                          'mm',    'parametre: span_stage_mm'
    'T_design',       in.T_PT,                                 'N·m',   ['iz: derived.torque (' gbd.ui.str('srcnote_12', 'tr') ')']
    'u_1',            L.t.u1,                                  '–',     ['iz: stage2 (' gbd.ui.str('srcnote_13', 'tr') ')']
    };
moments = {
    'M_in',        L.inp.M,       'N·m'
    'M_mid',       L.mid.M,       'N·m'
    };
g = ownGuide('layout.shafts', in, L.t, []);
[~, g.rims] = gbd.arch.layout.gearFit(gearsOf(L), shaftsOf(L));   % the gears on their shafts
[ref_tr, ref_en] = gbd.arch.entries.stepReference('layout.shafts');
txt = gbd.arch.entries.texts('Miller: en küçük çap, yorulma ve limit yük emniyet katsayıları', ...
    'Shafts: smallest diameter, fatigue and limit load safety factors', ...
    ['M_{in} = \frac{1}{1000}\sqrt{\left(\frac{F_{t1} L_1}{4}\right)^2 + \left(\frac{F_{r1} L_1}{4} ' ...
     '+ \frac{F_{a1} d_1}{4}\right)^2},\quad M_{mid} = \frac{1}{1000}\sqrt{\left(\frac{F_{t1} L_1}' ...
     '{4}\right)^2 + \left(\frac{F_{r1} L_1}{4} + \frac{F_{a1} d_2}{4}\right)^2},\quad L_1 = b_1 + ' ...
     '\Delta L_1,\quad M_{alt,prop} = M_{1P} + \frac{m_p g\,a_p}{1000},\quad M_{lim,prop} = ' ...
     '\frac{n_z m_p g\,a_p}{1000} + M_{gyro},\quad n_{f,x} = \left(\frac{\sigma_{a,x}}{S_{e,x}} + ' ...
     '\frac{\sigma_{m,x}}{S_{ut}}\right)^{-1} \ge n_{f,min},\quad n_{y,x} = \frac{S_y}{\sigma_{lim,x}} ' ...
     '\ge 1,\quad n_{u,x} = \frac{S_{ut}}{k_{ult}\,\sigma_{lim,x}} \ge 1,\quad x = in, mid, prop'], ...
    ref_tr, ref_en, ...
    ['Formüllerdeki x mili gösterir: giriş mili (in), ara mil (mid) ya da pervane mili (prop). ' ...
     gbd.arch.entries.sharedNotes('shaft_check', 'tr') ...
     ' Giriş milinde T = T_design, M = M_in ve F_a = F_a1 alınır. Ara milde tork birinci kademenin oranıyla ' ...
     'büyür (T = T_design·u_1). Ara milin momenti M_mid, eksenel kuvveti yine F_a1 olur. Limit yükte bu ' ...
     'değerler K_tr katına çıkar. Pervane milinde T = T_prop,design, M = M_alt,prop ve F_a = F_thrust alınır. ' ...
     'Limit yükte tork K_tr katına çıkar, moment M_lim,prop olur, itki aynı kalır. Aramanın başladığı çap ' ...
     '(d_o,0) giriş ve ara milde aynıdır, pervane milinde farklıdır.'], ...
    ['The x in the formulas names the shaft: the input shaft (in), the intermediate shaft (mid) or the propeller ' ...
     'shaft (prop). ' gbd.arch.entries.sharedNotes('shaft_check', 'en') ...
     ' On the input shaft T = T_design, M = M_in and F_a = F_a1. On the intermediate shaft the torque grows ' ...
     'with the ratio of the first stage (T = T_design·u_1). Its moment is M_mid, and its axial force is F_a1 ' ...
     'again. At limit load these values are K_tr times larger. On the propeller shaft T = T_prop,design, M = ' ...
     'M_alt,prop and F_a = F_thrust. At limit load the torque is K_tr times larger, the moment is M_lim,prop, ' ...
     'and the thrust stays the same. The search starts at the same diameter (d_o,0) on the input and the ' ...
     'intermediate shaft, and at a different one on the propeller shaft.'], g);
e = gbd.arch.entries.shafts('layout.shafts', txt, lead, moments, {'in', L.inp.sh; 'mid', L.mid.sh}, L.prop, in);
end

function e = bearingEntry(in, L, tooth)
planets = struct('t', L.t, 's', L.s2, 'stage', '2', 'id', 'stage2', 'tag', '');
tail = {
    'n_in',            L.inp.n,                       'rpm',     ['parametre: n_out_rpm (' gbd.ui.str('srcnote_12', 'tr') ')']
    'n_mid',           L.mid.n,                       'rpm',     ['iz: stage2 (' gbd.ui.str('srcnote_23', 'tr') ')']
    'n_prop',          in.n_prop,                     'rpm',     'parametre: n_prop_rpm'
    'F_t1',            L.s1.r.Ft,                     'N',       'iz: stage1'
    'F_r1',            L.s1.r.Fr,                     'N',       'iz: stage1'
    'F_a1',            L.s1.r.Fa,                     'N',       'iz: stage1'
    'd_o,in',          L.inp.sh.d_o,                  'mm',      'iz: layout.shafts'
    'd_o,mid',         L.mid.sh.d_o,                  'mm',      'iz: layout.shafts'
    'd_o,prop',        L.prop.sh.d_o,                 'mm',      'iz: layout.shafts'
    };
[ref_tr, ref_en] = gbd.arch.entries.stepReference('layout.bearings');
txt = gbd.arch.entries.texts('Rulmanlar: planet rulmanı ömrü, ana rulmanların yükü ve DN değeri', ...
    'Bearings: planet bearing life, loads and DN values of the main bearings', ...
    ['P_{100} = \sqrt{F_{gear}^2 + F_c^2},\quad L_{10,100} = \left(\frac{C}{P_{100}}\right)^{10/3}' ...
     '\frac{10^6}{60\,n_{p,rel}},\quad \frac{1}{L_{10,mis}} = \sum_j t_j\,\frac{60\,n_{p,rel}}{10^6}' ...
     '\left(\frac{\sqrt{(\tau_j F_{gear})^2 + F_c^2}}{C}\right)^{10/3},\quad L_{10,mis} \ge ' ...
     'L_{10,req},\quad C = 1.1 \cdot 88\,L_w^{7/9} Z_w^{3/4} D_w^{29/27},\quad C_0 = 44\left(1 - ' ...
     '\frac{D_w}{D_{pw}}\right) Z_w L_w D_w,\quad s_0 = \frac{C_0}{\sqrt{(K_{tr} F_{gear})^2 + ' ...
     '(k_{os}^2 F_c)^2}} \ge s_{0,min},\quad P_{eq,b} = \left(\sum_j t_{j,b} P_{j,b}^{\,p_b}\right)^{1/p_b},' ...
     '\quad C_{req,b} = P_{eq,b}\left(\frac{60\,n_x\,L_{10,req}}{10^6}\right)^{1/p_b},\quad DN_x = ' ...
     'd_{o,x}\,n_x\,k_{os} \le DN_{max}'], ...
    ref_tr, ref_en, ...
    ['Planet rulmanının ölçüleri, yükü ve ömrü bu adımın yönteminde yazılıdır. ' ...
     gbd.arch.entries.ratingBasis('tr', in.brg_Dw_ratio) ...
     ' Ana rulmanlar adını milden alır: in giriş mili, mid ara mil, prop pervane mili.' tooth.bearings_tr], ...
    ['The sizes, the load and the life of the planet bearing stand in the method of this step. ' ...
     gbd.arch.entries.ratingBasis('en', in.brg_Dw_ratio) ...
     ' The main bearings are named after their shafts: in the input shaft, mid the intermediate shaft, ' ...
     'prop the propeller shaft.' tooth.bearings_en], ownGuide('layout.bearings', in, L.t, []));
if gbd.arch.stage.isPlain(in)
    txt = gbd.arch.entries.plainBearingTexts(txt);
end
e = gbd.arch.entries.bearings('layout.bearings', txt, planets, tail, {'in', L.inp; 'mid', L.mid}, L.prop, in);
end

function e = criticalEntry(in, L)
lead = {
    'b_1',       L.s1.b,           'mm',      'iz: stage1'
    'ΔL_1',      in.span1_extra,   'mm',      'parametre: span_stage_mm'
    'm_d,in',    rgb_mass('pinion', in, L.s1.g.d1, L.s1.b),   'kg',      'rgb_mass(''pinion'') (rgb_layout.m:47)'
    'm_d,mid',   rgb_mass('gear2', in, L.s1.g.d2, L.s1.b),    'kg',      'rgb_mass(''gear2'') (rgb_layout.m:48)'
    };
shafts = {
    'in',   L.inp,  ['parametre: n_out_rpm (' gbd.ui.str('srcnote_12', 'tr') ')']
    'mid',  L.mid,  ['iz: stage2 (' gbd.ui.str('srcnote_23', 'tr') ')']
    };
[ref_tr, ref_en] = gbd.arch.entries.stepReference('layout.critical');
txt = gbd.arch.entries.texts('Kritik devirler: millerin eğilme titreşimi', ...
    'Critical speeds: bending vibration of the shafts', ...
    ['\omega_{d,x} = \sqrt{\frac{1000 \cdot 48\,E I_x}{L_1^3\,m_{d,x}}},\quad \omega_{s,x} = ' ...
     '\left(\frac{1000\,\pi}{L_1}\right)^2\sqrt{\frac{10^{-6}\,E I_x}{\mu_x}},\quad ' ...
     '\frac{1}{\omega_{crit,x}^2} = \frac{1}{\omega_{d,x}^2} + \frac{1}{\omega_{s,x}^2}\ ' ...
     '(x = in, mid),\quad \omega_{crit,prop} = \sqrt{\frac{1000 \cdot 3\,E I_{prop}}{a_p^2\,' ...
     '(L_p + a_p)\,m_p}},\quad n_{crit,x} = \frac{60\,\omega_{crit,x}}{2\pi} \ge n_{lim,x} = ' ...
     'k_{crit}\,k_{cont}\,n_x'], ...
    ref_tr, ref_en, ...
    ['Formüllerdeki x mili gösterir: giriş mili (in), ara mil (mid) ya da pervane mili (prop). Çalışma devri ' ...
     'n_x o milindir. Dişlinin kütlesi (m_d,x) giriş milinde pinyonun, ara milde birinci kademe çarkınındır. ' ...
     'Bu iki milin kendi kütlesi de hesaba katılır (μ_x). Pervane milinin kendi kütlesi katılmaz.'], ...
    ['The x in the formulas names the shaft: the input shaft (in), the intermediate shaft (mid) or the ' ...
     'propeller shaft (prop). The running speed n_x is that of this shaft. The mass of the disc (m_d,x) is ' ...
     'that of the pinion on the input shaft and that of the first-stage gear on the intermediate shaft. The ' ...
     'mass of these two shafts themselves is counted too (μ_x). That of the propeller shaft is not.'], ...
     ownGuide('layout.critical', in, L.t, []));
e = gbd.arch.entries.critical('layout.critical', txt, lead, shafts, L.prop, in);
end

function e = massEntry(in, L, who)
t = L.t;  s1 = L.s1;  s2 = L.s2;  m = L.mass;  env = L.env;
lead = {
    'd_1',          s1.g.d1,            'mm',      'iz: stage1'
    'd_2',          s1.g.d2,            'mm',      'iz: stage1'
    'b_1',          s1.b,               'mm',      'iz: stage1'
    'd_s',          s2.ds,              'mm',      'iz: stage2'
    'd_p',          s2.dp,              'mm',      'iz: stage2'
    'd_r',          s2.dr,              'mm',      'iz: stage2'
    'm',            s2.m,               'mm',      'iz: stage2'
    'b_2',          s2.b,               'mm',      'iz: stage2'
    'N',            t.N,                '–',       who
    'm_planet',     s2.m_planet,        'kg',      gbd.arch.entries.planetSource(s2, 'stage2')
    'd_pin',        s2.brg.d_pin,       'mm',      'iz: layout.bearings'
    'd_o,in',       L.inp.sh.d_o,       'mm',      'iz: layout.shafts'
    'd_o,mid',      L.mid.sh.d_o,       'mm',      'iz: layout.shafts'
    'd_o,prop',     L.prop.sh.d_o,      'mm',      'iz: layout.shafts'
    'm_n',          s1.mn,              'mm',      'iz: stage1'
    };
parts = {
    'm_pinion',     m.pinion,     'kg'
    'm_gear',       m.gear2,      'kg'
    'm_sun',        m.sun,        'kg'
    'm_planets',    m.planets,    'kg'
    'm_ring',       m.ring,       'kg'
    'm_carrier',    m.carrier,    'kg'
    };
envelope = {
    'a_1',          env.a,        'mm'
    'D_h',          env.D_h,      'mm'
    'D_z',          env.D_z,      'mm'
    'L_g',          env.L_g,      'mm'
    };
txt = gbd.arch.entries.massTexts({strjoin({'çarkın diş ucu çapı', 'halkanın dış çapından büyüğüne'}, ' ile '), ...
    'the larger of the tip diameter of the gear and the outer diameter of the ring,'}, ...
        {'birinci kademenin yanında 60 mm, taşıyıcının yanında 30 mm', ...
    '60 mm beside the first stage, 30 mm beside the carrier'}, ...
    'D_z = \max(d_2 + 2 m_n,\ D_h) + 30,\quad L_g = (b_1 + 60) + (b_2 + 2 t_c + 30) + 200', ownGuide('mass', in, t, []));
txt.guide.propShaft = gbd.arch.entries.shaftChecks('prop', L.prop.sh, in);   % what sizes the propeller shaft
txt.guide.envelope = 'gear';                                 % D_z = max(d_2 + 2 m_n, D_h) + 30
if env.D_h >= s1.g.d2 + 2 * s1.mn
    txt.guide.envelope = 'ring';
end
e = gbd.arch.entries.mass('mass', txt, lead, parts, m, envelope, in);
end

function e = selectEntry(in, D, group, lim, sel, tooth, auto)
% The rows of the selected design are NaN when no design passes the limits.
t = struct('N', NaN, 'z1', NaN, 'z2', NaN, 'zs', NaN, 'zp', NaN, 'zr', NaN, 'u1', NaN, ...
    'i2', NaN, 'i', NaN, 'ratio_error', NaN, 'hunt_sp', NaN, 'hunt_pr', NaN);
if ~isempty(sel.best)
    t = sel.best.t;
end
rows = {
    'N',         t.N,                                        '–'
    'z_1',       t.z1,                                       '–'
    'z_2',       t.z2,                                       '–'
    'z_s',       t.zs,                                       '–'
    'z_p',       t.zp,                                       '–'
    'z_r',       t.zr,                                       '–'
    'u_1',       t.u1,                                       '–'
    'i_2',       t.i2,                                       '–'
    'i',         t.i,                                        '–'
    'Δi/i',      abs(t.ratio_error),                            '%'
    'h_sp',      t.hunt_sp,                                  '–'
    'h_pr',      t.hunt_pr,                                  '–'
    };
tags = arrayfun(@(N) sprintf('N=%d', N), in.N_list, 'UniformOutput', false);
txt = gbd.arch.entries.selectTexts({['birinci kademe (v_1), ' tooth.select_tr], ['first stage (v_1), ' tooth.select_en]
    'güneş-planet kavraması (v_sp): 100 m/s', 'sun-planet mesh (v_sp): 100 m/s'}, 'a_1', true, false, ...
    ownGuide('select', in, t, auto));
e = gbd.arch.entries.select('select', txt, gbd.ui.str('srcnote_27', 'tr'), D, group, tags, ...
    lim, sel, rows, in);
end

% ---------------------------------------------------------------- the search

function L = built(in, L)
% The teeth of the design L with shafts for the inputs in.
L = gbd.arch.m1.build(in, L.t, {L.s1, L.s2});
end

function found = search(in, tooth, e_min)
% The search of M1, that of rgb_search with the stages of the arch layer: every set of
% tooth_sets with the first stage of gbd.arch.stage.parallelSize (the tooth of stage1_tooth,
% sized to reach the smallest axis offset e_min; NaN: none), the planetary stage of
% gbd.arch.stage.planetarySize and the layout of gbd.arch.m1.build, which leaves out a design
% whose gears do not fit on their shafts and gives every other one its key. Without a mission,
% an offset and plain planet bearings, with roller planet bearings whose life is the basic
% one alone (no in.roller) and with loads of the propeller that the sizing functions know (no design moment
% of the shaft, the gyroscopic moment as the limit moment), it finds the designs of
% rgb_search. found has the fields of
% rgb_search that the run reads: in, n_sets and n_designs (per planet count) and designs.
sets = reshape(setsOf(in), 1, []);
key = {rmfield(gbd.arch.select.numbers(in, 'ring'), intersect(fieldnames(in), {'roller'})), tooth, e_min, sets};
s1 = gbd.calc.shared.remember('first_M1', key, @() firstStages(in, tooth, e_min, sets), 2);
s2 = cell(size(s1));
k = find(~cellfun(@isempty, s1));
if ~isempty(k)
    s2(k) = gbd.arch.stage.planetarySizes(sets(k), in.T_PT * [sets(k).u1], in.n_PT ./ [sets(k).u1], in);
end
built = laidOut(key, in, sets, s1, s2);
designs = built(~cellfun(@isempty, built));
D = [designs{:}];
N_sets = [];
if ~isempty(sets)
    N_sets = [sets.N];
end
N_of = arrayfun(@(d) d.t.N, D);
found = struct('in', in, 'n_sets', arrayfun(@(N) sum(N_sets == N), in.N_list), ...
    'n_designs', arrayfun(@(N) sum(N_of == N), in.N_list), 'designs', D);
end

function s1 = firstStages(in, tooth, e_min, sets)
% The first stage of each set; it depends only on the pair of teeth, which the sets change last.
s1 = cell(1, numel(sets));
pair = [];
for k = 1:numel(sets)
    t = sets(k);
    if ~isequal(pair, [t.z1, t.z2])
        pair = [t.z1, t.z2];
        first = gbd.arch.stage.parallelSize(t.z1, t.z2, in.T_PT, in.n_PT, in, tooth, e_min);
    end
    s1{k} = first;
end
end

function built = laidOut(key, in, sets, s1, s2)
% The design of each set whose two stages pass, [] where the layout finds none. key: the inputs
% without the rollers of the planets and the strength of the ring. The layout takes sizes from the
% planetary stage, but not the life of its rollers or the safety of its teeth. So a search repeated with
% only other rollers (their clearance, heat or dirt) or another steel of the ring takes the designs of the
% search before it, where the module of the planetary stage is the same, and lays out the others.
persistent last
m = nan(1, numel(sets));                    % the module of each stage, NaN without one
pass = ~cellfun(@isempty, s2);
m(pass) = cellfun(@(s) s.m, s2(pass));
if isempty(last) || ~isequaln(last.key, key)
    last = struct('key', {key}, 'm', nan(size(m)), 'built', {cell(size(m))});
end
built = cell(size(m));
for k = find(pass)
    if m(k) ~= last.m(k)
        built{k} = gbd.arch.m1.build(in, sets(k), {s1{k}, s2{k}});
    elseif ~isempty(last.built{k})
        built{k} = last.built{k};
        built{k}.s2 = s2{k};
    end
end
[last.m, last.built] = deal(m, built);
end

function [found, why] = chosen(in, teeth, n)
% The design of a choice with the tooth counts teeth (z1, z2, zs, zp, N) and the stages
% in.stage, in the fields of search (none in designs when something stops it, why:
% gbd.arch.select.chosenDesign, {'teeth'} when the tooth counts break a rule); n are the
% counts of the tooth-count rules (ruleCounts).
[L, why] = deal([], {'teeth'});
t = tooth_set_check(teeth.z1, teeth.z2, teeth.zs, teeth.zp, teeth.N, in);
if t.valid && any(in.N_list == t.N)
    [L, why] = gbd.arch.select.chosenDesign(@gbd.arch.m1.build, in, t, gbd.arch.m1.points(in, t), NaN);
end
found = struct('in', in, 'n_sets', n.per_N, 'n_designs', double(in.N_list == t.N) * ~isempty(L), 'designs', L);
end

% ---------------------------------------------------------------- result

function R = result(found, D, sel, in)
% The result of the M1 run (an architecture result of gbd.arch.catalog): the search
% found (rgb_search) with its valid designs D, each with its key, the selection within
% the limits (pick), one group per planet count and nothing pruned.
groups = struct('key', num2cell(in.N_list), ...
    'label', arrayfun(@(N) sprintf('N = %d', N), in.N_list, 'UniformOutput', false));
R = struct('arch', 'M1', 'in', found.in, 'groups', groups, 'n_sets', found.n_sets, ...
    'n_designs', arrayfun(@(N) nnz(arrayfun(@(d) d.t.N == N, D)), in.N_list), ...
    'n_pruned', zeros(1, numel(in.N_list)), 'designs', D, 'best_N', {sel.best_N}, 'best', sel.best, ...
    'weighed', sel.weighed);
end

% ---------------------------------------------------------------- rule counts

function n = ruleCounts(in)
% Tooth-count sets (z1, z2, zs, zp, N) in the search ranges of in and how many pass each
% rule in turn: the ratio window (the window tooth_sets uses), then hunt_1, assembly_ok
% and the planet tip gap of tooth_set_check. A geometric set counts once for each planet
% count. per_N counts the valid sets of each planet count.
[n_space, n_ratio, n_hunt, n_assembly] = deal(0);
per_N = zeros(1, numel(in.N_list));
[zs, zp] = ndgrid(in.zs_range, in.zp_range);
zr = zs + 2 * zp;
for z1 = in.z1_range
    for z2 = ceil(in.u1_range(1) * z1) : floor(in.u1_range(2) * z1)
        i = z2 / z1 * (1 + zr ./ zs);
        within = abs(i / in.i_target - 1) <= in.i_tol;
        hunt = gcd(z1, z2) == 1;
        for j = 1:numel(in.N_list)
            N = in.N_list(j);
            n_space = n_space + numel(zs);
            n_ratio = n_ratio + nnz(within);
            if ~hunt, continue, end
            n_hunt = n_hunt + nnz(within);
            fits = within & mod(zs + zr, N) == 0;
            n_assembly = n_assembly + nnz(fits);
            per_N(j) = per_N(j) + nnz(fits & (zs + zp) * sin(pi / N) - (zp + 2) >= in.tip_clear_min);
        end
    end
end
n = struct('space', n_space, 'ratio', n_ratio, 'hunt', n_hunt, 'assembly', n_assembly, ...
    'gap', sum(per_N), 'per_N', per_N);
end

function c = causeCounts(in, tooth, e_min)
% The tooth sets of in by the first step of the sizing that stops them, counted for the
% message when none gives a valid design (the search itself keeps no count), each cause
% with the best value it reaches against its limit (gbd.arch.select.countCause): the
% sets of tooth_sets sized again as rgb_search sizes them, the stages by the blocks of
% that sizing, which say why no module passes (gbd.arch.stage.parallelSize with the
% first-stage tooth of stage1_tooth, gbd.arch.stage.planetarySize at the sun torque
% T_design u_1 and speed n_out/u_1). stage1_gears: no module passes the first stage;
% stage2_<criterion>: none passes the planetary stage (its gear ratings, post gap,
% planet bearing life or static safety; the oil film, mean pressure or oil temperature of
% a plain one); shaft: rgb_layout finds no shaft diameter (the
% shaft and its check at the largest diameter, shaftReading); DN: a main bearing above
% DN_max (the shaft whose bearings are furthest above it); critical: a critical speed
% below its margin (the shaft furthest below it); fit: a gear whose root circle lies
% inside its shaft (gbd.arch.layout.gearFit, the gear furthest inside). Each first stage
% is sized as the search sizes it, to reach e_min (offset_min_mm, NaN: not given).
c = gbd.arch.select.countCause({'stage1_gears', 'stage2_gears', 'stage2_gap', 'stage2_L10', ...
    'stage2_s0', 'stage2_film', 'stage2_pressure', 'stage2_temperature', 'shaft', 'DN', 'critical', 'fit'});
pair = [];
for t = setsOf(in)
    if ~isequal(pair, [t.z1, t.z2])         % stage 1 depends only on the first-stage pair
        pair = [t.z1, t.z2];
        [s1, why1] = gbd.arch.stage.parallelSize(t.z1, t.z2, in.T_PT, in.n_PT, in, tooth, e_min);
    end
    if isempty(s1)
        c = gbd.arch.select.countCause(c, 'stage1_gears', why1.reading);
        continue
    end
    [s2, why2] = gbd.arch.stage.planetarySize(t, in.T_PT * t.u1, in.n_PT / t.u1, in);
    if isempty(s2)
        c = gbd.arch.select.countCause(c, ['stage2_' why2.cause], why2.reading);
        c = gbd.arch.select.countOnly(c, 'stage2', why2);
        continue
    end
    [~, why] = gbd.arch.m1.build(in, t, {s1, s2});
    if ~isempty(why)
        c = gbd.arch.select.countCause(c, why{:});
    end
end
end

function r = toothRules()
% The set and the tooth-count rules of M1 as gbd.arch.select.noSetMessage names them,
% in the order ruleCounts applies them.
r = struct('set_tr', '(z_1, z_2, z_s, z_p, N)', 'set_en', '(z_1, z_2, z_s, z_p, N)', ...
    'tr', {{'oran kuralından', 'birinci kademede aralarında asal olma kuralından', 'montaj kuralından', ...
            'planet boşluğu kuralından'}}, ...
    'en', {{'the ratio rule', 'the hunting rule of the first stage', 'the assembly rule', ...
            'the planet gap rule'}});
end

% ---------------------------------------------------------------- helpers

function tooth = toothTexts(spur)
% What follows the tooth of the first stage, helical or spur (stage1_tooth): its word
% in the titles of stage1 (tr, en), the source of its helix angle (beta_src), the
% sentences that end the notes of stage1 (stage1_tr,
% stage1_en) and of layout.bearings (bearings_tr, bearings_en; none for a helical
% stage), and the first stage in the note of select (select_tr, select_en). A spur stage
% is sized with beta1 = 0 and every other factor of the helical stage
% (gbd.arch.m1.toLegacyInputs), which its note says; with F_a1 = 0 the QJs of the input
% and intermediate shafts carry no load, but rgb_layout keeps them and their mass
% (rgb_layout.m:84-87).
if ~spur
    tooth = struct('tr', 'helisel', 'en', 'helical', 'beta_src', 'varsayım: rgb_inputs.beta1', ...
        'stage1_tr', [' Birinci kademenin çevre hızı (v_1) en çok 200 m/s olabilir (v_max,1). Bu sınır helisel ' ...
                      'dişliler içindir, düz dişlilerde sınır 100 m/s olur (NASA RP-1152, Tablo 1, PDF s. 9, ' ...
                      'dipnot a, yüksek hassasiyetli uçak dişlileri).'], ...
        'stage1_en', [' The pitch line speed of the first stage (v_1) may reach 200 m/s at most (v_max,1). ' ...
                      'This limit is for helical gears. For spur gears it is 100 m/s (NASA RP-1152, Table 1, ' ...
                      'PDF p. 9, footnote a, high-precision aircraft gears).'], ...
        'bearings_tr', '', 'bearings_en', '', ...
        'select_tr', 'helisel dişli, v_max,1 = 200 m/s', 'select_en', 'helical gears, v_max,1 = 200 m/s');
    return
end
tooth = struct('tr', 'düz', 'en', 'spur', 'beta_src', 'parametre: stage1_tooth = spur', ...
    'stage1_tr', [' Birinci kademe düz dişlidir (girdi: M1 birinci kademe dişi). Helisel kademeyle aynı yolla ' ...
                  'hesaplanır, yalnız helis açısı sıfırdır (β_1 = 0). Diğer girdileri ve katsayıları helisel ' ...
                  'kademeninkidir. Bu, uygulamanın bir varsayımıdır. Düz dişte eksenel kuvvet yoktur (F_a1 = ' ...
                  '0). Eksenel kavrama da yoktur, bu yüzden ε_β = 0 ve Z_β = Y_β = 1 olur. Birinci kademenin ' ...
                  'çevre hızı (v_1) en çok 100 m/s olabilir (v_max,1). Bu sınır düz dişliler içindir, helisel ' ...
                  'dişlilerde sınır 200 m/s olur (NASA RP-1152, Tablo 1, PDF s. 9, dipnot a, yüksek ' ...
                  'hassasiyetli uçak dişlileri).'], ...
    'stage1_en', [' The first stage is spur (the input M1 first-stage teeth). It is calculated in the same way ' ...
                  'as a helical stage, only the helix angle is zero (β_1 = 0). Its other inputs and factors ' ...
                  'are those of the helical stage. This is an assumption of the app. Spur teeth give no axial ' ...
                  'force (F_a1 = 0). They have no overlap along the face either, so ε_β = 0 and Z_β = Y_β = 1. ' ...
                  'The pitch line speed of the first stage (v_1) may reach 100 m/s at most (v_max,1). This ' ...
                  'limit is for spur gears. For helical gears it is 200 m/s (NASA RP-1152, Table 1, PDF p. 9, ' ...
                  'footnote a, high-precision aircraft gears).'], ...
    'bearings_tr', [' Birinci kademe düz dişlidir, bu yüzden eksenel kuvveti yoktur (F_a1 = 0). Giriş ve ara ' ...
                    'milin bilyalı rulmanları (QJ) yük taşımaz. Yükleri (P_j ve P_eq) ve gereken yük sayıları ' ...
                    '(C_req ve C_0,req) sıfırdır. Uygulama yine de her mile iki makaralı ve bir bilyalı rulman ' ...
                    'koyar. Bilyalı rulmanlar kütlede de sayılır (m_bearings).'], ...
    'bearings_en', [' The first stage is spur, so it has no axial force (F_a1 = 0). The ball bearings (QJ) of ' ...
                    'the input and intermediate shafts carry no load. Their loads (P_j and P_eq) and their ' ...
                    'required load ratings (C_req and C_0,req) are zero. The app still puts two roller ' ...
                    'bearings and one ball bearing on each shaft. The ball bearings count in the mass too ' ...
                    '(m_bearings).'], ...
    'select_tr', 'düz dişli, v_max,1 = 100 m/s', 'select_en', 'spur gears, v_max,1 = 100 m/s');
end

% ---------------------------------------------------------------- the guide

function g = ownGuide(id, in, t, extra)
% What M1 adds to the guide the shared builder writes for its step id
% (gbd.arch.entries.texts, field guide): t is the tooth set of the design, extra the
% texts of the first-stage tooth for stage1 (toothTexts) and, for select, whether an
% automatic run ranks the selected design; [] where unused.
g = struct();
item = @gbd.trace.guideItem;
switch id
    case 'stage1'
        g.next_tr = {
            ['mass (Kütle dökümü): gövdenin zarf çapı (D_z), çark ile halkanın dış çaplarından büyüğüne 30 mm ' ...
             'eklenerek bulunur. Çarkta bu çap d_2 + 2·m_n olur. Halkada D_h olur.']
            ['select (Tasarım seçimi): en küçük eksen kaçıklığı verildiyse a_1 onunla karşılaştırılır. ' ...
             'Kaçıklık, pervane milinin ekseni ile motor milinin ekseni arasındaki uzaklıktır.']}';
        g.next_en = {
            ['mass (Mass breakdown): the envelope diameter of the housing (D_z) is 30 mm larger than the gear or ' ...
             'the ring, whichever is larger. The gear is d_2 + 2·m_n across its tips. The ring is D_h across.']
            ['select (Design selection): if a smallest axis offset is given, a_1 is compared with it. The ' ...
             'offset is the distance between the axis of the propeller shaft and that of the engine shaft.']}';
        if strcmp(extra.en, 'spur')
            g.assumptions_tr = {['Düz birinci kademede yalnız helis açısı değişir. Diğer girdiler ve katsayılar ' ...
                                'helisel kademedeki gibi kalır. Bu, uygulamanın bir varsayımıdır. Girdilerden ' ...
                                'α_n, ψ_1 ve modül listesi aynıdır. Yükü büyüten katsayılar da aynı kalır ' ...
                                '(K_A, K_v, K_Hβ ve K_Hα). Dişin dayanımını düzelten katsayılar da değişmez. ' ...
                                'Bunların ikisi ömür katsayısıdır (Z_NT ve Y_NT). Diş yanağına ikisi daha ' ...
                                'girer (f_ZCa ve Z_LvR), diş dibine ise Y_M girer. Malzemenin sınırları ' ...
                                '(σ_Hlim ve σ_Flim) ve statik kontrolün katsayıları için de durum aynıdır.']};
            g.assumptions_en = {['In a spur first stage only the helix angle changes. The other inputs and ' ...
                                'factors stay as in the helical stage. This is an assumption of the app. Among ' ...
                                'the inputs α_n, ψ_1 and the module list are the same. So are the factors that ' ...
                                'raise the load (K_A, K_v, K_Hβ and K_Hα). The factors that correct the ' ...
                                'strength of the teeth do not change either. Two of them are the life ' ...
                                'factors (Z_NT and Y_NT). The flank has two more (f_ZCa and Z_LvR) and the ' ...
                                'tooth root has Y_M. The same holds for the limits of the material (σ_Hlim and ' ...
                                'σ_Flim) and the factors of the static check.']};
        end
    case 'stage2'
        g.next_tr = {
            ['layout.shafts (Miller): ara mil birinci kademenin çarkını ve güneşi taşır. Torku u_1 ile bulunur ' ...
             '(T_design·u_1).']
            'layout.bearings ve layout.critical (Rulmanlar, Kritik devirler): n_s ara milin devridir.'}';
        g.next_en = {
            ['layout.shafts (Shafts): the intermediate shaft carries the gear of the first stage and the sun. ' ...
             'Its torque follows from u_1 (T_design·u_1).']
            'layout.bearings and layout.critical (Bearings, Critical speeds): n_s is the speed of the intermediate shaft.'}';
        g.assumptions_tr = gbd.arch.entries.undercut('tr', in.alpha_n, cell(0, 3), {'z_s', t.zs, 0; 'z_p', t.zp, 0});
        g.assumptions_en = gbd.arch.entries.undercut('en', in.alpha_n, cell(0, 3), {'z_s', t.zs, 0; 'z_p', t.zp, 0});
    case 'layout.shafts'
        bend = strjoin({'L_1 = b_1 + ΔL_1,  M_in', '√((F_t1·L_1/4)² + (F_r1·L_1/4 + F_a1·d_1/4)²)/1000,  M_mid', ...
            '√((F_t1·L_1/4)² + (F_r1·L_1/4 + F_a1·d_2/4)²)/1000'}, ' = ');
        g.method_tr = {item(['Giriş milinde pinyon, ara milde birinci kademenin çarkı iki rulmanın tam ' ...
                              'ortasındadır. Rulmanlar arası mesafe (L_1), diş genişliğine ek boy (ΔL_1) ' ...
                              'eklenerek bulunur. Teğetsel kuvvet (F_t1) mili bir düzlemde, radyal kuvvet ' ...
                              '(F_r1) ona dik düzlemde eğer. Ortadaki bir kuvvetin momenti F·L/4 olur. Eksenel ' ...
                              'kuvvet (F_a1) dişlinin kenarından ittiği için o da mili eğer. Bu momentin ' ...
                              '(F_a·d/2) yarısı ikinci düzleme eklenir. Buradaki d giriş milinde d_1, ara ' ...
                              'milde d_2 olur. M_in ve M_mid iki düzlemin bileşkesidir.'], bend)};
        g.method_en = {item(['The pinion on the input shaft and the gear of the first stage on the ' ...
                              'intermediate shaft each sit midway between two bearings. The bearing span (L_1) ' ...
                              'is the face width plus an added length (ΔL_1). The tangential force (F_t1) ' ...
                              'bends the shaft in one plane, the radial force (F_r1) in the plane ' ...
                              'perpendicular to it. A force in the middle gives the moment F·L/4. The axial ' ...
                              'force (F_a1) pushes at the edge of the gear, so it bends the shaft too. Half of ' ...
                              'this moment (F_a·d/2) is added in the second plane. Here d is d_1 on the input ' ...
                              'shaft and d_2 on the intermediate shaft. M_in and M_mid are the resultants of ' ...
                              'the two planes.'], bend)};
        g.design = {{'Giriş ve ara milin eğilme momentleri L_1 mesafesiyle bulunur.', ...
            'The span L_1 gives the bending moments of the input and intermediate shafts.', ...
            {'L_1', 'b_1 + ΔL_1', @(v) v('b_1') + v('ΔL_1'), 'mm'}, ...
            {'M_in', '√((F_t1·L_1/4)² + (F_r1·L_1/4 + F_a1·d_1/4)²)/1000', @(v) gbd.arch.entries.shaftMoment(v, 'L_1', 'd_1')}, ...
            {'M_mid', '√((F_t1·L_1/4)² + (F_r1·L_1/4 + F_a1·d_2/4)²)/1000', @(v) gbd.arch.entries.shaftMoment(v, 'L_1', 'd_2')}}};
        g.shafts = struct('name', {'in', 'mid'}, ...
            'T', {{'T_design', @(v) v('T_design')}, {'T_design·u_1', @(v) v('T_design') * v('u_1')}}, ...
            'M', {{'M_in', @(v) v('M_in')}, {'M_mid', @(v) v('M_mid')}}, ...
            'Fa', {{'F_a1', @(v) v('F_a1')}, {'F_a1', @(v) v('F_a1')}}, ...
            'Tlim', {{'K_tr·T_design', @(v) v('K_tr') * v('T_design')}, ...
                     {'K_tr·T_design·u_1', @(v) v('K_tr') * v('T_design') * v('u_1')}}, ...
            'Mlim', {{'K_tr·M_in', @(v) v('K_tr') * v('M_in')}, {'K_tr·M_mid', @(v) v('K_tr') * v('M_mid')}}, ...
            'Falim', {{'K_tr·F_a1', @(v) v('K_tr') * v('F_a1')}, {'K_tr·F_a1', @(v) v('K_tr') * v('F_a1')}});
    case 'layout.bearings'
        pull = strjoin({'R = ', '√((F_t1/2)² + (F_r1/2 + F_a1·d/(2·L_1))²)', ',  F_a,in = F_a,mid = F_a1'}, '');
        g.method_tr = {item(['Giriş milinde pinyon, ara milde birinci kademenin çarkı iki makaralı rulmanın ' ...
                              'tam ortasındadır. Teğetsel ve radyal kuvvetin yarısı her rulmana düşer. Eksenel ' ...
                              'kuvvetin momenti rulmanlardan birini daha çok yükler. R daha yüklü rulmanın ' ...
                              'yüküdür. Buradaki d giriş milinde d_1, ara milde d_2 olur. Eksenel kuvveti ' ...
                              '(F_a,in ve F_a,mid) her milin bilyalı rulmanı taşır. L_1 = b_1 + ΔL_1 rulmanlar ' ...
                              'arası mesafedir.'], pull)};
        g.method_en = {item(['The pinion on the input shaft and the gear of the first stage on the ' ...
                              'intermediate shaft each sit midway between two roller bearings. Half of the ' ...
                              'tangential and of the radial force falls on each bearing. The moment of the ' ...
                              'axial force loads one of the bearings more. R is the load of the more heavily ' ...
                              'loaded bearing. Here d is d_1 on the input shaft and d_2 on the intermediate ' ...
                              'shaft. The ball bearing of each shaft carries the axial force (F_a,in and ' ...
                              'F_a,mid). L_1 = b_1 + ΔL_1 is the bearing span.'], pull)};
        g.design = {struct('tr', ['Yöntemdeki R bağıntısı R_in ve R_mid değerlerini verir. Birinci kademenin ' ...
                                   'kuvvetleri (F_t1, F_r1 ve F_a1) bu adımın girdileri arasındadır. Mesafe ' ...
                                   'L_1 mil adımından gelir (layout.shafts).'], ...
            'en', ['The relation for R in the method gives R_in and R_mid. The forces of the first stage ' ...
                   '(F_t1, F_r1 and F_a1) are among the inputs of this step. The span L_1 comes from the ' ...
                   'shafts step (layout.shafts).'])};
    case 'layout.critical'
        g.method_tr = {item(['Giriş milinin diski pinyondur (m_d,in). Ara milin diski birinci kademenin ' ...
                             'çarkıdır (m_d,mid). İkisi de dolu bir silindir gibi hesaplanır, sonra içindeki ' ...
                             'boşluklar için küçültülür. Pinyonda kütlenin 0,75 katı alınır. Çarkta 0,45 katı ' ...
                             'alınır, çünkü çarkın gövdesi incedir ve hafifletme delikleri vardır. İki milde ' ...
                             'de rulmanlar arası mesafe L_1 olur.'], ...
                            'm_d,in = 0,75·ρ·π·d_1²·b_1/4', 'm_d,mid = 0,45·ρ·π·d_2²·b_1/4', 'L_1 = b_1 + ΔL_1')};
        g.method_en = {item(['The disc of the input shaft is the pinion (m_d,in). The disc of the intermediate ' ...
                             'shaft is the gear of the first stage (m_d,mid). Both are calculated as a solid ' ...
                             'cylinder and then reduced for the hollows in them. For the pinion 0.75 of the ' ...
                             'mass counts. For the gear 0.45 counts, because its web is thin and has ' ...
                             'lightening holes. The bearing span of both shafts is L_1.'], ...
                            'm_d,in = 0.75·ρ·π·d_1²·b_1/4', 'm_d,mid = 0.45·ρ·π·d_2²·b_1/4', 'L_1 = b_1 + ΔL_1')};
        g.design = {{'Giriş ve ara milde rulmanlar arası mesafe aynıdır.', ...
            'The bearing span is the same on the input and intermediate shafts.', ...
            {'L_1', 'b_1 + ΔL_1', @(v) v('b_1') + v('ΔL_1'), 'mm'}}};
        g.spans = struct('name', {'in', 'mid'}, 'L', {'L_1', 'L_1'}, 'disc', {'m_d,in', 'm_d,mid'}, ...
            'support', 'bearings');
        g.next_tr = {['mass (Kütle dökümü): bu adımın sonuçları sonraki hesaplara girmez. Yalnız tasarımın ' ...
                     'geçerli olup olmadığını belirler. Kütle dökümü aynı tasarımın parçalarını toplar.']};
        g.next_en = {['mass (Mass breakdown): the results of this step enter no later calculation. They only ' ...
                     'decide whether the design is valid. The mass breakdown adds up the parts of the same ' ...
                     'design.']};
    case 'mass'
        p = gbd.arch.entries.planetaryMass('b_2', '', gbd.arch.stage.isPlain(in), in);
        [g.method_tr, g.method_en] = deal(p.method_tr, p.method_en);
        g.design = {p.design, ...
            {'Gövdenin zarf ölçüleri.', 'Envelope dimensions of the housing.', ...
            {'D_z', 'max(d_2 + 2·m_n, D_h) + 30', @(v) max(v('d_2') + 2 * v('m_n'), v('D_h')) + 30}, ...
            {'L_g', '(b_1 + 60) + (b_2 + 2·t_c + 30) + 200', ...
                @(v) (v('b_1') + 60) + (v('b_2') + 2 * v('t_c') + 30) + 200}}};
    case 'select'
        g.design = {gbd.arch.entries.ratioItems(struct('kind', {'parallel', 'planetary'}, ...
            'z1', {'z_1', ''}, 'z2', {'z_2', ''}, 'zs', {'', 'z_s'}, 'zp', {'', 'z_p'}, 'zr', {'', 'z_r'}, ...
            'u', {'u_1', 'i_2'}))};
        g.hunt = struct('tr', 'birinci kademe', 'en', 'first-stage');
        g.ranked = extra;
end
end

function g = teethGuide(inputs, outputs, checks, in, lang)
% The guide of teeth.rules of M1 in lang.
tr = strcmp(lang, 'tr');
V = gbd.trace.guideValues(inputs, outputs);
n = @(name) gbd.ui.fmt(V(name).x, lang);
item = @gbd.trace.guideItem;
steps = struct('name', {'n_space', 'n_ratio', 'n_hunt_1', 'n_assembly', 'n_gap'}, ...
    'symbol', {'n_space', 'n_ratio', 'n_hunt,1', 'n_assembly', 'n_gap'}, ...
    'tr', {'', 'izin verilen oran aralığı', 'birinci kademede aralarında asal olma kuralı', 'montaj kuralı', ...
        'planet boşluğu kuralı'}, ...
    'en', {'', 'the allowed range of ratios', 'the hunting rule of the first stage', 'the assembly rule', ...
        'the planet gap rule'}, ...
    'lever_tr', {'', 'Oran toleransı (i_tol) ve arama aralıkları (z_1, u_1, z_s ve z_p)', ...
        'z_1 ve u_1 aralıkları', 'Planet sayıları (N) ve z_s aralığı', ...
        'En küçük boşluk (c_min) ve planet sayıları (N)'}, ...
    'lever_en', {'', 'The ratio tolerance (i_tol) and the search ranges (z_1, u_1, z_s and z_p)', ...
        'The ranges of z_1 and u_1', 'The planet counts (N) and the range of z_s', ...
        'The smallest gap (c_min) and the planet counts (N)'});
[design, strongest] = gbd.arch.entries.teethFunnel(V, steps, lang);
ranges = {'z_1', min(V('z_1').x), in.beta1; 'z_s', min(V('z_s').x), 0; 'z_p', min(V('z_p').x), 0};
under = gbd.arch.entries.undercut(lang, in.alpha_n, ranges, cell(0, 3));
planet = gbd.arch.entries.planetaryRules(lang);
if tr
    purpose = ['Bu adım, istenen dişli oranını verebilen diş sayılarını bulur. İki kademenin diş sayıları ' ...
               'birlikte seçilir. Birinci kademenin diş sayıları z_1 ve z_2 ile gösterilir. Planet kademesinde ' ...
               'güneşin diş sayısı z_s, planetinki z_p olur. Planet sayısı N ile gösterilir. Her bileşim dört ' ...
               'kuraldan sırayla geçer. Oranı hedefe yakın olmalı ve birinci kademede diş sayıları aralarında ' ...
               'asal olmalıdır. Planetler eşit aralıkla yerleşmeli ve birbirine değmemelidir. Kalan ' ...
               'bileşimlerin her biri sonraki adımlarda boyutlandırılır.'];
    method = {
        item(['Uygulama arama aralığındaki her pinyon diş sayısını (z_1) dener. Her biri için uygun bir oran ' ...
              'veren çark diş sayılarını (z_2) alır. Birinci kademenin oranı çarkın diş sayısının pinyonunkine ' ...
              'bölümüdür (u_1). Bu oran u_1,min ile u_1,max arasında kalmalıdır.'], ...
             '⌈u_1,min·z_1⌉ ≤ z_2 ≤ ⌊u_1,max·z_1⌋,  u_1 = z_2/z_1')
        item(['Planet kademesi eş eksenlidir: güneş, taşıyıcı ve halka aynı eksendedir. Halkanın diş sayısı ' ...
              '(z_r) bu yüzden güneşinki ile planetinkinden bulunur. Halka sabittir, çıkış taşıyıcıdan alınır. ' ...
              'Toplam oran (i) iki kademenin oranlarının çarpımıdır.'], ...
             'z_r = z_s + 2·z_p,  i = (z_2/z_1)·(1 + z_r/z_s)')
        item('Oran hedeften (i_target) çok az sapabilir. İzin verilen bağıl sapma i_tol değeridir ', ...
             '|i/i_target − 1| ≤ i_tol')
        item(['Birinci kademenin diş sayıları aralarında asal (hunting) olmalıdır. Bu sayıların 1''den başka ' ...
              'ortak böleni yoktur. O zaman her diş karşı dişlinin bütün dişlerine sırayla değer ve aşınma ' ...
              'bütün dişlere yayılır. Formüldeki gcd en büyük ortak bölendir.'], ...
             'gcd(z_1; z_2) = 1')}';
    method = [method, planet.method];
    meaning = [gbd.trace.guideChecks(checks(1), lang, {'n_gap'}, 'Units', V), {
        sprintf('Bu adım ile arama aynı kuralları uygular. İkisi de aynı sayıda bileşim bulur (n_gap = %s).', ...
             n('n_gap'))}, strongest];
    next = {['stage1 ve stage2 (Birinci kademe, İkinci kademe): kalan her bileşim boyutlandırılır. Geçerli ' ...
             'tasarımlar arasından biri select (Tasarım seçimi) adımında seçilir. Onun diş sayıları bu iki ' ...
             'adımın girdisidir.']};
    assumptions = [{
        sprintf(['Arama aralıkları uygulamanın varsayımıdır. Uygulama z_1 için %s, u_1 için %s–%s aralığını ' ...
                 'tarar. Planet kademesinde z_s için %s, z_p için %s aralığı taranır. Denenen planet sayıları ' ...
                 '%s olur.'], rangeText(V, 'z_1', lang), n('u_1,min'), n('u_1,max'), rangeText(V, 'z_s', lang), ...
         rangeText(V, 'z_p', lang), listText(V, 'N', lang))}, under, planet.assumptions];
else
    purpose = ['This step finds the tooth counts that can give the wanted gear ratio. The tooth counts of the ' ...
               'two stages are chosen together. Those of the first stage are z_1 and z_2. In the planetary ' ...
               'stage the sun has z_s teeth and the planet z_p. The planet count is N. Each combination passes ' ...
               'four rules in turn. Its ratio must be close to the target, and the first stage must have ' ...
               'hunting tooth counts. The planets must be equally spaced and must not touch each other. Each ' ...
               'combination left is sized in the next steps.'];
    method = {
        item(['The app tries every tooth count of the pinion (z_1) in the search range. For each one it takes ' ...
              'the tooth counts of the gear (z_2) that give a suitable ratio. The ratio of the first stage ' ...
              '(u_1) is the tooth count of the gear divided by that of the pinion. It must lie between u_1,min ' ...
              'and u_1,max.'], ...
             '⌈u_1,min·z_1⌉ ≤ z_2 ≤ ⌊u_1,max·z_1⌋,  u_1 = z_2/z_1')
        item(['The planetary stage is coaxial: the sun, the carrier and the ring share one axis. The tooth ' ...
              'count of the ring (z_r) therefore follows from those of the sun and the planet. The ring stands ' ...
              'still, and the carrier is the output. The overall ratio (i) is the product of the ratios of the ' ...
              'two stages.'], ...
             'z_r = z_s + 2·z_p,  i = (z_2/z_1)·(1 + z_r/z_s)')
        item(['The ratio may differ very little from the target (i_target). The relative deviation allowed is ' ...
              'i_tol '], ...
             '|i/i_target − 1| ≤ i_tol')
        item(['The first stage must have hunting tooth counts. These counts share no divisor but 1. Each tooth ' ...
              'then meets every tooth of the other gear in turn, and the wear spreads over all the teeth. In ' ...
              'the formula gcd is the greatest common divisor.'], ...
             'gcd(z_1, z_2) = 1')}';
    method = [method, planet.method];
    meaning = [gbd.trace.guideChecks(checks(1), lang, {'n_gap'}, 'Units', V), {
        sprintf(['This step and the search apply the same rules. Both find the same number of combinations ' ...
                 '(n_gap = %s).'], n('n_gap'))}, strongest];
    next = {['stage1 and stage2 (First stage, Second stage): each combination left is sized. One of the valid ' ...
             'designs is selected in the step select (Design selection). Its tooth counts are the inputs of ' ...
             'these two steps.']};
    assumptions = [{
        sprintf(['The search ranges are assumptions of the app. The app searches %s for z_1 and %s–%s ' ...
                 'for u_1. In the planetary stage it searches %s for z_s and %s for z_p. The planet counts ' ...
                 'tried are %s.'], rangeText(V, 'z_1', lang), n('u_1,min'), n('u_1,max'), ...
         rangeText(V, 'z_s', lang), rangeText(V, 'z_p', lang), listText(V, 'N', lang))}, under, ...
        planet.assumptions];
end
g = gbd.trace.guide(purpose, method, design, meaning, next, assumptions);
end

function s = rangeText(V, name, lang)
% The two ends of a search range row as 'lo–hi'.
x = V(name).x;
s = sprintf('%s–%s', gbd.ui.fmt(x(1), lang), gbd.ui.fmt(x(end), lang));
end

function s = listText(V, name, lang)
% The values of a row as a list.
x = V(name).x;
s = strjoin(arrayfun(@(k) gbd.ui.fmt(k, lang), x, 'UniformOutput', false), ', ');
end
