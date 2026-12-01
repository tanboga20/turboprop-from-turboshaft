function e = bearings(id, txt, planets, tail, shafts, prop, in)
%BEARINGS Trace entry of the bearings: planet bearing life, main bearing loads and DN.
%   e = gbd.arch.entries.bearings(id, txt, planets, tail, shafts, prop, in)
%
%   id is the id of the entry and txt the texts the architecture gives: a struct with
%   title_tr, title_en, formula_tex, reference_tr, reference_en, note_tr and note_en.
%   planets is a struct array, one element per planetary stage (1x0 for none), with
%     t       its tooth-count set (the planet count t.N is read)
%     s       the sized stage (the legacy planet_stage output, with its bearing s.brg)
%     stage   its index in the names of its quantities, e.g. '2' (b_2, F_t2)
%     id      the id of its trace entry, e.g. 'stage2', which the sources cite
%     tag     '' for the only planetary stage; else a text added after a comma to the
%             names of its rows and checks, which keeps two stages apart
%   tail holds the input rows the architecture words (nx4 cell: name, value, unit,
%   source: shaft speeds, gear forces, shaft diameters), shafts its shafts with two
%   rollers and a QJ, an nx2 cell of a name and the gbd.arch.layout.gearShaft output of
%   each ({'in', x; 'mid', y}; 0x2 for none), prop the propeller shaft
%   (gbd.arch.layout.propShaft or a shaft with its fields) and in the legacy-form inputs.
%   Inputs: the life, static safety, DN and overspeed criteria, K_tr, the mission and
%   the thrust spectrum; with a planetary stage the roller ratios of the planet bearing
%   and, for each stage, its geometry and loads from its entry; then tail. Outputs: for
%   each planetary stage the planet bearing (geometry, ratings, loads, lives, s_0, DN);
%   the larger roller reaction of each shaft and the four reactions of the propeller
%   shaft; for each main bearing ('<shaft>,roller', '<shaft>,QJ', 'prop,QJ',
%   'prop,outer', 'prop,inner') the life exponent, load steps, equivalent load and
%   required ratings of legacy bearing_req; DN of each shaft. Checks: L_10,mis >= L10_req
%   and s_0 >= s0_min of each planet bearing, DN <= DN_max of each shaft.
%   The guide (gbd.trace.guide) reads the step from these rows: the geometry, ratings,
%   loads, lives over the mission, static safety and DN of each planet bearing and the
%   equivalent loads, required ratings and DN of the main bearings, each with its
%   numbers; the margins and what moves the one that governs; the step the pin feeds
%   (mass); and the fixed assumptions of the bearing models. txt.guide adds the
%   architecture's own items.

inputs = {
    'L_10,req',        in.L10_req,                    'h',       'parametre: L10_req_h'
    's_0,min',         in.s0_min,                     '–',       'varsayım: rgb_inputs.s0_min (STR-02)'
    'DN_max',          in.DN_max,                     'mm·rpm',  'varsayım: rgb_inputs.DN_max'
    'k_os',            in.overspeed,                  '–',       'varsayım: rgb_inputs.overspeed (SYS-04)'
    'K_tr',            in.K_over,                     '–',       'parametre: K_transient (statik yük)'
    't_j',             in.mission(:, 1).',            '–',       'varsayım: rgb_inputs.mission (zaman payları; A-05)'
    'τ_j',             in.mission(:, 2).',            '–',       'varsayım: rgb_inputs.mission (tork payları; A-05)'
    '(t, F_thrust)_j', in.thrust_spectrum,            '–, N',    'parametre: thrust_N; varsayım: rgb_inputs.thrust_spectrum (zaman payı, itki)'
    };
if ~isempty(planets)
    inputs = [inputs; {
        'D_w/D_or',    in.brg_Dw_ratio,               '–',       'varsayım: rgb_inputs.brg_Dw_ratio'
        'p_w/D_w',     in.brg_pitch,                  '–',       'varsayım: rgb_inputs.brg_pitch'
        }];
