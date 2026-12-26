function e = bearings(id, txt, planets, tail, shafts, prop, in)
%BEARINGS Trace entry of the bearings: planet bearings, main bearing loads and DN.
%   e = gbd.arch.entries.bearings(id, txt, planets, tail, shafts, prop, in)
%
%   id is the id of the entry and txt the texts the architecture gives: a struct with
%   title_tr, title_en, formula_tex, reference_tr, reference_en, note_tr and note_en.
%   planets is a struct array, one element per planetary stage (1x0 for none), with
%     t       its tooth-count set (the planet count t.N is read)
%     s       the sized stage (planet_stage output, with its bearing s.brg)
%     stage   its index in the names of its quantities, e.g. '2' (b_2, F_t2)
%     id      the id of its trace entry, e.g. 'stage2', which the sources cite
%     tag     '' for the only planetary stage; else a text added after a comma to the
%             names of its rows and checks, which keeps two stages apart
%   tail holds the input rows the architecture words (nx4 cell: name, value, unit,
%   source: shaft speeds, gear forces, shaft diameters), shafts its shafts with two
%   rollers and a QJ, an nx2 cell of a name and the gbd.arch.layout.gearShaft output of
%   each ({'in', x; 'mid', y}; 0x2 for none), prop the propeller shaft
%   (gbd.arch.layout.propShaft or a shaft with its fields) and in the sizing inputs.
%   Inputs: the life, static safety, DN and overspeed criteria, K_tr, the mission and
%   the thrust spectrum; with a planetary stage the roller ratios of the planet bearing
%   and, for each stage, its geometry and loads from its entry; then tail; then the
%   operands of the propeller shaft reactions (m_p, g, n_z, M_gyro, M_1P, a_p, L_p and
%   the limit thrust F_thrust). Outputs: for each planetary stage the planet bearing
%   (geometry, ratings, loads, lives, s_0, DN); the larger roller reaction of each shaft
%   and the four reactions of the propeller shaft; for each main bearing
%   ('<shaft>,roller', '<shaft>,QJ', 'prop,QJ', 'prop,outer', 'prop,inner') the life
%   exponent, load steps, equivalent load and required ratings of bearing_req; DN
%   of each shaft. A planet bearing with a life by gbd.arch.stage.rollerLife also has its
%   tilt (from the carrier and in all), its largest clearance, the viscosity ratio, the fatigue
%   load limit, the lives L_10r and L_nm of ISO 16281, those without the tilt and without the
%   clearance, the largest tilt of the housing and the highest temperature it stands (no row when
%   it stands none); its inputs give the running conditions. Checks: L_10,mis >= L10_req (over a_S
%   when the bearing has a better steel than the catalogue: gbd.arch.stage.leastL10), L_nm >= L10_req and s_0 >= s0_min of each planet bearing,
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
    's_0,min',         in.s0_min,                     '–',       'varsayım: rgb_inputs.s0_min'
    'DN_max',          in.DN_max,                     'mm·rpm',  'varsayım: rgb_inputs.DN_max'
    'k_os',            in.overspeed,                  '–',       'parametre: n_over_pct'
    'K_tr',            in.K_over,                     '–',       ['parametre: K_transient (' gbd.ui.str('srcnote_18', 'tr') ')']
    't_j',             in.mission(:, 1).',            '–',       'parametre: mission_t'
    'τ_j',             in.mission(:, 2).',            '–',       'parametre: mission_T'
    '(t, F_thrust)_j', in.thrust_spectrum,            '–, N',    'parametre: mission_t; parametre: mission_F_N'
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
if isfield(in, 'a_steel')                   % better steel than the catalogue (gbd.arch.steelFactors)
    inputs = [inputs; {
        'a_S,CR',  in.a_steel.roller,  '–',  'parametre: shaft_brg_steel'
        'a_S,QJ',  in.a_steel.ball,    '–',  'parametre: shaft_brg_steel'
        }];
    if ~isempty(rollers)
        inputs(end + 1, :) = {'a_S,planet', in.a_steel.planet, '–', 'parametre: planet_steel'};
    end
end
rows = cell(0, 3);
checks = gbd.trace.noChecks();
tilts = struct('name', {}, 'c', {}, 'e', {}, 'p', {}, 'hottest', {});  % per stage: tiltOf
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
              gbd.trace.check(['L_10,mis' tag], b.L10_mission, '>=', gbd.arch.stage.leastL10(in))
              gbd.trace.check(['s_0' tag],      b.s0,          '>=', in.s0_min)]; %#ok<AGROW>
    if isfield(b, 'slice')
        x = tiltOf(tag, b, in);
        tilts(end + 1) = x; %#ok<AGROW>
        rows = [rows; {    %#ok<AGROW>
            ['ψ_c' tag],        1000 * (x.c.tilt - x.c.case),  'mrad'
            ['ψ' tag],          1000 * x.c.tilt,               'mrad'
            ['S' tag],          x.c.hot_um(2),                 'µm'
            ['κ' tag],          x.c.q.kappa,                   '–'
            ['C_u' tag],        x.c.b.C_u,                     'N'
            ['L_10r' tag],      b.L10r,                        'h'
            ['L_nm' tag],       b.L_nm,                        'h'
            ['L_nm(ψ=0)' tag],  x.e.without.tilt,              'h'
            ['L_nm(S=0)' tag],  x.e.without.gap,               'h'
            }];
        if ~isnan(x.e.tilt_most)
            rows(end + 1, :) = {['ψ_h,max' tag], 1000 * x.e.tilt_most, 'mrad'}; %#ok<AGROW>
        end
        if ~isnan(x.hottest)
            rows(end + 1, :) = {['T_b,max' tag], x.hottest, '°C'}; %#ok<AGROW>
        end
        checks = [checks; gbd.trace.check(['L_nm' tag], b.L_nm, '>=', in.L10_req)]; %#ok<AGROW>
    end
end
if ~isempty(tilts)
    r = in.roller;
    from = {'parametre: planet_play_um', 'parametre: T_brg_C'};
    if ~isscalar(r.T_C)                     % the temperatures of the design (gbd.size.hotPlanets)
        from(:) = {gbd.ui.str('srcnote_size_heat', 'tr')};
    end
    inputs = [inputs; {
        'S_0',   max(arrayfun(@(x) x.c.play_um(1), tilts)),       'µm',    from{1}
        'ψ_h',   r.tilt_mrad,                                     'mrad',  'parametre: case_tilt_mrad'
        'T_b',   max(r.T_C),                                      '°C',    from{2}
        'e_C',   tilts(1).c.q.e_C,                                '–',     'parametre: cleanliness'
        }];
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
checks = gbd.arch.entries.openChecks(checks, in);
inputs = [inputs; {                         % the operands of the propeller shaft reactions
    'm_p',       in.m_prop,          'kg',    'parametre: prop_mass_kg'
    'g',         in.g,               'm/s²',  'varsayım: rgb_inputs.g'
    'n_z',       in.nz_gyro,         '–',     'parametre: gyro_nz'
    'M_gyro',    in.M_gyro,          'N·m',   'parametre: M_gyro_Nm'
    'M_1P',      in.M_1P,            'N·m',   'parametre: M_1P_Nm'
    'a_p',       in.prop_overhang,   'mm',    'parametre: overhang_mm'
    'L_p',       in.prop_span,       'mm',    'parametre: span_prop_mm'
    'F_thrust',  in.thrust,          'N',     'parametre: thrust_N'
    }];
