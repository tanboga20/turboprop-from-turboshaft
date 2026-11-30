function e = parallelStage(id, txt, lead, s, in, opt)
%PARALLELSTAGE Trace entry of a parallel (external) stage: its tables and checks.
%   e = gbd.arch.entries.parallelStage(id, txt, lead, s, in, opt)
%
%   id is the id of the entry and txt the texts the architecture gives: a struct with
%   title_tr, title_en, formula_tex, reference_tr, reference_en, note_tr and note_en.
%   s is the sized stage (gbd.arch.stage.parallelSize or legacy size_stage1: mn, b, g,
%   r, rs) and in the legacy-form inputs it was sized with. lead holds the first input
%   rows, which the architecture words (nx4 cell: name, value, unit, source): the tooth
%   counts with the design they belong to, the torque and the speed of the pinion. opt
%   names the stage:
%     stage     its index in the names of its quantities, e.g. '1' (b_1, a_1, v_1, F_t1)
%     gear      the indices of its pinion and gear in the pitch diameters, e.g. {'1', '2'}
%     beta      its helix angle [deg], and beta_src the source text of that value
%     v_max     the limit of its pitch line speed [m/s]
%     v_max_src the source text of that limit (gbd.arch.entries.plvSource)
%     floor     (optional) the tooth count that sizes the stage in the search, a struct
%               with name ('z_1'), value and min, the smallest of its search range
%   Inputs after lead: K_tr, the helix angle, alpha_n, psi, the module list, f_ZCa,
%   K_gamma = 1 (no planets; the source says so in the words of a first stage), Y_M and
%   the rating factors every stage shares, then v_max. Outputs: the module and face width, the pitch
%   diameters and the centre distance, the contact ratios, the pitch line speed, the
%   tooth forces, the factors and stresses of iso6336_lite and the safeties at the rated
%   torque and in the static check (,st); index 1 is the pinion, 2 the gear. Checks:
%   S_H >= SH_min and S_F >= SF_min for both gears, rated and static, and v <= v_max.
%   The notes end with the sentences every stage entry ends them with: what the rating
%   leaves out and the basis of its fixed K_v and K_Hβ, and, on the floor of the search
%   (z the smallest of its range, m_n the smallest module, the safety factors above their
%   minima), that the search ranges set its size.

st = opt.stage;
g = s.g;  r = s.r;  rs = s.rs;
inputs = [lead; {
    'K_tr',        in.K_over,    '–',    'parametre: K_transient (statik kontrol)'
    ['β_' st],     opt.beta,     '°',    opt.beta_src
    'α_n',         in.alpha_n,   '°',    'varsayım: rgb_inputs.alpha_n'
    ['ψ_' st],     in.psi1,      '–',    'varsayım: rgb_inputs.psi1'
    '{m_n}',       in.modules,   'mm',   'varsayım: rgb_inputs.modules (ISO 54)'
    'f_ZCa',       in.f.fZCa,    '–',    'varsayım: rgb_inputs.f.fZCa (ISO 6336-2:2019 Tablo 3)'
    'K_γ',         in.f.Kgam,    '–',    'varsayım: rgb_inputs.f.Kgam (birinci kademede planet yok)'
    'Y_M',         in.f.YM1,     '–',    'varsayım: rgb_inputs.f.YM1'}
    ratingRows(in)
    {['v_max,' st], opt.v_max, 'm/s', opt.v_max_src}];
outputs = {
    'm_n',                 s.mn,         'mm'
    ['b_' st],             s.b,          'mm'
    ['d_' opt.gear{1}],    g.d1,         'mm'
    ['d_' opt.gear{2}],    g.d2,         'mm'
    ['a_' st],             g.a,          'mm'
    'ε_α',                 g.eps_alpha,  '–'
    'ε_β',                 g.eps_beta,   '–'
    ['v_' st],             r.v,          'm/s'
    ['F_t' st],            r.Ft,         'N'
    ['F_r' st],            r.Fr,         'N'
    ['F_a' st],            r.Fa,         'N'
    'Z_H',                 r.Z_H,        '–'
    'Z_ε',                 r.Z_eps,      '–'
    'Z_β',                 r.Z_beta,     '–'
    'Z_B',                 r.Z_B,        '–'
    'Z_D',                 r.Z_D,        '–'
    'σ_H',                 r.sigma_H,    'MPa'
    'S_H',                 r.S_H,        '–'
    'K_Fβ',                r.K_Fbeta,    '–'
    'Y_ε',                 r.Y_eps,      '–'
    'Y_β',                 r.Y_beta,     '–'
    'Y_FS,1',              r.Y_FS1,      '–'
    'Y_FS,2',              r.Y_FS2,      '–'
    'σ_F,1',               r.sigma_F1,   'MPa'
    'σ_F,2',               r.sigma_F2,   'MPa'
    'S_F,1',               r.S_F1,       '–'
    'S_F,2',               r.S_F2,       '–'
    'S_H,st',              rs.S_H,       '–'
    'S_F,1,st',            rs.S_F1,      '–'
    'S_F,2,st',            rs.S_F2,      '–'
    };
checks = [gbd.trace.check('S_H',      r.S_H,   '>=', in.SH_min)
          gbd.trace.check('S_F,1',    r.S_F1,  '>=', in.SF_min)
          gbd.trace.check('S_F,2',    r.S_F2,  '>=', in.SF_min)
          gbd.trace.check('S_H,st',   rs.S_H,  '>=', in.SH_min)
          gbd.trace.check('S_F,1,st', rs.S_F1, '>=', in.SF_min)
          gbd.trace.check('S_F,2,st', rs.S_F2, '>=', in.SF_min)
          gbd.trace.check(['v_' st],  r.v,     '<=', opt.v_max)];
txt = stageNotes(txt, in, false, opt, {'m_n', s.mn}, checks);
e = assemble(id, txt, inputs, outputs, checks);
end
