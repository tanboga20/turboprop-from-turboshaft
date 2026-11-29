function e = mass(id, txt, lead, parts, m, env, in)
%MASS Trace entry of the mass breakdown and the mass limit.
%   e = gbd.arch.entries.mass(id, txt, lead, parts, m, env, in)
%
%   id is the id of the entry and txt the texts the architecture gives: a struct with
%   title_tr, title_en, formula_tex, reference_tr, reference_en, note_tr and note_en.
%   lead holds the input rows the architecture words (nx4 cell: name, value, unit,
%   source: the dimensions its masses come from), parts the masses of its gear parts as
%   output rows (nx3 cell: name, value, unit) and env the rows of its housing envelope
%   (nx3 cell). m is the mass breakdown (its fields shafts, bearings, housing, accessory,
%   misc and total are read) [kg] and in the legacy-form inputs.
%   Inputs after lead: the densities, the housing wall and factor, the accessory mass,
%   the misc share and m_max. Outputs: parts, then the shafts, bearings, housing,
%   accessory drives, misc parts and the total, then env. Check: m_total <= m_max.

inputs = [lead; {
    'ρ',            in.rho_steel,       'kg/mm³',  'varsayım: rgb_inputs.rho_steel'
    'ρ_al',         in.rho_al,          'kg/mm³',  'varsayım: rgb_inputs.rho_al (A357 döküm gövde)'
    't_w',          in.housing_wall,    'mm',      'varsayım: rgb_inputs.housing_wall'
    'f_h',          in.housing_factor,  '–',       'varsayım: rgb_inputs.housing_factor (kaburga, flanş, yatak yuvaları)'
    'm_accessory',  in.m_accessory,     'kg',      'varsayım: rgb_inputs.m_accessory'
    's_misc',       in.misc_share,      '–',       'varsayım: rgb_inputs.misc_share'
    'm_max',        in.m_max,           'kg',      'parametre: m_max_kg (SYS-06)'
    }];
outputs = [parts; {
    'm_shafts',     m.shafts,     'kg'
    'm_bearings',   m.bearings,   'kg'
    'm_housing',    m.housing,    'kg'
    'm_accessory',  m.accessory,  'kg'
    'm_misc',       m.misc,       'kg'
    'm_total',      m.total,      'kg'
    }; env];
e = assemble(id, txt, inputs, outputs, gbd.trace.check('m_total', m.total, '<=', in.m_max));
end