V = gbd.trace.guideValues(inputs, rows);
aliases(V, planets, main, shafts, gearProp);
txt.note_tr = gbd.arch.entries.limitMoment(txt.note_tr, in);
txt.note_en = gbd.arch.entries.limitMoment(txt.note_en, in);
gear = size(shafts, 1) > 0;
G = cell(1, 2);
for k = 1:2
    lang = {'tr', 'en'};
    lang = lang{k};
    how = method(rollers, tilts, gear, gearProp, lang);
    if isfield(in, 'a_steel')
        how = [how, gbd.trace.guideItem(gbd.ui.str('bearing_design_steel', lang), ...
            'C_req,b = P_eq,b·(60·n_x·L_10,req/(a_S,b·10⁶))^(1/p_b),  L_10,mis ≥ L_10,req/a_S,planet')]; %#ok<AGROW>
    end
    base = struct('purpose', purpose(rollers, gear, lang), 'method', {gbd.arch.entries.limitMoment(how, in)}, ...
        'design', {design(V, rollers, main, DN, in, gearProp)}, 'meaning', {meaning(V, checks, rollers, tilts, in, lang)}, ...
        'next', {next(planets, lang)}, 'assumptions', {assumptions(V, rollers, tilts, gear, gearProp, lang)});
    if isfield(in, 'origin') && strcmp(in.origin.M_1P, 'left_out')
        base.assumptions = [{gbd.ui.str('owndata_bearings_no_1p', lang)}, base.assumptions];
    end
    if ~isempty(plain)
        base.purpose = [plain.purpose{k} mainPurpose(gear, lang)];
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

function main = mainPurpose(gear, lang)
% The main bearings' purpose; gear: the gear shafts have bearings too, not only the
% propeller shaft.
if gear
    main = gbd.ui.byLang(lang, 'Ana rulmanlar milleri gövdeye bağlar.', ['The main bearings hold the shafts in the ' ...
        'housing.']);
else
    main = gbd.ui.byLang(lang, 'Ana rulmanlar pervane milini gövdeye bağlar.', ...
        'The main bearings hold the propeller shaft in the housing.');
end
main = [main gbd.ui.byLang(lang, [' Uygulama onlar için görev profilinden gereken yük sayılarını ve DN ' ...
    'değerlerini bulur. Seçilecek rulman bunları karşılamalıdır.'], [' For them the app finds the required load ' ...
    'ratings from the mission profile, and the DN values. The bearing chosen must meet them.'])];
end

function c = purpose(planets, gear, lang)
main = mainPurpose(gear, lang);
if isempty(planets)
    c = [gbd.ui.byLang(lang, 'Bu adım rulmanları hesaplar. ', 'This step calculates the bearings. ') main];
    return
end
c = [gbd.ui.byLang(lang, ['Bu adım rulmanları hesaplar. Planet rulmanı planetin içinde, taşıyıcının piminin üstünde ' ...
    'döner. Yeri dar olduğu için dişli kutusunun en çok zorlanan rulmanıdır. Uygulama onun ömrünü, statik emniyet ' ...
    'katsayısını ve DN değerini bulur. '], ['This step calculates the bearings. The planet bearing turns inside the ' ...
    'planet, on the pin of the carrier. It has little room, so it is the most heavily loaded bearing of the ' ...
    'gearbox. The app finds its life, its static safety factor and its DN value. ']) main];
end

function x = tiltOf(tag, b, in)
% What tilt, clearance and oil do to the planet bearing b (gbd.arch.stage.rollerLife): its tag, its
% running conditions c, their effects e (gbd.calc.bearing.sliceEffects) with the tilt of the
% housing as the part that may grow, and the exponent p of the life over the load here.
c = b.slice;
q = c.q;
q.rest = c.case;
e = gbd.calc.bearing.sliceEffects(c.b, q, in.L10_req);
q.F = 1.02 * q.F;
p = log(b.L_nm / gbd.calc.bearing.sliceLife(c.b, q).Lnm_h) / log(1.02);
x = struct('name', tag, 'c', c, 'e', e, 'p', p, 'hottest', hottest(c, in.L10_req));
end

function T = hottest(c, asked)
% The highest temperature of the bearing [°C] at which its life still reaches the hours asked;
% NaN when it does not even at 40 °C, 150 °C when it does everywhere.
q = c.q;
holds = @(T) atKappa(c.b, q, gbd.calc.shared.walther(c.oil(1), c.oil(2), T) / c.nu1) >= asked;
T = 150;
if holds(T)
    return
end
if ~holds(40)
    T = NaN;
    return
end
span = [40, 150];
for k = 1:9                                 % to 0.2 K
    T = mean(span);
    span(2 - holds(T)) = T;
end
T = span(1);
end

function L = atKappa(b, q, kappa)
% The life of the bearing with another viscosity ratio.
q.kappa = kappa;
L = gbd.calc.bearing.sliceLife(b, q).Lnm_h;
end

