function [R, ok, msg] = run(S, rec)
%RUN M1 preliminary design (offset helical first stage + planetary stage) with its trace.
%   [R, ok, msg] = gbd.arch.m1.run(S, rec)
%
%   S holds the parameter values with the parameter ids as field names
%   (gbd.params.Registry toStruct). rec is the gbd.trace.Recorder that receives the
%   calculation trace (a new one if left out; it must not hold these ids yet, as a
%   recorder takes each id once), one entry per step, in this order:
%     derived.torque   design torque and power, propeller torque, transient torques
%     derived.ratio    target ratio and the ratio window of the tooth search
%     derived.tip      propeller tip Mach numbers against their limits
%     arch.m1.screen   ratio range of M1 (gbd.arch.m1.ratioRange) and the offset axis
%     teeth.rules      tooth-count sets passing each rule in turn, valid sets per N
%     stage1           first stage of the selected design (helical; ISO 6336)
%     stage2           planetary stage of the selected design (ISO 6336)
%     layout.shafts    shaft diameters, Goodman fatigue and limit-load safeties
%     layout.bearings  planet bearing life, main bearing loads and ratings (ISO 281), DN
%     layout.critical  bending critical speeds
%     mass             mass breakdown and the mass limit
%     select           the selection among the valid designs
%   The legacy search runs once: rgb_search on gbd.arch.m1.toLegacyInputs(S). The
%   entries stage1 to mass describe the selected design R.best; teeth.rules counts the
%   rules with tooth_set_check over the search ranges.
%
%   R is the rgb_search output (in, n_sets, n_designs, designs, best_N, best) and ok is
%   true when a design is selected. ok is false and R is [] when M1 is screened out (a
%   target ratio outside gbd.arch.m1.ratioRange, or a coaxial propeller axis), when no
%   tooth set meets the rules, or when no set gives a valid design. msg then says why,
%   in Turkish and with the allowed ratio range (decimal point, two decimals), and the
%   trace holds the steps up to the one that stopped the run.
%   run never throws: any other error also gives ok = false and R = [], with the error
%   text in msg. With ok true, msg is '' when every check of the trace passes, else it
%   names the checks that fail (the legacy selection does not apply the mass limit
%   m_max_kg; the mass entry checks it).

if nargin < 2
    rec = gbd.trace.Recorder();
end
R = [];
ok = false;
added = {};
try
    in = gbd.arch.m1.toLegacyInputs(S);
    [lo, hi] = gbd.arch.m1.ratioRange(in);
    put(torqueEntry(S, in));
    put(ratioEntry(in));
    put(tipEntry(S));
    screen = put(screenEntry(S, in, lo, hi));
    if ~all([screen.checks.pass])
        msg = screenMessage(S, in, lo, hi);
        return
    end
    n = ruleCounts(in);
    if n.gap == 0
        put(teethEntry(in, n, []));
        msg = noSetMessage(in, n, lo, hi);
        return
    end
    found = rgb_search(in);
    put(teethEntry(in, n, found));
    if isempty(found.best)
        msg = noDesignMessage(found, lo, hi);
        return
    end
    L = found.best;
    put(stage1Entry(in, L));
    put(stage2Entry(in, L));
    put(shaftEntry(in, L));
    put(bearingEntry(in, L));
    put(criticalEntry(in, L));
    put(massEntry(in, L));
    put(selectEntry(in, found));
    R = found;
    ok = true;
    msg = failedChecks(added);
catch err
    R = [];
    ok = false;
    msg = sprintf('M1 hesabı tamamlanamadı: %s', err.message);
end

    function x = put(x)
        % Adds trace entry x to rec and keeps it for the check summary.
        rec.add(x);
        added{end + 1} = x;
    end
end

% ---------------------------------------------------------------- trace entries

function e = torqueEntry(S, in)
w_out = in.n_PT * 2 * pi / 60;
inputs = inTable({
    'P_TO',   S.P_TO_kW,     'kW',  'parametre: P_TO_kW'
    'n_out',  S.n_out_rpm,   'rpm', 'parametre: n_out_rpm'
    'T_lim',  S.T_lim_Nm,    'N·m', givenSource('T_lim_Nm', S.T_lim_Nm)
    'K_tr',   S.K_transient, '–',   'parametre: K_transient'
    'n_prop', S.n_prop_rpm,  'rpm', 'parametre: n_prop_rpm'
    });
outputs = outTable({
    'ω_out',     w_out,                  'rad/s'
    'T_TO',      S.T_TO_Nm,              'N·m'
    'T_design',  in.T_PT,                'N·m'
    'P',         in.P / 1e3,             'kW'
    'T_prop',    in.T_prop,              'N·m'
    'T_tr',      in.K_over * in.T_PT,    'N·m'
    'T_prop,tr', in.K_over * in.T_prop,  'N·m'
    });
e = entry('derived.torque', 'Tasarım torku, tasarım gücü ve pervane torku', ...
    'Design torque, design power and propeller torque', ...
    ['\omega = \frac{2\pi n}{60},\quad T_{TO} = \frac{1000\,P_{TO}}{\omega_{out}},\quad ' ...
     'T_{design} = \max(T_{TO},\, T_{lim}),\quad P = T_{design}\,\omega_{out},\quad ' ...
     'T_{prop} = \frac{P}{\omega_{prop}},\quad T_{tr} = K_{tr}\,T_{design}'], ...
    inputs, outputs, ...
    ['Proje sahibinin kararı (28 Kasım 2026): tasarım torku = max(P/ω, T_lim), ' ...
     'anlık aşırı yük torku = K_tr · tasarım torku'], noChecks());
end

function e = ratioEntry(in)
inputs = inTable({
    'n_out',  in.n_PT,   'rpm', 'parametre: n_out_rpm'
    'n_prop', in.n_prop, 'rpm', 'parametre: n_prop_rpm'
    'i_tol',  in.i_tol,  '–',   'varsayım: rgb_inputs.i_tol (SYS-02)'
    });