end
rows = cell(0, 3);
checks = gbd.trace.noChecks();
for p = reshape(planets, 1, [])
    s = p.s;  b = s.brg;  st = p.stage;  src = ['iz: ' p.id];
    tag = '';
    if ~isempty(p.tag)
        tag = [',' p.tag];
    end
    inputs = [inputs; {    %#ok<AGROW>
        ['L_w/b_' st],      in.brg_Lw_ratio,               '–',    'varsayım: rgb_inputs.brg_Lw_ratio'
        ['h_rim' tag],      in.rim * s.m,                  'mm',   ['varsayım: rgb_inputs.rim × m; ' src]
        ['d_s' tag],        s.ds,                          'mm',   src
        ['d_p' tag],        s.dp,                          'mm',   src
        ['m' tag],          s.m,                           'mm',   src
        ['b_' st],          s.b,                           'mm',   src
        ['F_t' st],         s.Ft_mesh,                     'N',    src
        ['K_γ' tag],        in.Kgam(in.N_list == p.t.N),   '–',    src
        ['m_planet' tag],   s.m_planet,                    'kg',   [src ' (planet_stage: planet ve makaraları)']
        ['n_c' tag],        s.n_c,                         'rpm',  src
        ['n_p,rel' tag],    s.n_p_rel,                     'rpm',  src
        }];
    rows = [rows; {    %#ok<AGROW>
        ['D_or' tag],       b.D_or,          'mm'
        ['D_w' tag],        b.D_w,           'mm'
        ['D_pw' tag],       b.D_pw,          'mm'
        ['Z_w' tag],        b.Z,             '–'
        ['L_w' tag],        b.L_w,           'mm'
        ['d_pin' tag],      b.d_pin,         'mm'
        ['C' tag],          b.C,             'N'
        ['C_0' tag],        b.C0,            'N'
        ['F_gear' tag],     b.F_gear,        'N'
        ['F_c' tag],        b.F_c,           'N'
        ['P_100' tag],      b.P100,          'N'
        ['L_10,100' tag],   b.L10_100,       'h'
        ['L_10,mis' tag],   b.L10_mission,   'h'
        ['s_0' tag],        b.s0,            '–'
        ['DN_planet' tag],  b.DN,            'mm·rpm'
        }];
    checks = [checks
              gbd.trace.check(['L_10,mis' tag], b.L10_mission, '>=', in.L10_req)
              gbd.trace.check(['s_0' tag],      b.s0,          '>=', in.s0_min)]; %#ok<AGROW>
end
inputs = [inputs; tail];

main = cell(0, 2);
DN = cell(0, 2);                            % the bearings of one shaft share d and n
for j = 1:size(shafts, 1)
    [name, x] = shafts{j, :};
    rows(end + 1, :) = {['R_' name], x.R, 'N'}; %#ok<AGROW>
    main = [main; {[name ',roller'], x.roller; [name ',QJ'], x.QJ}]; %#ok<AGROW>
    DN(end + 1, :) = {name, x.roller.DN}; %#ok<AGROW>
end
rows = [rows; {
    'R_prop,outer,lim',  prop.R_out_lim,  'N'
    'R_prop,inner,lim',  prop.R_in_lim,   'N'
    'R_prop,outer,1g',   prop.R_out_1,    'N'
    'R_prop,inner,1g',   prop.R_in_1,     'N'
    }];
main = [main; {'prop,QJ', prop.QJ; 'prop,outer', prop.roller_out; 'prop,inner', prop.roller_in}];
DN(end + 1, :) = {'prop', prop.QJ.DN};
for j = 1:size(main, 1)
    [k, br] = main{j, :};
    rows = [rows; {    %#ok<AGROW>
        ['p,' k],        br.p,       '–'
        ['P_j,' k],      br.P.',     'N'
        ['P_eq,' k],     br.P_eq,    'N'
        ['C_req,' k],    br.C_req,   'N'
        ['C_0,req,' k],  br.C0_req,  'N'
        }];
end
for j = 1:size(DN, 1)
    rows(end + 1, :) = {['DN_' DN{j, 1}], DN{j, 2}, 'mm·rpm'}; %#ok<AGROW>
    checks = [checks; gbd.trace.check(['DN_' DN{j, 1}], DN{j, 2}, '<=', in.DN_max)]; %#ok<AGROW>
end
V = gbd.trace.guideValues(inputs, rows);
aliases(V, planets, main);
G = cell(1, 2);
for k = 1:2
    lang = {'tr', 'en'};
    lang = lang{k};
    base = struct('purpose', purpose(lang), 'method', {method(lang)}, ...
        'design', {design(V, planets, main, DN, in)}, 'meaning', {meaning(V, checks, planets, in, lang)}, ...
        'next', {next(lang)}, 'assumptions', {assumptions(V, planets, lang)});
    G{k} = guideOf(V, txt, base, lang);
