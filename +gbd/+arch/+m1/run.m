function [R, ok, msg, msg_en] = run(S, rec)
%RUN M1 preliminary design (offset helical first stage + planetary stage) with its trace.
%   [R, ok, msg, msg_en] = gbd.arch.m1.run(S, rec)
%
%   S holds the parameter values with the parameter ids as field names
%   (gbd.params.Registry toStruct). rec is the gbd.trace.Recorder that receives the
%   calculation trace (a new one if left out; it must not hold these ids yet, as a
%   recorder takes each id once), one entry per step, in this order:
%     derived.torque   design torque and power, propeller shaft torque, transient torques
%     derived.ratio    target ratio and the ratio window of the tooth search
%     derived.tip      propeller tip Mach numbers against their limits
%     arch.m1.screen   ratio range of M1 (gbd.arch.m1.ratioRange) and the offset axis
%     teeth.rules      (z1, z2, zs, zp, N) sets passing each tooth-count rule in turn
%     stage1           first stage of the design (helical; ISO 6336)
%     stage2           planetary stage of the design (ISO 6336)
%     layout.shafts    shaft diameters, Goodman fatigue and limit-load safeties
%     layout.bearings  planet bearing life, main bearing loads and ratings (ISO 281), DN
%     layout.critical  bending critical speeds
%     mass             mass breakdown and the mass limit m_max_kg
%     select           the selection among the valid designs within the mass limit
%   The legacy search runs once: rgb_search on gbd.arch.m1.toLegacyInputs(S). m_max_kg
%   then filters the valid designs before the selection (the Phase 1 rule, applied to
%   the designs within the limit), as S_H,min and S_F,min filter each design in the
%   legacy sizing. The entries stage1 to mass describe the selected design; when no
%   valid design is within the mass limit they describe the lightest one, whose mass
%   check fails. Every number of an entry comes from the parameters, rgb_inputs, a
%   legacy function output or the adapter's own steps (mapping, screen, rule counts,
%   selection); a symbol the legacy code computes but does not return is defined in the
%   entry note (note_tr, note_en) with its file and line.
%
%   ok is true only when every check of every entry passes. R is then the rgb_search
%   output (in, n_sets, n_designs, designs, best_N, best) with best_N and best selected
%   among the designs within m_max_kg (n_sets, n_designs and designs are those of the
%   search), and msg and msg_en are ''. Otherwise ok is false, R is [], the trace ends
%   with the entry that stopped the run, and msg (Turkish) and msg_en (English) say why
%   with the same numbers, each in the number format of its language (gbd.ui.fmt:
%   Turkish 6,93 and 1.234, English 6.93 and 1,234; ratios and masses with two
%   decimals, check values with five significant digits):
%     - M1 screened out: a target ratio outside gbd.arch.m1.ratioRange or a coaxial
%       propeller axis (message with the allowed ratio range);
%     - no tooth set meets the rules, or no set gives a valid design (with the range);
%     - no valid design within m_max_kg (the limit and the lightest mass);
%     - any other failed check (named);
%     - any error: run never throws, the error text is in the message.

if nargin < 2
    rec = gbd.trace.Recorder();
end
R = [];
ok = false;
msg = '';
msg_en = '';
try
    in = gbd.arch.m1.toLegacyInputs(S);
    [lo, hi] = gbd.arch.m1.ratioRange(in);
    if ~addEntry(torqueEntry(S, in)) || ~addEntry(ratioEntry(in)) || ~addEntry(tipEntry(S)) ...
            || ~addEntry(screenEntry(S, in, lo, hi), @() screenMessage(S, in, lo, hi))
        return
    end
    n = ruleCounts(in);
    if n.gap == 0
        addEntry(teethEntry(in, n, []), @() noSetMessage(in, n, lo, hi));
        return
    end
    found = rgb_search(in);
    if ~addEntry(teethEntry(in, n, found))
        return
    end
    if isempty(found.designs)
        [msg, msg_en] = noDesignMessage(found, lo, hi);
        return
    end
    m = arrayfun(@(d) d.mass.total, found.designs);
    [best, best_N, within] = selectWithinMassLimit(found.designs, m, in);
    if isempty(best)
        [~, k] = min(m);                    % none within m_max_kg: show the lightest
        L = found.designs(k);
    else
        L = best;
    end
    who = designLabel(~isempty(best));
    if ~addEntry(stage1Entry(in, L, who)) || ~addEntry(stage2Entry(in, L, who)) ...
            || ~addEntry(shaftEntry(in, L)) || ~addEntry(bearingEntry(in, L)) ...
            || ~addEntry(criticalEntry(in, L)) ...
            || ~addEntry(massEntry(in, L, who), @() massMessage(L.mass.total, in.m_max)) ...
            || ~addEntry(selectEntry(in, found, m, within, best, best_N))
        return
    end
    R = found;
    R.best_N = best_N;
    R.best = best;
    ok = true;
catch err
    R = [];
    ok = false;
    msg = sprintf('M1 hesabı tamamlanamadı: %s', err.message);
    msg_en = sprintf('The M1 calculation could not be completed: %s', err.message);
end

    function passed = addEntry(e, onFail)
        % Adds trace entry e to rec. When a check of e fails, sets msg and msg_en
        % (onFail, or else a message naming the first failed check) and returns false.
        rec.add(e);
        passed = all([e.checks.pass]);
        if ~passed
            if nargin > 1
                [msg, msg_en] = onFail();
            else
                [msg, msg_en] = checkMessage(e);
            end
        end
    end
end

% ---------------------------------------------------------------- trace entries

function e = torqueEntry(S, in)
inputs = inTable({
    'P_TO',    S.P_TO_kW,      'kW',   'parametre: P_TO_kW'
    'n_out',   S.n_out_rpm,    'rpm',  'parametre: n_out_rpm'
    'n_prop',  S.n_prop_rpm,   'rpm',  'parametre: n_prop_rpm'
    'T_lim',   S.T_lim_Nm,     'N·m',  givenSource('T_lim_Nm', S.T_lim_Nm)
    'K_tr',    S.K_transient,  '–',    'parametre: K_transient'
    });
outputs = outTable({
    'ω_out',          in.n_PT * 2 * pi / 60,    'rad/s'
    'ω_prop',         in.n_prop * 2 * pi / 60,  'rad/s'
    'T_TO',           S.T_TO_Nm,                'N·m'
    'T_design',       in.T_PT,                  'N·m'
    'P_design',       in.P / 1e3,               'kW'
    'T_prop,design',  in.T_prop,                'N·m'
    'T_tr',           in.K_over * in.T_PT,      'N·m'
    'T_prop,tr',      in.K_over * in.T_prop,    'N·m'
    });
note_tr = ['T_design parametre modelinin tasarım torkudur (T_lim verilmediyse T_TO). Dişliler, ' ...
    'miller ve rulmanlar bu torkla boyutlandırılır (toLegacyInputs: T_PT = T_design, ' ...
    'P = P_design). T_prop,design tasarım torkundan gelen pervane mili torkudur ' ...
    '(T_design n_out/n_prop); parametre modelindeki T_prop_Nm ise kalkış gücünden gelir ' ...
    '(1000 P_TO/ω_prop) ve T_lim > T_TO olduğunda T_prop,design''dan küçüktür. T_tr ve ' ...
    'T_prop,tr statik kontrollerin ve sınır yükün torklarıdır.'];
note_en = ['T_design is the design torque of the parameter model (T_TO when T_lim is not given). ' ...
    'The gears, shafts and bearings are sized with it (toLegacyInputs: T_PT = T_design, ' ...
    'P = P_design). T_prop,design is the propeller shaft torque from the design torque ' ...
    '(T_design n_out/n_prop); T_prop_Nm of the parameter model comes from the take-off ' ...
    'power (1000 P_TO/ω_prop) and is smaller than T_prop,design when T_lim > T_TO. T_tr ' ...
    'and T_prop,tr are the torques of the static checks and of the limit load.'];
if isscalar(S.T_lim_Nm) && ~isnan(S.T_lim_Nm) && S.T_lim_Nm < S.T_TO_Nm
    note_tr = [note_tr ' T_lim, T_TO''dan küçük: motor bu tork sınırıyla kalkış gücünü anma ' ...
        'devrinde veremez, yani girdiler birbiriyle çelişir; tasarım torku T_TO''dur.'];
    note_en = [note_en ' T_lim is below T_TO: within this torque limit the engine cannot ' ...
        'deliver the take-off power at its rated speed, so the inputs contradict each other; ' ...
        'the design torque is T_TO.'];
end
unused = gbd.arch.m1.unusedInputs();
note_tr = [note_tr sprintf([' %s bu sürümde (Plan 1) boyutlandırmaya girmez; sonraki ' ...
    'aşamalarda kullanılır.'], listText(unused, 've'))];
note_en = [note_en sprintf(' %s do not enter the sizing in this version (Plan 1); later stages use them.', ...
    listText(unused, 'and'))];
e = entry('derived.torque', 'Tasarım torku, tasarım gücü ve pervane mili torku', ...
    'Design torque, design power and propeller shaft torque', ...
    ['\omega_{out} = \frac{2\pi\,n_{out}}{60},\quad \omega_{prop} = \frac{2\pi\,n_{prop}}{60},\quad ' ...
     'T_{TO} = \frac{1000\,P_{TO}}{\omega_{out}},\quad T_{design} = \max(T_{TO},\, T_{lim}),\quad ' ...
     'P_{design} = \frac{T_{design}\,\omega_{out}}{1000},\quad T_{prop,design} = ' ...
     '\frac{1000\,P_{design}}{\omega_{prop}},\quad T_{tr} = K_{tr}\,T_{design},\quad ' ...
     'T_{prop,tr} = K_{tr}\,T_{prop,design}'], ...
    inputs, outputs, ...
    ['Proje sahibinin kararı (28 Kasım 2026): tasarım torku = max(P/ω, T_lim), ' ...
     'anlık aşırı yük torku = K_tr · tasarım torku'], noChecks(), note_tr, note_en);
end

function e = ratioEntry(in)
inputs = inTable({
    'n_out',   in.n_PT,    'rpm',  'parametre: n_out_rpm'
    'n_prop',  in.n_prop,  'rpm',  'parametre: n_prop_rpm'
    'i_tol',   in.i_tol,   '–',    'varsayım: rgb_inputs.i_tol (SYS-02)'
    });
outputs = outTable({
    'i_target',  in.i_target,                   '–'
    'i_low',     (1 - in.i_tol) * in.i_target,  '–'
    'i_high',    (1 + in.i_tol) * in.i_target,  '–'
    });
e = entry('derived.ratio', 'Hedef dişli oranı ve oran penceresi', ...
    'Target gear ratio and ratio window', ...
    ['i_{target} = \frac{n_{out}}{n_{prop}},\quad i_{low} = (1 - i_{tol})\,i_{target},\quad ' ...
     'i_{high} = (1 + i_{tol})\,i_{target}'], ...
    inputs, outputs, ...
    'Faz 1 raporu bölüm 3 (toplam oran ve tolerans, SYS-02); Lynwander bölüm 9 (planet dişli dizileri)', ...
    noChecks(), ...
    'Bir diş takımının toplam oranı i_low ile i_high arasında olmalıdır (teeth.rules, oran penceresi).', ...
    'The overall ratio of a tooth set must lie between i_low and i_high (teeth.rules, ratio window).');
