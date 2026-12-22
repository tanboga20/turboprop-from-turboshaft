function e = bearings(id, txt, planets, tail, shafts, prop, in)
%BEARINGS Trace entry of the bearings: planet bearings, main bearing loads and DN.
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
%   and, for each stage, its geometry and loads from its entry; then tail; then the
%   operands of the propeller shaft reactions (m_p, g, n_z, M_gyro, M_1P, a_p, L_p and
%   the limit thrust F_thrust). Outputs: for each planetary stage the planet bearing
%   (geometry, ratings, loads, lives, s_0, DN); the larger roller reaction of each shaft
%   and the four reactions of the propeller shaft; for each main bearing
%   ('<shaft>,roller', '<shaft>,QJ', 'prop,QJ', 'prop,outer', 'prop,inner') the life
%   exponent, load steps, equivalent load and required ratings of legacy bearing_req; DN
%   of each shaft. Checks: L_10,mis >= L10_req and s_0 >= s0_min of each planet bearing,
%   DN <= DN_max of each shaft.
%   The guide (gbd.trace.guide) reads the step from these rows and says only what they
%   hold: the planet bearing (geometry, ratings, loads, lives over the mission with the
%   life L_10,j of each step, static safety and DN) only for the planetary stages given;
%   the gear shaft bearings (their reaction R_x and axial force F_a,x) only for the
%   shafts given; the propeller shaft reactions at limit load and at 1 g with the 1P
%   moment, and the equivalent loads, required ratings with the static load P_0,b of
%   each bearing, and DN of the main bearings, each with its numbers; the margins with
%   their units, a life compared by its margin in load (gbd.trace.guideChecks), and what
%   moves the one that governs; the step the pin and the shaft diameters feed (mass);
%   and the fixed assumptions of the bearing models. A propeller shaft that carries a gear
%   (prop.gear, gbd.arch.layout.gearPropShaft) adds the output rows of the gear's share,
%   R_gear,1 and R_gear,2 (its reaction at each bearing in the two planes at the rated
%   torque) and F_a,gear (its axial force), before the propeller shaft reactions; its
%   reactions, the load steps of its rollers (each step of the mission, the gear's share
%   tau_j times) and of its QJ (1.07 (F_thrust,j + tau_j F_a,gear)) and the static load
%   of its QJ (F_thrust + K_tr F_a,gear) are then those of that block, each with its
%   relation (the propeller's reaction added to the resultant of the gear's two planes by
%   magnitude), and an assumption says that this worst-direction sum is an upper bound
%   independent of the plane; the
%   relations of the gear's rows in its own symbols are the architecture's
%   (txt.guide.design). txt.guide adds the architecture's own items.
%   With plain planet bearings (gbd.arch.stage.isPlain) their rows, checks and texts are
%   those of private/plainPlanetBearings, in place of the roller bearing's; txt then holds
%   the texts of gbd.arch.entries.plainBearingTexts. The rest is as with rollers.

inputs = {
    'L_10,req',        in.L10_req,                    'h',       'parametre: L10_req_h'
    's_0,min',         in.s0_min,                     '–',       'varsayım: rgb_inputs.s0_min (STR-02)'
    'DN_max',          in.DN_max,                     'mm·rpm',  'varsayım: rgb_inputs.DN_max'
    'k_os',            in.overspeed,                  '–',       'varsayım: rgb_inputs.overspeed (SYS-04)'
    'K_tr',            in.K_over,                     '–',       ['parametre: K_transient (' gbd.ui.str('srcnote_18', 'tr') ')']
    't_j',             in.mission(:, 1).',            '–',       ['varsayım: rgb_inputs.mission (' gbd.ui.str('srcnote_19', 'tr') ')']
    'τ_j',             in.mission(:, 2).',            '–',       ['varsayım: rgb_inputs.mission (' gbd.ui.str('srcnote_20', 'tr') ')']
    '(t, F_thrust)_j', in.thrust_spectrum,            '–, N',    ['parametre: thrust_N; varsayım: rgb_inputs.thrust_spectrum (' gbd.ui.str('srcnote_21', 'tr') ')']
    };
plain = [];                                 % what the entry says of plain planet bearings
rollers = planets;
if ~isempty(planets) && gbd.arch.stage.isPlain(in)
    plain = plainPlanetBearings(planets, in);
    rollers = planets([]);
end
if ~isempty(rollers)
    inputs = [inputs; {
        'D_w/D_or',    in.brg_Dw_ratio,               '–',       'varsayım: rgb_inputs.brg_Dw_ratio'
        'p_w/D_w',     in.brg_pitch,                  '–',       'varsayım: rgb_inputs.brg_pitch'
        }];
end
rows = cell(0, 3);
checks = gbd.trace.noChecks();
for p = reshape(rollers, 1, [])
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
        ['m_planet' tag],   s.m_planet,                    'kg',   [src ' (' gbd.ui.str('srcnote_22', 'tr') ')']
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
if ~isempty(plain)
    inputs = [inputs; plain.inputs];
    rows = plain.rows;
    checks = plain.checks;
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
gearProp = isfield(prop, 'gear');           % a propeller shaft that carries a gear
if gearProp
    rows = [rows; {
        'R_gear,1',      prop.gear.R1,    'N'
        'R_gear,2',      prop.gear.R2,    'N'
        'F_a,gear',      prop.gear.Fa,    'N'
        }];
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
inputs = [inputs; {                         % the operands of the propeller shaft reactions
    'm_p',       in.m_prop,          'kg',    'parametre: prop_mass_kg'
    'g',         in.g,               'm/s²',  'varsayım: rgb_inputs.g'
    'n_z',       in.nz_gyro,         '–',     'varsayım: rgb_inputs.nz_gyro (LD-05)'
    'M_gyro',    in.M_gyro,          'N·m',   'parametre: M_gyro_Nm'
    'M_1P',      in.M_1P,            'N·m',   ['varsayım: rgb_inputs.M_1P (' gbd.ui.str('srcnote_1p_scaled', 'tr') ')']
    'a_p',       in.prop_overhang,   'mm',    'varsayım: rgb_inputs.prop_overhang'
    'L_p',       in.prop_span,       'mm',    'varsayım: rgb_inputs.prop_span'
    'F_thrust',  in.thrust,          'N',     'parametre: thrust_N'
    }];