end
e = assemble(id, txt, inputs, rows, checks, G{:});
end

% ---------------------------------------------------------------- the guide

function aliases(V, planets, main)
% The symbols of the relations that stand for an input ratio or an element of a row:
% c_w, c_p, c_L (the roller ratios), t_j and τ_j (the mission steps), t_Fj (the time
% shares of the thrust spectrum), P_j,b (the load steps of main bearing b) and p_b (its
% life exponent).
put = @(name, x) V.isKey(name) || isempty(x) || assign(V, name, x);
put('c_w', valueOf(V, 'D_w/D_or'));
put('c_p', valueOf(V, 'p_w/D_w'));
for p = reshape(planets, 1, [])
    put('c_L', valueOf(V, ['L_w/b_' p.stage]));
end
t = valueOf(V, 't_j');
tau = valueOf(V, 'τ_j');
for j = 1:numel(t)
    put(sprintf('t_%d', j), t(j));
    put(sprintf('τ_%d', j), tau(j));
end
th = valueOf(V, '(t, F_thrust)_j');
for j = 1:size(th, 1)
    put(sprintf('t_F%d', j), th(j, 1));
end
for j = 1:size(main, 1)
    k = main{j, 1};
    P = valueOf(V, ['P_j,' k]);
    for i = 1:numel(P)
        put(sprintf('P_%d,%s', i, k), P(i));
    end
    put(['p_' k], valueOf(V, ['p,' k]));
end
end

function ok = assign(V, name, x)
% V(name) holds the value x, unitless.
V(name) = struct('x', x, 'u', '–');
ok = true;
end

function x = valueOf(V, name)
% The value of row name; [] when V has no such row.
x = [];
if isKey(V, name)
    x = V(name).x;
end
end

function c = purpose(lang)
c = byLang(lang, ['Bu adım rulmanları denetler. Planet rulmanı planetin deliğinde, taşıyıcının piminin ' ...
    'üstünde dönen silindirik makaralı rulmandır; kutunun en zor rulmanıdır, çünkü yeri planetin ' ...
    'içiyle sınırlıdır. Adım onun yük sayılarını, görev profili boyunca ömrünü, statik emniyetini ve ' ...
    'DN değerini bulur. Milleri gövdeye bağlayan ana rulmanlar için görev profilinden gereken yük ' ...
    'sayılarını ve DN değerlerini verir: bir katalog rulmanı bunları karşılamalıdır.'], ...
    ['This step checks the bearings. The planet bearing is a cylindrical roller bearing turning on the ' ...
    'carrier pin inside the planet bore; it is the hardest bearing of the gearbox, as the inside of the ' ...
    'planet bounds its size. The step finds its load ratings, its life over the mission profile, its ' ...
    'static safety and its DN value. For the main bearings, which hold the shafts in the housing, it ' ...
    'gives the load ratings the mission requires and the DN values: a catalogue bearing must meet them.']);
end

