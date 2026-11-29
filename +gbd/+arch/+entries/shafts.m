function e = shafts(id, txt, lead, moments, sh, prop, in)
%SHAFTS Trace entry of the shafts: diameters, Goodman fatigue and limit-load safeties.
%   e = gbd.arch.entries.shafts(id, txt, lead, moments, sh, prop, in)
%
%   id is the id of the entry and txt the texts the architecture gives: a struct with
%   title_tr, title_en, formula_tex, reference_tr, reference_en, note_tr and note_en.
%   lead holds the input rows of the architecture's own shafts (nx4 cell: name, value,
%   unit, source: the gear forces, spans and torques), moments their bending moments as
%   output rows (nx3 cell: name, value, unit) and sh the shafts themselves, an nx2 cell
%   of a name and the legacy size_shaft output of each ({'in', x.sh; 'mid', y.sh}). prop
%   is the propeller shaft (gbd.arch.layout.propShaft or a shaft with its fields) and in
%   the legacy-form inputs.
%   Inputs after lead: the propeller shaft loads (torque, K_tr, propeller mass, g, load
%   factor, gyroscopic and 1P moments, thrust, overhang and span) and the shaft material,
%   notch and Marin factors, bore ratio, diameter steps and criteria. Outputs: moments,
%   the two moments of the propeller shaft, then for each shaft and the propeller shaft
%   ('prop') d_o, d_i, the stresses and S_e of legacy shaft_check and the safeties n_f,
%   n_y and n_u. Checks: n_f >= nf_min, n_y >= 1 and n_u >= 1 for each.

inputs = [lead; {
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
    }];
rows = [moments; {
    'M_alt,prop',  prop.M_alt,  'N·m'
    'M_lim,prop',  prop.M_lim,  'N·m'
    }];
checks = gbd.trace.noChecks();
sh = [sh; {'prop', prop.sh}];
for j = 1:size(sh, 1)
    [x, c] = sh{j, :};
    rows = [rows; {    %#ok<AGROW>
        ['d_o,' x],    c.d_o,        'mm'
        ['d_i,' x],    c.d_i,        'mm'
        ['σ_a,' x],    c.sigma_a,    'MPa'
        ['σ_m,' x],    c.sigma_m,    'MPa'
        ['S_e,' x],    c.S_e,        'MPa'
        ['σ_lim,' x],  c.sigma_lim,  'MPa'
        ['n_f,' x],    c.n_f,        '–'
        ['n_y,' x],    c.n_yield,    '–'
        ['n_u,' x],    c.n_ult,      '–'
        }];
    checks = [checks
              gbd.trace.check(['n_f,' x], c.n_f,     '>=', in.nf_min)
              gbd.trace.check(['n_y,' x], c.n_yield, '>=', 1)
              gbd.trace.check(['n_u,' x], c.n_ult,   '>=', 1)]; %#ok<AGROW>
end
e = assemble(id, txt, inputs, rows, checks);
end