V = gbd.trace.guideValues(inputs, rows);
aliases(V, planets, main, shafts, gearProp);
gear = size(shafts, 1) > 0;
G = cell(1, 2);
for k = 1:2
    lang = {'tr', 'en'};
    lang = lang{k};
    base = struct('purpose', purpose(rollers, lang), 'method', {method(rollers, gear, gearProp, lang)}, ...
        'design', {design(V, rollers, main, DN, in, gearProp)}, 'meaning', {meaning(V, checks, rollers, in, lang)}, ...
        'next', {next(planets, lang)}, 'assumptions', {assumptions(V, rollers, gearProp, lang)});
    if ~isempty(plain)
        base.purpose = [plain.purpose{k} mainPurpose(lang)];
        base.method = [plain.method{k}, base.method];
        base.design = [plain.design, base.design];
        base.meaning = [base.meaning, plain.meaning{k}];
        base.next = gbd.arch.entries.plainWords(base.next);
        base.assumptions = [plain.assumptions{k}, base.assumptions];
    end
    G{k} = guideOf(V, txt, base, lang);
end
e = assemble(id, txt, inputs, rows, checks, G{:});
end

% ---------------------------------------------------------------- the guide

function aliases(V, planets, main, shafts, gearProp)
% The symbols of the relations that stand for an input ratio or an element of a row:
% c_w, c_p, c_L (the roller ratios), t_j and τ_j (the mission steps), t_Fj (the time
% shares of the thrust spectrum), F_thrust,j (its thrusts, for a propeller shaft that
% carries a gear), P_j,b (the load steps of main bearing b), p_b (its life exponent) and
% F_a,x (the axial force on gear shaft x, from its gear).
put = @(name, x, u) V.isKey(name) || isempty(x) || assign(V, name, x, u);
put('c_w', valueOf(V, 'D_w/D_or'), '–');
put('c_p', valueOf(V, 'p_w/D_w'), '–');
for p = reshape(planets, 1, [])
    put('c_L', valueOf(V, ['L_w/b_' p.stage]), '–');
    put('c_L', valueOf(V, ['B/b_' p.stage]), '–');
end
t = valueOf(V, 't_j');
tau = valueOf(V, 'τ_j');
for j = 1:numel(t)
    put(sprintf('t_%d', j), t(j), '–');
    put(sprintf('τ_%d', j), tau(j), '–');
end
th = valueOf(V, '(t, F_thrust)_j');
for j = 1:size(th, 1)
    put(sprintf('t_F%d', j), th(j, 1), '–');
    if gearProp
        put(sprintf('F_thrust,%d', j), th(j, 2), 'N');
    end
end
for j = 1:size(main, 1)
    k = main{j, 1};
    P = valueOf(V, ['P_j,' k]);
    for i = 1:numel(P)
        put(sprintf('P_%d,%s', i, k), P(i), 'N');
    end
    put(['p_' k], valueOf(V, ['p,' k]), '–');
end
for j = 1:size(shafts, 1)
    put(['F_a,' shafts{j, 1}], shafts{j, 2}.F_a, 'N');
end
end

function ok = assign(V, name, x, u)
% V(name) holds the value x with the unit u.
V(name) = struct('x', x, 'u', u);
ok = true;
end

function x = valueOf(V, name)
% The value of row name; [] when V has no such row.
x = [];
if isKey(V, name)
    x = V(name).x;
end
end

function main = mainPurpose(lang)
main = gbd.ui.byLang(lang, ['Milleri gövdeye bağlayan ana rulmanlar için görev profilinden gereken yük ' ...
    'sayılarını ve DN değerlerini verir: bir katalog rulmanı bunları karşılamalıdır.'], ['For the main ' ...
    'bearings, which hold the shafts in the housing, it gives the load ratings the mission requires and ' ...
    'the DN values: a catalogue bearing must meet them.']);
end

function c = purpose(planets, lang)
main = mainPurpose(lang);
if isempty(planets)
    c = [gbd.ui.byLang(lang, 'Bu adım rulmanları denetler. ', 'This step checks the bearings. ') main];
    return
end
c = [gbd.ui.byLang(lang, ['Bu adım rulmanları denetler. Planet rulmanı planetin deliğinde, taşıyıcının ' ...
    'piminin üstünde dönen silindirik makaralı rulmandır; kutunun en kritik rulmanıdır, çünkü yeri ' ...
    'planetin içiyle sınırlıdır. Adım onun yük sayılarını, görev profili boyunca ömrünü, statik ' ...
    'emniyetini ve DN değerini bulur. '], ['This step checks the bearings. The planet bearing is a ' ...
    'cylindrical roller bearing turning on the carrier pin inside the planet bore; it is the most heavily ' ...
    'loaded (critical) bearing of the gearbox, as the inside of the planet bounds its size. The step ' ...
    'finds its load ratings, its life over the mission profile, its static safety and its DN value. ']) main];
end

function c = method(planets, gear, gearProp, lang)
tr = strcmp(lang, 'tr');
c = cell(1, 0);
if ~isempty(planets) && tr
    c = {
        ['Planet rulmanının geometrisi: dış bileziği planetin deliğidir, iç bileziği pim. Delik çapı ' ...
         'planetin dip dairesinden jant (h_rim) çıkınca bulunur; makara çapı D_w, adımı ve boyu L_w ' ...
         'oranlarla seçilir (c_w = D_w/D_or, c_p = makara adımı/D_w, c_L = L_w/b); D_pw makara dizisinin ' ...
         'bölüm çapı, Z_w makara sayısı, d_pin pimin çapıdır:' newline ...
         'D_or = d_p − 2,5·m − 2·h_rim,  D_w = c_w·D_or,  D_pw = D_or − D_w,  Z_w = ⌊π·D_pw/(c_p·D_w)⌋,  ' ...
         'L_w = c_L·b,  d_pin = D_pw − D_w']
        ['Yük sayıları: silindirik makaralı rulmanın temel dinamik yük sayısı C, oran katsayısı b_m = 1,1 ' ...
         've geometri katsayısı f_c = 88 ile (ISO 281:2007, temel dinamik yük sayısı); temel statik yük ' ...
         'sayısı C_0 (ISO 76:2006, temel statik yük sayısı):' newline ...
         'C = 1,1·88·L_w^(7/9)·Z_w^(3/4)·D_w^(29/27),  C_0 = 44·(1 − D_w/D_pw)·Z_w·L_w·D_w']
        ['Yükler: pimde iki kavramanın teğetsel kuvvetleri, en yüklü planette K_γ ile, toplanır; planet ' ...
         've makaralarının merkezkaç kuvveti onlara diktir (r_c planet merkezlerinin yarıçapı, ω_c ' ...
         'taşıyıcının açısal hızı):' newline ...
         'F_gear = 2·K_γ·F_t,  F_c = m_planet·r_c·ω_c²/1000,  P_100 = √(F_gear² + F_c²)']
        ['Ömür: ISO 281 anma ömrü (makaralıda üs 10/3), planetin taşıyıcıya göre devriyle. Görev ' ...
         'profilinin (A-05) her adımında tork payı τ_j ve zaman payı t_j''dir; L_10,j o adımdaki ' ...
         'ömürdür ve hasarlar Palmgren-Miner kuralıyla toplanır:' newline ...
         'L_10,100 = (C/P_100)^(10/3)·10⁶/(60·n_p,rel),  P_j = √((τ_j·F_gear)² + F_c²),  ' ...
         'L_10,j = (C/P_j)^(10/3)·10⁶/(60·n_p,rel),  L_10,mis = 1/Σ(t_j/L_10,j) ≥ L_10,req']
        ['Statik emniyet ve DN: kısa süreli tork (K_tr) ve %110 aşırı hız (k_os; merkezkaç kuvveti ' ...
         'onun karesiyle büyür) altında, s_0 = C_0/P_0 (ISO 76:2006); DN pim çapı ile göreli devrin ' ...
         'aşırı hızdaki çarpımıdır (STR-02, SYS-04):' newline ...
         's_0 = C_0/√((K_tr·F_gear)² + (k_os²·F_c)²) ≥ s_0,min,  DN_planet = d_pin·n_p,rel·k_os']};