function c = method(lang)
if strcmp(lang, 'tr')
    c = {
        ['Planet rulmanının geometrisi: dış bileziği planetin deliğidir, iç bileziği pim. Delik çapı ' ...
         'planetin dip dairesinden jant (h_rim) çıkınca bulunur; makara çapı, adımı ve boyu oranlarla ' ...
         'seçilir (c_w = D_w/D_or, c_p = makara adımı/D_w, c_L = L_w/b):' newline ...
         'D_or = d_p − 2,5·m − 2·h_rim,  D_w = c_w·D_or,  D_pw = D_or − D_w,  Z_w = ⌊π·D_pw/(c_p·D_w)⌋,  ' ...
         'L_w = c_L·b,  d_pin = D_pw − D_w']
        ['Yük sayıları: silindirik makaralı rulmanın temel dinamik yük sayısı (b_m = 1,1, f_c = 88) ve ' ...
         'temel statik yük sayısı (ISO 281:2007, temel dinamik yük sayısı; ISO 76:2006, temel statik ' ...
         'yük sayısı):' newline ...
         'C = 1,1·88·L_w^(7/9)·Z_w^(3/4)·D_w^(29/27),  C_0 = 44·(1 − D_w/D_pw)·Z_w·L_w·D_w']
        ['Yükler: pimde iki kavramanın teğetsel kuvvetleri, en yüklü planette K_γ ile, toplanır; planet ' ...
         've makaralarının merkezkaç kuvveti onlara diktir (r_c planet merkezlerinin yarıçapı, ω_c ' ...
         'taşıyıcının açısal hızı):' newline ...
         'F_gear = 2·K_γ·F_t,  F_c = m_planet·r_c·ω_c²/1000,  P_100 = √(F_gear² + F_c²)']
        ['Ömür: ISO 281 anma ömrü (makaralıda üs 10/3), planetin taşıyıcıya göre devriyle. Görev ' ...
         'profilinin (A-05) her adımında tork payı τ_j ve zaman payı t_j''dir; hasarlar Palmgren-Miner ' ...
         'kuralıyla toplanır:' newline ...
         'L_10,100 = (C/P_100)^(10/3)·10⁶/(60·n_p,rel),  P_j = √((τ_j·F_gear)² + F_c²),  ' ...
         'L_10,mis = 1/Σ(t_j/L_j) ≥ L_10,req']
        ['Statik emniyet ve DN: kısa süreli tork (K_tr) ve %110 aşırı hız (k_os; merkezkaç kuvveti ' ...
         'onun karesiyle büyür) altında; DN pim çapı ile göreli devrin aşırı hızdaki çarpımıdır (STR-02, ' ...
         'SYS-04):' newline ...
         's_0 = C_0/√((K_tr·F_gear)² + (k_os²·F_c)²) ≥ s_0,min,  DN_planet = d_pin·n_p,rel·k_os']
        ['Ana rulmanlar: bir milde iki silindirik makaralı rulman ve eksenel yükü taşıyan, radyal yönde ' ...
         'serbest bir dört noktalı bilyalı rulman (QJ) vardır. Eşdeğer yük, yük adımlarının (P_j,b, ' ...
         'zaman payı t_j,b) ömür üssüyle ortalamasıdır (makaralıda 10/3, QJ''de 3); gereken dinamik yük ' ...
         'sayısı istenen ömürden, statik yük sayısı sınır yükten (P_0,b) gelir (ISO 281:2007):' newline ...
         'P_eq,b = (Σ t_j,b·P_j,b^(p_b))^(1/p_b),  C_req,b = P_eq,b·(60·n_x·L_10,req/10⁶)^(1/p_b),  ' ...
         'C_0,req,b = s_0,min·P_0,b']
        ['Yük adımları: dişli millerinde makaralının tepkisi R ve QJ''nin eksenel yükü (1,07·F_a) görev ' ...
         'profilinin tork paylarıyla ölçeklenir; pervane makaralılarının yükü 1 g tepkisidir (tek adım), ' ...
         'pervane QJ''si itki spektrumunu taşır (1,07·F_thrust,j). DN delik çapı ile devrin aşırı ' ...
         'hızdaki çarpımıdır:' newline ...
         'DN_x = d_o,x·n_x·k_os ≤ DN_max']};