function c = method(planets, tilts, gear, gearProp, lang)
tr = strcmp(lang, 'tr');
item = @gbd.trace.guideItem;
d = @(s) decimals(s, lang);
c = cell(1, 0);
if ~isempty(planets)
    sizes = d('D_or = d_p − 2.5·m − 2·h_rim,  D_w = c_w·D_or,  D_pw = D_or − D_w');
    count = 'Z_w = ⌊π·D_pw/(c_p·D_w)⌋,  L_w = c_L·b,  d_pin = D_pw − D_w';
    ratings = d('C = 1.1·88·L_w^(7/9)·Z_w^(3/4)·D_w^(29/27),  C_0 = 44·(1 − D_w/D_pw)·Z_w·L_w·D_w');
    loads = 'F_gear = 2·K_γ·F_t,  F_c = m_planet·r_c·ω_c²/1000,  P_100 = √(F_gear² + F_c²)';
    full = 'L_10,100 = (C/P_100)^(10/3)·10⁶/(60·n_p,rel)';
    life = ['P_j = √((τ_j·F_gear)² + F_c²),  L_10,j = (C/P_j)^(10/3)·10⁶/(60·n_p,rel),  L_10,mis = 1/Σ(t_j/L_10,j) ' ...
        '≥ L_10,req'];
    static = 's_0 = C_0/√((K_tr·F_gear)² + (k_os²·F_c)²) ≥ s_0,min';
    speed = 'DN_planet = d_pin·n_p,rel·k_os';
    if tr
        c = {
            item(['Planet rulmanı silindirik makaralıdır. Dış bileziği planetin deliğidir, iç bileziği taşıyıcının ' ...
                'pimidir. Delik çapı, planetin diş dibi çapından iki yandan jantın kalınlığı (h_rim) çıkınca ' ...
                'bulunur. Makaraların ölçüleri sabit oranlarla bulunur. D_w makara çapı · L_w makara boyu · D_pw ' ...
                'makara dizisinin orta çapı · Z_w makara sayısı · d_pin pim çapı · c_w = D_w/D_or · c_p = makara ' ...
                'aralığı/D_w · c_L = L_w/b.'], sizes, count)
            item(['Dinamik yük sayısı (C), aynı rulmanların %90''ının bir milyon devir dayandığı yüktür (ISO ' ...
                '281:2007). Formüldeki 1,1 ve 88 standardın katsayılarıdır (b_m ve f_c). Statik yük sayısı (C_0), ' ...
                'rulmanın kalıcı iz kalmadan taşıyabildiği yükü gösterir (ISO 76:2006).'], ratings)
            item(['Planet aynı anda hem güneşle hem halkayla kavrar. İki kavramanın teğetsel kuvveti pimde toplanır ' ...
                've K_γ ile en yüklü planete göre büyütülür. Planet taşıyıcıyla birlikte dolandığı için merkezkaç ' ...
                'kuvvet de doğar (F_c). Bu kuvvet dişlilerinkine (F_gear) diktir. r_c planet merkezlerinden geçen ' ...
                'dairenin yarıçapı · ω_c taşıyıcının açısal hızı.'], loads)
            item(['Temel ömür (L_10), aynı rulmanların %90''ının ulaştığı ömürdür (ISO 281). Burada planetin ' ...
                'taşıyıcıya göre devriyle hesaplanır (n_p,rel). İlk değer, torkun hep tam olduğu durumun ömrüdür.'], full)
            item(['Görev profili, uçuşun bölümlerini gösterir: her bölümün süre payı (t_j) ve tork payı (τ_j). ' ...
                'Uygulama her bölüm için ayrı bir ömür bulur. Bölümlerin rulmana verdiği hasarı Palmgren-Miner ' ...
                'kuralıyla toplar.'], ...
                life)
            item(['Statik emniyet katsayısı (s_0) en zorlu ana göre hesaplanır (ISO 76:2006). O anda kısa süreli ' ...
                'tork (K_tr) ve aşırı devir (k_os) birlikte etki eder. Merkezkaç kuvvet devrin karesiyle büyür.'], static)
            item(['DN değeri, rulmanın delik çapı ile devrinin çarpımıdır. Rulmanın ne kadar hızlı çalıştığını ' ...
                'gösterir. Planet rulmanında delik yerine pimin çapı, devir yerine aşırı devir kullanılır.'], speed)};
    else
        c = {
            item(['The planet bearing is a cylindrical roller bearing. Its outer race is the bore of the planet, ' ...
                'its inner race the pin of the carrier. The bore is the root diameter of the planet less the ' ...
                'thickness of the rim (h_rim) on each side. Fixed ratios give the sizes of the rollers. D_w roller ' ...
                'diameter · L_w roller length · D_pw mean diameter of the roller set · Z_w number of rollers · ' ...
                'd_pin pin diameter · c_w = D_w/D_or · c_p = roller pitch/D_w · c_L = L_w/b.'], sizes, count)
            item(['The dynamic load rating (C) is the load that 90 % of equal bearings carry for one million turns ' ...
                '(ISO 281:2007). The 1.1 and the 88 in the formula are factors of the standard (b_m and f_c). The ' ...
                'static load rating (C_0) shows the load the bearing carries without lasting dents (ISO 76:2006).'], ratings)
            item(['A planet meshes with the sun and the ring at once. The tangential forces of the two meshes add ' ...
                'on the pin. K_γ raises them to the most heavily loaded planet. The planet travels round with the ' ...
                'carrier, so there is a centrifugal force too (F_c). It is perpendicular to that of the gears ' ...
                '(F_gear). r_c radius of the circle through the planet centres · ω_c angular speed of the carrier.'], loads)
            item(['The basic rating life (L_10) is the life that 90 % of equal bearings reach (ISO 281). Here it is ' ...
                'calculated at the speed of the planet relative to the carrier (n_p,rel). The first value is the ' ...
                'life if the torque were always full.'], full)
            item(['The mission profile shows the parts of a flight: the share of time (t_j) and the share of torque ' ...
                '(τ_j) of each part. The app finds a life for every part. It adds the damage of the parts to the ' ...
                'bearing by the Palmgren-Miner rule.'], life)
            item(['The static safety factor (s_0) is calculated for the hardest moment (ISO 76:2006). The ' ...
                'short-time torque (K_tr) and the overspeed (k_os) then act together. The centrifugal force grows ' ...
                'with the square of the speed.'], static)
            item(['The DN value is the bore of a bearing times its speed. It shows how fast the bearing runs. For ' ...
                'the planet bearing the diameter of the pin takes the place of the bore, and the overspeed that of ' ...
                'the speed.'], ...
                speed)};
    end
    c = reshape(c, 1, []);
end
if ~isempty(tilts)                          % after the life over the mission
    slices = 'ψ = ψ_c + ψ_h,  L_nm ≥ L_10,req';
    if tr
        more = item(['Gerçek rulman tam düz durmaz. Taşıyıcı yük altında burulur ve pim eğilir. Dişler ise planeti ' ...
            'düz tutmaya çalışır. Rulman bu yüzden ψ_c kadar eğik çalışır. Gövdenin payı ψ_h buna eklenir. Eğiklik ' ...
            'yükü makaranın bir ucuna toplar. Boşluk (S) büyüdükçe yükü daha az makara taşır. Uygulama bu yüzden ' ...
            'yükü her makaraya ve makaranın 40 dilimine tek tek dağıtır (ISO 16281:2025, bölüm 4.3). Böyle bulunan ' ...
            'ömür L_10r''dir. Her dilimde yağ filmi (κ) ve kir (e_C) de hesaba katılınca L_nm bulunur.'], slices);
    else
        more = item(['A real bearing does not stand quite straight. The carrier winds up under the load and the pin ' ...
            'tilts. The teeth try to keep the planet straight. So the bearing runs with the tilt ψ_c. The part of ' ...
            'the housing, ψ_h, is added. The tilt moves the load to one end of the roller. The larger the clearance ' ...
            '(S), the fewer rollers carry the load. The app therefore spreads the load over every roller and over ' ...
            '40 slices of it (ISO 16281:2025, section 4.3). The life found this way is L_10r. With the oil film (κ) ' ...
            'and the dirt (e_C) in every slice it becomes L_nm.'], slices);
    end
    c = [c(1:5), {more}, c(6:end)];
end
if gearProp
    outer = 'R_prop,outer = k·√(R_gear,1² + R_gear,2²) + F_w·(1 + a_p/L_p) + 1000·M/L_p';
    inner = 'R_prop,inner = k·√(R_gear,1² + R_gear,2²) + F_w·a_p/L_p + 1000·M/L_p';
    if tr
        c{end + 1} = item(['Pervane milinde çark iki rulmanın tam ortasındadır ve ikisini de yükler. Bu yük iki ' ...
            'düzlemde hesaplanır (R_gear,1 ve R_gear,2) ve bileşkesi alınır. Yük torkla büyür. Formüldeki k bunu ' ...
            'gösterir: limit yükte K_tr, anma torkunda 1, görev profilinin bir bölümünde τ_j olur.']);
        c{end + 1} = item(['Pervane dış rulmandan a_p kadar dışarı taşar. Ağırlığı (F_w) ve eğilme momenti (M) iki ' ...
            'rulmanı da yükler. Yönleri bilinmediği için bu yük çarkınkine büyüklüğüyle eklenir. Gerçek yük bu ' ...
            'toplamdan büyük olamaz. Limit yükte ağırlık n_z katına çıkar, moment jiroskopik momenttir (F_w = ' ...
            'n_z·m_p·g ve M = M_gyro). Uçuş boyunca moment 1P momentidir (F_w = m_p·g ve M = M_1P). L_p rulmanlar ' ...
            'arası mesafedir.'], outer, inner);
    else
        c{end + 1} = item(['On the propeller shaft the gear stands midway between the two bearings and loads both. ' ...
            'This load is calculated in two planes (R_gear,1 and R_gear,2), and their resultant is taken. The load ' ...
            'grows with the torque, which the k in the formula shows. It is K_tr at limit load, 1 at the rated ' ...
            'torque and τ_j in a part of the mission profile.']);
        c{end + 1} = item(['The propeller overhangs the outer bearing by a_p. Its weight (F_w) and its bending ' ...
            'moment (M) load both bearings. The directions are not known, so this load is added to that of the gear ' ...
            'by size. The real load cannot be larger than this sum. At limit load the weight counts n_z times, and ' ...
            'the moment is the gyroscopic one (F_w = n_z·m_p·g and M = M_gyro). In flight the moment is the 1P ' ...
            'moment (F_w = m_p·g and M = M_1P). L_p is the bearing span.'], outer, inner);
    end