outputs = outTable({
    'i_target', in.i_target,                   '–'
    'i_low',    (1 - in.i_tol) * in.i_target,  '–'
    'i_high',   (1 + in.i_tol) * in.i_target,  '–'
    });
e = entry('derived.ratio', 'Hedef dişli oranı ve oran penceresi', ...
    'Target gear ratio and ratio window', ...
    'i_{target} = \frac{n_{out}}{n_{prop}},\quad (1 - i_{tol})\,i_{target} \le i \le (1 + i_{tol})\,i_{target}', ...
    inputs, outputs, ...
    'Faz 1 raporu bölüm 3 (toplam oran ve tolerans, SYS-02); Lynwander bölüm 9 (planet dişli dizileri)', ...
    noChecks());
end

function e = tipEntry(S)
inputs = inTable({
    'D',            S.D_prop_m,          'm',    'parametre: D_prop_m'
    'n_prop',       S.n_prop_rpm,        'rpm',  'parametre: n_prop_rpm'
    'n_cr',         S.n_cruise_pct,      '%',    'parametre: n_cruise_pct'
    'V_cruise',     S.V_cruise_kmh,      'km/h', 'parametre: V_cruise_kmh'
    'h',            S.h_cruise_m,        'm',    'parametre: h_cruise_m'
    'M_tip,max',    S.M_tip_max,         '–',    'parametre: M_tip_max'
    'M_tip,0,max',  S.M_tip_static_max,  '–',    givenSource('M_tip_static_max', S.M_tip_static_max)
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
    ['M_{tip} = \frac{\sqrt{(\pi D\,n_{prop}\,(n_{cr}/100)/60)^2 + V^2}}{a} \le M_{tip,max},\quad ' ...
     'V = \frac{V_{cruise}}{3.6},\quad M_{tip,0} = \frac{\pi D\,n_{prop}/60}{a_0},\quad ' ...
     'n_{prop,max} = \frac{60\sqrt{(M_{tip,max}\,a)^2 - V^2}}{\pi D\,(n_{cr}/100)},\quad ' ...
     'i_{min} = \frac{n_{out}}{n_{prop,max}}'], ...
    inputs, outputs, ...
    ['ISA (ICAO standart atmosferi, troposfer); Gudmundsson, General Aviation Aircraft Design ' ...
     '2. baskı bölüm 15 (pervane itki modeli: uç hızı ve uç Mach sayısı)'], checks);
end

function e = screenEntry(S, in, lo, hi)
inputs = inTable({
    'i_target',     in.i_target,        '–', 'iz: derived.ratio'
    'u_1',          in.u1_range,        '–', 'varsayım: rgb_inputs.u1_range (arama aralığı)'
    'z_s',          rangeOf(in.zs_range), '–', 'varsayım: rgb_inputs.zs_range (arama aralığı)'
    'z_p',          rangeOf(in.zp_range), '–', 'varsayım: rgb_inputs.zp_range (arama aralığı)'
    'axis_layout',  char(S.axis_layout), '',  'parametre: axis_layout'
    });
outputs = outTable({
    'i_M1,min', lo, '–'
    'i_M1,max', hi, '–'
    });
checks = [gbd.trace.check('i_target', in.i_target, '>=', lo)
          gbd.trace.check('i_target', in.i_target, '<=', hi)
          gbd.trace.check('axis_layout = offset (1: evet)', double(strcmp(S.axis_layout, 'offset')), '==', 1)];
e = entry('arch.m1.screen', 'M1 elemesi: oran aralığı ve kaçık pervane ekseni', ...
    'M1 screening: ratio range and offset propeller axis', ...
    ['i = u_1\,i_2,\quad i_2 = 1 + \frac{z_r}{z_s} = 2 + \frac{2\,z_p}{z_s}:\quad ' ...
     'u_{1,min}\left(2 + \frac{2\,z_{p,min}}{z_{s,max}}\right) = i_{M1,min} \le i_{target} ' ...
     '\le i_{M1,max} = u_{1,max}\left(2 + \frac{2\,z_{p,max}}{z_{s,min}}\right)'], ...
    inputs, outputs, ...
    'Faz 1 raporu bölüm 3 (diş sayısı arama aralıkları); Lynwander bölüm 9 (planet diş sayısı koşulları)', ...
    checks);
end

function e = teethEntry(in, n, found)
% found is the rgb_search output, or [] when the rules leave no set to search.
inputs = inTable({
    'i_target', in.i_target,           '–',     'iz: derived.ratio'
    'i_tol',    in.i_tol,              '–',     'varsayım: rgb_inputs.i_tol (SYS-02)'
    'z_1',      rangeOf(in.z1_range),  '–',     'varsayım: rgb_inputs.z1_range (arama aralığı)'
    'u_1',      in.u1_range,           '–',     'varsayım: rgb_inputs.u1_range (z_2 aralığını verir)'
    'z_s',      rangeOf(in.zs_range),  '–',     'varsayım: rgb_inputs.zs_range (arama aralığı)'
    'z_p',      rangeOf(in.zp_range),  '–',     'varsayım: rgb_inputs.zp_range (arama aralığı)'
    'N',        in.N_list,             '–',     'parametre: planet_counts'
    'c_min',    in.tip_clear_min,      'modül', 'varsayım: rgb_inputs.tip_clear_min'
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
e = entry('teeth.rules', 'Diş sayısı kuralları: her kuraldan sırayla geçen takımlar', ...
    'Tooth-count rules: sets passing each rule in turn', ...
    ['i = \frac{z_2}{z_1}\left(1 + \frac{z_r}{z_s}\right),\ z_r = z_s + 2 z_p:\quad ' ...
     '\left|\frac{i}{i_{target}} - 1\right| \le i_{tol},\quad \gcd(z_1, z_2) = 1,\quad ' ...
     '\frac{z_s + z_r}{N} \in \mathbf{Z},\quad (z_s + z_p)\sin\frac{\pi}{N} - (z_p + 2) \ge c_{min}'], ...
    inputs, outTable(rows), ...
    'Faz 1 raporu bölüm 3; Lynwander bölüm 9 (planet diş sayısı koşulları)', checks);
end

function e = stage1Entry(in, L)
t = L.t;  s1 = L.s1;  g = s1.g;  r = s1.r;  rs = s1.rs;
inputs = inTable([
    {'z_1',       t.z1,          '–',   selected()
     'z_2',       t.z2,          '–',   selected()
     'T_design',  in.T_PT,       'N·m', 'iz: derived.torque'
     'n_out',     in.n_PT,       'rpm', 'parametre: n_out_rpm'
     'K_tr',      in.K_over,     '–',   'parametre: K_transient (statik kontrol)'
     'β_1',       in.beta1,      '°',   'varsayım: rgb_inputs.beta1'
     'α_n',       in.alpha_n,    '°',   'varsayım: rgb_inputs.alpha_n'
     'ψ_1',       in.psi1,       '–',   'varsayım: rgb_inputs.psi1'
     'm_n dizisi', in.modules,   'mm',  'varsayım: rgb_inputs.modules (ISO 54)'
     'f_ZCa',     in.f.fZCa,     '–',   'varsayım: rgb_inputs.f.fZCa (ISO 6336-2:2019 Tablo 3)'
     'Y_M',       in.f.YM1,      '–',   'varsayım: rgb_inputs.f.YM1'}
    ratingRows(in)]);
outputs = outTable({
    'm_n',      s1.mn,        'mm'
    'b_1',      s1.b,         'mm'
    'd_1',      g.d1,         'mm'
    'd_2',      g.d2,         'mm'
    'a_1',      g.a,          'mm'
    'ε_α',      g.eps_alpha,  '–'
    'ε_β',      g.eps_beta,   '–'
    'v',        r.v,          'm/s'
    'F_t',      r.Ft,         'N'
    'F_r',      r.Fr,         'N'
    'F_a',      r.Fa,         'N'
    'σ_H',      r.sigma_H,    'MPa'
    'S_H',      r.S_H,        '–'
    'σ_F1',     r.sigma_F1,   'MPa'
    'σ_F2',     r.sigma_F2,   'MPa'
    'S_F1',     r.S_F1,       '–'
    'S_F2',     r.S_F2,       '–'
    'S_H,st',   rs.S_H,       '–'
    'S_F1,st',  rs.S_F1,      '–'
    'S_F2,st',  rs.S_F2,      '–'
    });
checks = [gbd.trace.check('S_H',     r.S_H,   '>=', in.SH_min)
          gbd.trace.check('S_F1',    r.S_F1,  '>=', in.SF_min)
          gbd.trace.check('S_F2',    r.S_F2,  '>=', in.SF_min)
          gbd.trace.check('S_H,st',  rs.S_H,  '>=', in.SH_min)
          gbd.trace.check('S_F1,st', rs.S_F1, '>=', in.SF_min)
          gbd.trace.check('S_F2,st', rs.S_F2, '>=', in.SF_min)];
e = entry('stage1', 'Birinci kademe (kaçık helisel): en küçük uygun modül, temas ve diş dibi emniyeti', ...
    'First stage (offset helical): smallest passing module, contact and root safety', ...
    ['F_t = \frac{2000\,T_{design}}{d_1},\quad b_1 = \lceil \psi_1 d_1 \rceil,\quad ' ...
     '\sigma_H = Z_H Z_E Z_\varepsilon Z_\beta \sqrt{\frac{F_t}{d_1 b_1}\,\frac{u + 1}{u}\,' ...
     'K_A K_v K_{H\beta} K_{H\alpha}},\quad S_H = \frac{\sigma_{Hlim} Z_{NT} Z_{LvR}}{Z_B\,\sigma_H} ' ...
     '\ge S_{H,min},\quad \sigma_F = \frac{F_t}{b_1 m_n}\,Y_{FS} Y_\varepsilon Y_\beta\,' ...
     'K_A K_v K_{F\beta} K_{H\alpha},\quad S_F = \frac{2\,\sigma_{Flim} Y_{NT} Y_M}{\sigma_F} \ge S_{F,min}'], ...
    inputs, outputs, gearReference(), checks);
end

function e = stage2Entry(in, L)
t = L.t;  s2 = L.s2;
inputs = inTable([
    {'z_s',           t.zs,                         '–',   selected()
     'z_p',           t.zp,                         '–',   selected()
     'z_r',           t.zr,                         '–',   selected()
     'N',             t.N,                          '–',   selected()
     'u_1',           t.u1,                         '–',   selected()
     'T_design',      in.T_PT,                      'N·m', 'iz: derived.torque'
     'n_out',         in.n_PT,                      'rpm', 'parametre: n_out_rpm'
     'K_tr',          in.K_over,                    '–',   'parametre: K_transient (statik kontrol)'
     'K_γ',           in.Kgam(in.N_list == t.N),    '–',   'varsayım: rgb_inputs.Kgam (AGMA 6123-C16 Tablo 7, seviye 3)'
     'ψ_2',           in.psi2,                      '–',   'varsayım: rgb_inputs.psi2'
     'g_post,min',    in.post_gap_min,              'mm',  'varsayım: rgb_inputs.post_gap_min'
     'm dizisi',      in.modules,                   'mm',  'varsayım: rgb_inputs.modules (ISO 54)'
     'Y_M,planet',    in.YM_planet,                 '–',   'varsayım: rgb_inputs.YM_planet (iki yönlü eğilme)'
     'σ_Hlim,ring',   in.ring_sHlim,                'MPa', 'varsayım: rgb_inputs.ring_sHlim (nitrürlenmiş çember)'
     'σ_Flim,ring',   in.ring_sFlim,                'MPa', 'varsayım: rgb_inputs.ring_sFlim'
     'Z_NT,st,ring',  in.ring_ZNT_static,           '–',   'varsayım: rgb_inputs.ring_ZNT_static'
     'Y_NT,st,ring',  in.ring_YNT_static,           '–',   'varsayım: rgb_inputs.ring_YNT_static'}
    ratingRows(in)]);
outputs = outTable({
    'T_s',            in.T_PT * t.u1,                         'N·m'
    'n_s',            in.n_PT / t.u1,                         'rpm'
    'm',              s2.m,                                   'mm'
    'b_2',            s2.b,                                   'mm'
    'd_s',            s2.ds,                                  'mm'
    'd_p',            s2.dp,                                  'mm'
    'd_r',            s2.dr,                                  'mm'
    'g_post',         s2.gap,                                 'mm'
    'n_c',            s2.n_c,                                 'rpm'
    'n_p,rel',        s2.n_p_rel,                             'rpm'
    'F_t',            s2.Ft_mesh,                             'N'
    'v_sp',           s2.r_sp.v,                              'm/s'
    'ε_α,sp',         s2.eps_alpha_sp,                        '–'
    'σ_H,sp',         s2.sigma_H_sp,                          'MPa'
    'S_H,sp',         s2.S_H_sp,                              '–'
    'S_F,sun',        s2.S_F_sun,                             '–'
    'S_F,planet,sp',  s2.S_F_planet_sp,                       '–'
    'ε_α,pr',         s2.eps_alpha_pr,                        '–'
    'σ_H,pr',         s2.sigma_H_pr,                          'MPa'
    'S_H,pr',         s2.r_pr.S_H,                            '–'
    'S_H,ring',       s2.S_H_ring,                            '–'
    'S_F,planet,pr',  s2.S_F_planet_pr,                       '–'
    'S_F,ring',       s2.S_F_ring,                            '–'
    'S_H,sp,st',      s2.rs_sp.S_H,                           '–'
    'S_F,sp,st',      min(s2.rs_sp.S_F1, s2.rs_sp.S_F2),      '–'
    'S_H,pr,st',      s2.rs_pr.S_H,                           '–'
    'S_F,pr,st',      min(s2.rs_pr.S_F1, s2.rs_pr.S_F2),      '–'
    });
checks = [gbd.trace.check('g_post',        s2.gap,                             '>=', in.post_gap_min)
          gbd.trace.check('S_H,sp',        s2.S_H_sp,                          '>=', in.SH_min)
          gbd.trace.check('S_F,sun',       s2.S_F_sun,                         '>=', in.SF_min)
          gbd.trace.check('S_F,planet,sp', s2.S_F_planet_sp,                   '>=', in.SF_min)
          gbd.trace.check('S_H,pr',        s2.r_pr.S_H,                        '>=', in.SH_min)
          gbd.trace.check('S_F,planet,pr', s2.S_F_planet_pr,                   '>=', in.SF_min)
          gbd.trace.check('S_F,ring',      s2.S_F_ring,                        '>=', in.SF_min)
          gbd.trace.check('S_H,sp,st',     s2.rs_sp.S_H,                       '>=', in.SH_min)
          gbd.trace.check('S_F,sp,st',     min(s2.rs_sp.S_F1, s2.rs_sp.S_F2),  '>=', in.SF_min)
          gbd.trace.check('S_H,pr,st',     s2.rs_pr.S_H,                       '>=', in.SH_min)
          gbd.trace.check('S_F,pr,st',     min(s2.rs_pr.S_F1, s2.rs_pr.S_F2),  '>=', in.SF_min)];
e = entry('stage2', 'İkinci kademe (planet): en küçük uygun modül, temas ve diş dibi emniyeti', ...
    'Second stage (planetary): smallest passing module, contact and root safety', ...
    ['T_s = T_{design}\,u_1,\quad n_s = \frac{n_{out}}{u_1},\quad F_t = \frac{2000\,T_s}{N\,d_s},\quad ' ...
     'b_2 = \lceil \psi_2 \min(d_s, d_p) \rceil,\quad \sigma_H = Z_H Z_E Z_\varepsilon ' ...
     '\sqrt{\frac{F_t}{d_1 b_2}\,\frac{u \pm 1}{u}\,K_A K_\gamma K_v K_{H\beta} K_{H\alpha}},\quad ' ...
     '\sigma_F = \frac{F_t}{b_2 m}\,Y_{FS} Y_\varepsilon\,K_A K_\gamma K_v K_{F\beta} K_{H\alpha},\quad ' ...
     'S_H \ge S_{H,min},\quad S_F = \frac{2\,\sigma_{Flim} Y_{NT} Y_M}{\sigma_F} \ge S_{F,min},\quad ' ...
     'm\left[(z_s + z_p)\sin\frac{\pi}{N} - (z_p + 2)\right] \ge g_{post,min}'], ...
    inputs, outputs, gearReference(), checks);
end

function e = shaftEntry(in, L)
t = L.t;  s1 = L.s1;  r = s1.r;
sh = {L.inp.sh, L.mid.sh, L.prop.sh};
inputs = inTable({
    'T_design',  in.T_PT,           'N·m', 'iz: derived.torque (giriş mili)'
    'T_s',       in.T_PT * t.u1,    'N·m', 'iz: stage2 (ara mil)'
    'T_prop',    in.T_prop,         'N·m', 'iz: derived.torque (pervane mili)'
    'K_tr',      in.K_over,         '–',   'parametre: K_transient (sınır yük)'
    'F_t',       r.Ft,              'N',   'iz: stage1'
    'F_r',       r.Fr,              'N',   'iz: stage1'
    'F_a',       r.Fa,              'N',   'iz: stage1'
    'b_1',       s1.b,              'mm',  'iz: stage1'
    'ΔL_1',      in.span1_extra,    'mm',  'varsayım: rgb_inputs.span1_extra'
    'm_p',       in.m_prop,         'kg',  'parametre: prop_mass_kg'
    'n_z',       in.nz_gyro,        '–',   'varsayım: rgb_inputs.nz_gyro (LD-05)'
    'M_gyro',    in.M_gyro,         'N·m', 'parametre: M_gyro_Nm'
    'M_1P',      in.M_1P,           'N·m', 'varsayım: rgb_inputs.M_1P'
    'F_thrust',  in.thrust,         'N',   'parametre: thrust_N'
    'a_p',       in.prop_overhang,  'mm',  'varsayım: rgb_inputs.prop_overhang'
    'L_p',       in.prop_span,      'mm',  'varsayım: rgb_inputs.prop_span'
    'S_ut',      in.shaft_su,       'MPa', 'varsayım: rgb_inputs.shaft_su (AISI 4340)'
    'S_y',       in.shaft_sy,       'MPa', 'varsayım: rgb_inputs.shaft_sy (AISI 4340)'
    'K_f',       in.Kf,             '–',   'varsayım: rgb_inputs.Kf'
    'K_fs',      in.Kfs,            '–',   'varsayım: rgb_inputs.Kfs'
    'k_a',       in.ka,             '–',   'varsayım: rgb_inputs.ka (taşlanmış yüzey)'
    'k_e',       in.ke,             '–',   'varsayım: rgb_inputs.ke (güvenilirlik)'
    'd_i/d_o',   in.shaft_bore,     '–',   'varsayım: rgb_inputs.shaft_bore'
    'n_f,min',   in.nf_min,         '–',   'varsayım: rgb_inputs.nf_min'
    'k_ult',     in.ult_factor,     '–',   'varsayım: rgb_inputs.ult_factor (STR-03)'
    });
rows = {
    'L_1',         s1.b + in.span1_extra,  'mm'
    'M_in',        L.inp.M,                'N·m'
    'M_mid',       L.mid.M,                'N·m'
    'M_alt,prop',  L.prop.M_alt,           'N·m'
    'M_lim,prop',  L.prop.M_lim,           'N·m'
    };
checks = repmat(gbd.trace.check('x', 0, '>=', 0), 0, 1);
names = {'in', 'mid', 'prop'};
for j = 1:3
    k = names{j};
    rows = [rows; {    %#ok<AGROW>
        ['d_o,' k],  sh{j}.d_o,      'mm'
        ['d_i,' k],  sh{j}.d_i,      'mm'
        ['n_f,' k],  sh{j}.n_f,      '–'
        ['n_y,' k],  sh{j}.n_yield,  '–'
        ['n_u,' k],  sh{j}.n_ult,    '–'
        }];
    checks = [checks
              gbd.trace.check(['n_f,' k], sh{j}.n_f,     '>=', in.nf_min)
              gbd.trace.check(['n_y,' k], sh{j}.n_yield, '>=', 1)
              gbd.trace.check(['n_u,' k], sh{j}.n_ult,   '>=', 1)]; %#ok<AGROW>
end
e = entry('layout.shafts', 'Miller: en küçük çap, Goodman yorulma ve sınır yük emniyeti', ...
    'Shafts: smallest diameter, Goodman fatigue and limit-load safety', ...
    ['M = \frac{1}{1000}\sqrt{\left(\frac{F_t L_1}{4}\right)^2 + \left(\frac{F_r L_1}{4} + ' ...
     '\frac{F_a r}{2}\right)^2},\quad M_{alt,prop} = M_{1P} + m_p g\,a_p,\quad ' ...
     'M_{lim,prop} = n_z m_p g\,a_p + M_{gyro},\quad n_f = \left(\frac{\sigma_a}{S_e} + ' ...
     '\frac{\sigma_m}{S_{ut}}\right)^{-1} \ge n_{f,min},\quad \sigma_a = \frac{K_f M}{W_b},\quad ' ...
     '\sigma_m = \sqrt{\left(\frac{F_a}{A}\right)^2 + 3\left(\frac{K_{fs} T}{W_t}\right)^2},\quad ' ...
     'S_e = \min(0.5\,S_{ut},\,700)\,k_a k_b k_e,\quad n_y = \frac{S_y}{\sigma_{lim}} \ge 1,\quad ' ...
     'n_u = \frac{S_{ut}}{k_{ult}\,\sigma_{lim}} \ge 1'], ...
    inputs, outTable(rows), ...
    'Shigley (10. baskı), Goodman yorulma ölçütü ve Marin katsayıları; Faz 1 raporu bölüm 3 (miller)', ...
    checks);
end

function e = bearingEntry(in, L)
t = L.t;  s2 = L.s2;  b = s2.brg;  prop = L.prop;
inputs = inTable({
    'L_10,req',        in.L10_req,                 'h',      'parametre: L10_req_h'
    's_0,min',         in.s0_min,                  '–',      'varsayım: rgb_inputs.s0_min (STR-02)'
    'DN_max',          in.DN_max,                  'mm·rpm', 'varsayım: rgb_inputs.DN_max'
    'k_os',            in.overspeed,               '–',      'varsayım: rgb_inputs.overspeed (SYS-04)'
    'K_tr',            in.K_over,                  '–',      'parametre: K_transient (statik yük)'
    'p',               [10/3, 3],                  '–',      'ISO 281:2007 (makaralı, bilyalı)'
    'görev',           in.mission,                 '–',      'varsayım: rgb_inputs.mission (zaman payı, tork payı; A-05)'
    'itki spektrumu',  in.thrust_spectrum,         '–, N',   'parametre: thrust_N; varsayım: rgb_inputs.thrust_spectrum (zaman payı, itki)'
    'D_w/D_or',        in.brg_Dw_ratio,            '–',      'varsayım: rgb_inputs.brg_Dw_ratio'
    'p_w/D_w',         in.brg_pitch,               '–',      'varsayım: rgb_inputs.brg_pitch'
    'L_w/b_2',         in.brg_Lw_ratio,            '–',      'varsayım: rgb_inputs.brg_Lw_ratio'
    'jant',            in.rim,                     'modül',  'varsayım: rgb_inputs.rim'
    'K_γ',             in.Kgam(in.N_list == t.N),  '–',      'iz: stage2'
    'T_s',             in.T_PT * t.u1,             'N·m',    'iz: stage2'
    'd_p',             s2.dp,                      'mm',     'iz: stage2'
    'b_2',             s2.b,                       'mm',     'iz: stage2'
    'n_out',           in.n_PT,                    'rpm',    'parametre: n_out_rpm'
    'n_s',             in.n_PT / t.u1,             'rpm',    'iz: stage2'
    'n_prop',          in.n_prop,                  'rpm',    'parametre: n_prop_rpm'
    'n_c',             s2.n_c,                     'rpm',    'iz: stage2'
    'n_p,rel',         s2.n_p_rel,                 'rpm',    'iz: stage2'
    'd_o,in',          L.inp.sh.d_o,               'mm',     'iz: layout.shafts'
    'd_o,mid',         L.mid.sh.d_o,               'mm',     'iz: layout.shafts'
    'd_o,prop',        prop.sh.d_o,                'mm',     'iz: layout.shafts'
    });
rows = {
    'D_or',               b.D_or,           'mm'
    'D_w',                b.D_w,            'mm'
    'Z_w',                b.Z,              '–'
    'L_w',                b.L_w,            'mm'
    'd_pin',              b.d_pin,          'mm'
    'C',                  b.C,              'N'
    'C_0',                b.C0,             'N'
    'F_gear',             b.F_gear,         'N'
    'F_c',                b.F_c,            'N'
    'P_100',              b.P100,           'N'
    'L_10,100',           b.L10_100,        'h'
    'L_10,mis',           b.L10_mission,    'h'
    's_0',                b.s0,             '–'
    'DN_planet',          b.DN,             'mm·rpm'
    'R_in',               L.inp.R,          'N'
    'R_mid',              L.mid.R,          'N'
    'R_prop,outer,lim',   prop.R_out_lim,   'N'
    'R_prop,inner,lim',   prop.R_in_lim,    'N'
    'R_prop,outer,1g',    prop.R_out_1,     'N'
    'R_prop,inner,1g',    prop.R_in_1,      'N'
    };
main = {'in,roller', L.inp.roller; 'in,QJ', L.inp.QJ; 'mid,roller', L.mid.roller; ...
        'mid,QJ', L.mid.QJ; 'prop,QJ', prop.QJ; 'prop,outer', prop.roller_out; ...
        'prop,inner', prop.roller_in};
for j = 1:size(main, 1)
    br = main{j, 2};
    rows = [rows; {    %#ok<AGROW>
        ['P_eq,' main{j, 1}],    br.P_eq,    'N'
        ['C_req,' main{j, 1}],   br.C_req,   'N'
        ['C_0,req,' main{j, 1}], br.C0_req,  'N'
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
    ['L_{10} = \left(\frac{C}{P}\right)^{p}\frac{10^6}{60\,n},\quad \frac{1}{L_{10,mis}} = ' ...
     '\sum_j \frac{t_j}{L_{10,j}},\quad L_{10,mis} \ge L_{10,req},\quad C = 1.1 \cdot 88\,' ...
     'L_w^{7/9} Z_w^{3/4} D_w^{29/27},\quad s_0 = \frac{C_0}{P_0} \ge s_{0,min},\quad ' ...
     'P_{eq} = \left(\sum_j t_j P_j^{\,p}\right)^{1/p},\quad C_{req} = P_{eq}\left(\frac{60\,n\,' ...
     'L_{10,req}}{10^6}\right)^{1/p},\quad DN = d\,n\,k_{os} \le DN_{max}'], ...
    inputs, outTable(rows), ...
    'ISO 281:2007, L10 = (C/P)^p; Faz 1 raporu bölüm 3 (planet rulmanı ve ana rulmanlar)', checks);
end

function e = criticalEntry(in, L)
t = L.t;  prop = L.prop;
n_run = [in.n_PT, in.n_PT / t.u1, in.n_prop];
n_cr = [L.inp.n_cr, L.mid.n_cr, prop.n_cr];
n_lim = in.ncr_margin * in.n_cont_max * n_run;
inputs = inTable({
    'E',         in.shaft_E,             'MPa',     'varsayım: rgb_inputs.shaft_E'
    'ρ',         in.rho_steel,           'kg/mm³',  'varsayım: rgb_inputs.rho_steel'
    'd_o,in',    L.inp.sh.d_o,           'mm',      'iz: layout.shafts'
    'd_i,in',    L.inp.sh.d_i,           'mm',      'iz: layout.shafts'
    'd_o,mid',   L.mid.sh.d_o,           'mm',      'iz: layout.shafts'
    'd_i,mid',   L.mid.sh.d_i,           'mm',      'iz: layout.shafts'
    'd_o,prop',  prop.sh.d_o,            'mm',      'iz: layout.shafts'
    'd_i,prop',  prop.sh.d_i,            'mm',      'iz: layout.shafts'
    'L_1',       L.s1.b + in.span1_extra, 'mm',     'iz: layout.shafts'
    'm_pinion',  L.mass.pinion,          'kg',      'iz: mass'
    'm_gear',    L.mass.gear2,           'kg',      'iz: mass'
    'm_p',       in.m_prop,              'kg',      'parametre: prop_mass_kg'
    'L_p',       in.prop_span,           'mm',      'varsayım: rgb_inputs.prop_span'
    'a_p',       in.prop_overhang,       'mm',      'varsayım: rgb_inputs.prop_overhang'
    'k_crit',    in.ncr_margin,          '–',       'varsayım: rgb_inputs.ncr_margin (DYN-01)'
    'k_cont',    in.n_cont_max,          '–',       'varsayım: rgb_inputs.n_cont_max (DYN-01)'
    'n_out',     n_run(1),               'rpm',     'parametre: n_out_rpm'
    'n_s',       n_run(2),               'rpm',     'iz: stage2'
    'n_prop',    n_run(3),               'rpm',     'parametre: n_prop_rpm'
    });
% n_crit, not n_cr: n_cr is the cruise propeller speed of the parameter model (derived.tip)
names = {'in', 'mid', 'prop'};
rows = cell(0, 3);
checks = repmat(gbd.trace.check('x', 0, '>=', 0), 0, 1);
for j = 1:3
    rows = [rows; {['n_crit,' names{j}], n_cr(j), 'rpm'; ['n_lim,' names{j}], n_lim(j), 'rpm'}]; %#ok<AGROW>
    checks = [checks; gbd.trace.check(['n_crit,' names{j}], n_cr(j), '>=', n_lim(j))]; %#ok<AGROW>
end
e = entry('layout.critical', 'Kritik hızlar (eğilme, rijit yataklar)', ...
    'Bending critical speeds (rigid bearings)', ...
    ['I = \frac{\pi}{64}(d_o^4 - d_i^4),\quad \frac{1}{\omega_{crit}^2} = \frac{1}{\omega_d^2} + ' ...
     '\frac{1}{\omega_s^2},\quad \omega_d = \sqrt{\frac{48\,E I}{L_1^3\,m_d}},\quad \omega_s = ' ...
     '\frac{\pi^2}{L_1^2}\sqrt{\frac{E I}{\mu}},\quad \omega_{crit,prop} = \sqrt{\frac{3\,E I}' ...
     '{a_p^2 (L_p + a_p)\,m_p}},\quad n_{crit} = \frac{60\,\omega_{crit}}{2\pi} \ge k_{crit} k_{cont}\,n'], ...
    inputs, outTable(rows), ...
    ['Faz 1 raporu bölüm 3 (kritik hız: rijit yataklar, Dunkerley formülü); ' ...
     'turboprop-from-turboshaft gereksinimi DYN-01 (kritik hız payı)'], checks);
end

function e = massEntry(in, L)
t = L.t;  s1 = L.s1;  s2 = L.s2;  m = L.mass;  env = L.env;
inputs = inTable({
    'd_1',          s1.g.d1,          'mm',      'iz: stage1'
    'd_2',          s1.g.d2,          'mm',      'iz: stage1'
    'b_1',          s1.b,             'mm',      'iz: stage1'
    'd_s',          s2.ds,            'mm',      'iz: stage2'
    'd_p',          s2.dp,            'mm',      'iz: stage2'
    'd_r',          s2.dr,            'mm',      'iz: stage2'
    'm',            s2.m,             'mm',      'iz: stage2'
    'b_2',          s2.b,             'mm',      'iz: stage2'
    'N',            t.N,              '–',       selected()
    'm_planet',     s2.m_planet,      'kg',      'iz: stage2 (planet ve makaraları)'
    'd_pin',        s2.brg.d_pin,     'mm',      'iz: layout.bearings'
    'd_o,in',       L.inp.sh.d_o,     'mm',      'iz: layout.shafts'
    'd_o,mid',      L.mid.sh.d_o,     'mm',      'iz: layout.shafts'
    'd_o,prop',     L.prop.sh.d_o,    'mm',      'iz: layout.shafts'
    'ρ',            in.rho_steel,     'kg/mm³',  'varsayım: rgb_inputs.rho_steel'
    'ρ_al',         in.rho_al,        'kg/mm³',  'varsayım: rgb_inputs.rho_al (A357 döküm gövde)'
    't_w',          in.housing_wall,  'mm',      'varsayım: rgb_inputs.housing_wall'
    'f_h',          in.housing_factor, '–',      'varsayım: rgb_inputs.housing_factor (kaburga, flanş, yatak yuvaları)'
    'm_accessory',  in.m_accessory,   'kg',      'varsayım: rgb_inputs.m_accessory'
    's_misc',       in.misc_share,    '–',       'varsayım: rgb_inputs.misc_share'
    'm_max',        in.m_max,         'kg',      'parametre: m_max_kg'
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
     'm_{carrier} + m_{shafts} + m_{bearings} + m_{housing} + m_{accessory}),\quad ' ...
     'm_{housing} = \rho_{al}\,(P\,L_g + 2A_u)\,t_w f_h,\quad m_{total} \le m_{max}'], ...
    inputs, outputs, ...
    'Faz 1 raporu bölüm 3 (kütle ve seçim: ana ölçülerden kaba kütle modeli)', ...
    gbd.trace.check('m_total', m.total, '<=', in.m_max));
end

function e = selectEntry(in, found)
L = found.best;  t = L.t;
m = arrayfun(@(d) d.mass.total, found.designs);
m_min = min(m);
inputs = inTable({
    'n_designs', numel(found.designs), '–',  'arama (rgb_search): geçerli tasarımlar'
    'Δm',        in.select_band,       'kg', 'varsayım: rgb_inputs.select_band'
    'i_target',  in.i_target,          '–',  'iz: derived.ratio'
    });
rows = {
    'm_min',    m_min,                                  'kg'
    'n_band',   nnz(m <= m_min + in.select_band),       '–'
    'N',        t.N,                                    '–'
    'z_1',      t.z1,                                   '–'
    'z_2',      t.z2,                                   '–'
    'z_s',      t.zs,                                   '–'
    'z_p',      t.zp,                                   '–'
    'z_r',      t.zr,                                   '–'
    'u_1',      t.u1,                                   '–'
    'i_2',      t.i2,                                   '–'
    'i',        t.i,                                    '–'
    'Δi/i',     t.ratio_error,                          '%'
    'h_sp',     t.hunt_sp,                              '–'
    'h_pr',     t.hunt_pr,                              '–'
    'm_total',  L.mass.total,                           'kg'
    };
for j = 1:numel(in.N_list)
    mN = NaN;
    if ~isempty(found.best_N{j})
        mN = found.best_N{j}.mass.total;
    end
    rows = [rows; {    %#ok<AGROW>
        sprintf('n_designs,N=%d', in.N_list(j)), found.n_designs(j), '–'
        sprintf('m_total,N=%d', in.N_list(j)),   mN,                 'kg'
        }];
end
checks = [gbd.trace.check('n_designs', numel(found.designs), '>=', 1)
          gbd.trace.check('m_total', L.mass.total, '<=', m_min + in.select_band)];
e = entry('select', 'Tasarım seçimi (her planet sayısı için ve genel)', ...
    'Design selection (for each planet count and overall)', ...
    ['k^{*} = \arg\min_{k:\ m_k \le m_{min} + \Delta m} \left(1 - h_{sp,k}\,h_{pr,k},\ ' ...
     '\left|\frac{i_k}{i_{target}} - 1\right|,\ m_k\right)'], ...
    inputs, outTable(rows), ...
    'Faz 1 seçim kuralı: en hafif ± 0,5 kg içinde hunting, sonra oran hatası, sonra kütle', checks);
end

% ---------------------------------------------------------------- rule counts

function n = ruleCounts(in)
% Tooth-count sets in the search ranges of in and how many pass each rule in turn:
% the ratio window (the window tooth_sets uses), then hunt_1, assembly_ok and the
% planet tip gap of tooth_set_check. per_N counts the valid sets of each planet count.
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

function msg = screenMessage(S, in, lo, hi)
parts = {};
if ~(in.i_target >= lo && in.i_target <= hi)
    parts{end + 1} = sprintf(['Hedef oran i = n_out_rpm/n_prop_rpm = %.2f, M1''in izinli oran ' ...
        'aralığının dışında; n_out_rpm ya da n_prop_rpm değiştirin.'], in.i_target);
end
if ~strcmp(S.axis_layout, 'offset')
    parts{end + 1} = sprintf('M1 kaçık eksen ister (axis_layout = %s); eş eksenli mimariler Plan 2''de.', ...
        char(S.axis_layout));
end
msg = sprintf('%s M1''in izinli oran aralığı: %.2f – %.2f.', strjoin(parts, ' '), lo, hi);
end

function msg = noSetMessage(in, n, lo, hi)
msg = sprintf(['Hedef oran i = %.2f için M1''de bütün diş sayısı kurallarını sağlayan takım yok ' ...
    '(planet sayıları %s; oran penceresinden %d, birinci kademe hunting kuralından %d, montaj ' ...
    'kuralından %d, planet boşluğu kuralından %d takım geçti). Planet sayılarını ya da hedef ' ...
    'oranı değiştirin. M1''in izinli oran aralığı: %.2f – %.2f.'], in.i_target, ...
    strjoin(arrayfun(@(x) sprintf('%g', x), in.N_list, 'UniformOutput', false), ', '), ...
    n.ratio, n.hunt, n.assembly, n.gap, lo, hi);
end

function msg = noDesignMessage(found, lo, hi)
msg = sprintf(['M1: %d diş takımı bulundu, ancak hiçbiri geçerli bir tasarım vermedi (dişli ' ...
    'emniyet katsayıları, planet rulmanı ömrü, mil çapı, DN sınırı ya da kritik hız ' ...
    'sağlanamadı). M1''in izinli oran aralığı: %.2f – %.2f.'], sum(found.n_sets), lo, hi);
end

function msg = failedChecks(E)
% '' when every check of the entries E (cell) passes, else a warning that names them.
bad = {};
for k = 1:numel(E)
    for c = reshape(E{k}.checks, 1, [])
        if ~c.pass
            bad{end + 1} = sprintf('%s: %s = %.4g, sınır %s %.4g', E{k}.id, c.quantity, ...
                c.value, c.op, c.limit); %#ok<AGROW>
        end
    end
end
msg = '';
if ~isempty(bad)
    msg = sprintf('Uyarı: geçmeyen kontrol: %s.', strjoin(bad, '; '));
end
end

% ---------------------------------------------------------------- helpers

function e = entry(id, tr, en, tex, inputs, outputs, ref, checks)
e = struct('id', id, 'title_tr', tr, 'title_en', en, 'formula_tex', tex, 'inputs', inputs, ...
    'outputs', outputs, 'reference', ref, 'checks', checks);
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
    'K_A',      in.f.KA,      '–',    'varsayım: rgb_inputs.f.KA (ISO 6336-1:2019 Tablo 4)'
    'K_v',      in.f.Kv,      '–',    'varsayım: rgb_inputs.f.Kv'
    'K_Hβ',     in.f.KHb,     '–',    'varsayım: rgb_inputs.f.KHb'
    'K_Hα',     in.f.KHa,     '–',    'varsayım: rgb_inputs.f.KHa'
    'Z_E',      in.f.ZE,      '√MPa', 'varsayım: rgb_inputs.f.ZE'
    'Z_LvR',    in.f.ZLvR,    '–',    'varsayım: rgb_inputs.f.ZLvR'
    'Z_NT',     in.f.ZNT,     '–',    'varsayım: rgb_inputs.f.ZNT'
    'Y_NT',     in.f.YNT,     '–',    'varsayım: rgb_inputs.f.YNT'
    'Z_NT,st',  in.ZNT_static, '–',   'varsayım: rgb_inputs.ZNT_static (statik kontrol)'
    'Y_NT,st',  in.YNT_static, '–',   'varsayım: rgb_inputs.YNT_static (statik kontrol)'
    'σ_Hlim',   in.f.sHlim1,  'MPa',  'parametre: gear_steel'
    'σ_Flim',   in.f.sFlim1,  'MPa',  'varsayım: rgb_inputs.f.sFlim1'
    'S_H,min',  in.SH_min,    '–',    'parametre: SH_min'
    'S_F,min',  in.SF_min,    '–',    'parametre: SF_min'
    };
end

function s = gearReference()
s = ['ISO 6336-2:2019, temas gerilmesi (σ_H); ISO 6336-3:2019, diş dibi gerilmesi (σ_F); ' ...
     'basitleştirilmiş uygulama: Faz 1 raporu bölüm 3'];
end

function s = selected()
s = 'seçilen tasarım (iz: select)';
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