else
    c = {
        ['Geometry of the planet bearing: its outer race is the planet bore, its inner race the pin. The ' ...
         'bore is the planet root circle less the rim (h_rim); the roller diameter, pitch and length ' ...
         'follow from ratios (c_w = D_w/D_or, c_p = roller pitch/D_w, c_L = L_w/b):' newline ...
         'D_or = d_p − 2.5·m − 2·h_rim,  D_w = c_w·D_or,  D_pw = D_or − D_w,  Z_w = ⌊π·D_pw/(c_p·D_w)⌋,  ' ...
         'L_w = c_L·b,  d_pin = D_pw − D_w']
        ['Load ratings: the basic dynamic load rating of a cylindrical roller bearing (b_m = 1.1, ' ...
         'f_c = 88) and its basic static load rating (ISO 281:2007, basic dynamic load rating; ISO ' ...
         '76:2006, basic static load rating):' newline ...
         'C = 1.1·88·L_w^(7/9)·Z_w^(3/4)·D_w^(29/27),  C_0 = 44·(1 − D_w/D_pw)·Z_w·L_w·D_w']
        ['Loads: the tangential forces of the two meshes add on the pin, with K_γ on the most heavily ' ...
         'loaded planet; the centrifugal force of the planet and its rollers is perpendicular to them ' ...
         '(r_c the radius of the planet centres, ω_c the angular speed of the carrier):' newline ...
         'F_gear = 2·K_γ·F_t,  F_c = m_planet·r_c·ω_c²/1000,  P_100 = √(F_gear² + F_c²)']
        ['Life: the ISO 281 rating life (exponent 10/3 for rollers) at the planet speed relative to the ' ...
         'carrier. Each step of the mission profile (A-05) has the torque share τ_j and the time share ' ...
         't_j; the damage adds by the Palmgren-Miner rule:' newline ...
         'L_10,100 = (C/P_100)^(10/3)·10⁶/(60·n_p,rel),  P_j = √((τ_j·F_gear)² + F_c²),  ' ...
         'L_10,mis = 1/Σ(t_j/L_j) ≥ L_10,req']
        ['Static safety and DN: under the short-time torque (K_tr) and the 110 % overspeed (k_os; the ' ...
         'centrifugal force grows with its square); DN is the pin diameter times the relative speed at ' ...
         'overspeed (STR-02, SYS-04):' newline ...
         's_0 = C_0/√((K_tr·F_gear)² + (k_os²·F_c)²) ≥ s_0,min,  DN_planet = d_pin·n_p,rel·k_os']
        ['Main bearings: a shaft has two cylindrical roller bearings and a four-point contact ball ' ...
         'bearing (QJ), radially free, for the axial load. The equivalent load is the mean of the load ' ...
         'steps (P_j,b, time share t_j,b) with the life exponent (10/3 for rollers, 3 for a QJ); the ' ...
         'dynamic rating required follows from the life asked for, the static one from the limit load ' ...
         '(P_0,b) (ISO 281:2007):' newline ...
         'P_eq,b = (Σ t_j,b·P_j,b^(p_b))^(1/p_b),  C_req,b = P_eq,b·(60·n_x·L_10,req/10⁶)^(1/p_b),  ' ...
         'C_0,req,b = s_0,min·P_0,b']
        ['Load steps: on the gear shafts the roller reaction R and the axial load of the QJ (1.07·F_a) ' ...
         'scale with the torque shares of the mission; the propeller rollers carry their 1 g reaction ' ...
         '(one step) and the propeller QJ the thrust spectrum (1.07·F_thrust,j). DN is the bore times ' ...
         'the speed at overspeed:' newline ...
         'DN_x = d_o,x·n_x·k_os ≤ DN_max']};
end
c = reshape(c, 1, []);
end