else
    both = 'R_prop,outer = F_w·(1 + a_p/L_p) + 1000·M/L_p,  R_prop,inner = F_w·a_p/L_p + 1000·M/L_p';
    if tr
        c{end + 1} = item(['Pervane milini iki makaralı rulman taşır. Pervane dış rulmandan a_p kadar dışarı taşar. ' ...
            'Ağırlığı (F_w) ve eğilme momenti (M) iki rulmanı da yükler. Limit yükte ağırlık n_z katına çıkar, ' ...
            'moment de jiroskopik momenttir (F_w = n_z·m_p·g ve M = M_gyro). Uçuş boyunca ağırlık büyümez, moment ' ...
            'de 1P momentidir (F_w = m_p·g ve M = M_1P). L_p rulmanlar arası mesafedir.'], both);
    else
        c{end + 1} = item(['Two roller bearings carry the propeller shaft. The propeller overhangs the outer ' ...
            'bearing by a_p. Its weight (F_w) and its bending moment (M) load both bearings. At limit load the ' ...
            'weight counts n_z times, and the moment is the gyroscopic one (F_w = n_z·m_p·g and M = M_gyro). In ' ...
            'flight the weight stays as it is, and the moment is the 1P moment (F_w = m_p·g and M = M_1P). L_p is ' ...
            'the bearing span.'], both);
    end
end
need = ['P_eq,b = (Σ t_j,b·P_j,b^(p_b))^(1/p_b),  C_req,b = P_eq,b·(60·n_x·L_10,req/10⁶)^(1/p_b),  C_0,req,b = ' ...
    's_0,min·P_0,b'];
if tr
    where = 'Pervane milinde';
    if gear
        where = 'Her milde';
    end
    c{end + 1} = item([where ' iki silindirik makaralı rulman ve bir dört noktadan temaslı bilyalı rulman (QJ) ' ...
        'vardır. Makaralı rulmanlar mile dik yükü taşır. Bilyalı rulman yalnız eksenel yükü taşır, radyal yönde ' ...
        'serbesttir. Uçuş boyunca değişen yük, aynı hasarı veren tek bir eşdeğer yüke çevrilir (P_eq). Gereken ' ...
        'dinamik yük sayısı bu yükten ve istenen ömürden bulunur (ISO 281:2007). Gereken statik yük sayısı limit ' ...
        'yükten bulunur (ISO 76:2006). x mil · b rulman · n_x devir · p_b ömür üssü, makaralıda 10/3 ve bilyalıda 3.'], need);
else
    where = 'The propeller shaft';
    if gear
        where = 'Each shaft';
    end
    c{end + 1} = item([where ' has two cylindrical roller bearings and one four-point contact ball bearing ' ...
        '(QJ). The roller bearings carry the load across the shaft. The ball bearing carries the axial load only ' ...
        'and is free radially. The load that changes over the flight is turned into one equivalent load that does ' ...
        'the same damage (P_eq). The required dynamic load rating follows from it and from the required life (ISO ' ...
        '281:2007). The required static load rating follows from the limit load (ISO 76:2006). x shaft · b bearing ' ...
        '· n_x speed · p_b life exponent, 10/3 for rollers and 3 for balls.'], need);
end
% the 1.07 of a QJ that carries axial load alone: the catalogue rule of bearing_req
why107 = gbd.ui.byLang(lang, ['Dört noktadan temaslı rulman yalnız eksenel yük taşıdığında eşdeğer yük bu yükün ' ...
    '1,07 katıdır. Bu, SKF rulman kataloğunun kuralıdır.'], ['For a four-point contact bearing that carries axial ' ...
        'load alone the equivalent load is 1.07 times that load. This is the rule of the SKF bearing catalogue.']);
if gear
    rollers = 'P_j,roller = τ_j·R_x,  P_0,roller = K_tr·R_x';
    balls = d('P_j,QJ = 1.07·τ_j·F_a,x,  P_0,QJ = K_tr·F_a,x');
    if tr
        c{end + 1} = item(['Dişli millerinde makaralı rulman, daha yüklü taraftaki yükü taşır (R_x). Bilyalı rulman ' ...
            'dişlinin eksenel kuvvetini taşır (F_a,x). ' why107 ' İki yük de görev profilindeki torkla değişir ' ...
            '(t_j,b = t_j).'], rollers, balls);
    else
        c{end + 1} = item(['On the gear shafts the roller bearing carries the load of the more heavily loaded side ' ...
            '(R_x). The ball bearing carries the axial force of the gear (F_a,x). ' why107 ' Both loads change with ' ...
            'the torque of the mission profile (t_j,b = t_j).'], rollers, balls);
    end
end
rest = '';
if ~gear                                    % the 1.07 stands here for the first time
    rest = [' ' why107];
end
if gearProp
    balls = d('P_j,QJ = 1.07·(F_thrust,j + τ_j·F_a,gear),  P_0,QJ = F_thrust + K_tr·F_a,gear');
    if tr
        c{end + 1} = item(['Pervane milinde makaralı rulmanların yükü görev profilinin her bölümünde ayrı ' ...
            'hesaplanır (k = τ_j). Statik yükleri limit yükteki değerlerdir (R_prop,outer,lim ve R_prop,inner,lim). ' ...
            'Bilyalı rulman itkiyi ve çarkın eksenel kuvvetini birlikte taşır. İtkinin süre payları (t_Fj) ' ...
            'torkunkilerle (t_j) aynıdır.' ...
            rest], balls);
    else
        c{end + 1} = item(['On the propeller shaft the load of the roller bearings is found for each part of the ' ...
            'flight (k = τ_j). Their static loads are those at limit load (R_prop,outer,lim and R_prop,inner,lim). ' ...
            'The ball bearing carries the thrust and the axial force of the gear together. The thrust has the same ' ...
            'shares of time (t_Fj) as the torque (t_j).' rest], balls);
    end
else
    balls = d('P_j,QJ = 1.07·F_thrust,j,  P_0,QJ = F_thrust');
    if tr
        c{end + 1} = item(['Pervane milinde makaralı rulmanların yükü uçuş boyunca aynı alınır (R_prop,outer,1g ve ' ...
            'R_prop,inner,1g). Statik yükleri limit yükteki değerlerdir (R_prop,outer,lim ve R_prop,inner,lim). ' ...
            'Bilyalı rulman itkiyi taşır, itki iki yönde de etki edebilir. Her itkinin süre payı t_Fj ile ' ...
            'gösterilir.' rest], balls);
    else
        c{end + 1} = item(['On the propeller shaft the load of the roller bearings stays the same over the flight ' ...
            '(R_prop,outer,1g and R_prop,inner,1g). Their static loads are those at limit load (R_prop,outer,lim ' ...
            'and R_prop,inner,lim). The ball bearing carries the thrust, which can act in either direction. The ' ...
            'share of time of each thrust is t_Fj.' rest], balls);
    end