elseif ~isempty(planets)
    c = {
        ['Geometry of the planet bearing: its outer race is the planet bore, its inner race the pin. The ' ...
         'bore is the planet root circle less the rim (h_rim); the roller diameter D_w, pitch and length ' ...
         'L_w follow from ratios (c_w = D_w/D_or, c_p = roller pitch/D_w, c_L = L_w/b); D_pw is the pitch ' ...
         'diameter of the roller set, Z_w the number of rollers, d_pin the pin diameter:' newline ...
         'D_or = d_p − 2.5·m − 2·h_rim,  D_w = c_w·D_or,  D_pw = D_or − D_w,  Z_w = ⌊π·D_pw/(c_p·D_w)⌋,  ' ...
         'L_w = c_L·b,  d_pin = D_pw − D_w']
        ['Load ratings: the basic dynamic load rating C of a cylindrical roller bearing, with the rating ' ...
         'factor b_m = 1.1 and the geometry factor f_c = 88 (ISO 281:2007, basic dynamic load rating); ' ...
         'the basic static load rating C_0 (ISO 76:2006, basic static load rating):' newline ...
         'C = 1.1·88·L_w^(7/9)·Z_w^(3/4)·D_w^(29/27),  C_0 = 44·(1 − D_w/D_pw)·Z_w·L_w·D_w']
        ['Loads: the tangential forces of the two meshes add on the pin, with K_γ on the most heavily ' ...
         'loaded planet; the centrifugal force of the planet and its rollers is perpendicular to them ' ...
         '(r_c the radius of the planet centres, ω_c the angular speed of the carrier):' newline ...
         'F_gear = 2·K_γ·F_t,  F_c = m_planet·r_c·ω_c²/1000,  P_100 = √(F_gear² + F_c²)']
        ['Life: the ISO 281 rating life (exponent 10/3 for rollers) at the planet speed relative to the ' ...
         'carrier. Each step of the mission profile (A-05) has the torque share τ_j and the time share ' ...
         't_j; L_10,j is the life at step j, and the damage adds by the Palmgren-Miner rule:' newline ...
         'L_10,100 = (C/P_100)^(10/3)·10⁶/(60·n_p,rel),  P_j = √((τ_j·F_gear)² + F_c²),  ' ...
         'L_10,j = (C/P_j)^(10/3)·10⁶/(60·n_p,rel),  L_10,mis = 1/Σ(t_j/L_10,j) ≥ L_10,req']
        ['Static safety and DN: under the short-time torque (K_tr) and the 110 % overspeed (k_os; the ' ...
         'centrifugal force grows with its square), s_0 = C_0/P_0 (ISO 76:2006); DN is the pin diameter ' ...
         'times the relative speed at overspeed (STR-02, SYS-04):' newline ...
         's_0 = C_0/√((K_tr·F_gear)² + (k_os²·F_c)²) ≥ s_0,min,  DN_planet = d_pin·n_p,rel·k_os']};
end
c = reshape(c, 1, []);
if tr
    c{end + 1} = ['Pervane mili tepkileri: pervane dış rulmandan a_p kadar taşar, rulmanların açıklığı ' ...
        'L_p''dir; pervanenin ağırlığı F_w ve rulmandaki moment M iki tepki verir. Sınır yükte (LD-05) ' ...
        'F_w = n_z·m_p·g ve M = M_gyro (jiroskopik moment); görev profilinde 1P momentli 1 g yükü, ' ...
        'F_w = m_p·g ve M = M_1P:' newline ...
        'R_prop,outer = F_w·(1 + a_p/L_p) + 1000·M/L_p,  R_prop,inner = F_w·a_p/L_p + 1000·M/L_p'];
    if gearProp
        c{end} = ['Pervane mili tepkileri: çark rulmanların ortasındadır; her rulmanda çarkın payı birinci ' ...
            'düzlemde R_gear,1, ikinci düzlemde R_gear,2''dir (anma torkunda), ve tepkisi ikisinin bileşkesidir. ' ...
            'Pervane dış rulmandan a_p kadar taşar, rulmanların açıklığı L_p''dir; pervanenin ağırlığı F_w ve ' ...
            'rulmandaki moment M''nin tepkisi bu bileşkeye büyüklüğüyle eklenir (en elverişsiz yönde toplam: ' ...
            'düzlemden bağımsız üst sınır). Çarkın payı torkla ölçeklenir: k sınır yükte K_tr, 1 g''de 1, görev ' ...
            'profilinin bir adımında τ_j''dir. Sınır yükte (LD-05) F_w = n_z·m_p·g ve M = M_gyro (jiroskopik ' ...
            'moment); görev profilinde 1P momentli 1 g yükü, F_w = m_p·g ve M = M_1P:' ...
            newline 'R_prop,outer = k·√(R_gear,1² + R_gear,2²) + F_w·(1 + a_p/L_p) + 1000·M/L_p,  ' ...
            'R_prop,inner = k·√(R_gear,1² + R_gear,2²) + F_w·a_p/L_p + 1000·M/L_p'];
    end
    c{end + 1} = ['Ana rulmanlar: bir milde iki silindirik makaralı rulman ve eksenel yükü taşıyan, radyal ' ...
        'yönde serbest bir dört noktadan temaslı bilyalı rulman (QJ) vardır; x milin adı, n_x devri, d_o,x ' ...
        'rulmanların deliğidir. Eşdeğer yük, yük adımlarının (P_j,b, zaman payı t_j,b) ömür üssü p_b ile ' ...
        'ortalamasıdır (makaralıda 10/3, QJ''de 3); gereken dinamik yük sayısı istenen ömürden gelir ' ...
        '(ISO 281:2007), gereken statik yük sayısı ise sınır yükteki statik eşdeğer yük P_0,b ve ' ...
        's_0 = C_0/P_0 bağıntısıyla bulunur (ISO 76:2006):' newline ...
        'P_eq,b = (Σ t_j,b·P_j,b^(p_b))^(1/p_b),  C_req,b = P_eq,b·(60·n_x·L_10,req/10⁶)^(1/p_b),  ' ...
        'C_0,req,b = s_0,min·P_0,b'];
