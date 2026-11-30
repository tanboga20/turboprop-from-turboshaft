function e = critical(id, txt, lead, shafts, prop, in)
%CRITICAL Trace entry of the bending critical speeds of the shafts.
%   e = gbd.arch.entries.critical(id, txt, lead, shafts, prop, in)
%
%   id is the id of the entry and txt the texts the architecture gives: a struct with
%   title_tr, title_en, formula_tex, reference_tr, reference_en, note_tr and note_en.
%   shafts holds the architecture's own shafts, an nx3 cell of a name, the shaft (a
%   gbd.arch.layout.gearShaft or quillShaft output: sh, n, n_cr) and the source text of
%   its speed ({'in', x, 'parametre: n_out_rpm (giriş mili)'}). lead holds the input rows
%   the architecture words (nx4 cell: name, value, unit, source: spans and disc masses),
%   prop is the propeller shaft (gbd.arch.layout.propShaft or a shaft with its fields)
%   and in the legacy-form inputs.
%   Inputs: E and the steel density, d_o and d_i of each shaft and of the propeller
%   shaft, lead, the propeller mass, span and overhang, the two margin factors and the
%   running speed of each shaft and of the propeller. Outputs, for each shaft and the
%   propeller shaft ('prop'): n_crit and n_lim = ncr_margin n_cont_max n. Checks:
%   n_crit >= n_lim for each.
%   The notes end with what the model of the propeller shaft leaves out, after the
%   notes the architecture words: the propeller is a point mass (legacy critical_speed,
%   'overhung'), its diametral moment of inertia left out, so n_crit,prop is only a
%   lower bound of the forward synchronous whirl speed.

shafts = [shafts; {'prop', struct('sh', prop.sh, 'n', in.n_prop, 'n_cr', prop.n_cr), ...
    'parametre: n_prop_rpm'}];
txt.note_tr = strtrim([txt.note_tr ' Pervanenin çapsal atalet momenti dışarıda bırakılır; bu yüzden ' ...
    'n_crit,prop yalnız ileri senkron whirl hızının alt sınırıdır.']);
txt.note_en = strtrim([txt.note_en ' The diametral moment of inertia of the propeller is left out, so ' ...
    'n_crit,prop is only a lower bound of the forward synchronous whirl speed.']);
dia = cell(0, 4);
speed = cell(0, 4);
rows = cell(0, 3);
checks = gbd.trace.noChecks();
for j = 1:size(shafts, 1)
    [name, x, src] = shafts{j, :};
    n_lim = in.ncr_margin * in.n_cont_max * x.n;
    dia = [dia; {    %#ok<AGROW>
        ['d_o,' name],  x.sh.d_o,  'mm',  'iz: layout.shafts'
        ['d_i,' name],  x.sh.d_i,  'mm',  'iz: layout.shafts'
        }];
    speed(end + 1, :) = {['n_' name], x.n, 'rpm', src}; %#ok<AGROW>
    rows = [rows; {['n_crit,' name], x.n_cr, 'rpm'; ['n_lim,' name], n_lim, 'rpm'}]; %#ok<AGROW>
    checks = [checks; gbd.trace.check(['n_crit,' name], x.n_cr, '>=', n_lim)]; %#ok<AGROW>
end
inputs = [{
    'E',         in.shaft_E,       'MPa',     'varsayım: rgb_inputs.shaft_E'
    'ρ',         in.rho_steel,     'kg/mm³',  'varsayım: rgb_inputs.rho_steel'
    }; dia; lead; {
    'm_p',       in.m_prop,        'kg',      'parametre: prop_mass_kg'
    'L_p',       in.prop_span,     'mm',      'varsayım: rgb_inputs.prop_span'
    'a_p',       in.prop_overhang, 'mm',      'varsayım: rgb_inputs.prop_overhang'
    'k_crit',    in.ncr_margin,    '–',       'varsayım: rgb_inputs.ncr_margin (DYN-01)'
    'k_cont',    in.n_cont_max,    '–',       'varsayım: rgb_inputs.n_cont_max (DYN-01)'
    }; speed];
e = assemble(id, txt, inputs, rows, checks);
end