end
c{end + 1} = item(gbd.ui.byLang(lang, ['Ana rulmanların DN değeri, mil çapı ile aşırı devrin çarpımıdır ve sınırı ' ...
    'aşmamalıdır.'], ['The DN value of the main bearings is the shaft diameter times the overspeed. It must not ' ...
    'exceed its limit.']), 'DN_x = d_o,x·n_x·k_os ≤ DN_max');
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
    d{end + 1} = {[which{1} ': ölçüler ve yük sayıları.'], [which{2} ': sizes and load ratings.'], ...
        {w('D_or'), [w('d_p') ' − 2.5·' w('m') ' − ' ...
            '2·' w('h_rim')], @(v) v(w('d_p')) - 2.5 * v(w('m')) - 2 * v(w('h_rim'))}, ...
        {w('D_w'), ['c_w·' w('D_or')], @(v) v('c_w') * v(w('D_or'))}, ...
        {w('D_pw'), [w('D_or') ' − ' w('D_w')], @(v) v(w('D_or')) - v(w('D_w'))}, ...
        {w('Z_w'), ['⌊π·' w('D_pw') '/(c_p·' w('D_w') ')⌋'], @(v) floor(pi * v(w('D_pw')) / (v('c_p') * v(w('D_w'))))}, ...
        {w('L_w'), ['c_L·b_' st], @(v) v('c_L') * v(['b_' st])}, ...
        {w('d_pin'), [w('D_pw') ' − ' w('D_w')], @(v) v(w('D_pw')) - v(w('D_w'))}, ...
        {w('C'), ['1.1·88·' w('L_w') '^(7/9)·' w('Z_w') '^(3/4)·' w('D_w') '^(29/27)'], ...
         @(v) 1.1 * 88 * v(w('L_w'))^(7/9) * v(w('Z_w'))^(3/4) * v(w('D_w'))^(29/27)}, ...
        {w('C_0'), ['44·(1 − ' w('D_w') '/' w('D_pw') ')·' w('Z_w') '·' w('L_w') '·' w('D_w')], ...
         @(v) 44 * (1 - v(w('D_w')) / v(w('D_pw'))) * v(w('Z_w')) * v(w('L_w')) * v(w('D_w'))}}; %#ok<AGROW>
    d{end + 1} = [{[which{1} ': ömür, statik emniyet katsayısı, DN.'], [which{2} ': life, static safety factor, ' ...
        'DN.'], ...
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
    if isKey(V, w('ψ'))
        d{end + 1} = {[which{1} ': eğiklik.'], [which{2} ': tilt.'], ...
            {w('ψ'), [w('ψ_c') ' + ψ_h'], @(v) v(w('ψ_c')) + v('ψ_h')}}; %#ok<AGROW>
    end
end
top = {'M_gyro', @(v) v('M_gyro')};         % the moment at limit load
[~, rule] = gbd.arch.layout.limitMoment(in);
if strcmp(rule, '1P')
    top = {'M_1P', @(v) v('M_1P')};
elseif strcmp(rule, 'sum')
    top = {'(M_gyro + M_1P)', @(v) v('M_gyro') + v('M_1P')};
end
d{end + 1} = {'Pervane milinin rulmanlarına gelen yükler: limit yükte ve uçuş boyunca.', ...
    'Loads on the bearings of the propeller shaft: at limit load and in flight.', ...
    {'F_w,lim', 'n_z·m_p·g', @(v) v('n_z') * v('m_p') * v('g'), 'N'}, ...
    {'R_prop,outer,lim', ['F_w,lim·(1 + a_p/L_p) + 1000·' top{1} '/L_p'], ...
     @(v) v('F_w,lim') * (1 + v('a_p') / v('L_p')) + top{2}(v) * 1e3 / v('L_p')}, ...
    {'R_prop,inner,lim', ['F_w,lim·a_p/L_p + 1000·' top{1} '/L_p'], ...
     @(v) v('F_w,lim') * v('a_p') / v('L_p') + top{2}(v) * 1e3 / v('L_p')}, ...
    {'F_w,1g', 'm_p·g', @(v) v('m_p') * v('g'), 'N'}, ...
    {'R_prop,outer,1g', 'F_w,1g·(1 + a_p/L_p) + 1000·M_1P/L_p', ...
     @(v) v('F_w,1g') * (1 + v('a_p') / v('L_p')) + v('M_1P') * 1e3 / v('L_p')}, ...
    {'R_prop,inner,1g', 'F_w,1g·a_p/L_p + 1000·M_1P/L_p', ...
     @(v) v('F_w,1g') * v('a_p') / v('L_p') + v('M_1P') * 1e3 / v('L_p')}};
if gearProp                                 % with the gear's share, k = K_tr and 1
    d{end} = {'Pervane milinin rulmanlarına gelen yükler, çarkınkiler de içinde: limit yükte ve uçuş boyunca.', ...
        'Loads on the bearings of the propeller shaft, those of the gear included: at limit load and in flight.', ...
        {'F_w,lim', 'n_z·m_p·g', @(v) v('n_z') * v('m_p') * v('g'), 'N'}, ...
        {'R_prop,outer,lim', ['K_tr·√(R_gear,1² + R_gear,2²) + F_w,lim·(1 + a_p/L_p) + 1000·' top{1} '/L_p'], ...
         @(v) gearReaction(v, v('K_tr'), v('F_w,lim') * (1 + v('a_p') / v('L_p')) + top{2}(v) * 1e3 / v('L_p'))}, ...
        {'R_prop,inner,lim', ['K_tr·√(R_gear,1² + R_gear,2²) + F_w,lim·a_p/L_p + 1000·' top{1} '/L_p'], ...
         @(v) gearReaction(v, v('K_tr'), v('F_w,lim') * v('a_p') / v('L_p') + top{2}(v) * 1e3 / v('L_p'))}, ...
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
    [asked, hours] = deal('L_10,req/10⁶', @(v) v('L_10,req'));
    if isKey(V, 'a_S,QJ')                   % the steel lengthens the life
        a = 'a_S,CR';
        if endsWith(k, 'QJ')
            a = 'a_S,QJ';
        end
        [asked, hours] = deal(['L_10,req/(' a '·10⁶)'], @(v) v('L_10,req') / v(a));
    end
    reqs{end + 1} = {['C_req,' k], ['P_eq,' k '·(60·n_' x '·' asked ')^(1/' p ')'], ...
        @(v) v(['P_eq,' k]) * (60 * v(['n_' x]) * hours(v) / 1e6)^(1 / v(p))}; %#ok<AGROW>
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
% The equivalent load of main bearing k from its load steps (bearing_req).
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

function c = meaning(V, checks, planets, tilts, in, lang)
n = @(x) gbd.ui.fmt(x, lang);
lives = [{'L_10,mis', 10/3}; reshape([strcat('L_nm', {tilts.name}); {tilts.p}], 2, []).'];
[c, k, margin] = gbd.trace.guideChecks(checks, lang, {}, 'Units', V, 'Lives', lives);
if k > 0
    q = checks(k).quantity;
    pct = gbd.ui.fmt(100 * margin, lang, 'Significant', 2);
    if startsWith(q, 'L_10')
        hours = gbd.ui.fmt(100 * (checks(k).value / checks(k).limit - 1), lang, 'Significant', 2);
        c{end + 1} = sprintf(gbd.ui.byLang(lang, ['Sınırına en yakın kontrol %s. Bu, planet rulmanının ömrüdür. ' ...
            'Payı ömürde %%%s, yükte yalnız %%%s. Çünkü yük biraz artınca ömür çok kısalır. Ömür, diğer ' ...
            'kontrollerle yükteki payıyla karşılaştırılır. Daha büyük bir planet ve daha geniş bir diş rulmanı ' ...
            'büyütür. Daha çok planet pime gelen yükü azaltır.'], ['The check closest to its limit is %s. This is ' ...
            'the life of the planet bearing. Its margin is %s %% in life but only %s %% in load. A small rise of ' ...
            'the load shortens the life a lot. The life is compared with the other checks by its margin in load. A ' ...
            'larger planet and a wider face make the bearing larger. More planets lower the load on each pin.']), q, hours, pct);
    elseif startsWith(q, 'L_nm')
        hours = gbd.ui.fmt(100 * (checks(k).value / checks(k).limit - 1), lang, 'Significant', 2);
        c{end + 1} = sprintf(gbd.ui.byLang(lang, ['Sınırına en yakın kontrol %s. Bu, planet rulmanının eğiklik, ' ...
            'boşluk ve yağ da hesaba katılınca bulunan ömrüdür. Payı ömürde %%%s, yükte yalnız %%%s. Çünkü yük ' ...
            'biraz artınca ömür çok kısalır. Ömür, diğer kontrollerle yükteki payıyla karşılaştırılır.'], ['The ' ...
            'check closest to its limit is %s. This is the life of the planet bearing with tilt, clearance and oil. ' ...
            'Its margin is %s %% in life but only %s %% in load. A small rise of the load shortens the life a lot. ' ...
            'The life is compared with the other checks by its margin in load.']), q, hours, pct);
    else
        if startsWith(q, 's_0')
            how = gbd.ui.byLang(lang, ['Bu, planet rulmanının statik emniyet katsayısıdır. Makaralar uzadıkça, ' ...
                'kalınlaştıkça ve sayıları arttıkça büyür.'], ['This is the static safety factor of the planet ' ...
                'bearing. It grows with longer, thicker and more rollers.']);
        elseif ~startsWith(q, 'DN')
            how = plainMoves(q, lang);
        else
            how = gbd.ui.byLang(lang, ['Bu, bir milin rulmanlarının DN değeridir. Daha ince bir mil ya da daha ' ...
                'düşük bir devir onu düşürür.'], ['This is the DN value of the bearings of a shaft. A thinner shaft ' ...
                'or a lower speed lowers it.']);
        end
        c{end + 1} = sprintf(gbd.ui.byLang(lang, 'Sınırına en yakın kontrol %s (pay %%%s). %s', ...
            'The check closest to its limit is %s (margin %s %%). %s'), q, pct, how);
    end
end
for x = tilts                               % what the tilt, the clearance and the oil cost
    names = struct('tilt', {{'eğiklik', 'the tilt'}}, 'gap', {{'boşluk', 'the clearance'}}, ...
        'oil', {{'yağ', 'the oil'}});
    worst = names.(x.e.worst);
    s = sprintf(gbd.ui.byLang(lang, ['Eğiklik, boşluk ve yağ hesaba katılınca planet rulmanının ömrü L_nm%s = %s h ' ...
        'olur. Bunlar olmasaydı %s h olurdu.'], ['With tilt, clearance and oil the life of the planet bearing is ' ...
        'L_nm%s = %s h. Without them it would be %s h.']), x.name, n(x.e.life), n(x.e.ideal));
    if x.e.factor.(x.e.worst) > 1.05
        s = [s ' ' sprintf(gbd.ui.byLang(lang, 'Ömrü en çok %s kısaltır. O olmasaydı ömür %s h olurdu.', ...
            'What shortens the life most is %s. Without it the life would be %s h.'), ...
            gbd.ui.byLang(lang, worst{:}), n(x.e.without.(x.e.worst)))]; %#ok<AGROW>
    end
    if isnan(x.e.tilt_most)
        more = sprintf(gbd.ui.byLang(lang, 'Gövdeden hiç eğiklik gelmese bile ömür %s h değerine ulaşmaz.', ...
            'Even without any tilt from the housing the life does not reach %s h.'), n(in.L10_req));
    else
        more = sprintf(gbd.ui.byLang(lang, ['Gövdeden gelen eğiklik en çok ψ_h,max%s = %s mrad olabilir. Ömür o ' ...
            'zaman da en az %s h olur.'], ['The housing may add a tilt of at most ψ_h,max%s = %s mrad. The ' ...
            'life then still reaches %s h.']), x.name, n(1000 * x.e.tilt_most), n(in.L10_req));
    end
    c{end + 1} = [s ' ' more]; %#ok<AGROW>
end
profile = cell(1, 0);                       % the bearings that pass only thanks to the profile
least = gbd.arch.stage.leastL10(in);
for p = reshape(planets, 1, [])
    t = tagOf(p);
    if ~all(isKey(V, {['L_10,100' t], ['L_10,mis' t]}))
        continue
    end
    L100 = V(['L_10,100' t]).x;
    Lmis = V(['L_10,mis' t]).x;
    if L100 < least && Lmis >= least
        profile{end + 1} = sprintf('L_10,100%s = %s h', t, n(L100)); %#ok<AGROW>
    elseif Lmis < least
        c{end + 1} = sprintf(gbd.ui.byLang(lang, ['Planet rulmanının ömrü görev profiliyle de yetmez: L_10,mis%s = ' ...
            '%s h, gereken temel ömür %s h.'], ['The life of the planet bearing is too short even with the ' ...
            'mission profile: L_10,mis%s = %s h, the required basic life is %s h.']), t, n(Lmis), n(least)); %#ok<AGROW>
    end
end
if ~isempty(profile)                        % one text for every bearing it holds for
    who = {'Planet rulmanı', 'The planet bearing'};
    if numel(profile) == 2
        who = {'İki planet rulmanı da', 'Both planet bearings'};
    elseif numel(profile) > 2
        who = {'Bu planet rulmanlarının hepsi', 'All these planet bearings'};
    end
    lives = strjoin([{strjoin(profile(1:end - 1), ', ')}, profile(end)], gbd.ui.byLang(lang, ' ve ', ' and '));
    if isscalar(profile)
        lives = profile{1};
    end
    is = 'is';
    if numel(profile) > 1
        is = 'are';
    end
    c{end + 1} = [sprintf(gbd.ui.byLang(lang, ['Tork hep tam olsaydı ömür yetmezdi (%s, gereken temel ömür ' ...
        '%s h). '], ...
        ['If the torque were always full, the life would be too short (%s, the required basic life is %s ' ...
        'h). ']), lives, ...
        n(least)) gbd.ui.byLang(lang, [who{1} ' görev profili sayesinde yeterlidir, çünkü uçuşun bir bölümünde ' ...
            'tork daha küçüktür. Görev profili değişirse sonuç da değişir.'], [who{2} ' ' is ' sufficient thanks to ' ...
        'the mission profile, because the torque is smaller in a part of the flight. Another mission profile ' ...
        'changes the result.'])];
end
c{end + 1} = gbd.ui.byLang(lang, ['Ana rulmanlar için bu adım yalnız gereken yük sayılarını verir (C_req ve ' ...
    'C_0,req). Seçilen rulmanın katalogdaki değerleri bunlardan küçük olmamalıdır. Rulmanlar “Parça modelleri” ' ...
    'sayfasında seçilir.'], ...
    ['For the main bearings this step gives only the required load ratings (C_req and C_0,req). The catalogue ' ...
        'values of the bearing chosen must not be smaller. The bearings are chosen on the page “Part models”.']);
end

function c = next(planets, lang)
% The step the rows feed: mass, through the pin diameters of the planet bearings.
mains = gbd.ui.byLang(lang, 'Ana rulmanların kütlesi millerin çapından bulunur.', ...
    'The mass of the main bearings follows from the shaft diameters.');
if isempty(planets)
    c = {[gbd.ui.byLang(lang, 'mass (Kütle dökümü): bu adımın sonuçları kütleyi etkilemez. ', ...
        'mass (Mass breakdown): the results of this step do not change the mass. ') mains ' ' gbd.ui.byLang(lang, ...
        'Tasarım, bu adımın kontrollerini de geçerse geçerli sayılır.', ...
        'The design counts as valid only if it passes the checks of this step too.')]};
    return
end
pins = arrayfun(@(p) ['d_pin' tagOf(p)], reshape(planets, 1, []), 'UniformOutput', false);
c = {[sprintf(gbd.ui.byLang(lang, 'mass (Kütle dökümü): taşıyıcının pimlerinin kütlesi pim çapından bulunur (%s). ', ...
    'mass (Mass breakdown): the mass of the carrier pins follows from the pin diameter (%s). '), ...
    strjoin(pins, gbd.ui.byLang(lang, ' ve ', ' and '))) mains ' ' gbd.ui.byLang(lang, ...
    'Planet rulmanı, planet kademesinin modülü seçilirken de kontrol edilmiştir.', ...
    'The planet bearing was also checked when the module of the planetary stage was chosen.')]};
end

function s = dnText(planets, lang)
% The DN value of each planet bearing, by its row, is shown but not checked.
rows = arrayfun(@(p) ['DN_planet' tagOf(p)], reshape(planets, 1, []), 'UniformOutput', false);
s = sprintf(gbd.ui.byLang(lang, 'Planet rulmanının DN değeri (%s) yalnız gösterilir, sınırla (DN_max) karşılaştırılmaz.', ...
    'The DN value of the planet bearing (%s) is only shown, it is not compared with the limit (DN_max).'), ...
    strjoin(rows, gbd.ui.byLang(lang, ' ve ', ' and ')));
end

function t = tagOf(p)
% The tag of planetary stage p after a comma ('' for an untagged stage).
t = '';
if ~isempty(p.tag)
    t = [',' p.tag];
end
end

function c = tiltTexts(V, tilts, lang)
% What the life of a planet bearing with tilt, clearance and oil assumes.
n = @(x) gbd.ui.fmt(x, lang);
list = @(f) strjoin(arrayfun(@(x) f(x), tilts, 'UniformOutput', false), '; ');
c = {
    gbd.ui.byLang(lang, ['Planet rulmanının iki ömrü vardır ve ikisi de gereken ömrü sağlamalıdır. L_10,mis ' ...
        'ISO 281''in temel ömrüdür. Yalnız yüke bakar, eğikliği, boşluğu ve yağı hesaba katmaz. L_nm bunları da ' ...
        'hesaba katar (ISO 16281:2025).'], ['The planet bearing has two lives, and both must reach the life ' ...
        'asked for. L_10,mis is the basic life of ISO 281. It looks at the load only, without tilt, clearance and ' ...
        'oil. L_nm includes them too (ISO 16281:2025).'])
    sprintf(gbd.ui.byLang(lang, ['Boşluk: pim ve planet deliği en az %s µm boşluk kalacak biçimde IT4 ' ...
        'toleransıyla taşlanır. Taşlamadan sonra boşluk %s µm olur. Planetin pimden 5 K sıcak olduğu varsayılır. ' ...
        'Ömür en büyük boşlukla hesaplanır.'], ['Clearance: the pin and the planet bore are ground to tolerance ' ...
        'IT4 so that at least %s µm of clearance is left. After grinding it is %s µm. The planet is assumed ' ...
        '5 K hotter than the pin. The life is calculated with the largest clearance.']), n(V('S_0').x), ...
        list(@(x) sprintf('%s–%s', n(x.c.play_um(1)), gbd.ui.fmt(x.c.play_um(2), lang, 'Significant', 2))))
    gbd.ui.byLang(lang, ['Eğiklik: taşıyıcının burulması kiriş hesabıyla bulunur ve 1,7 ile büyütülür. Sonlu ' ...
        'elemanlar hesabı üç tasarımda kirişten 1,46–1,73 kat büyük çıktı. Bu eğikliğin 0,7''si rulmana gider, ' ...
        'kalanını dişler alır. Dişler burulmaya göre taşlanırsa (helis düzeltmesi) rulman daha az eğilir ve ömür ' ...
        'L_nm(ψ=0) değerine yaklaşır. Tasarımda böyle bir düzeltme yoktur.'], ['Tilt: the wind-up of the carrier ' ...
        'is calculated with beams and made 1.7 times larger. The finite element calculation gave 1.46–1.73 times ' ...
        'the beams in three designs. 0.7 of this tilt goes to the bearing, the teeth take the rest. If the teeth ' ...
        'are ground to follow the wind-up (helix correction), the bearing tilts less and the life comes close to ' ...
        'L_nm(ψ=0). The design has no such correction.'])
    sprintf(gbd.ui.byLang(lang, ['Gövdenin payı ψ_h = %s mrad bir varsayımdır. Hesap toplam 1,16 mrad (4 açı ' ...
        'dakikası) eğikliğe kadar geçerlidir.'], ['The part of the housing, ψ_h = %s mrad, is an assumption. ' ...
        'The calculation holds up to a total tilt of 1.16 mrad (4 minutes of arc).']), n(V('ψ_h').x))
    gbd.ui.byLang(lang, ['Makaraların uçları hafifçe inceltilir (ISO 16281:2025, Ek B''deki profil). Düz makarada ' ...
        'uçtaki gerilme yükselir ve ömür kısalır. Bu yüzden profil çizimde ve siparişte yazılıdır.'], ['The rollers ' ...
        'get slightly thinner towards their ends (the profile of ISO 16281:2025, Annex B). In a straight roller the ' ...
        'stress at the ends rises and the life gets shorter. So the profile stands on the drawing and in the order.'])
    sprintf(gbd.ui.byLang(lang, ['Rulmanın %s °C sıcaklıkta çalıştığı varsayılır. Daha sıcakta yağ filmi incelir ve ' ...
        'ömür kısalır. “Sıcaklık ve genleşme” sayfası sıcaklığı hesaplar. Oradaki değeri T_b,max ile karşılaştır.'], ...
        ['The bearing is assumed to run at %s °C. When it is hotter, the oil film gets thinner and the life shorter. ' ...
        'The page “Temperature and expansion” calculates the temperature. Compare it with T_b,max.']), n(V('T_b').x))
    gbd.ui.byLang(lang, ['Planetin ince jantının eğilmesi ve makaraların merkezkaç kuvveti bu ömürde hesaba ' ...
        'katılmaz.'], ['The bending of the thin planet rim and the centrifugal force of the rollers are not ' ...
        'included in this life.'])}';
end

function c = assumptions(V, planets, tilts, gear, gearProp, lang)
n = @(x) gbd.ui.fmt(x, lang);
c = cell(1, 0);
if ~isempty(planets)
    ratios = cell(1, 0);
    long = false;                           % a roller longer than the standard's factor holds for
    for p = reshape(planets, 1, [])
        t = tagOf(p);
        if all(isKey(V, {['L_w' t], ['D_w' t]}))
            ratios{end + 1} = sprintf('L_w%s/D_w%s = %s', t, t, gbd.ui.fmt(V(['L_w' t]).x / V(['D_w' t]).x, ...
                lang, 'Significant', 2)); %#ok<AGROW>
            long = long || V(['L_w' t]).x > 2.5 * V(['D_w' t]).x;
        end
    end
    ratio = '';
    if ~isempty(ratios)
        ratio = sprintf(gbd.ui.byLang(lang, ' Bu tasarımda %s.', ' In this design %s.'), ...
            strjoin(ratios, gbd.ui.byLang(lang, ' ve ', ' and ')));
        if long && isempty(tilts)           % the slices of L_nm take care of it
            ratio = [ratio gbd.ui.byLang(lang, ' Hesaplanan ömür bu yüzden gerçekte olandan uzun olabilir.', ...
                ' The life calculated can therefore be longer than the real one.')];
        end
    end
    c = {
        gbd.ui.byLang(lang, ['Planet rulmanının ömrü temel ömürdür (ISO 281). Bu ömür yükün ideal dağıldığını ' ...
            'varsayar. Rulmanda boşluk ve makaralarda eğiklik yoktur.'], ['The life of the planet bearing is the ' ...
            'basic rating life (ISO 281). It assumes an ideal load distribution. There is no clearance in the ' ...
            'bearing and no tilt of the rollers.'])
        [gbd.ui.byLang(lang, ['Dinamik yük sayısı f_c = 88 katsayısıyla hesaplanır. Bu, standardın en büyük ' ...
            'değerine yakındır (ISO 281:2007, bölüm 7.1.1, Tablo 7, PDF s. 22). Tabloda radyal makaralı rulmanın en ' ...
            'büyük değeri 88,8, γ = D_w/D_pw = 0,16 için 88,5. Makaranın boyu çapının 2,5 katını (2,5·D_w) geçerse ' ...
            'standart daha küçük bir katsayı ister.'], ...
            ['The dynamic load rating is calculated with the factor f_c = 88. This is near the largest value of the ' ...
                'standard (ISO 281:2007, section 7.1.1, Table 7, PDF p. 22). The largest value of the table for a ' ...
                'radial roller bearing is 88.8, and 88.5 for γ = D_w/D_pw = 0.16. If a roller is longer than 2.5 ' ...
                'times its diameter (2.5·D_w), the standard asks for a smaller factor.']) ratio]
        gbd.ui.byLang(lang, ['Makaralar doğrudan pimin ve planetin deliğinin üstünde yuvarlanır. Bu yüzeylerin bir ' ...
            'rulman bileziği kadar sert ve düzgün olduğu varsayılır (en az 58 HRC, taşlanmış).'], ['The rollers run ' ...
            'directly on the pin and in the bore of the planet. These surfaces are assumed to be as hard and smooth ' ...
            'as a bearing ring (at least 58 HRC, ground).'])
        gbd.ui.byLang(lang, ['Hesaplanan ömür (L_10) tek bir rulmanındır. Bütün planet rulmanlarının birlikte ' ...
            'dayandığı süre daha kısadır.'], ['The life calculated (L_10) is that of a single bearing. The time all ' ...
            'planet bearings last together is shorter.'])
        gbd.ui.byLang(lang, ['Ömür düzeltme katsayısı 1 alınır (a_ISO = 1). Bu, yağ temizse ve filmi yeterince ' ...
            'kalınsa doğrudur. Yağ yaklaşık 100 °C sıcaklığı geçerse bu beklenemez.'], ['The life modification ' ...
                'factor is taken as 1 (a_ISO = 1). This is right if the oil is clean and its film thick enough. ' ...
                'Above about 100 °C this cannot be expected.'])
        dnText(planets, lang)};
    c = reshape(c, 1, []);
    if ~isempty(tilts)
        c = [tiltTexts(V, tilts, lang), c([2:4, 6])];
    end
end
if ~isempty(planets) || gear || gearProp    % a bearing whose load follows the torque
    c{end + 1} = gbd.ui.byLang(lang, ['Görev profili, torku tasarım torkunun payı olarak verir. Bir bölümün torku ' ...
        'τ_j·T_design olur.'], ['The mission profile gives the torque as a share of the design torque. The torque ' ...
        'of a part is τ_j·T_design.']);
end
c = [c, {
    gbd.ui.byLang(lang, ['Dört noktadan temaslı rulmanın statik yükü için eksenel yükün tamamı alınır. Standart ' ...
        'bunun 0,58 katını ister (ISO 76:2006). Gereken statik yük sayısı bu yüzden standardınkinden büyük çıkar.'], ...
        ['For the static load of the four-point contact bearing the whole axial load is taken. The standard asks ' ...
        'for 0.58 times that (ISO 76:2006). The required static load rating is therefore larger than by the standard.'])
    gbd.ui.byLang(lang, ['Bu adım ana rulman seçmez. Milin çapında yeterli bir rulmanın bulunup bulunmadığını da ' ...
        'araştırmaz.'], ['This step does not choose the main bearings. Nor does it look whether a sufficient ' ...
        'bearing exists for the diameter of the shaft.'])
    sprintf(gbd.ui.byLang(lang, ['DN sınırı (DN_max = %s mm·rpm), yağ püskürtülen havacılık rulmanları içindir.'], ...
        ['The DN limit (DN_max = %s mm·rpm) is that of aircraft bearings with jet lubrication.']), n(V('DN_max').x))}'];
if gearProp
    c{end + 1} = gbd.ui.byLang(lang, ['Pervane milinde çarkın yükü görev profilindeki torkla değişir. Pervanenin ' ...
        'ağırlığı ve 1P momenti her bölümde aynıdır. Dişli kutusunun duruşu ve 1P momentinin yönü girdi değildir. ' ...
        'Bu yüzden iki yük büyüklükleriyle toplanır. Bu, yönden bağımsız bir üst sınırdır. İtki de çarkın eksenel ' ...
        'kuvvetiyle aynı yönde alınır. Tork ve itki için aynı süre payları kullanılır.'], ['On the propeller shaft ' ...
        'the load of the gear changes with the torque of the mission profile. The weight of the propeller and the ' ...
        '1P moment are the same in every part. The attitude of the gearbox and the direction of the 1P moment are ' ...
        'not inputs. The two loads are therefore added by size. This is an upper bound that does not depend on the ' ...
        'direction. The thrust too is taken in the direction of the axial force of the gear. The torque and the ' ...
        'thrust use the same shares of time.']);
end
end

function s = decimals(s, lang)
% The relation s with the decimal comma of the Turkish.
if strcmp(lang, 'tr')
    s = regexprep(s, '(?<=\d)\.(?=\d)', ',');
end
end