else
    c{end + 1} = ['Propeller shaft reactions: the propeller overhangs the outer bearing by a_p, the ' ...
        'bearings are L_p apart; the propeller weight F_w and the moment M at the bearing give two ' ...
        'reactions. At limit load (LD-05) F_w = n_z·m_p·g and M = M_gyro (the gyroscopic moment); in the ' ...
        'mission the 1 g load with the 1P moment, F_w = m_p·g and M = M_1P:' newline ...
        'R_prop,outer = F_w·(1 + a_p/L_p) + 1000·M/L_p,  R_prop,inner = F_w·a_p/L_p + 1000·M/L_p'];
    if gearProp
        c{end} = ['Propeller shaft reactions: the gear sits midway between the bearings, and its share at ' ...
            'each bearing is R_gear,1 in the first plane and R_gear,2 in the second (at the rated torque), its ' ...
            'reaction the resultant of the two. The propeller overhangs the outer bearing by a_p, the bearings ' ...
            'are L_p apart; the reaction of the propeller weight F_w and of the moment M at the bearing adds to ' ...
            'this resultant by magnitude (worst-direction sum: an upper bound independent of the plane). The ' ...
            'gear''s share scales with the torque: k is K_tr at limit load, 1 at 1 g and τ_j in a step of the ' ...
            'mission. At limit load (LD-05) F_w = n_z·m_p·g and M = M_gyro (the gyroscopic moment); in the ' ...
            'mission the 1 g load with the 1P moment, F_w = m_p·g and M = M_1P:' ...
            newline 'R_prop,outer = k·√(R_gear,1² + R_gear,2²) + F_w·(1 + a_p/L_p) + 1000·M/L_p,  ' ...
            'R_prop,inner = k·√(R_gear,1² + R_gear,2²) + F_w·a_p/L_p + 1000·M/L_p'];
    end
    c{end + 1} = ['Main bearings: a shaft has two cylindrical roller bearings and a four-point contact ball ' ...
        'bearing (QJ), radially free, for the axial load; x is the shaft, n_x its speed, d_o,x the bore of ' ...
        'its bearings. The equivalent load is the mean of the load steps (P_j,b, time share t_j,b) with the ' ...
        'life exponent p_b (10/3 for rollers, 3 for a QJ); the dynamic rating required follows from the ' ...
        'life asked for (ISO 281:2007), the static one from the static equivalent load at limit load ' ...
        'P_0,b, with s_0 = C_0/P_0 (ISO 76:2006):' newline ...
        'P_eq,b = (Σ t_j,b·P_j,b^(p_b))^(1/p_b),  C_req,b = P_eq,b·(60·n_x·L_10,req/10⁶)^(1/p_b),  ' ...
        'C_0,req,b = s_0,min·P_0,b'];
end
% 1.07 is explained where it is first used: on the gear shafts, or on the propeller QJ
% when no gear shaft comes before it
why107 = gbd.ui.byLang(lang, ['yalnız eksenel yük taşıyan bir QJ''nin eşdeğer yükü, önceki projenin rulman ' ...
    'hesabındaki katalog kuralı'], ['the equivalent load of a QJ that carries axial load alone, the ' ...
    'catalogue rule of the earlier project''s bearing calculation']);
steps = cell(1, 0);
if gear && tr
    steps{end + 1} = ['dişli millerinde makaralı rulman daha yüklü rulmanın tepkisi R_x ile, QJ eksenel kuvvet ' ...
        'F_a,x ile yüklenir (1,07·F_a,x: ' why107 '); ikisi de görev profilinin tork paylarıyla ölçeklenir ' ...
        '(t_j,b = t_j); P_0,b makaralıda K_tr·R_x, QJ''de K_tr·F_a,x olur'];
elseif gear
    steps{end + 1} = ['on the gear shafts the roller carries the reaction R_x of the more heavily loaded ' ...
        'bearing and the QJ the axial force F_a,x (1.07·F_a,x: ' why107 '); both scale with the torque ' ...
        'shares of the mission (t_j,b = t_j); P_0,b is K_tr·R_x on the roller and K_tr·F_a,x on the QJ'];
end
% the propeller QJ's load: the gloss, when it stands here, explains the product 1.07·F
if gear && tr
    qj = '1,07·F_thrust,j; zaman payları t_Fj';
elseif gear
    qj = '1.07·F_thrust,j, time shares t_Fj';
else
    qj = [gbd.ui.byLang(lang, '1,07·F_thrust,j: ', '1.07·F_thrust,j: ') why107 '; ' ...
        gbd.ui.byLang(lang, 'zaman payları t_Fj', 'time shares t_Fj')];
end
if tr && gearProp
    if gear
        qj = '1,07·(F_thrust,j + τ_j·F_a,gear); zaman payları t_Fj = t_j';
    else
        qj = ['1,07·(F_thrust,j + τ_j·F_a,gear): ' why107 '; zaman payları t_Fj = t_j'];
    end
    steps{end + 1} = ['pervane makaralılarının yükü görev profilinin her adımında çarkın τ_j katı payı ve ' ...
        'pervanenin 1P momentli 1 g yüküyle tepkileridir (t_j,b = t_j), P_0,b sınır yükteki tepkileridir ' ...
        '(R_prop,outer,lim, R_prop,inner,lim); pervane QJ''si itki spektrumunu ve çarkın eksenel kuvvetini ' ...
        'birlikte taşır (' qj '), P_0,b sınır itkisi ile çarkın sınır yükteki eksenel kuvvetidir: ' ...
        'F_thrust + K_tr·F_a,gear (LD-03, LD-04)'];
    c{end + 1} = ['Yük adımları: ' strjoin(steps, '; ') '. DN delik çapı ile devrin aşırı hızdaki ' ...
        'çarpımıdır:' newline 'DN_x = d_o,x·n_x·k_os ≤ DN_max'];