function d = design(V, planets, main, DN, in)
% The relations of each planet bearing and of the main bearings with their numbers.
d = cell(1, 0);
J = size(in.mission, 1);
for p = reshape(planets, 1, [])
    t = '';
    if ~isempty(p.tag)
        t = [',' p.tag];
    end
    st = p.stage;
    w = @(name) [name t];
    life = {};
    total = '';
    for j = 1:J
        P = sprintf('P_%d%s', j, t);
        Lj = sprintf('L_%d%s', j, t);
        tau = sprintf('τ_%d', j);
        life = [life, { %#ok<AGROW>
            {P, ['√((' tau '·' w('F_gear') ')² + ' w('F_c') '²)'], ...
             @(v) hypot(v(tau) * v(w('F_gear')), v(w('F_c'))), 'N'}, ...
            {Lj, ['(' w('C') '/' P ')^(10/3)·10⁶/(60·' w('n_p,rel') ')'], ...
             @(v) (v(w('C')) / v(P))^(10/3) * 1e6 / (60 * v(w('n_p,rel'))), 'h'}}];
        total = [total sprintf(' + t_%d/%s', j, Lj)]; %#ok<AGROW>
    end
    mission = {w('L_10,mis'), ['1/(' total(4:end) ')'], @(v) 1 / missionDamage(v, J, t)};
    d{end + 1} = {'Planet rulmanı: geometri ve yük sayıları.', 'Planet bearing: geometry and load ratings.', ...
        {w('D_or'), [w('d_p') ' − 2.5·' w('m') ' − 2·' w('h_rim')], @(v) v(w('d_p')) - 2.5 * v(w('m')) - 2 * v(w('h_rim'))}, ...
        {w('D_w'), ['c_w·' w('D_or')], @(v) v('c_w') * v(w('D_or'))}, ...
        {w('D_pw'), [w('D_or') ' − ' w('D_w')], @(v) v(w('D_or')) - v(w('D_w'))}, ...
        {w('Z_w'), ['⌊π·' w('D_pw') '/(c_p·' w('D_w') ')⌋'], @(v) floor(pi * v(w('D_pw')) / (v('c_p') * v(w('D_w'))))}, ...
        {w('L_w'), ['c_L·b_' st], @(v) v('c_L') * v(['b_' st])}, ...
        {w('d_pin'), [w('D_pw') ' − ' w('D_w')], @(v) v(w('D_pw')) - v(w('D_w'))}, ...
        {w('C'), ['1.1·88·' w('L_w') '^(7/9)·' w('Z_w') '^(3/4)·' w('D_w') '^(29/27)'], ...
         @(v) 1.1 * 88 * v(w('L_w'))^(7/9) * v(w('Z_w'))^(3/4) * v(w('D_w'))^(29/27)}, ...
        {w('C_0'), ['44·(1 − ' w('D_w') '/' w('D_pw') ')·' w('Z_w') '·' w('L_w') '·' w('D_w')], ...
         @(v) 44 * (1 - v(w('D_w')) / v(w('D_pw'))) * v(w('Z_w')) * v(w('L_w')) * v(w('D_w'))}}; %#ok<AGROW>
    d{end + 1} = [{'Planet rulmanı: yükler, ömür, statik emniyet ve DN.', ...
        'Planet bearing: loads, life, static safety and DN.', ...
        {w('F_gear'), ['2·' w('K_γ') '·F_t' st], @(v) 2 * v(w('K_γ')) * v(['F_t' st])}, ...
        {w('r_c'), ['(' w('d_s') ' + ' w('d_p') ')/2'], @(v) (v(w('d_s')) + v(w('d_p'))) / 2, 'mm'}, ...
        {w('ω_c'), ['2·π·' w('n_c') '/60'], @(v) 2 * pi * v(w('n_c')) / 60, 'rad/s'}, ...
        {w('F_c'), [w('m_planet') '·' w('r_c') '·' w('ω_c') '²/1000'], ...
         @(v) v(w('m_planet')) * v(w('r_c')) / 1000 * v(w('ω_c'))^2}, ...
        {w('P_100'), ['√(' w('F_gear') '² + ' w('F_c') '²)'], @(v) hypot(v(w('F_gear')), v(w('F_c')))}, ...
        {w('L_10,100'), ['(' w('C') '/' w('P_100') ')^(10/3)·10⁶/(60·' w('n_p,rel') ')'], ...
         @(v) (v(w('C')) / v(w('P_100')))^(10/3) * 1e6 / (60 * v(w('n_p,rel')))}}, life, {mission, ...
        {w('s_0'), [w('C_0') '/√((K_tr·' w('F_gear') ')² + (k_os²·' w('F_c') ')²)'], ...
         @(v) v(w('C_0')) / hypot(v(w('F_gear')) * v('K_tr'), v(w('F_c')) * v('k_os')^2)}, ...
        {w('DN_planet'), [w('d_pin') '·' w('n_p,rel') '·k_os'], @(v) v(w('d_pin')) * v(w('n_p,rel')) * v('k_os')}}]; %#ok<AGROW>
end
reqs = {'Ana rulmanlar: eşdeğer yük ve gereken yük sayıları.', ...
    'Main bearings: equivalent load and required ratings.'};
for j = 1:size(main, 1)
    k = main{j, 1};
    x = strtok(k, ',');
    P = valueOf(V, ['P_j,' k]);
    if isempty(P)
        continue
    end
    shares = timeShares(k, numel(P));
    p = ['p_' k];
    if numel(P) == 1
        eq = {['P_eq,' k], sprintf('P_1,%s', k), @(v) v(sprintf('P_1,%s', k))};
    else
        terms = arrayfun(@(i) sprintf('%s·P_%d,%s^(%s)', shares{i}, i, k, p), 1:numel(P), 'UniformOutput', false);
        eq = {['P_eq,' k], ['(' strjoin(terms, ' + ') ')^(1/' p ')'], @(v) equivalent(v, k, shares, p)};
    end
    reqs{end + 1} = eq; %#ok<AGROW>
    reqs{end + 1} = {['C_req,' k], ['P_eq,' k '·(60·n_' x '·L_10,req/10⁶)^(1/' p ')'], ...
        @(v) v(['P_eq,' k]) * (60 * v(['n_' x]) * v('L_10,req') / 1e6)^(1 / v(p))}; %#ok<AGROW>
    switch k
        case {'prop,outer', 'prop,inner'}
            R = ['R_prop,' k(6:end) ',lim'];
            reqs{end + 1} = {['C_0,req,' k], ['s_0,min·' R], @(v) v('s_0,min') * v(R)}; %#ok<AGROW>
        case [x ',roller']
            reqs{end + 1} = {['C_0,req,' k], ['s_0,min·K_tr·R_' x], @(v) v('s_0,min') * v('K_tr') * v(['R_' x])}; %#ok<AGROW>
    end
