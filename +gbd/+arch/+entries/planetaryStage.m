function e = planetaryStage(id, txt, lead, t, s, ns, in, opt)
%PLANETARYSTAGE Trace entry of a planetary stage: its tables and checks.
%   e = gbd.arch.entries.planetaryStage(id, txt, lead, t, s, ns, in, opt)
%
%   id is the id of the entry and txt the texts the architecture gives: a struct with
%   title_tr, title_en, formula_tex, reference_tr, reference_en, note_tr and note_en.
%   t is the tooth-count set of the stage (its planet count t.N is read), s the sized
%   stage (gbd.arch.stage.planetarySize or legacy size_stage2: the planet_stage output),
%   ns the speed of its sun [rpm] and in the legacy-form inputs. lead holds the first
%   input rows, which the architecture words (nx4 cell: name, value, unit, source): the
%   tooth counts with the design they belong to, the torque and the speed. opt names the
%   stage:
%     stage     its index in the names of its quantities, e.g. '2' (psi_2, b_2, F_t2)
%     v_max     the limit of its pitch line speed, taken in the sun-planet mesh [m/s]
%     v_max_src the source text of that limit (gbd.arch.entries.plvSource)
%     floor     (optional) the tooth count that sizes the stage in the search, a struct
%               with name ('z_s'), value and min, the smallest of its search range
%   Inputs after lead: K_tr, K_gamma of the planet count, psi, the smallest post gap,
%   the module list, Y_M of the sun and ring and of the planet, the ring material and
%   its static life factors, the rating factors every stage shares, then v_max. Outputs: the
%   sun speed, the module and face width, the pitch diameters, the post gap, the carrier
%   speed and the planet speed relative to it, the tangential force of a mesh, the
%   sun-planet pitch line speed, then for the sun-planet mesh (,sp) and the planet-ring
%   mesh (,pr) the tooth counts, the pitch diameter of gear 1, the contact ratio, the
%   factors and stresses of iso6336_lite and the safeties, rated and static (,st).
%   Checks: the post gap, S_H >= SH_min and S_F >= SF_min for both gears of both meshes,
%   rated and static, and v_sp <= v_max.
%   The notes end with the sentences every stage entry ends them with: what the rating
%   leaves out and the basis of its fixed K_v and K_Hβ (its planets aligning
%   themselves), and, on the floor of the search (z the smallest of its range, m the
%   smallest module, the safety factors above their minima), that the search ranges set
%   its size.

st = opt.stage;
inputs = [lead; {
    'K_tr',          in.K_over,                  '–',    'parametre: K_transient (statik kontrol)'
    'K_γ',           in.Kgam(in.N_list == t.N),  '–',    'varsayım: rgb_inputs.Kgam (AGMA 6123-C16 Tablo 7, seviye 3)'
    ['ψ_' st],       in.psi2,                    '–',    'varsayım: rgb_inputs.psi2'
    'g_post,min',    in.post_gap_min,            'mm',   'varsayım: rgb_inputs.post_gap_min'
    '{m}',           in.modules,                 'mm',   'varsayım: rgb_inputs.modules (ISO 54)'
    'Y_M',           in.f.YM1,                   '–',    'varsayım: rgb_inputs.f.YM1 = f.YM2 (güneş ve çember)'
    'Y_M,planet',    in.YM_planet,               '–',    'varsayım: rgb_inputs.YM_planet (iki yönlü eğilme)'
    'σ_Hlim,ring',   in.ring_sHlim,              'MPa',  'varsayım: rgb_inputs.ring_sHlim (nitrürlenmiş çember)'
    'σ_Flim,ring',   in.ring_sFlim,              'MPa',  'varsayım: rgb_inputs.ring_sFlim'
    'Z_NT,st,ring',  in.ring_ZNT_static,         '–',    'varsayım: rgb_inputs.ring_ZNT_static'
    'Y_NT,st,ring',  in.ring_YNT_static,         '–',    'varsayım: rgb_inputs.ring_YNT_static'}
    ratingRows(in)
    {['v_max,' st], opt.v_max, 'm/s', opt.v_max_src}];
rows = {
    'n_s',       ns,          'rpm'
    'm',         s.m,         'mm'
    ['b_' st],   s.b,         'mm'
    'd_s',       s.ds,        'mm'
    'd_p',       s.dp,        'mm'
    'd_r',       s.dr,        'mm'
    'g_post',    s.gap,       'mm'
    'n_c',       s.n_c,       'rpm'
    'n_p,rel',   s.n_p_rel,   'rpm'
    ['F_t' st],  s.Ft_mesh,   'N'
    'v_sp',      s.r_sp.v,    'm/s'
    };
checks = gbd.trace.check('g_post', s.gap, '>=', in.post_gap_min);
mesh = {'sp', s.g_sp, s.r_sp, s.rs_sp; 'pr', s.g_pr, s.r_pr, s.rs_pr};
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
checks = [checks; gbd.trace.check('v_sp', s.r_sp.v, '<=', opt.v_max)];
txt = stageNotes(txt, in, true, opt, {'m', s.m}, checks);
e = assemble(id, txt, inputs, rows, checks);
end