elseif gearProp
    if gear
        qj = '1.07·(F_thrust,j + τ_j·F_a,gear), time shares t_Fj = t_j';
    else
        qj = ['1.07·(F_thrust,j + τ_j·F_a,gear): ' why107 '; time shares t_Fj = t_j'];
    end
    steps{end + 1} = ['the propeller rollers carry, in each step of the mission, their reaction with τ_j times ' ...
        'the gear''s share and the 1 g propeller load with the 1P moment (t_j,b = t_j), and P_0,b is their ' ...
        'reaction at limit load (R_prop,outer,lim, R_prop,inner,lim); the propeller QJ carries the thrust ' ...
        'spectrum and the gear''s axial force together (' qj '), and P_0,b is the limit thrust with the gear''s ' ...
        'axial force at limit load, F_thrust + K_tr·F_a,gear (LD-03, LD-04)'];
    c{end + 1} = ['Load steps: ' strjoin(steps, '; ') '. DN is the bore times the speed at overspeed:' ...
        newline 'DN_x = d_o,x·n_x·k_os ≤ DN_max'];
elseif tr
    steps{end + 1} = ['pervane makaralılarının yükü 1P momentli 1 g tepkisidir (tek adım), P_0,b sınır ' ...
        'yükteki tepkileridir (R_prop,outer,lim, R_prop,inner,lim); pervane QJ''si itki spektrumunu taşır ' ...
        '(' qj '), P_0,b sınır itkisidir: F_thrust, iki yönde de (LD-03, LD-04)'];
    c{end + 1} = ['Yük adımları: ' strjoin(steps, '; ') '. DN delik çapı ile devrin aşırı hızdaki ' ...
        'çarpımıdır:' newline 'DN_x = d_o,x·n_x·k_os ≤ DN_max'];
else
    steps{end + 1} = ['the propeller rollers carry their 1 g reaction with the 1P moment (one step), and ' ...
        'P_0,b is their reaction at limit load (R_prop,outer,lim, R_prop,inner,lim); the propeller QJ ' ...
        'carries the thrust spectrum (' qj '), and P_0,b is the limit thrust F_thrust, in either direction ' ...
        '(LD-03, LD-04)'];
    c{end + 1} = ['Load steps: ' strjoin(steps, '; ') '. DN is the bore times the speed at overspeed:' ...
        newline 'DN_x = d_o,x·n_x·k_os ≤ DN_max'];
end
end