end

function e = tipEntry(S)
inputs = inTable({
    'D',            S.D_prop_m,          'm',     'parametre: D_prop_m'
    'n_prop',       S.n_prop_rpm,        'rpm',   'parametre: n_prop_rpm'
    'n_cr',         S.n_cruise_pct,      '%',     'parametre: n_cruise_pct'
    'V_cruise',     S.V_cruise_kmh,      'km/h',  'parametre: V_cruise_kmh'
    'h',            S.h_cruise_m,        'm',     'parametre: h_cruise_m'
    'n_out',        S.n_out_rpm,         'rpm',   'parametre: n_out_rpm'
    'M_tip,max',    S.M_tip_max,         '–',     'parametre: M_tip_max'
    'M_tip,0,max',  S.M_tip_static_max,  '–',     givenSource('M_tip_static_max', S.M_tip_static_max)
    'a_0',          gbd.phys.isa(0),     'm/s',   'ISA, deniz seviyesi (gbd.phys.isa)'
    });
outputs = outTable({
    'a',           S.a_cruise_ms,     'm/s'
    'M_tip',       S.M_tip_cruise,    '–'
    'M_tip,0',     S.M_tip_static,    '–'
    'n_prop,max',  S.n_prop_max_rpm,  'rpm'
    'i_min',       S.i_min,           '–'
    });
checks = gbd.trace.check('M_tip', S.M_tip_cruise, '<=', S.M_tip_max);
if ~isnan(S.M_tip_static_max)
    checks = [checks; gbd.trace.check('M_tip,0', S.M_tip_static, '<=', S.M_tip_static_max)];
end
e = entry('derived.tip', 'Pervane uç Mach sayısı (seyirde ve statik)', ...
    'Propeller tip Mach number (cruise and static)', ...
    ['M_{tip} = \frac{\sqrt{(\pi D\,n_{prop}\,(n_{cr}/100)/60)^2 + (V_{cruise}/3.6)^2}}{a} ' ...
     '\le M_{tip,max},\quad M_{tip,0} = \frac{\pi D\,n_{prop}/60}{a_0} \le M_{tip,0,max},\quad ' ...
     'n_{prop,max} = \frac{60\sqrt{(M_{tip,max}\,a)^2 - (V_{cruise}/3.6)^2}}{\pi D\,(n_{cr}/100)},\quad ' ...
     'i_{min} = \frac{n_{out}}{n_{prop,max}}'], ...
    inputs, outputs, ...
    ['ISA (ICAO standart atmosferi, troposfer); Gudmundsson, General Aviation Aircraft Design ' ...
     '2. baskı bölüm 15 (pervane itki modeli: uç hızı ve uç Mach sayısı)'], checks, ...
    ['a, h irtifasında ISA ses hızıdır; a_0 = a(h = 0) (gbd.phys.isa). Bu değerleri parametre ' ...
     'modeli hesaplar (gbd.params.definitions). M_tip,0,max verilmediyse statik uç Mach ' ...
     'kontrolü yapılmaz.'], ...
    ['a is the ISA speed of sound at the altitude h; a_0 = a(h = 0) (gbd.phys.isa). The ' ...
     'parameter model computes these values (gbd.params.definitions). Without M_tip,0,max ' ...
     'the static tip Mach number is not checked.']);
end

function e = screenEntry(S, in, lo, hi)
inputs = inTable({
    'i_target',     in.i_target,          '–',  'iz: derived.ratio'
    'u_1,min',      min(in.u1_range),     '–',  'varsayım: rgb_inputs.u1_range (arama aralığı)'
    'u_1,max',      max(in.u1_range),     '–',  'varsayım: rgb_inputs.u1_range (arama aralığı)'
    'z_s,min',      min(in.zs_range),     '–',  'varsayım: rgb_inputs.zs_range (arama aralığı)'
    'z_s,max',      max(in.zs_range),     '–',  'varsayım: rgb_inputs.zs_range (arama aralığı)'
    'z_p,min',      min(in.zp_range),     '–',  'varsayım: rgb_inputs.zp_range (arama aralığı)'
    'z_p,max',      max(in.zp_range),     '–',  'varsayım: rgb_inputs.zp_range (arama aralığı)'
    'axis_layout',  char(S.axis_layout),  '',   'parametre: axis_layout'
    });
outputs = outTable({
    'i_M1,min',  lo,  '–'
    'i_M1,max',  hi,  '–'
    });
checks = [gbd.trace.check('i_target', in.i_target, '>=', lo)
          gbd.trace.check('i_target', in.i_target, '<=', hi)
          gbd.trace.check('axis_layout = offset (1: evet)', double(strcmp(S.axis_layout, 'offset')), '==', 1)];
e = entry('arch.m1.screen', 'M1 elemesi: oran aralığı ve kaçık pervane ekseni', ...
    'M1 screening: ratio range and offset propeller axis', ...
    ['i_{M1,min} = \frac{\lfloor 1000\,u_{1,min}\,(2 + 2\,z_{p,min}/z_{s,max}) \rfloor}{1000},\quad ' ...
     'i_{M1,max} = \frac{\lceil 1000\,u_{1,max}\,(2 + 2\,z_{p,max}/z_{s,min}) \rceil}{1000},\quad ' ...
     'i_{M1,min} \le i_{target} \le i_{M1,max}'], ...
    inputs, outputs, ...
    'Faz 1 raporu bölüm 3 (diş sayısı arama aralıkları); Lynwander bölüm 9 (planet diş sayısı koşulları)', ...
    checks, ...
    ['M1''in toplam oranı i = u_1 i_2, planet oranı i_2 = 1 + z_r/z_s = 2 + 2 z_p/z_s ' ...
     '(z_r = z_s + 2 z_p). Sınırlar arama aralıklarının uçlarından gelir ve 0.001''e dışa ' ...
     'yuvarlanır; parametre modelinin pervane devri kuralı aynı sınırları kullanır ' ...
     '(gbd.arch.m1.ratioRange). M1 kaçık pervane ekseni ister (axis_layout = offset).'], ...
    ['The overall ratio of M1 is i = u_1 i_2 with the planetary ratio i_2 = 1 + z_r/z_s = ' ...
     '2 + 2 z_p/z_s (z_r = z_s + 2 z_p). The limits come from the ends of the search ' ...
     'ranges, rounded outward to 0.001; the propeller speed rule of the parameter model ' ...
     'uses the same limits (gbd.arch.m1.ratioRange). M1 needs an offset propeller axis ' ...
     '(axis_layout = offset).']);
end