end
d{end + 1} = reqs;
dn = {'DN değerleri.', 'DN values.'};
for j = 1:size(DN, 1)
    x = DN{j, 1};
    dn{end + 1} = {['DN_' x], ['d_o,' x '·n_' x '·k_os'], @(v) v(['d_o,' x]) * v(['n_' x]) * v('k_os')}; %#ok<AGROW>
end
d{end + 1} = dn;
end

function s = timeShares(k, n)
% The symbols of the time shares of the load steps of main bearing k: the mission steps
% t_j on a gear shaft, the steps of the thrust spectrum t_Fj on the propeller QJ.
if strcmp(k, 'prop,QJ')
    s = arrayfun(@(i) sprintf('t_F%d', i), 1:n, 'UniformOutput', false);
else
    s = arrayfun(@(i) sprintf('t_%d', i), 1:n, 'UniformOutput', false);
end
end

function x = equivalent(v, k, shares, p)
% The equivalent load of main bearing k from its load steps (legacy bearing_req).
q = v(p);
x = 0;
for i = 1:numel(shares)
    x = x + v(shares{i}) * v(sprintf('P_%d,%s', i, k))^q;
end
x = x^(1 / q);
end

function x = missionDamage(v, J, t)
% The damage of one hour of the mission: the sum of t_j/L_j over its steps.
x = 0;
for j = 1:J
    x = x + v(sprintf('t_%d', j)) / v(sprintf('L_%d%s', j, t));
end
end

function c = meaning(V, checks, planets, in, lang)
n = @(x) gbd.ui.fmt(x, lang);
[c, k, margin] = gbd.trace.guideChecks(checks, lang);
if k > 0
    q = checks(k).quantity;
    pct = gbd.ui.fmt(100 * margin, lang, 'Significant', 2);
    if startsWith(q, 'L_10')
        how = byLang(lang, ['planet rulmanının ömrü. Ömür (C/P)^(10/3) ile değişir: C makara boyu ve çapıyla, ' ...
            'yani planetin çapı (modül, z_p) ve diş genişliğiyle büyür; daha çok planet pim yükünü düşürür.'], ...
            ['the life of the planet bearing. The life goes with (C/P)^(10/3): C grows with the roller ' ...
            'length and diameter, that is with the planet diameter (module, z_p) and the face width; more ' ...
            'planets lower the pin load.']);
    elseif startsWith(q, 's_0')
        how = byLang(lang, 'planet rulmanının statik emniyeti; C_0 makaraların boyu, sayısı ve çapıyla büyür.', ...
            'the static safety of the planet bearing; C_0 grows with the length, number and diameter of the rollers.');
    else
        how = byLang(lang, ['bir milin DN değeri. DN mil çapı ile devrin çarpımıdır: hızlı milde daha ince ' ...
            'bir mil ya da daha düşük bir devir onu düşürür.'], ['the DN value of a shaft. DN is the shaft ' ...
            'diameter times its speed: a thinner shaft or a lower speed lowers it on a fast shaft.']);
    end
    c{end + 1} = sprintf(byLang(lang, 'Belirleyici kontrol %s (pay %%%s): %s', ...
        'The check that governs is %s (margin %s %%): %s'), q, pct, how);
end
for p = reshape(planets, 1, [])
    t = '';
    if ~isempty(p.tag)
        t = [',' p.tag];
    end
    if ~all(isKey(V, {['L_10,100' t], ['L_10,mis' t]}))
        continue
    end
    L100 = V(['L_10,100' t]).x;
    if L100 < in.L10_req
        c{end + 1} = sprintf(byLang(lang, ['Tam torkta L_10,100%s = %s h, L_10,req = %s h değerinin altındadır: ' ...
            'planet rulmanı ancak görev profili (A-05) sayesinde geçer; profil değişirse sonuç da değişir.'], ...
            ['At full torque L_10,100%s = %s h is below L_10,req = %s h: the planet bearing passes only ' ...
            'thanks to the mission profile (A-05); another profile changes the result.']), t, n(L100), ...
            n(in.L10_req)); %#ok<AGROW>
    end