function d = design(V, planets, main, DN, in, gearProp)
% The relations of each planet bearing, of the propeller shaft reactions and of the main
% bearings with their numbers.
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
        Lj = sprintf('L_10,%d%s', j, t);
        tau = sprintf('τ_%d', j);
        life = [life, { %#ok<AGROW>
            {P, ['√((' tau '·' w('F_gear') ')² + ' w('F_c') '²)'], ...
             @(v) hypot(v(tau) * v(w('F_gear')), v(w('F_c'))), 'N'}, ...
            {Lj, ['(' w('C') '/' P ')^(10/3)·10⁶/(60·' w('n_p,rel') ')'], ...
             @(v) (v(w('C')) / v(P))^(10/3) * 1e6 / (60 * v(w('n_p,rel'))), 'h'}}];
        total = [total sprintf(' + t_%d/%s', j, Lj)]; %#ok<AGROW>
    end
    mission = {w('L_10,mis'), ['1/(' total(4:end) ')'], @(v) 1 / missionDamage(v, J, t)};
    which = {'Planet rulmanı', 'Planet bearing'};  % a tagged stage's bearing named by its stage in words
    if ~isempty(p.tag)
        which = {[gbd.ui.upperFirst(gbd.arch.entries.stageName(p.tag, 'tr', 'gen'), 'tr') ' planet rulmanı'], ...
            ['Planet bearing of the ' gbd.arch.entries.stageName(p.tag, 'en')]};
    end
    d{end + 1} = {[which{1} ': geometri ve yük sayıları.'], [which{2} ': geometry and load ratings.'], ...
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
    d{end + 1} = [{[which{1} ': yükler, ömür, statik emniyet ve DN.'], [which{2} ': loads, life, static safety and DN.'], ...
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
d{end + 1} = {'Pervane mili tepkileri: sınır yükte ve 1P momentli 1 g''de.', ...
    'Propeller shaft reactions: at limit load and at 1 g with the 1P moment.', ...
    {'F_w,lim', 'n_z·m_p·g', @(v) v('n_z') * v('m_p') * v('g'), 'N'}, ...
    {'R_prop,outer,lim', 'F_w,lim·(1 + a_p/L_p) + 1000·M_gyro/L_p', ...
     @(v) v('F_w,lim') * (1 + v('a_p') / v('L_p')) + v('M_gyro') * 1e3 / v('L_p')}, ...
    {'R_prop,inner,lim', 'F_w,lim·a_p/L_p + 1000·M_gyro/L_p', ...
     @(v) v('F_w,lim') * v('a_p') / v('L_p') + v('M_gyro') * 1e3 / v('L_p')}, ...
    {'F_w,1g', 'm_p·g', @(v) v('m_p') * v('g'), 'N'}, ...
    {'R_prop,outer,1g', 'F_w,1g·(1 + a_p/L_p) + 1000·M_1P/L_p', ...
     @(v) v('F_w,1g') * (1 + v('a_p') / v('L_p')) + v('M_1P') * 1e3 / v('L_p')}, ...
    {'R_prop,inner,1g', 'F_w,1g·a_p/L_p + 1000·M_1P/L_p', ...
     @(v) v('F_w,1g') * v('a_p') / v('L_p') + v('M_1P') * 1e3 / v('L_p')}};
if gearProp                                 % with the gear's share, k = K_tr and 1
    d{end} = {'Pervane mili tepkileri: sınır yükte ve 1P momentli 1 g''de, çarkın payıyla.', ...
        'Propeller shaft reactions: at limit load and at 1 g with the 1P moment, with the gear''s share.', ...
        {'F_w,lim', 'n_z·m_p·g', @(v) v('n_z') * v('m_p') * v('g'), 'N'}, ...
        {'R_prop,outer,lim', 'K_tr·√(R_gear,1² + R_gear,2²) + F_w,lim·(1 + a_p/L_p) + 1000·M_gyro/L_p', ...
         @(v) gearReaction(v, v('K_tr'), v('F_w,lim') * (1 + v('a_p') / v('L_p')) + v('M_gyro') * 1e3 / v('L_p'))}, ...
        {'R_prop,inner,lim', 'K_tr·√(R_gear,1² + R_gear,2²) + F_w,lim·a_p/L_p + 1000·M_gyro/L_p', ...
         @(v) gearReaction(v, v('K_tr'), v('F_w,lim') * v('a_p') / v('L_p') + v('M_gyro') * 1e3 / v('L_p'))}, ...
        {'F_w,1g', 'm_p·g', @(v) v('m_p') * v('g'), 'N'}, ...
        {'R_prop,outer,1g', '√(R_gear,1² + R_gear,2²) + F_w,1g·(1 + a_p/L_p) + 1000·M_1P/L_p', ...
         @(v) gearReaction(v, 1, v('F_w,1g') * (1 + v('a_p') / v('L_p')) + v('M_1P') * 1e3 / v('L_p'))}, ...
        {'R_prop,inner,1g', '√(R_gear,1² + R_gear,2²) + F_w,1g·a_p/L_p + 1000·M_1P/L_p', ...
         @(v) gearReaction(v, 1, v('F_w,1g') * v('a_p') / v('L_p') + v('M_1P') * 1e3 / v('L_p'))}};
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
    if gearProp && startsWith(k, 'prop,')
        reqs = [reqs, gearSteps(k, numel(P))]; %#ok<AGROW>
    end
    if any(strcmp(k, {'prop,outer', 'prop,inner'})) && ~gearProp
        R = ['R_prop,' k(6:end) ',1g'];
        eq = {['P_eq,' k], R, @(v) v(R)};
    elseif numel(P) == 1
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
        case 'prop,QJ'
            reqs{end + 1} = {['C_0,req,' k], 's_0,min·F_thrust', @(v) v('s_0,min') * v('F_thrust')}; %#ok<AGROW>
            if gearProp
                reqs{end} = {['C_0,req,' k], 's_0,min·(F_thrust + K_tr·F_a,gear)', ...
                    @(v) v('s_0,min') * (v('F_thrust') + v('K_tr') * v('F_a,gear'))};
            end
        case [x ',roller']
            reqs{end + 1} = {['C_0,req,' k], ['s_0,min·K_tr·R_' x], @(v) v('s_0,min') * v('K_tr') * v(['R_' x])}; %#ok<AGROW>
        case [x ',QJ']
            reqs{end + 1} = {['C_0,req,' k], ['s_0,min·K_tr·F_a,' x], ...
                @(v) v('s_0,min') * v('K_tr') * v(['F_a,' x])}; %#ok<AGROW>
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

function x = gearReaction(v, k, P)
% A bearing reaction of a propeller shaft that carries a gear: k times the resultant of
% the gear's share in its two planes, the propeller's contribution P added to it by
% magnitude (the worst direction).
x = k * hypot(v('R_gear,1'), v('R_gear,2')) + P;
end

function c = gearSteps(k, n)
% The relations of the n load steps of the propeller bearing k of a shaft that carries a
% gear: a roller with tau_j times the gear's share and the 1 g load with the 1P moment,
% the QJ with the thrust of the spectrum and tau_j times the gear's axial force.
c = cell(1, n);
for j = 1:n
    P = sprintf('P_%d,%s', j, k);
    tau = sprintf('τ_%d', j);
    switch k
        case 'prop,QJ'
            th = sprintf('F_thrust,%d', j);
            c{j} = {P, ['1.07·(' th ' + ' tau '·F_a,gear)'], @(v) 1.07 * (v(th) + v(tau) * v('F_a,gear'))};
        case 'prop,outer'
            c{j} = {P, [tau '·√(R_gear,1² + R_gear,2²) + F_w,1g·(1 + a_p/L_p) + 1000·M_1P/L_p'], ...
                @(v) gearReaction(v, v(tau), v('F_w,1g') * (1 + v('a_p') / v('L_p')) + v('M_1P') * 1e3 / v('L_p'))};
        otherwise
            c{j} = {P, [tau '·√(R_gear,1² + R_gear,2²) + F_w,1g·a_p/L_p + 1000·M_1P/L_p'], ...
                @(v) gearReaction(v, v(tau), v('F_w,1g') * v('a_p') / v('L_p') + v('M_1P') * 1e3 / v('L_p'))};
    end
end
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
% The damage of one hour of the mission: the sum of t_j/L_10,j over its steps.
x = 0;
for j = 1:J
    x = x + v(sprintf('t_%d', j)) / v(sprintf('L_10,%d%s', j, t));
end
end

function c = meaning(V, checks, planets, in, lang)
n = @(x) gbd.ui.fmt(x, lang);
[c, k, margin] = gbd.trace.guideChecks(checks, lang, {}, 'Units', V, 'Lives', {'L_10,mis', 10/3});
if k > 0
    q = checks(k).quantity;
    pct = gbd.ui.fmt(100 * margin, lang, 'Significant', 2);
    if startsWith(q, 'L_10')
        hours = gbd.ui.fmt(100 * (checks(k).value / checks(k).limit - 1), lang, 'Significant', 2);
        c{end + 1} = sprintf(gbd.ui.byLang(lang, ['Belirleyici kontrol %s: planet rulmanının ömrü. Saatte ' ...
            'pay %%%s; ömür (C/P)^(10/3) ile değiştiğinden yükteki pay yalnız %%%s olur ve öbür kontrollerle ' ...
            'bu pay karşılaştırılır. C makara boyu ve çapıyla, yani planetin çapı (modül, z_p) ve diş ' ...
            'genişliğiyle büyür; daha çok planet pim yükünü düşürür.'], ['The check that governs is %s: the ' ...
            'life of the planet bearing. Its margin is %s %% in hours, but as the life goes with (C/P)^(10/3) ' ...
            'it is only %s %% in load, the margin compared with the other checks. C grows with the roller ' ...
            'length and diameter, that is with the planet diameter (module, z_p) and the face width; more ' ...
            'planets lower the pin load.']), q, hours, pct);
    else
        if startsWith(q, 's_0')
            how = gbd.ui.byLang(lang, 'planet rulmanının statik emniyeti; C_0 makaraların boyu, sayısı ve çapıyla büyür.', ...
                'the static safety of the planet bearing; C_0 grows with the length, number and diameter of the rollers.');
        elseif ~startsWith(q, 'DN')
            how = plainMoves(q, lang);
        else
            how = gbd.ui.byLang(lang, ['bir milin DN değeri. DN mil çapı ile devrin çarpımıdır: daha ince bir mil ' ...
                'ya da daha düşük bir devir onu düşürür.'], ['the DN value of a shaft. DN is the shaft diameter ' ...
                'times its speed: a thinner shaft or a lower speed lowers it.']);
        end
        c{end + 1} = sprintf(gbd.ui.byLang(lang, 'Belirleyici kontrol %s (pay %%%s): %s', ...
            'The check that governs is %s (margin %s %%): %s'), q, pct, how);
    end
end
profile = cell(1, 0);                       % the bearings that pass only thanks to the profile
for p = reshape(planets, 1, [])
    t = '';
    if ~isempty(p.tag)
        t = [',' p.tag];
    end
    if ~all(isKey(V, {['L_10,100' t], ['L_10,mis' t]}))
        continue
    end
    L100 = V(['L_10,100' t]).x;
    Lmis = V(['L_10,mis' t]).x;
    if L100 < in.L10_req && Lmis >= in.L10_req
        profile{end + 1} = sprintf('L_10,100%s = %s h', t, n(L100)); %#ok<AGROW>
    elseif Lmis < in.L10_req
        c{end + 1} = sprintf(gbd.ui.byLang(lang, ['L_10,mis%s = %s h, L_10,req = %s h değerinin altındadır: ' ...
            'planet rulmanı görev profiliyle (A-05) de geçmez.'], ['L_10,mis%s = %s h is below L_10,req = %s h: ' ...
            'the planet bearing fails even with the mission profile (A-05).']), t, n(Lmis), n(in.L10_req)); %#ok<AGROW>
    end
end
if isscalar(profile)
    c{end + 1} = sprintf(gbd.ui.byLang(lang, ['Tam torkta %s, L_10,req = %s h değerinin altındadır: planet ' ...
        'rulmanı ancak görev profili (A-05) sayesinde geçer; profil değişirse sonuç da değişir.'], ['At full ' ...
        'torque %s is below L_10,req = %s h: the planet bearing passes only thanks to the mission profile ' ...
        '(A-05); another profile changes the result.']), profile{1}, n(in.L10_req));
elseif ~isempty(profile)                    % one sentence for every bearing it holds for
    who = {'iki planet rulmanı da', 'both planet bearings'};
    if numel(profile) > 2
        who = {'bu planet rulmanlarının hepsi', 'all these planet bearings'};
    end
    c{end + 1} = sprintf(gbd.ui.byLang(lang, ['Tam torkta %s, L_10,req = %s h değerinin altındadır: %s ancak ' ...
        'görev profili (A-05) sayesinde geçer; profil değişirse sonuç da değişir.'], ['At full torque %s are ' ...
        'below L_10,req = %s h: %s pass only thanks to the mission profile (A-05); another profile changes the ' ...
        'result.']), [strjoin(profile(1:end - 1), ', ') gbd.ui.byLang(lang, ' ve ', ' and ') profile{end}], ...
        n(in.L10_req), gbd.ui.byLang(lang, who{:}));
end
c{end + 1} = gbd.ui.byLang(lang, ['Ana rulmanların C_req ve C_0,req değerleri bir gerekliliktir, bir seçim değil: o ' ...
    'delikte bir katalog rulmanının C ≥ C_req ve C_0 ≥ C_0,req sağlaması gerekir; bu adım bunu denetlemez.'], ...
    ['The C_req and C_0,req of the main bearings are a requirement, not a choice: a catalogue bearing of ' ...
    'that bore must have C ≥ C_req and C_0 ≥ C_0,req; this step does not check it.']);
end

function c = next(planets, lang)
% The step the rows feed: mass, through the pin diameters of the planet bearings.
mains = gbd.ui.byLang(lang, 'ana rulmanların kütlesi mil adımında bulunan mil çaplarından gelir', ...
    'the masses of the main bearings follow from the shaft diameters of the shafts step');
if isempty(planets)
    c = {sprintf(gbd.ui.byLang(lang, ['mass (Kütle dökümü): bu adımın satırları ona girmez; %s; bu adımın ' ...
        'kontrolleri tasarımın geçerliliğine girer.'], ['mass (Mass breakdown): no row of this step enters it; ' ...
        '%s; the checks of this step enter the validity of the design.']), mains)};
    return
end
pins = arrayfun(@(p) ['d_pin' tagOf(p)], reshape(planets, 1, []), 'UniformOutput', false);
if isscalar(pins)
    c = {sprintf(gbd.ui.byLang(lang, ['mass (Kütle dökümü): %s taşıyıcı pimlerinin kütlesine girer; %s. ' ...
        'Planet rulmanının ölçütleri planet kademesinin modül seçimine zaten girmiştir.'], ['mass (Mass ' ...
        'breakdown): %s enters the mass of the carrier pins; %s. The criteria of the planet bearing have ' ...
        'already entered the module choice of the planetary stage.']), pins{1}, mains)};
else
    names = [strjoin(pins(1:end - 1), ', ') gbd.ui.byLang(lang, ' ve ', ' and ') pins{end}];
    c = {sprintf(gbd.ui.byLang(lang, ['mass (Kütle dökümü): %s taşıyıcıların pimlerinin kütlesine girer; %s. ' ...
        'Her planet rulmanının ölçütleri kendi planet kademesinin modül seçimine zaten girmiştir.'], ['mass ' ...
        '(Mass breakdown): %s enter the masses of the carrier pins; %s. The criteria of each planet bearing ' ...
        'have already entered the module choice of its planetary stage.']), names, mains)};
end
end

function s = dnText(planets, lang)
% The DN value of each planet bearing, by its row, is shown but not checked.
rows = arrayfun(@(p) ['DN_planet' tagOf(p)], reshape(planets, 1, []), 'UniformOutput', false);
if isscalar(rows)
    s = sprintf(gbd.ui.byLang(lang, 'Planet rulmanının DN değeri (%s) gösterilir ama DN_max ile denetlenmez.', ...
        'The DN value of the planet bearing (%s) is shown but not checked against DN_max.'), rows{1});
else
    names = [strjoin(rows(1:end - 1), ', ') gbd.ui.byLang(lang, ' ve ', ' and ') rows{end}];
    s = sprintf(gbd.ui.byLang(lang, ['Planet rulmanlarının DN değerleri (%s) gösterilir ama DN_max ile ' ...
        'denetlenmez.'], 'The DN values of the planet bearings (%s) are shown but not checked against DN_max.'), ...
        names);
end
end

function t = tagOf(p)
% The tag of planetary stage p after a comma ('' for an untagged stage).
t = '';
if ~isempty(p.tag)
    t = [',' p.tag];
end
end

function c = assumptions(V, planets, gearProp, lang)
n = @(x) gbd.ui.fmt(x, lang);
c = cell(1, 0);
if ~isempty(planets)
    ratios = cell(1, 0);
    for p = reshape(planets, 1, [])
        t = '';
        if ~isempty(p.tag)
            t = [',' p.tag];
        end
        if all(isKey(V, {['L_w' t], ['D_w' t]}))
            ratios{end + 1} = sprintf('L_w%s/D_w%s = %s', t, t, gbd.ui.fmt(V(['L_w' t]).x / V(['D_w' t]).x, ...
                lang, 'Significant', 2)); %#ok<AGROW>
        end
    end
    ratio = '';
    if isscalar(ratios)
        ratio = sprintf(gbd.ui.byLang(lang, ' (bu rulmanda %s)', ' (%s in this bearing)'), ratios{1});
    elseif ~isempty(ratios)
        ratio = sprintf(gbd.ui.byLang(lang, ' (bu rulmanlarda %s)', ' (%s in these bearings)'), ...
            strjoin(ratios, gbd.ui.byLang(lang, '; ', ', ')));
    end
    c = {
        gbd.ui.byLang(lang, ['Planet rulmanının ömrü ISO 281 temel anma ömrüdür ve ideal bir yük dağılımı varsayar: ' ...
            'işletme boşluğu yoktur, makaralarda eğiklik yoktur.'], ['The life of the planet bearing is the basic ' ...
            'rating life of ISO 281 and assumes an ideal load distribution: no operating clearance and no ' ...
            'tilt of the rollers.'])
        sprintf(gbd.ui.byLang(lang, ['f_c = 88, ISO 281 Tablo 7''nin üst değerine yakındır (ISO 281:2007, ' ...
            'bölüm 7.1.1, Tablo 7, PDF s. 22: radyal makaralı rulmanda en çok 88,8; γ = 0,16''da 88,5)%s; ' ...
            'ISO 281, boyu 2,5·D_w''yi aşan makarada daha düşük bir f_c ister.'], ['f_c = 88 is near the top ' ...
            'of ISO 281 Table 7 (ISO 281:2007, section 7.1.1, Table 7, PDF p. 22: at most 88.8 for a radial roller ' ...
            'bearing, 88.5 at γ = 0.16)%s; ISO 281 asks for a lower f_c for rollers longer than 2.5·D_w.']), ratio)
        gbd.ui.byLang(lang, ['Pim ve planet deliği yuvarlanma yoludur: rulman bileziğine eşdeğer sertlik ve yüzey ' ...
            '(en az 58 HRC, taşlanmış) varsayılır.'], ['The pin and the planet bore are the raceways: a ' ...
            'hardness and finish equal to a bearing ring (at least 58 HRC, ground) are assumed.'])
        gbd.ui.byLang(lang, ['L_10 tek bir rulmanın ömrüdür; bütün planet rulmanlarının birlikte (setin) ömrü daha ' ...
            'kısadır.'], ['L_10 is the life of one bearing; the life of all planet bearings together (the ' ...
            'set) is shorter.'])
        gbd.ui.byLang(lang, ['Ömür düzeltme katsayısı a_ISO = 1 alınır: bu ancak yağ sıcaklığı en çok yaklaşık ' ...
            '100 °C iken anlamlıdır.'], ['The life modification factor is a_ISO = 1: this is meaningful only ' ...
            'with an oil temperature of up to about 100 °C.'])
        dnText(planets, lang)};
    c = reshape(c, 1, []);
end
c = [c, {
    gbd.ui.byLang(lang, ['Görev profili (A-05) tasarım torku T_design''ı çarpar ve her motora aynen uygulanır.'], ...
        ['The mission profile (A-05) multiplies the design torque T_design and is applied to every engine as ' ...
        'it is.'])
    gbd.ui.byLang(lang, ['Ana rulmanlar yalnız gereken yük sayılarıyla verilir: rulman seçilmez, o delikte böyle ' ...
        'bir rulmanın bulunduğu denetlenmez.'], ['The main bearings are given by their required ratings only: ' ...
        'no bearing is chosen, and whether one of that bore exists is not checked.'])
    sprintf(gbd.ui.byLang(lang, ['DN_max = %s mm·rpm havacılık rulmanları ve jet yağlama için bir sınırdır.'], ...
        ['DN_max = %s mm·rpm is a limit for aircraft bearings with jet lubrication.']), n(V('DN_max').x))}'];
if gearProp
    c{end + 1} = gbd.ui.byLang(lang, ['Pervane milindeki çarkın tepkilerdeki payı görev profilinin her adımında ' ...
        'torkla ölçeklenir, pervanenin 1 g yükü ve 1P momenti her adımda aynıdır. Pervanenin yüklerinin tepkisi ' ...
        'her rulmanda çarkın payının bileşkesine büyüklüğüyle eklenir (en elverişsiz yönde toplam: düzlemden ' ...
        'bağımsız üst sınır): ne dişli kutusunun yönü ne de 1P momentinin düzlemi bir girdidir. İtki çarkın ' ...
        'eksenel kuvvetiyle aynı yönde alınır; görev profilinin ve itki spektrumunun zaman payları aynıdır.'], ...
        ['The share of the gear on the propeller shaft in the reactions scales with the torque in each step of ' ...
        'the mission, while the propeller''s 1 g load and 1P moment are the same in every step. The reaction of ' ...
        'the propeller''s loads adds at each bearing to the resultant of the gear''s share by magnitude ' ...
        '(worst-direction sum: an upper bound independent of the plane): neither the orientation of the gearbox ' ...
        'nor the plane of the 1P moment is an input. The thrust is taken in the direction of the gear''s axial ' ...
        'force; the mission and the thrust spectrum have the same time shares.']);
end
end
