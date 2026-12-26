function sets = designSets(res, which)
%DESIGNSETS The input sets of the shaft calculator from the shafts of a design.
%   sets = gbd.calc.shaft.designSets(res) is a struct array with one set per shaft of
%   gbd.arch.parts(res), in its order, each with the fields
%     label_tr, label_en   the label of the shaft
%     values               the inputs of gbd.calc.shaft.spec the shaft gives: the model of
%                          its critical speed (a disc between the bearings or an overhung
%                          propeller), the design's method; the diameters, the loads of
%                          the design's shaft check (T, M_alt, F_a and the same at limit
%                          load), the speed, the span, the disc's place (x between the
%                          bearings, the overhang a), the disc mass and the transverse
%                          load at the disc; the design's shaft material, notch and Marin
%                          factors, criteria and critical speed margins
%     entry                the trace entry of each value, by input id: the shafts' entry
%                          (layout.shafts) for the strength values, the critical speeds'
%                          entry (layout.critical) for the model, speed, span, place, disc
%                          mass, E, density and the margins
%   The disc mass of a propeller shaft that also carries a gear (M0, M3) and of the idler
%   shaft of M3 is the equivalent mass of gbd.arch.parts, which gives the design's
%   critical speed with one disc; their transverse load is the one load of that part (the
%   propeller's weight, the larger mesh force): the other load is left out of the
%   deflection (coverage). The other inputs keep the page's values. An empty result, a
%   run without a design or a design without shafts gives a 0x0 array with these fields.
%   gbd.calc.shaft.designSets(res, 'all') has those of the accessory gearbox (res.agb) behind them;
%   all their values come from one step (agb.shafts).

if nargin < 2
    which = 'reducer';
end
P = gbd.arch.parts(res, which);
sets = struct('label_tr', {}, 'label_en', {}, 'values', {}, 'entry', {});
for k = 1:numel(P.shafts)
    s = P.shafts(k);
    in = s.in;
    c = s.crit;
    strength = struct('shaft_method', 'design', 'do_mm', s.d_o, 'di_mm', s.d_i, 'T_Nm', s.T, ...
        'Malt_Nm', s.M_alt, 'Fa_N', s.F_a, 'Tlim_Nm', s.T_lim, 'Mlim_Nm', s.M_lim, 'Falim_N', s.F_a_lim, ...
        'Fr_N', s.F_r, 'Su_MPa', in.shaft_su, 'Sy_MPa', in.shaft_sy, 'Kf', in.Kf, 'Kfs', in.Kfs, ...
        'ka', in.ka, 'ke', in.ke, 'nfmin', in.nf_min, 'kult', in.ult_factor);
    dynamic = struct('shaft_model', c.model, 'n_rpm', s.n, 'L_mm', c.L, 'md_kg', c.m_d, ...
        'E_MPa', in.shaft_E, 'rho_kgm3', gbd.mat.rho(in, 'shaft') * 1e9, 'ncrmargin', in.ncr_margin, ...
        'ncontmax', in.n_cont_max);
    if strcmp(c.model, 'overhung')
        dynamic.a_mm = c.a;
    else
        dynamic.x_mm = c.x;
    end
    v = catStruct(strength, dynamic);
    entry = catStruct(sameText(strength, 'layout.shafts'), sameText(dynamic, 'layout.critical'));
    if startsWith(s.entry, 'agb.')
        entry = sameText(v, s.entry);
    end
    sets(k) = struct('label_tr', s.label_tr, 'label_en', s.label_en, 'values', v, 'entry', entry);
end
end

function c = catStruct(a, b)
% The fields of a followed by those of b.
c = cell2struct([struct2cell(a); struct2cell(b)], [fieldnames(a); fieldnames(b)], 1);
end

function e = sameText(s, text)
% A struct with the fields of s, each holding text.
names = fieldnames(s);
e = cell2struct(repmat({text}, numel(names), 1), names, 1);
end