function e = teethEntry(in, n, found)
% found is the rgb_search output, or [] when the rules leave no set to search.
inputs = inTable({
    'i_target',  in.i_target,           '–',      'iz: derived.ratio'
    'i_tol',     in.i_tol,              '–',      'varsayım: rgb_inputs.i_tol (SYS-02)'
    'z_1',       rangeOf(in.z1_range),  '–',      'varsayım: rgb_inputs.z1_range (arama aralığı)'
    'u_1,min',   min(in.u1_range),      '–',      'varsayım: rgb_inputs.u1_range'
    'u_1,max',   max(in.u1_range),      '–',      'varsayım: rgb_inputs.u1_range'
    'z_s',       rangeOf(in.zs_range),  '–',      'varsayım: rgb_inputs.zs_range (arama aralığı)'
    'z_p',       rangeOf(in.zp_range),  '–',      'varsayım: rgb_inputs.zp_range (arama aralığı)'
    'N',         in.N_list,             '–',      'parametre: planet_counts (her biri bir kez)'
    'c_min',     in.tip_clear_min,      'modül',  'varsayım: rgb_inputs.tip_clear_min'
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
e = entry('teeth.rules', ...
    'Diş sayısı kuralları: her kuraldan sırayla geçen (z_1, z_2, z_s, z_p, N) takımları', ...
    'Tooth-count rules: (z_1, z_2, z_s, z_p, N) sets passing each rule in turn', ...
    ['\lceil u_{1,min} z_1 \rceil \le z_2 \le \lfloor u_{1,max} z_1 \rfloor,\quad z_r = z_s + 2 z_p,\quad ' ...
     'i = \frac{z_2}{z_1}\left(1 + \frac{z_r}{z_s}\right):\quad \left|\frac{i}{i_{target}} - 1\right| ' ...
     '\le i_{tol},\quad \gcd(z_1, z_2) = 1,\quad \frac{z_s + z_r}{N} \in \mathbf{Z},\quad ' ...
     '(z_s + z_p)\sin\frac{\pi}{N} - (z_p + 2) \ge c_{min}'], ...
    inputs, outTable(rows), ...
    'Faz 1 raporu bölüm 3; Lynwander bölüm 9 (planet diş sayısı koşulları)', checks, ...
    ['Sayımlar (z_1, z_2, z_s, z_p, N) takımları üzerindendir: her geometrik takım her ' ...
     'planet sayısı için bir kez sayılır. Oran penceresi ve birinci kademe hunting kuralı ' ...
     'N''ye bağlı olmadığından n_space, n_ratio ve n_hunt_1 aynı geometrik takımları her ' ...
     'planet sayısı için yeniden sayar; montaj ve planet boşluğu kuralları N''ye bağlıdır. ' ...
     'z_1, z_2, z_s, z_p ve N arama değişkenleridir; z_2, z_r ve i formüldeki tanımlarından ' ...
     'gelir. n_gap = Σ n_sets, legacy tooth_sets''in bulduğu takım sayısıdır. Kurallar: ' ...
     'tooth_set_check.m:25-41; oran penceresi tooth_sets.m:24-25.'], ...
    ['The counts are over (z_1, z_2, z_s, z_p, N) sets: each geometric set is counted once ' ...
     'for each planet count. The ratio window and the first-stage hunting rule do not ' ...
     'depend on N, so n_space, n_ratio and n_hunt_1 count the same geometric sets again for ' ...
     'each planet count; the assembly and planet gap rules depend on N. z_1, z_2, z_s, z_p ' ...
     'and N are the search variables; z_2, z_r and i follow from their definitions in the ' ...
     'formula. n_gap = Σ n_sets, the number of sets the legacy tooth_sets finds. Rules: ' ...
     'tooth_set_check.m:25-41; ratio window tooth_sets.m:24-25.']);
end

function e = stage1Entry(in, L, who)
t = L.t;  s1 = L.s1;  g = s1.g;  r = s1.r;  rs = s1.rs;
inputs = inTable([
    {'z_1',         t.z1,         '–',    who
     'z_2',         t.z2,         '–',    who
     'T_design',    in.T_PT,      'N·m',  'iz: derived.torque'
     'n_out',       in.n_PT,      'rpm',  'parametre: n_out_rpm'
     'K_tr',        in.K_over,    '–',    'parametre: K_transient (statik kontrol)'
     'β_1',         in.beta1,     '°',    'varsayım: rgb_inputs.beta1'
     'α_n',         in.alpha_n,   '°',    'varsayım: rgb_inputs.alpha_n'
     'ψ_1',         in.psi1,      '–',    'varsayım: rgb_inputs.psi1'
     'm_n dizisi',  in.modules,   'mm',   'varsayım: rgb_inputs.modules (ISO 54)'
     'f_ZCa',       in.f.fZCa,    '–',    'varsayım: rgb_inputs.f.fZCa (ISO 6336-2:2019 Tablo 3)'
     'K_γ',         in.f.Kgam,    '–',    'varsayım: rgb_inputs.f.Kgam (birinci kademede planet yok)'
     'Y_M',         in.f.YM1,     '–',    'varsayım: rgb_inputs.f.YM1'}
    ratingRows(in)]);
outputs = outTable({
    'm_n',       s1.mn,        'mm'
    'b_1',       s1.b,         'mm'
    'd_1',       g.d1,         'mm'
    'd_2',       g.d2,         'mm'
    'a_1',       g.a,          'mm'
    'ε_α',       g.eps_alpha,  '–'
    'ε_β',       g.eps_beta,   '–'
    'v_1',       r.v,          'm/s'
    'F_t1',      r.Ft,         'N'
    'F_r1',      r.Fr,         'N'
    'F_a1',      r.Fa,         'N'
    'Z_H',       r.Z_H,        '–'
    'Z_ε',       r.Z_eps,      '–'
    'Z_β',       r.Z_beta,     '–'
    'Z_B',       r.Z_B,        '–'
    'Z_D',       r.Z_D,        '–'
    'σ_H',       r.sigma_H,    'MPa'
    'S_H',       r.S_H,        '–'
    'K_Fβ',      r.K_Fbeta,    '–'
    'Y_ε',       r.Y_eps,      '–'
    'Y_β',       r.Y_beta,     '–'
    'Y_FS,1',    r.Y_FS1,      '–'
    'Y_FS,2',    r.Y_FS2,      '–'
    'σ_F,1',     r.sigma_F1,   'MPa'
    'σ_F,2',     r.sigma_F2,   'MPa'
    'S_F,1',     r.S_F1,       '–'
    'S_F,2',     r.S_F2,       '–'
    'S_H,st',    rs.S_H,       '–'
    'S_F,1,st',  rs.S_F1,      '–'
    'S_F,2,st',  rs.S_F2,      '–'
    });
checks = [gbd.trace.check('S_H',      r.S_H,   '>=', in.SH_min)
          gbd.trace.check('S_F,1',    r.S_F1,  '>=', in.SF_min)
          gbd.trace.check('S_F,2',    r.S_F2,  '>=', in.SF_min)
          gbd.trace.check('S_H,st',   rs.S_H,  '>=', in.SH_min)
          gbd.trace.check('S_F,1,st', rs.S_F1, '>=', in.SF_min)
          gbd.trace.check('S_F,2,st', rs.S_F2, '>=', in.SF_min)];
e = entry('stage1', 'Birinci kademe (kaçık helisel): en küçük uygun modül, temas ve diş dibi emniyeti', ...
    'First stage (offset helical): smallest passing module, contact and root safety', ...
    ['F_{t1} = \frac{2000\,T_{design}}{d_1},\quad b_1 = \lceil \psi_1 d_1 \rceil,\quad ' ...
     '\sigma_H = Z_H Z_E Z_\varepsilon Z_\beta \sqrt{\frac{F_{t1}}{d_1 b_1}\,\frac{z_1 + z_2}{z_2}\,' ...
     'K_A K_\gamma K_v K_{H\beta} K_{H\alpha}},\quad S_H = \min\left(\frac{\sigma_{Hlim} Z_{NT} ' ...
     'Z_{LvR}}{Z_B\,\sigma_H},\ \frac{\sigma_{Hlim} Z_{NT} Z_{LvR}}{Z_D\,\sigma_H}\right),\quad ' ...
     '\sigma_{F,k} = \frac{F_{t1}}{b_1 m_n}\,Y_{FS,k} Y_\varepsilon Y_\beta\,K_A K_\gamma K_v ' ...
     'K_{F\beta} K_{H\alpha},\quad S_{F,k} = \frac{2\,\sigma_{Flim} Y_{NT} Y_M}{\sigma_{F,k}},\quad k = 1, 2'], ...
    inputs, outputs, gearReference(), checks, ...
    ['k = 1 pinyon, k = 2 çark. m_n listedeki en küçük modüldür: anma torkunda ve statik ' ...
     'kontrolde S_H ≥ S_H,min ve S_F,k ≥ S_F,min (size_stage1.m:18-27). Statik kontrol ' ...
     '(LD-01): aynı formüller K_tr T_design torkuyla, Z_NT yerine Z_NT,st ve Y_NT yerine ' ...
     'Y_NT,st ile (size_stage1.m:15-17, 23). d_1 = z_1 m_n/cos β_1 (gear_geometry.m:32-35); ' ...
     'F_r1 = F_t1 tan α_t, F_a1 = F_t1 tan β_1, tan α_t = tan α_n/cos β_1 ' ...
     '(iso6336_lite.m:49-51, gear_geometry.m:31). Z_H, Z_ε, Z_β, Z_B, Z_D, K_Fβ, Y_ε, Y_β ' ...
     've Y_FS,k iso6336_lite çıktılarıdır (iso6336_lite.m:55-99). gear_steel bu sürümde ' ...
     'yalnız σ_Hlim''i değiştirir; σ_Flim her seçimde rgb_inputs.f.sFlim1 olarak kalır.'], ...
    ['k = 1 pinion, k = 2 gear. m_n is the smallest module of the list with S_H ≥ S_H,min ' ...
     'and S_F,k ≥ S_F,min at the rated torque and in the static check (size_stage1.m:18-27). ' ...
     'Static check (LD-01): the same formulas with the torque K_tr T_design, Z_NT,st for ' ...
     'Z_NT and Y_NT,st for Y_NT (size_stage1.m:15-17, 23). d_1 = z_1 m_n/cos β_1 ' ...
     '(gear_geometry.m:32-35); F_r1 = F_t1 tan α_t, F_a1 = F_t1 tan β_1, tan α_t = ' ...
     'tan α_n/cos β_1 (iso6336_lite.m:49-51, gear_geometry.m:31). Z_H, Z_ε, Z_β, Z_B, Z_D, ' ...
     'K_Fβ, Y_ε, Y_β and Y_FS,k are outputs of iso6336_lite (iso6336_lite.m:55-99). In this ' ...
     'version gear_steel changes only σ_Hlim; σ_Flim stays rgb_inputs.f.sFlim1 for every choice.']);
end

function e = stage2Entry(in, L, who)
t = L.t;  s2 = L.s2;
inputs = inTable([
    {'z_s',           t.zs,                       '–',    who
     'z_p',           t.zp,                       '–',    who
     'z_r',           t.zr,                       '–',    who
     'N',             t.N,                        '–',    who
     'u_1',           t.u1,                       '–',    who
     'T_design',      in.T_PT,                    'N·m',  'iz: derived.torque'
     'n_out',         in.n_PT,                    'rpm',  'parametre: n_out_rpm'
     'K_tr',          in.K_over,                  '–',    'parametre: K_transient (statik kontrol)'
     'K_γ',           in.Kgam(in.N_list == t.N),  '–',    'varsayım: rgb_inputs.Kgam (AGMA 6123-C16 Tablo 7, seviye 3)'
     'ψ_2',           in.psi2,                    '–',    'varsayım: rgb_inputs.psi2'
     'g_post,min',    in.post_gap_min,            'mm',   'varsayım: rgb_inputs.post_gap_min'
     'm dizisi',      in.modules,                 'mm',   'varsayım: rgb_inputs.modules (ISO 54)'
     'Y_M',           in.f.YM1,                   '–',    'varsayım: rgb_inputs.f.YM1 (güneş ve çember)'
     'Y_M,planet',    in.YM_planet,               '–',    'varsayım: rgb_inputs.YM_planet (iki yönlü eğilme)'
     'σ_Hlim,ring',   in.ring_sHlim,              'MPa',  'varsayım: rgb_inputs.ring_sHlim (nitrürlenmiş çember)'
     'σ_Flim,ring',   in.ring_sFlim,              'MPa',  'varsayım: rgb_inputs.ring_sFlim'
     'Z_NT,st,ring',  in.ring_ZNT_static,         '–',    'varsayım: rgb_inputs.ring_ZNT_static'
     'Y_NT,st,ring',  in.ring_YNT_static,         '–',    'varsayım: rgb_inputs.ring_YNT_static'}
    ratingRows(in)]);
rows = {
    'n_s',      L.mid.n,     'rpm'
    'm',        s2.m,        'mm'
    'b_2',      s2.b,        'mm'
    'd_s',      s2.ds,       'mm'
    'd_p',      s2.dp,       'mm'
    'd_r',      s2.dr,       'mm'
    'g_post',   s2.gap,      'mm'
    'n_c',      s2.n_c,      'rpm'
    'n_p,rel',  s2.n_p_rel,  'rpm'
    'F_t2',     s2.Ft_mesh,  'N'
    'v_sp',     s2.r_sp.v,   'm/s'
    };
checks = gbd.trace.check('g_post', s2.gap, '>=', in.post_gap_min);
mesh = {'sp', s2.g_sp, s2.r_sp, s2.rs_sp; 'pr', s2.g_pr, s2.r_pr, s2.rs_pr};
for j = 1:2
    [k, g, r, rs] = mesh{j, :};
    rows = [rows; {    %#ok<AGROW>
        ['z_1,' k],          g.z1,         '–'
        ['z_2,' k],          g.z2,         '–'
        ['d_1,' k],          g.d1,         'mm'
        ['ε_α,' k],          g.eps_alpha,  '–'
        ['Z_H,' k],          r.Z_H,        '–'
        ['Z_ε,' k],          r.Z_eps,      '–'
        ['Z_β,' k],          r.Z_beta,     '–'
        ['Z_B,' k],          r.Z_B,        '–'
        ['Z_D,' k],          r.Z_D,        '–'
        ['σ_H,' k],          r.sigma_H,    'MPa'
        ['S_H,' k],          r.S_H,        '–'
        ['K_Fβ,' k],         r.K_Fbeta,    '–'
        ['Y_ε,' k],          r.Y_eps,      '–'
        ['Y_β,' k],          r.Y_beta,     '–'
        ['Y_FS,1,' k],       r.Y_FS1,      '–'
        ['Y_FS,2,' k],       r.Y_FS2,      '–'
        ['σ_F,1,' k],        r.sigma_F1,   'MPa'
        ['σ_F,2,' k],        r.sigma_F2,   'MPa'
        ['S_F,1,' k],        r.S_F1,       '–'
        ['S_F,2,' k],        r.S_F2,       '–'
        ['S_H,' k ',st'],    rs.S_H,       '–'
        ['S_F,1,' k ',st'],  rs.S_F1,      '–'
        ['S_F,2,' k ',st'],  rs.S_F2,      '–'
        }];
    checks = [checks
              gbd.trace.check(['S_H,' k],          r.S_H,   '>=', in.SH_min)
              gbd.trace.check(['S_F,1,' k],        r.S_F1,  '>=', in.SF_min)
              gbd.trace.check(['S_F,2,' k],        r.S_F2,  '>=', in.SF_min)
              gbd.trace.check(['S_H,' k ',st'],    rs.S_H,  '>=', in.SH_min)
              gbd.trace.check(['S_F,1,' k ',st'],  rs.S_F1, '>=', in.SF_min)
              gbd.trace.check(['S_F,2,' k ',st'],  rs.S_F2, '>=', in.SF_min)]; %#ok<AGROW>
end
e = entry('stage2', 'İkinci kademe (planet): en küçük uygun modül, temas ve diş dibi emniyeti', ...
    'Second stage (planetary): smallest passing module, contact and root safety', ...
    ['n_s = \frac{n_{out}}{u_1},\quad F_{t2} = \frac{2000\,T_{design}\,u_1}{N\,d_s},\quad ' ...
     'b_2 = \lceil \psi_2 \min(d_s, d_p) \rceil,\quad \sigma_{H,j} = Z_{H,j} Z_E Z_{\varepsilon,j} ' ...
     'Z_{\beta,j} \sqrt{\frac{F_{t2}}{d_{1,j}\,b_2}\,\frac{z_{2,j} \pm z_{1,j}}{z_{2,j}}\,' ...
     'K_A K_\gamma K_v K_{H\beta} K_{H\alpha}},\quad S_{H,j} = \min\left(\frac{\sigma_{Hlim,1,j} ' ...
     'Z_{NT} Z_{LvR}}{Z_{B,j}\,\sigma_{H,j}},\ \frac{\sigma_{Hlim,2,j} Z_{NT} Z_{LvR}}' ...
     '{Z_{D,j}\,\sigma_{H,j}}\right),\quad \sigma_{F,k,j} = \frac{F_{t2}}{b_2\,m}\,Y_{FS,k,j} ' ...
     'Y_{\varepsilon,j} Y_{\beta,j}\,K_A K_\gamma K_v K_{F\beta,j} K_{H\alpha},\quad S_{F,k,j} = ' ...
     '\frac{2\,\sigma_{Flim,k,j} Y_{NT} Y_{M,k,j}}{\sigma_{F,k,j}},\quad g_{post} = ' ...
     'm\left[(z_s + z_p)\sin\frac{\pi}{N} - (z_p + 2)\right] \ge g_{post,min}'], ...
    inputs, outTable(rows), gearReference(), checks, ...
    ['j = sp güneş-planet dış teması, 1. dişli küçük olandır (planet_stage.m:39-52); ' ...
     'j = pr planet-çember iç teması, 1. dişli planet, 2. dişli çemberdir ' ...
     '(planet_stage.m:56-64); ± dış temasta +, iç temasta −; k = 1, 2 temasın dişlisi. ' ...
     'σ_Hlim,k,j ve σ_Flim,k,j dişlinin malzemesidir: güneş ve planette σ_Hlim ve σ_Flim, ' ...
     'çemberde σ_Hlim,ring ve σ_Flim,ring. Y_M,k,j planette Y_M,planet, güneşte ve çemberde ' ...
     'Y_M. Çemberin Y_FS''i z = 400 ile hesaplanır; iç temasta Z_B = Z_D = 1 ' ...
     '(iso6336_lite.m:94-99, 122-126). F_t2 temas başına teğetsel yüktür, K_γ''sız ' ...
     '(K_γ formüllerde çarpandır). m listedeki en küçük modüldür: g_post ≥ g_post,min, ' ...
     'dişliler anma torkunda ve statik kontrolde, planet rulmanı da layout.bearings''teki ' ...
     'ölçütlerle geçer (size_stage2.m:20-29). Statik kontrol (LD-01): tork K_tr ile ' ...
     'çarpılır, Z_NT,st ve Y_NT,st; çemberde Z_NT,st,ring ve Y_NT,st,ring ' ...
     '(planet_stage.m:54, 64, 102-111). n_c = n_s/(1 + z_r/z_s), n_p,rel = (n_s − n_c) ' ...
     'z_s/z_p (planet_stage.m:34-36). gear_steel bu sürümde yalnız σ_Hlim''i değiştirir ' ...
     '(güneş ve planet); σ_Flim ile çemberin σ_Hlim,ring ve σ_Flim,ring değerleri ' ...
     'rgb_inputs''taki gibi kalır.'], ...
    ['j = sp is the external sun-planet mesh, gear 1 being the smaller gear ' ...
     '(planet_stage.m:39-52); j = pr is the internal planet-ring mesh, gear 1 the planet ' ...
     'and gear 2 the ring (planet_stage.m:56-64); ± is + for the external and − for the ' ...
     'internal mesh; k = 1, 2 is the gear of the mesh. σ_Hlim,k,j and σ_Flim,k,j are those ' ...
     'of the gear material: σ_Hlim and σ_Flim for the sun and the planet, σ_Hlim,ring and ' ...
     'σ_Flim,ring for the ring. Y_M,k,j is Y_M,planet for the planet and Y_M for the sun ' ...
     'and the ring. The ring takes Y_FS with z = 400; an internal mesh takes Z_B = Z_D = 1 ' ...
     '(iso6336_lite.m:94-99, 122-126). F_t2 is the tangential force per mesh without K_γ ' ...
     '(K_γ is a factor in the formulas). m is the smallest module of the list with ' ...
     'g_post ≥ g_post,min, the gears passing at the rated torque and in the static check and ' ...
     'the planet bearing passing the criteria of layout.bearings (size_stage2.m:20-29). ' ...
     'Static check (LD-01): the torque times K_tr, Z_NT,st and Y_NT,st, and Z_NT,st,ring ' ...
     'and Y_NT,st,ring for the ring (planet_stage.m:54, 64, 102-111). n_c = n_s/(1 + ' ...
     'z_r/z_s), n_p,rel = (n_s − n_c) z_s/z_p (planet_stage.m:34-36). In this version ' ...
     'gear_steel changes only σ_Hlim (sun and planet); σ_Flim and the ring''s σ_Hlim,ring ' ...
     'and σ_Flim,ring stay those of rgb_inputs.']);
end

function e = shaftEntry(in, L)
s1 = L.s1;  r = s1.r;
inputs = inTable({
    'F_t1',           r.Ft,                                    'N',     'iz: stage1'
    'F_r1',           r.Fr,                                    'N',     'iz: stage1'
    'F_a1',           r.Fa,                                    'N',     'iz: stage1'
    'd_1',            s1.g.d1,                                 'mm',    'iz: stage1'
    'd_2',            s1.g.d2,                                 'mm',    'iz: stage1'
    'b_1',            s1.b,                                    'mm',    'iz: stage1'
    'ΔL_1',           in.span1_extra,                          'mm',    'varsayım: rgb_inputs.span1_extra'
    'T_design',       in.T_PT,                                 'N·m',   'iz: derived.torque (giriş mili)'
    'u_1',            L.t.u1,                                  '–',     'iz: stage2 (ara mil torku T_design u_1)'
    'T_prop,design',  in.T_prop,                               'N·m',   'iz: derived.torque (pervane mili)'
    'K_tr',           in.K_over,                               '–',     'parametre: K_transient (sınır yük)'
    'm_p',            in.m_prop,                               'kg',    'parametre: prop_mass_kg'
    'g',              in.g,                                    'm/s²',  'varsayım: rgb_inputs.g'
    'n_z',            in.nz_gyro,                              '–',     'varsayım: rgb_inputs.nz_gyro (LD-05)'
    'M_gyro',         in.M_gyro,                               'N·m',   'parametre: M_gyro_Nm'
    'M_1P',           in.M_1P,                                 'N·m',   'varsayım: rgb_inputs.M_1P'
    'F_thrust',       in.thrust,                               'N',     'parametre: thrust_N'
    'a_p',            in.prop_overhang,                        'mm',    'varsayım: rgb_inputs.prop_overhang'
    'L_p',            in.prop_span,                            'mm',    'varsayım: rgb_inputs.prop_span'
    'S_ut',           in.shaft_su,                             'MPa',   'varsayım: rgb_inputs.shaft_su (AISI 4340)'
    'S_y',            in.shaft_sy,                             'MPa',   'varsayım: rgb_inputs.shaft_sy (AISI 4340)'
    'K_f',            in.Kf,                                   '–',     'varsayım: rgb_inputs.Kf'
    'K_fs',           in.Kfs,                                  '–',     'varsayım: rgb_inputs.Kfs'
    'k_a',            in.ka,                                   '–',     'varsayım: rgb_inputs.ka (taşlanmış yüzey)'
    'k_e',            in.ke,                                   '–',     'varsayım: rgb_inputs.ke (güvenilirlik)'
    'd_i/d_o',        in.shaft_bore,                           '–',     'varsayım: rgb_inputs.shaft_bore'
    'd_o,0',          [in.shaft_d0_stage1, in.shaft_d0_prop],  'mm',    'varsayım: rgb_inputs.shaft_d0_stage1, shaft_d0_prop'
    'Δd_o',           in.shaft_step,                           'mm',    'varsayım: rgb_inputs.shaft_step'
    'd_o,max',        in.shaft_d_max,                          'mm',    'varsayım: rgb_inputs.shaft_d_max'
    'n_f,min',        in.nf_min,                               '–',     'varsayım: rgb_inputs.nf_min'
    'k_ult',          in.ult_factor,                           '–',     'varsayım: rgb_inputs.ult_factor (STR-03)'
    });
rows = {
    'M_in',        L.inp.M,       'N·m'
    'M_mid',       L.mid.M,       'N·m'
    'M_alt,prop',  L.prop.M_alt,  'N·m'
    'M_lim,prop',  L.prop.M_lim,  'N·m'
    };
checks = repmat(gbd.trace.check('x', 0, '>=', 0), 0, 1);
shafts = {'in', L.inp.sh; 'mid', L.mid.sh; 'prop', L.prop.sh};
for j = 1:3
    [x, sh] = shafts{j, :};
    rows = [rows; {    %#ok<AGROW>
        ['d_o,' x],    sh.d_o,        'mm'
        ['d_i,' x],    sh.d_i,        'mm'
        ['σ_a,' x],    sh.sigma_a,    'MPa'
        ['σ_m,' x],    sh.sigma_m,    'MPa'
        ['S_e,' x],    sh.S_e,        'MPa'
        ['σ_lim,' x],  sh.sigma_lim,  'MPa'
        ['n_f,' x],    sh.n_f,        '–'
        ['n_y,' x],    sh.n_yield,    '–'
        ['n_u,' x],    sh.n_ult,      '–'
        }];
    checks = [checks
              gbd.trace.check(['n_f,' x], sh.n_f,     '>=', in.nf_min)
              gbd.trace.check(['n_y,' x], sh.n_yield, '>=', 1)
              gbd.trace.check(['n_u,' x], sh.n_ult,   '>=', 1)]; %#ok<AGROW>
end
e = entry('layout.shafts', 'Miller: en küçük çap, Goodman yorulma ve sınır yük emniyeti', ...
    'Shafts: smallest diameter, Goodman fatigue and limit-load safety', ...
    ['M_{in} = \frac{1}{1000}\sqrt{\left(\frac{F_{t1} L_1}{4}\right)^2 + \left(\frac{F_{r1} L_1}{4} ' ...
     '+ \frac{F_{a1} d_1}{4}\right)^2},\quad M_{mid} = \frac{1}{1000}\sqrt{\left(\frac{F_{t1} L_1}' ...
     '{4}\right)^2 + \left(\frac{F_{r1} L_1}{4} + \frac{F_{a1} d_2}{4}\right)^2},\quad L_1 = b_1 + ' ...
     '\Delta L_1,\quad M_{alt,prop} = M_{1P} + \frac{m_p g\,a_p}{1000},\quad M_{lim,prop} = ' ...
     '\frac{n_z m_p g\,a_p}{1000} + M_{gyro},\quad n_{f,x} = \left(\frac{\sigma_{a,x}}{S_{e,x}} + ' ...
     '\frac{\sigma_{m,x}}{S_{ut}}\right)^{-1} \ge n_{f,min},\quad n_{y,x} = \frac{S_y}{\sigma_{lim,x}} ' ...
     '\ge 1,\quad n_{u,x} = \frac{S_{ut}}{k_{ult}\,\sigma_{lim,x}} \ge 1,\quad x = in, mid, prop'], ...
    inputs, outTable(rows), ...
    'Shigley (10. baskı), Goodman yorulma ölçütü ve Marin katsayıları; Faz 1 raporu bölüm 3 (miller)', ...
    checks, ...
    ['x: giriş (in), ara (mid) ve pervane (prop) milleri. σ_a, σ_m, S_e ve σ_lim ' ...
     'shaft_check çıktılarıdır; tanımları: σ_a = 1000 K_f M/W_b, σ_m = √((F_a/A)² + ' ...
     '3 (1000 K_fs T/W_t)²), S_e = min(0.5 S_ut, 700) k_a k_b k_e, σ_lim = √((1000 M_lim/W_b ' ...
     '+ F_a,lim/A)² + 3 (1000 T_lim/W_t)²); W_b = π (d_o⁴ − d_i⁴)/(32 d_o), W_t = 2 W_b, ' ...
     'A = π (d_o² − d_i²)/4, k_b = 1.24 d_o^−0.107 (d_o ≤ 51 mm) ya da 1.51 d_o^−0.157 ' ...
     '(shaft_check.m:30-48). Yükler: giriş milinde T = T_design, M = M_in, F_a = F_a1; ' ...
     'ara milde T = T_design u_1, M = M_mid, F_a = F_a1; sınır yükte üçünün K_tr katı ' ...
     '(rgb_layout.m:49-50, 114). Pervane milinde T = T_prop,design, M = M_alt,prop, ' ...
     'F_a = F_thrust; sınır yükte K_tr T_prop,design, M_lim,prop ve F_thrust ' ...
     '(rgb_layout.m:56-61). L_1 = b_1 + ΔL_1 (rgb_layout.m:42). d_o, d_o,0''dan Δd_o ' ...
     'adımlarla büyütülür (d_i = (d_i/d_o) d_o); üç ölçütü sağlayan ilk çap seçilir, ' ...
     'd_o,max''ta durulur (size_shaft.m:14-20).'], ...
    ['x: the input (in), intermediate (mid) and propeller (prop) shafts. σ_a, σ_m, S_e ' ...
     'and σ_lim are outputs of shaft_check, defined as σ_a = 1000 K_f M/W_b, σ_m = ' ...
     '√((F_a/A)² + 3 (1000 K_fs T/W_t)²), S_e = min(0.5 S_ut, 700) k_a k_b k_e, σ_lim = ' ...
     '√((1000 M_lim/W_b + F_a,lim/A)² + 3 (1000 T_lim/W_t)²); W_b = π (d_o⁴ − d_i⁴)/(32 d_o), ' ...
     'W_t = 2 W_b, A = π (d_o² − d_i²)/4, k_b = 1.24 d_o^−0.107 (d_o ≤ 51 mm) or ' ...
     '1.51 d_o^−0.157 (shaft_check.m:30-48). Loads: on the input shaft T = T_design, ' ...
     'M = M_in, F_a = F_a1; on the intermediate shaft T = T_design u_1, M = M_mid, ' ...
     'F_a = F_a1; at limit load K_tr times all three (rgb_layout.m:49-50, 114). On the ' ...
     'propeller shaft T = T_prop,design, M = M_alt,prop, F_a = F_thrust; at limit load ' ...
     'K_tr T_prop,design, M_lim,prop and F_thrust (rgb_layout.m:56-61). L_1 = b_1 + ΔL_1 ' ...
     '(rgb_layout.m:42). d_o grows from d_o,0 in steps of Δd_o (d_i = (d_i/d_o) d_o); the ' ...
     'first diameter meeting the three criteria is taken, the search stops at d_o,max ' ...
     '(size_shaft.m:14-20).']);
end

function e = bearingEntry(in, L)
t = L.t;  s2 = L.s2;  b = s2.brg;  prop = L.prop;
inputs = inTable({
    'L_10,req',        in.L10_req,                    'h',       'parametre: L10_req_h'
    's_0,min',         in.s0_min,                     '–',       'varsayım: rgb_inputs.s0_min (STR-02)'
    'DN_max',          in.DN_max,                     'mm·rpm',  'varsayım: rgb_inputs.DN_max'
    'k_os',            in.overspeed,                  '–',       'varsayım: rgb_inputs.overspeed (SYS-04)'
    'K_tr',            in.K_over,                     '–',       'parametre: K_transient (statik yük)'
    't_j',             in.mission(:, 1).',            '–',       'varsayım: rgb_inputs.mission (zaman payları; A-05)'
    'τ_j',             in.mission(:, 2).',            '–',       'varsayım: rgb_inputs.mission (tork payları; A-05)'
    'itki spektrumu',  in.thrust_spectrum,            '–, N',    'parametre: thrust_N; varsayım: rgb_inputs.thrust_spectrum (zaman payı, itki)'
    'D_w/D_or',        in.brg_Dw_ratio,               '–',       'varsayım: rgb_inputs.brg_Dw_ratio'
    'p_w/D_w',         in.brg_pitch,                  '–',       'varsayım: rgb_inputs.brg_pitch'
    'L_w/b_2',         in.brg_Lw_ratio,               '–',       'varsayım: rgb_inputs.brg_Lw_ratio'
    'jant',            in.rim,                        'modül',   'varsayım: rgb_inputs.rim'
    'd_s',             s2.ds,                         'mm',      'iz: stage2'
    'd_p',             s2.dp,                         'mm',      'iz: stage2'
    'm',               s2.m,                          'mm',      'iz: stage2'
    'b_2',             s2.b,                          'mm',      'iz: stage2'
    'F_t2',            s2.Ft_mesh,                    'N',       'iz: stage2'
    'K_γ',             in.Kgam(in.N_list == t.N),     '–',       'iz: stage2'
    'm_planet',        s2.m_planet,                   'kg',      'iz: stage2 (planet_stage: planet ve makaraları)'
    'n_c',             s2.n_c,                        'rpm',     'iz: stage2'
    'n_p,rel',         s2.n_p_rel,                    'rpm',     'iz: stage2'
    'n_in',            L.inp.n,                       'rpm',     'parametre: n_out_rpm (giriş mili)'
    'n_mid',           L.mid.n,                       'rpm',     'iz: stage2 (n_s, ara mil)'
    'n_prop',          in.n_prop,                     'rpm',     'parametre: n_prop_rpm'
    'F_t1',            L.s1.r.Ft,                     'N',       'iz: stage1'
    'F_r1',            L.s1.r.Fr,                     'N',       'iz: stage1'
    'F_a1',            L.s1.r.Fa,                     'N',       'iz: stage1'
    'd_o,in',          L.inp.sh.d_o,                  'mm',      'iz: layout.shafts'
    'd_o,mid',         L.mid.sh.d_o,                  'mm',      'iz: layout.shafts'
    'd_o,prop',        prop.sh.d_o,                   'mm',      'iz: layout.shafts'
    });
rows = {
    'D_or',              b.D_or,          'mm'
    'D_w',               b.D_w,           'mm'
    'D_pw',              b.D_pw,          'mm'
    'Z_w',               b.Z,             '–'
    'L_w',               b.L_w,           'mm'
    'd_pin',             b.d_pin,         'mm'
    'C',                 b.C,             'N'
    'C_0',               b.C0,            'N'
    'F_gear',            b.F_gear,        'N'
    'F_c',               b.F_c,           'N'
    'P_100',             b.P100,          'N'
    'L_10,100',          b.L10_100,       'h'
    'L_10,mis',          b.L10_mission,   'h'
    's_0',               b.s0,            '–'
    'DN_planet',         b.DN,            'mm·rpm'
    'R_in',              L.inp.R,         'N'
    'R_mid',             L.mid.R,         'N'
    'R_prop,outer,lim',  prop.R_out_lim,  'N'
    'R_prop,inner,lim',  prop.R_in_lim,   'N'
    'R_prop,outer,1g',   prop.R_out_1,    'N'
    'R_prop,inner,1g',   prop.R_in_1,     'N'
    };
main = {'in,roller', L.inp.roller; 'in,QJ', L.inp.QJ; 'mid,roller', L.mid.roller; ...
        'mid,QJ', L.mid.QJ; 'prop,QJ', prop.QJ; 'prop,outer', prop.roller_out; ...
        'prop,inner', prop.roller_in};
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
DN = [L.inp.roller.DN, L.mid.roller.DN, prop.QJ.DN];   % the bearings of one shaft share d and n
rows = [rows; {'DN_in', DN(1), 'mm·rpm'; 'DN_mid', DN(2), 'mm·rpm'; 'DN_prop', DN(3), 'mm·rpm'}];
checks = [gbd.trace.check('L_10,mis', b.L10_mission, '>=', in.L10_req)
          gbd.trace.check('s_0',      b.s0,          '>=', in.s0_min)
          gbd.trace.check('DN_in',    DN(1),         '<=', in.DN_max)
          gbd.trace.check('DN_mid',   DN(2),         '<=', in.DN_max)
          gbd.trace.check('DN_prop',  DN(3),         '<=', in.DN_max)];
e = entry('layout.bearings', 'Rulmanlar: planet rulmanı ömrü, ana rulman yükleri ve DN', ...
    'Bearings: planet bearing life, main bearing loads and DN', ...
    ['P_{100} = \sqrt{F_{gear}^2 + F_c^2},\quad L_{10,100} = \left(\frac{C}{P_{100}}\right)^{10/3}' ...
     '\frac{10^6}{60\,n_{p,rel}},\quad \frac{1}{L_{10,mis}} = \sum_j t_j\,\frac{60\,n_{p,rel}}{10^6}' ...
     '\left(\frac{\sqrt{(\tau_j F_{gear})^2 + F_c^2}}{C}\right)^{10/3},\quad L_{10,mis} \ge ' ...
     'L_{10,req},\quad C = 1.1 \cdot 88\,L_w^{7/9} Z_w^{3/4} D_w^{29/27},\quad C_0 = 44\left(1 - ' ...
     '\frac{D_w}{D_{pw}}\right) Z_w L_w D_w,\quad s_0 = \frac{C_0}{\sqrt{(K_{tr} F_{gear})^2 + ' ...
     '(k_{os}^2 F_c)^2}} \ge s_{0,min},\quad P_{eq,b} = \left(\sum_j t_{j,b} P_{j,b}^{\,p_b}\right)^{1/p_b},' ...
     '\quad C_{req,b} = P_{eq,b}\left(\frac{60\,n_x\,L_{10,req}}{10^6}\right)^{1/p_b},\quad DN_x = ' ...
     'd_{o,x}\,n_x\,k_{os} \le DN_{max}'], ...
    inputs, outTable(rows), ...
    'ISO 281:2007, L10 = (C/P)^p; Faz 1 raporu bölüm 3 (planet rulmanı ve ana rulmanlar)', checks, ...
    ['Planet rulmanı: dış bileziği planetin deliğidir; D_or = d_p − 2.5 m − 2 jant m, ' ...
     'D_w = (D_w/D_or) D_or, D_pw = D_or − D_w, Z_w = ⌊π D_pw/((p_w/D_w) D_w)⌋, L_w = ' ...
     '(L_w/b_2) b_2, d_pin = D_pw − D_w (planet_bearing.m:35-40). F_gear = 2 K_γ F_t2, ' ...
     'iki temasın teğetsel yükü; F_c = m_planet r_c ω_c²/1000, r_c = (d_s + d_p)/2, ' ...
     'ω_c = 2π n_c/60 (planet_stage.m:68-72, planet_bearing.m:48-51). Ana rulmanlar b: ' ...
     'in,* giriş milinde (x = in), mid,* ara milde (x = mid), prop,* pervane milinde ' ...
     '(x = prop). P_j,b ve t_j,b rulmanın yük adımları ve zaman paylarıdır: giriş ve ara ' ...
     'mil makaralılarında τ_j R, QJ''lerde 1.07 τ_j F_a1 (radyal serbest), ikisinde de ' ...
     't_j,b = t_j; pervane makaralılarında 1 g tepkisi, tek adım (t_j,b = 1); pervane ' ...
     'QJ''sinde 1.07 kez itki spektrumunun itkileri, t_j,b spektrumun zaman payları ' ...
     '(rgb_layout.m:66-71, 116-119; bearing_req.m:38-53). p_b bearing_req çıktısıdır: ' ...
     'makaralıda 10/3, QJ''de 3. C_0,req,b = s_0,min P_0, P_0 sınır ' ...
     'yükteki statik yük (bearing_req.m:57). Tepkiler: R = √((F_t1/2)² + (F_r1/2 + ' ...
     'F_a1 d/(2 L_1))²), d giriş milinde d_1, ara milde d_2 (rgb_layout.m:111); pervane ' ...
     'milinde R_outer = F_w (1 + a_p/L_p) + 1000 M/L_p, R_inner = F_w a_p/L_p + 1000 M/L_p; ' ...
     'sınır yükte F_w = n_z m_p g, M = M_gyro, 1 g''de F_w = m_p g, M = M_1P ' ...
     '(rgb_layout.m:56-57, 63-66).'], ...
    ['Planet bearing: its outer race is the planet bore; D_or = d_p − 2.5 m − 2 rim m, ' ...
     'D_w = (D_w/D_or) D_or, D_pw = D_or − D_w, Z_w = ⌊π D_pw/((p_w/D_w) D_w)⌋, L_w = ' ...
     '(L_w/b_2) b_2, d_pin = D_pw − D_w (planet_bearing.m:35-40). F_gear = 2 K_γ F_t2, the ' ...
     'tangential loads of the two meshes; F_c = m_planet r_c ω_c²/1000, r_c = (d_s + d_p)/2, ' ...
     'ω_c = 2π n_c/60 (planet_stage.m:68-72, planet_bearing.m:48-51). Main bearings b: ' ...
     'in,* on the input shaft (x = in), mid,* on the intermediate shaft (x = mid), prop,* ' ...
     'on the propeller shaft (x = prop). P_j,b and t_j,b are the load steps and time ' ...
     'shares of the bearing: τ_j R in the rollers of the input and intermediate shafts and ' ...
     '1.07 τ_j F_a1 in their QJs (radially free), both with t_j,b = t_j; the 1 g reaction ' ...
     'in the propeller rollers, one step (t_j,b = 1); 1.07 times the thrusts of the thrust ' ...
     'spectrum in the propeller QJ, t_j,b being the time shares of the spectrum ' ...
     '(rgb_layout.m:66-71, 116-119; bearing_req.m:38-53). p_b is an output of bearing_req: ' ...
     '10/3 for rollers, 3 for QJs. C_0,req,b = s_0,min P_0, P_0 being the static load at limit load ' ...
     '(bearing_req.m:57). Reactions: R = √((F_t1/2)² + (F_r1/2 + F_a1 d/(2 L_1))²), with ' ...
     'd = d_1 on the input and d_2 on the intermediate shaft (rgb_layout.m:111); on the ' ...
     'propeller shaft R_outer = F_w (1 + a_p/L_p) + 1000 M/L_p, R_inner = F_w a_p/L_p + ' ...
     '1000 M/L_p, with F_w = n_z m_p g and M = M_gyro at limit load and F_w = m_p g and ' ...
     'M = M_1P at 1 g (rgb_layout.m:56-57, 63-66).']);
end

function e = criticalEntry(in, L)
prop = L.prop;
n_run = [L.inp.n, L.mid.n, in.n_prop];
n_cr = [L.inp.n_cr, L.mid.n_cr, prop.n_cr];
n_lim = in.ncr_margin * in.n_cont_max * n_run;
inputs = inTable({
    'E',         in.shaft_E,       'MPa',     'varsayım: rgb_inputs.shaft_E'
    'ρ',         in.rho_steel,     'kg/mm³',  'varsayım: rgb_inputs.rho_steel'
    'd_o,in',    L.inp.sh.d_o,     'mm',      'iz: layout.shafts'
    'd_i,in',    L.inp.sh.d_i,     'mm',      'iz: layout.shafts'
    'd_o,mid',   L.mid.sh.d_o,     'mm',      'iz: layout.shafts'
    'd_i,mid',   L.mid.sh.d_i,     'mm',      'iz: layout.shafts'
    'd_o,prop',  prop.sh.d_o,      'mm',      'iz: layout.shafts'
    'd_i,prop',  prop.sh.d_i,      'mm',      'iz: layout.shafts'
    'b_1',       L.s1.b,           'mm',      'iz: stage1'
    'ΔL_1',      in.span1_extra,   'mm',      'varsayım: rgb_inputs.span1_extra'
    'm_d,in',    L.mass.pinion,    'kg',      'iz: mass (m_pinion)'
    'm_d,mid',   L.mass.gear2,     'kg',      'iz: mass (m_gear)'
    'm_p',       in.m_prop,        'kg',      'parametre: prop_mass_kg'
    'L_p',       in.prop_span,     'mm',      'varsayım: rgb_inputs.prop_span'
    'a_p',       in.prop_overhang, 'mm',      'varsayım: rgb_inputs.prop_overhang'
    'k_crit',    in.ncr_margin,    '–',       'varsayım: rgb_inputs.ncr_margin (DYN-01)'
    'k_cont',    in.n_cont_max,    '–',       'varsayım: rgb_inputs.n_cont_max (DYN-01)'
    'n_in',      n_run(1),         'rpm',     'parametre: n_out_rpm (giriş mili)'
    'n_mid',     n_run(2),         'rpm',     'iz: stage2 (n_s, ara mil)'
    'n_prop',    n_run(3),         'rpm',     'parametre: n_prop_rpm'
    });
names = {'in', 'mid', 'prop'};
rows = cell(0, 3);
checks = repmat(gbd.trace.check('x', 0, '>=', 0), 0, 1);
for j = 1:3
    rows = [rows; {['n_crit,' names{j}], n_cr(j), 'rpm'; ['n_lim,' names{j}], n_lim(j), 'rpm'}]; %#ok<AGROW>
    checks = [checks; gbd.trace.check(['n_crit,' names{j}], n_cr(j), '>=', n_lim(j))]; %#ok<AGROW>
end
e = entry('layout.critical', 'Kritik hızlar (eğilme, rijit yataklar)', ...
    'Bending critical speeds (rigid bearings)', ...
    ['\omega_{d,x} = \sqrt{\frac{1000 \cdot 48\,E I_x}{L_1^3\,m_{d,x}}},\quad \omega_{s,x} = ' ...
     '\left(\frac{1000\,\pi}{L_1}\right)^2\sqrt{\frac{10^{-6}\,E I_x}{\mu_x}},\quad ' ...
     '\frac{1}{\omega_{crit,x}^2} = \frac{1}{\omega_{d,x}^2} + \frac{1}{\omega_{s,x}^2}\ ' ...
     '(x = in, mid),\quad \omega_{crit,prop} = \sqrt{\frac{1000 \cdot 3\,E I_{prop}}{a_p^2\,' ...
     '(L_p + a_p)\,m_p}},\quad n_{crit,x} = \frac{60\,\omega_{crit,x}}{2\pi} \ge n_{lim,x} = ' ...
     'k_{crit}\,k_{cont}\,n_x'], ...
    inputs, outTable(rows), ...
    ['Faz 1 raporu bölüm 3 (kritik hız: rijit yataklar, Dunkerley formülü); ' ...
     'turboprop-from-turboshaft gereksinimi DYN-01 (kritik hız payı)'], checks, ...
    ['I_x = π (d_o,x⁴ − d_i,x⁴)/64 [mm⁴]; μ_x = 1000 ρ π (d_o,x² − d_i,x²)/4 [kg/m], ' ...
     'milin kendi kütlesi; L_1 = b_1 + ΔL_1 [mm] (rgb_layout.m:42). I, μ, ω_d, ω_s ve ' ...
     'ω_crit legacy çıktısı değildir (critical_speed.m:19-34); çıktı n_crit''tir. Giriş ve ara mil iki rijit yatak ' ...
     'arasında, ortada dişli diski m_d ile (Dunkerley); pervane mili dış yataktan a_p ' ...
     'taşan pervane kütlesi m_p ile, mil kütlesi ve jiroskopik etki ihmal ' ...
     '(critical_speed.m:28-30). n_lim,x = k_crit k_cont n_x (rgb_layout.m:73, 121).'], ...
    ['I_x = π (d_o,x⁴ − d_i,x⁴)/64 [mm⁴]; μ_x = 1000 ρ π (d_o,x² − d_i,x²)/4 [kg/m], the ' ...
     'shaft''s own mass; L_1 = b_1 + ΔL_1 [mm] (rgb_layout.m:42). I, μ, ω_d, ω_s and ω_crit ' ...
     'are not legacy outputs (critical_speed.m:19-34); the output is n_crit. The input and intermediate shafts lie ' ...
     'between two rigid bearings with the gear disc m_d at mid-span (Dunkerley); the ' ...
     'propeller shaft carries the propeller mass m_p overhung by a_p from the outer ' ...
     'bearing, the shaft mass and the gyroscopic effect neglected (critical_speed.m:28-30). ' ...
     'n_lim,x = k_crit k_cont n_x (rgb_layout.m:73, 121).']);
end

function e = massEntry(in, L, who)
t = L.t;  s1 = L.s1;  s2 = L.s2;  m = L.mass;  env = L.env;
inputs = inTable({
    'd_1',          s1.g.d1,            'mm',      'iz: stage1'
    'd_2',          s1.g.d2,            'mm',      'iz: stage1'
    'b_1',          s1.b,               'mm',      'iz: stage1'
    'd_s',          s2.ds,              'mm',      'iz: stage2'
    'd_p',          s2.dp,              'mm',      'iz: stage2'
    'd_r',          s2.dr,              'mm',      'iz: stage2'
    'm',            s2.m,               'mm',      'iz: stage2'
    'b_2',          s2.b,               'mm',      'iz: stage2'
    'N',            t.N,                '–',       who
    'm_planet',     s2.m_planet,        'kg',      'iz: stage2 (planet ve makaraları)'
    'd_pin',        s2.brg.d_pin,       'mm',      'iz: layout.bearings'
    'd_o,in',       L.inp.sh.d_o,       'mm',      'iz: layout.shafts'
    'd_o,mid',      L.mid.sh.d_o,       'mm',      'iz: layout.shafts'
    'd_o,prop',     L.prop.sh.d_o,      'mm',      'iz: layout.shafts'
    'ρ',            in.rho_steel,       'kg/mm³',  'varsayım: rgb_inputs.rho_steel'
    'ρ_al',         in.rho_al,          'kg/mm³',  'varsayım: rgb_inputs.rho_al (A357 döküm gövde)'
    't_w',          in.housing_wall,    'mm',      'varsayım: rgb_inputs.housing_wall'
    'f_h',          in.housing_factor,  '–',       'varsayım: rgb_inputs.housing_factor (kaburga, flanş, yatak yuvaları)'
    'm_accessory',  in.m_accessory,     'kg',      'varsayım: rgb_inputs.m_accessory'
    's_misc',       in.misc_share,      '–',       'varsayım: rgb_inputs.misc_share'
    'm_max',        in.m_max,           'kg',      'parametre: m_max_kg (SYS-06)'
    });
outputs = outTable({
    'm_pinion',     m.pinion,     'kg'
    'm_gear',       m.gear2,      'kg'
    'm_sun',        m.sun,        'kg'
    'm_planets',    m.planets,    'kg'
    'm_ring',       m.ring,       'kg'
    'm_carrier',    m.carrier,    'kg'
    'm_shafts',     m.shafts,     'kg'
    'm_bearings',   m.bearings,   'kg'
    'm_housing',    m.housing,    'kg'
    'm_accessory',  m.accessory,  'kg'
    'm_misc',       m.misc,       'kg'
    'm_total',      m.total,      'kg'
    'a_1',          env.a,        'mm'
    'D_h',          env.D_h,      'mm'
    'D_z',          env.D_z,      'mm'
    'L_g',          env.L_g,      'mm'
    });
e = entry('mass', 'Kütle dökümü (ana ölçülerden kaba kütle modeli)', ...
    'Mass breakdown (rough model from the main dimensions)', ...
    ['m_{total} = (1 + s_{misc})\,(m_{pinion} + m_{gear} + m_{sun} + m_{planets} + m_{ring} + ' ...
     'm_{carrier} + m_{shafts} + m_{bearings} + m_{housing} + m_{accessory}) \le m_{max},\quad ' ...
     'm_{housing} = \rho_{al}\left[(2 a_1 + \pi D_z)\,L_g + 2\left(\frac{\pi D_z^2}{4} + ' ...
     'a_1 D_z\right)\right] t_w f_h'], ...
    inputs, outputs, ...
    'Faz 1 raporu bölüm 3 (kütle ve seçim: ana ölçülerden kaba kütle modeli)', ...
    gbd.trace.check('m_total', m.total, '<=', in.m_max), ...
    ['Kütle modeli kabadır; parça kütleleri ana ölçülerden gelir (rgb_mass.m:36-69, ' ...
     'rgb_layout.m:76-98). Gövde (döküm alüminyum; et kalınlığı t_w ve katsayı f_h ile), ' ...
     'aksesuar tahrikleri (sabit m_accessory) ve diğer parçalar (sızdırmazlık, jet, boru, ' ...
     'cıvata ve sensörler; alt toplamın s_misc payı) kaba tahmindir. D_z = max(d_2 + 2 m_n, ' ...
     'D_h) + 30, L_g = (b_1 + 60) + (b_2 + 2 t_c + 30) + 200, t_c taşıyıcı plakası ' ...
     '(rgb_layout.m:89-92). m_max_kg (SYS-06) pervane mili ve aksesuar tahrikleriyle ' ...
     'birlikte kuru RGB kütlesidir ve seçimden önce uygulanır: sınırı aşan tasarım ' ...
     'seçilmez. Bu kontrolün geçmesi, sonraki bir aşamanın (4. aşama) tam kutu kütle ' ...
     'modeline kadar geçicidir.'], ...
    ['The mass model is rough; the part masses come from the main dimensions ' ...
     '(rgb_mass.m:36-69, rgb_layout.m:76-98). The housing (cast aluminium, from the wall ' ...
     'thickness t_w and the factor f_h), the accessory drives (a fixed m_accessory) and ' ...
     'the misc parts (seals, jets, tubes, bolts and sensors; the s_misc share of the ' ...
     'subtotal) are rough estimates. D_z = max(d_2 + 2 m_n, D_h) + 30, L_g = (b_1 + 60) + ' ...
     '(b_2 + 2 t_c + 30) + 200, t_c being the carrier plate (rgb_layout.m:89-92). m_max_kg ' ...
     '(SYS-06) is the dry RGB mass with the propeller shaft and the accessory drives and ' ...
     'is applied before the selection: a design above it is not selected. A pass of this ' ...
     'check is provisional until the full-box mass model of a later stage (stage 4).']);
end

function e = selectEntry(in, found, m, within, best, best_N)
t = best.t;
N_of = arrayfun(@(d) d.t.N, found.designs);
m_min = min(m(within));
inputs = inTable({
    'n_designs',  numel(found.designs),  '–',   'arama (rgb_search): geçerli tasarımlar'
    'm_max',      in.m_max,              'kg',  'parametre: m_max_kg'
    'Δm',         in.select_band,        'kg',  'varsayım: rgb_inputs.select_band'
    'i_target',   in.i_target,           '–',   'iz: derived.ratio'
    });
rows = {
    'n_within',  nnz(within),                                '–'
    'm_min',     m_min,                                      'kg'
    'n_band',    nnz(within & m <= m_min + in.select_band),  '–'
    'N',         t.N,                                        '–'
    'z_1',       t.z1,                                       '–'
    'z_2',       t.z2,                                       '–'
    'z_s',       t.zs,                                       '–'
    'z_p',       t.zp,                                       '–'
    'z_r',       t.zr,                                       '–'
    'u_1',       t.u1,                                       '–'
    'i_2',       t.i2,                                       '–'
    'i',         t.i,                                        '–'
    'Δi/i',      t.ratio_error,                              '%'
    'h_sp',      t.hunt_sp,                                  '–'
    'h_pr',      t.hunt_pr,                                  '–'
    'm_total',   best.mass.total,                            'kg'
    };
for j = 1:numel(in.N_list)
    mN = NaN;
    if ~isempty(best_N{j})
        mN = best_N{j}.mass.total;
    end
    rows = [rows; {    %#ok<AGROW>
        sprintf('n_designs,N=%d', in.N_list(j)),  found.n_designs(j),                  '–'
        sprintf('n_within,N=%d', in.N_list(j)),   nnz(within & N_of == in.N_list(j)),  '–'
        sprintf('m_total,N=%d', in.N_list(j)),    mN,                                  'kg'
        }];
end
checks = [gbd.trace.check('n_within', nnz(within), '>=', 1)
          gbd.trace.check('m_total', best.mass.total, '<=', m_min + in.select_band)];
e = entry('select', 'Tasarım seçimi (her planet sayısı için ve genel)', ...
    'Design selection (for each planet count and overall)', ...
    ['m_{min} = \min_{k:\ m_k \le m_{max}} m_k,\quad K = \{k:\ m_k \le m_{max},\ m_k \le m_{min} ' ...
     '+ \Delta m\},\quad k^{*} = \arg\min_{k \in K} \left(1 - h_{sp,k}\,h_{pr,k},\ ' ...
     '\left|\frac{i_k}{i_{target}} - 1\right|,\ m_k\right)'], ...
    inputs, outTable(rows), ...
    'Faz 1 seçim kuralı: en hafif ± 0.5 kg içinde hunting, sonra oran hatası, sonra kütle', checks, ...
    ['Faz 1 seçim kuralı (run_rgb_sizing.m:113-124), seçimden önce m_max_kg ile süzülen ' ...
     'geçerli tasarımlara uygulanır; değerler sözlük sırasıyla karşılaştırılır: önce iki ' ...
     'planet temasında da hunting (h = 1), sonra en küçük oran hatası, sonra kütle. k* ' ...
     'seçilen tasarımdır: h_sp,k* = h_sp, h_pr,k* = h_pr, i_k* = i, m_k* = m_total; ' ...
     'n_within m_k ≤ m_max olan tasarım sayısı, n_band = |K|. Aynı kural her planet sayısı ' ...
     'için ayrıca uygulanır (m_total,N=…; sınır içinde tasarımı olmayan N için değer yoktur, ' ...
     'tire (—) gösterilir).'], ...
    ['The Phase 1 selection rule (run_rgb_sizing.m:113-124), applied to the valid designs ' ...
     'that m_max_kg leaves before the selection; the values are compared in lexicographic ' ...
     'order: hunting teeth in both planet meshes first (h = 1), then the smallest ratio ' ...
     'error, then the mass. k* is the selected design: h_sp,k* = h_sp, h_pr,k* = h_pr, ' ...
     'i_k* = i, m_k* = m_total; n_within counts the designs with m_k ≤ m_max, n_band = |K|. ' ...
     'The same rule is applied for each planet count (m_total,N=…; a planet count without ' ...
     'a design within the limit has no value and shows a dash (—)).']);
end

% ---------------------------------------------------------------- selection

function [best, best_N, within] = selectWithinMassLimit(D, m, in)
% The Phase 1 selection among the valid designs D (masses m) within the mass limit
% m_max, over all and for each planet count of N_list; [] where none is within it.
within = m <= in.m_max;
N_of = arrayfun(@(d) d.t.N, D);
best = phase1Pick(D(within), m(within), in);
best_N = cell(1, numel(in.N_list));
for j = 1:numel(in.N_list)
    k = within & N_of == in.N_list(j);
    best_N{j} = phase1Pick(D(k), m(k), in);
end
end

function L = phase1Pick(D, m, in)
% select_design of run_rgb_sizing (run_rgb_sizing.m:113-124) and rgb_search: the
% lightest design, then within select_band of it hunting teeth in both planet meshes
% first, then the smallest ratio error, then the lower mass.
L = [];
if isempty(D)
    return
end
near = find(m <= min(m) + in.select_band);
key = zeros(numel(near), 3);
for j = 1:numel(near)
    t = D(near(j)).t;
    key(j, :) = [~(t.hunt_sp && t.hunt_pr), abs(t.i / in.i_target - 1), m(near(j))];
end
[~, order] = sortrows(key);
L = D(near(order(1)));
end

% ---------------------------------------------------------------- rule counts

function n = ruleCounts(in)
% Tooth-count sets (z1, z2, zs, zp, N) in the search ranges of in and how many pass each
% rule in turn: the ratio window (the window tooth_sets uses), then hunt_1, assembly_ok
% and the planet tip gap of tooth_set_check. A geometric set counts once for each planet
% count. per_N counts the valid sets of each planet count.
n_space = 0;
n_ratio = 0;
n_hunt = 0;
n_assembly = 0;
per_N = zeros(1, numel(in.N_list));
for z1 = in.z1_range
    for z2 = ceil(in.u1_range(1) * z1) : floor(in.u1_range(2) * z1)
        u1 = z2 / z1;
        for j = 1:numel(in.N_list)
            N = in.N_list(j);
            for zs = in.zs_range
                zp = in.zp_range;
                n_space = n_space + numel(zp);
                i = u1 * (1 + (zs + 2 * zp) / zs);
                for zpk = zp(abs(i / in.i_target - 1) <= in.i_tol)
                    c = tooth_set_check(z1, z2, zs, zpk, N, in);
                    n_ratio = n_ratio + 1;
                    if ~c.hunt_1, continue, end
                    n_hunt = n_hunt + 1;
                    if ~c.assembly_ok, continue, end
                    n_assembly = n_assembly + 1;
                    if c.gap >= in.tip_clear_min
                        per_N(j) = per_N(j) + 1;
                    end
                end
            end
        end
    end
end
n = struct('space', n_space, 'ratio', n_ratio, 'hunt', n_hunt, 'assembly', n_assembly, ...
    'gap', sum(per_N), 'per_N', per_N);
end

% ---------------------------------------------------------------- messages

% Each message writes its numbers in the format of its language (gbd.ui.fmt): counts
% as whole numbers (1.234 and 1,234), ratios and masses with two decimals (two), check
% values with five significant digits.

function [tr, en] = screenMessage(S, in, lo, hi)
tr = {};
en = {};
if ~(in.i_target >= lo && in.i_target <= hi)
    tr{end + 1} = sprintf(['Hedef oran i = n_out_rpm/n_prop_rpm = %s, M1''in izinli oran ' ...
        'aralığının dışında; n_out_rpm ya da n_prop_rpm değiştirin.'], two(in.i_target, 'tr'));
    en{end + 1} = sprintf(['The target ratio i = n_out_rpm/n_prop_rpm = %s is outside the ' ...
        'allowed ratio range of M1; change n_out_rpm or n_prop_rpm.'], two(in.i_target, 'en'));
end
if ~strcmp(S.axis_layout, 'offset')
    tr{end + 1} = sprintf('M1 kaçık eksen ister (axis_layout = %s); eş eksenli mimariler Plan 2''de.', ...
        char(S.axis_layout));
    en{end + 1} = sprintf(['M1 needs an offset propeller axis (axis_layout = %s); coaxial ' ...
        'architectures come in Plan 2.'], char(S.axis_layout));
end
tr = sprintf('%s M1''in izinli oran aralığı: %s – %s.', strjoin(tr, ' '), two(lo, 'tr'), two(hi, 'tr'));
en = sprintf('%s Allowed ratio range of M1: %s – %s.', strjoin(en, ' '), two(lo, 'en'), two(hi, 'en'));
end

function [tr, en] = noSetMessage(in, n, lo, hi)
counts = @(lang) strjoin(arrayfun(@(x) gbd.ui.fmt(x, lang), in.N_list, 'UniformOutput', false), ', ');
num = @(lang) cellfun(@(x) gbd.ui.fmt(x, lang), {n.ratio, n.hunt, n.assembly, n.gap}, ...
    'UniformOutput', false);
c = num('tr');
tr = sprintf(['Hedef oran i = %s için M1''de bütün diş sayısı kurallarını sağlayan takım yok. ' ...
    'Planet sayıları %s; her planet sayısı için ayrı sayılan (z_1, z_2, z_s, z_p, N) ' ...
    'takımlarından oran penceresinden %s, birinci kademe hunting kuralından %s, montaj ' ...
    'kuralından %s, planet boşluğu kuralından %s takım geçti. Planet sayılarını ya da hedef ' ...
    'oranı değiştirin. M1''in izinli oran aralığı: %s – %s.'], two(in.i_target, 'tr'), ...
    counts('tr'), c{:}, two(lo, 'tr'), two(hi, 'tr'));
c = num('en');
en = sprintf(['No tooth set of M1 meets every tooth-count rule for the target ratio ' ...
    'i = %s. Planet counts %s; of the (z_1, z_2, z_s, z_p, N) sets, counted once for ' ...
    'each planet count, %s pass the ratio window, %s the first-stage hunting rule, %s the ' ...
    'assembly rule and %s the planet gap rule. Change the planet counts or the target ' ...
    'ratio. Allowed ratio range of M1: %s – %s.'], two(in.i_target, 'en'), counts('en'), ...
    c{:}, two(lo, 'en'), two(hi, 'en'));
end

function [tr, en] = noDesignMessage(found, lo, hi)
tr = sprintf(['M1: %s diş takımı bulundu, ancak hiçbiri geçerli bir tasarım vermedi (dişli ' ...
    'emniyet katsayıları, planet rulmanı ömrü, mil çapı, DN sınırı ya da kritik hız ' ...
    'sağlanamadı). M1''in izinli oran aralığı: %s – %s.'], gbd.ui.fmt(sum(found.n_sets), 'tr'), ...
    two(lo, 'tr'), two(hi, 'tr'));
en = sprintf(['M1: %s tooth sets found, but none gives a valid design (gear safety ' ...
    'factors, planet bearing life, shaft diameter, DN limit or critical speed not met). ' ...
    'Allowed ratio range of M1: %s – %s.'], gbd.ui.fmt(sum(found.n_sets), 'en'), ...
    two(lo, 'en'), two(hi, 'en'));
end

function [tr, en] = massMessage(m_lightest, m_max)
tr = sprintf(['Kütle sınırı sağlanamıyor: en hafif geçerli tasarım %s kg, m_max_kg = %s kg. ' ...
    'Sınırın altında geçerli tasarım yok; m_max_kg değerini artırın ya da girdileri ' ...
    'değiştirin (kütle modeli kabadır, mass adımına bakın).'], two(m_lightest, 'tr'), two(m_max, 'tr'));
en = sprintf(['The mass limit cannot be met: the lightest valid design is %s kg, ' ...
    'm_max_kg = %s kg. No valid design is within the limit; raise m_max_kg or change ' ...
    'the inputs (the mass model is rough, see the mass step).'], two(m_lightest, 'en'), two(m_max, 'en'));
end

function [tr, en] = checkMessage(e)
% Names the first failed check of trace entry e.
c = e.checks(find(~[e.checks.pass], 1));
tr = sprintf('%s adımında kontrol geçmedi: %s = %s, sınır %s %s.', e.id, c.quantity, ...
    gbd.ui.fmt(c.value, 'tr'), c.op, gbd.ui.fmt(c.limit, 'tr'));
en = sprintf('A check failed in step %s: %s = %s, limit %s %s.', e.id, c.quantity, ...
    gbd.ui.fmt(c.value, 'en'), c.op, gbd.ui.fmt(c.limit, 'en'));
end

function s = two(x, lang)
% A ratio or a mass for a message: two decimals in the number format of lang.
s = gbd.ui.fmt(x, lang, 'Decimals', 2);
end

% ---------------------------------------------------------------- helpers

function e = entry(id, tr, en, tex, inputs, outputs, ref, checks, note_tr, note_en)
e = struct('id', id, 'title_tr', tr, 'title_en', en, 'formula_tex', tex, 'inputs', inputs, ...
    'outputs', outputs, 'reference', ref, 'checks', checks, 'note_tr', note_tr, 'note_en', note_en);
end

function T = inTable(rows)
% rows: one row per input {name, value, unit, source}; the value column stays a cell.
T = table(rows(:, 1), rows(:, 2), rows(:, 3), rows(:, 4), ...
    'VariableNames', {'name', 'value', 'unit', 'source'});
end

function T = outTable(rows)
% rows: one row per output {name, value, unit}; the value column stays a cell.
T = table(rows(:, 1), rows(:, 2), rows(:, 3), 'VariableNames', {'name', 'value', 'unit'});
end

function c = noChecks()
c = repmat(gbd.trace.check('x', 0, '>=', 0), 0, 1);
end

function rows = ratingRows(in)
% Factors of the simplified ISO 6336 rating shared by both stages (rgb_inputs.f).
rows = {
    'K_A',      in.f.KA,       '–',     'varsayım: rgb_inputs.f.KA (ISO 6336-1:2019 Tablo 4)'
    'K_v',      in.f.Kv,       '–',     'varsayım: rgb_inputs.f.Kv'
    'K_Hβ',     in.f.KHb,      '–',     'varsayım: rgb_inputs.f.KHb'
    'K_Hα',     in.f.KHa,      '–',     'varsayım: rgb_inputs.f.KHa'
    'Z_E',      in.f.ZE,       '√MPa',  'varsayım: rgb_inputs.f.ZE'
    'Z_LvR',    in.f.ZLvR,     '–',     'varsayım: rgb_inputs.f.ZLvR'
    'Z_NT',     in.f.ZNT,      '–',     'varsayım: rgb_inputs.f.ZNT'
    'Y_NT',     in.f.YNT,      '–',     'varsayım: rgb_inputs.f.YNT'
    'Z_NT,st',  in.ZNT_static, '–',     'varsayım: rgb_inputs.ZNT_static (statik kontrol)'
    'Y_NT,st',  in.YNT_static, '–',     'varsayım: rgb_inputs.YNT_static (statik kontrol)'
    'σ_Hlim',   in.f.sHlim1,   'MPa',   'parametre: gear_steel'
    'σ_Flim',   in.f.sFlim1,   'MPa',   'varsayım: rgb_inputs.f.sFlim1'
    'S_H,min',  in.SH_min,     '–',     'parametre: SH_min'
    'S_F,min',  in.SF_min,     '–',     'parametre: SF_min'
    };
end

function s = gearReference()
s = ['ISO 6336-2:2019, temas gerilmesi (σ_H); ISO 6336-3:2019, diş dibi gerilmesi (σ_F); ' ...
     'basitleştirilmiş uygulama: Faz 1 raporu bölüm 3'];
end

function s = designLabel(selected)
% Source text of the tooth counts of the design that stage1 to mass describe.
if selected
    s = 'seçilen tasarım (iz: select)';
else
    s = 'en hafif geçerli tasarım (m_max_kg sınırının üstünde; iz: mass)';
end
end

function s = givenSource(id, x)
% Source text of an optional parameter, saying so when it is not given (NaN).
s = ['parametre: ' id];
if isnan(x)
    s = [s ' (verilmedi)'];
end
end

function r = rangeOf(x)
r = [min(x), max(x)];
end

function s = listText(c, word)
% 'a', 'a ve b', 'a, b ve c' (word 've'; 'and' in English)
if numel(c) < 2
    s = strjoin(c, '');
else
    s = [strjoin(c(1:end-1), ', ') ' ' word ' ' c{end}];
end
end
