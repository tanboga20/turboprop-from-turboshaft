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
e = assemble(id, txt, inputs, rows, checks);
end