end
c{end + 1} = byLang(lang, ['Ana rulmanların C_req ve C_0,req değerleri bir gerekliliktir, bir seçim değil: o ' ...
    'delikte bir katalog rulmanının C ≥ C_req ve C_0 ≥ C_0,req sağlaması gerekir; bu adım bunu denetlemez.'], ...
    ['The C_req and C_0,req of the main bearings are a requirement, not a choice: a catalogue bearing of ' ...
    'that bore must have C ≥ C_req and C_0 ≥ C_0,req; this step does not check it.']);
end

function c = next(lang)
c = {byLang(lang, ['mass (Kütle dökümü): d_pin taşıyıcı pimlerinin kütlesine girer; ana rulmanların ' ...
    'kütlesi mil çaplarından gelir. Planet rulmanının ölçütleri planet kademesinin modül seçimine zaten ' ...
    'girmiştir.'], ['mass (Mass breakdown): d_pin enters the mass of the carrier pins; the masses of the ' ...
    'main bearings follow from the shaft diameters. The criteria of the planet bearing have already ' ...
    'entered the module choice of the planetary stage.'])};
end

function c = assumptions(V, planets, lang)
n = @(x) gbd.ui.fmt(x, lang);
c = cell(1, 0);
if ~isempty(planets)
    t = '';
    if ~isempty(planets(1).tag)
        t = [',' planets(1).tag];
    end
    ratio = '';
    if all(isKey(V, {['L_w' t], ['D_w' t]}))
        ratio = sprintf(byLang(lang, ' (bu rulmanda L_w/D_w = %s)', ' (L_w/D_w = %s in this bearing)'), ...
            gbd.ui.fmt(V(['L_w' t]).x / V(['D_w' t]).x, lang, 'Significant', 2));
    end
    c = {
        byLang(lang, ['Planet rulmanının ömrü ISO 281 temel anma ömrüdür ve ideal bir yük dağılımı varsayar: ' ...
            'işletme boşluğu yoktur, makaralar eğilmez.'], ['The life of the planet bearing is the basic ' ...
            'rating life of ISO 281 and assumes an ideal load distribution: no operating clearance and no ' ...
            'tilt of the rollers.'])
        sprintf(byLang(lang, ['f_c = 88, uzun makaralar için ISO 281 Tablo 7''nin üst değerine yakındır%s; ' ...
            'ISO 281, boyu 2,5·D_w''yi aşan makarada daha düşük bir f_c ister.'], ['f_c = 88 is near the top ' ...
            'of ISO 281 Table 7 for long rollers%s; ISO 281 asks for a lower f_c for rollers longer than ' ...
            '2.5·D_w.']), ratio)
        byLang(lang, ['Pim ve planet deliği yuvarlanma yoludur: rulman bileziğine eşdeğer sertlik ve yüzey ' ...
            '(en az 58 HRC, taşlanmış) varsayılır.'], ['The pin and the planet bore are the raceways: a ' ...
            'hardness and finish equal to a bearing ring (at least 58 HRC, ground) are assumed.'])
        byLang(lang, ['L_10 tek bir rulmanın ömrüdür; bütün planet rulmanlarının birlikte (setin) ömrü daha ' ...
            'kısadır.'], ['L_10 is the life of one bearing; the life of all planet bearings together (the ' ...
            'set) is shorter.'])
        byLang(lang, ['Düzeltilmiş ömür katsayısı a_ISO = 1 alınır: bu ancak yağ sıcaklığı en çok yaklaşık ' ...
            '100 °C iken anlamlıdır.'], ['The life modification factor is a_ISO = 1: this is meaningful only ' ...
            'with an oil temperature of up to about 100 °C.'])};
    c = reshape(c, 1, []);
end
c = [c, {
    byLang(lang, ['Görev profili (A-05) tasarım torku T_design''ı çarpar ve her motora aynen uygulanır.'], ...
        ['The mission profile (A-05) multiplies the design torque T_design and is applied to every engine as ' ...
        'it is.'])
    byLang(lang, ['Ana rulmanlar yalnız gereken yük sayılarıyla verilir: rulman seçilmez, o delikte böyle ' ...
        'bir rulmanın bulunduğu denetlenmez.'], ['The main bearings are given by their required ratings only: ' ...
        'no bearing is chosen, and whether one of that bore exists is not checked.'])
    sprintf(byLang(lang, ['DN_max = %s mm·rpm havacılık rulmanları ve jet yağlama için bir sınırdır.'], ...
        ['DN_max = %s mm·rpm is a limit for aircraft bearings with jet lubrication.']), n(V('DN_max').x))}'];
end
