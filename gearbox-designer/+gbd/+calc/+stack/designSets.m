function sets = designSets(res, which)
%DESIGNSETS The backlash chains of the meshes of a design for the tolerance stack page.
%   sets = gbd.calc.stack.designSets(res) is a struct array with one set per mesh of
%   gbd.arch.parts(res), in its order (each parallel mesh; the sun-planet and the
%   planet-ring mesh of each planetary stage), with the fields label_tr, label_en, values
%   (inputs of gbd.calc.stack.spec) and entry (the trace entry of the values the design
%   gives, by input id).
%   The design has teeth, module and angles but no tolerances. For any engine but the T700
%   the tooth thickness allowances and the centre distance tolerance are blank, and the page
%   asks for them: no open source gives them for gears of any size. For the T700 they and
%   the runouts are assumptions of the app
%   and the label says so. They are the earlier project's for its gears of 2 mm module
%   (calc/tolerances/tl_inputs.m): E_sns/T_sn -70/30 µm (pinion) and -90/40 µm (gear) on a
%   parallel stage, -40/25 µm on the sun and planets, -20/40 µm on the ring (its space 60
%   µm wider at most); bores within +-10 µm, planet pins within +-5 µm. The runout is
%   F_r = 0.9 F_p with F_p = (0.002 d + 0.55 sqrt(d) + 0.7 mn + 12) sqrt(2)^(A - 5) µm,
%   rounded, of class A = 4 on a parallel and 5 on a planetary stage (the same project,
%   calc/gear_detail/gd_tolerances.m). The carrier that holds the planets is steel,
%   12.3e-6 1/K (tl_inputs.m).
%   An empty result or a run without a design gives a 0x0 array with these fields.
%   gbd.calc.stack.designSets(res, 'all') has those of the accessory gearbox (res.agb) behind them.

if nargin < 2
    which = 'reducer';
end
P = gbd.arch.parts(res, which);
sets = struct('label_tr', {}, 'label_en', {}, 'values', {}, 'entry', {});
for k = 1:numel(P.meshes)
    m = P.meshes(k);
    planetary = any(strcmp(m.tag, {'sp', 'pr'}));
    type = 'external';
    if m.internal
        type = 'internal';
    end
    v = struct('pair_type', type, 'z1', m.z1, 'z2', m.z2, 'mn_mm', m.mn, ...
        'alphan_deg', m.alpha_n, 'beta_deg', m.beta, 'x1', 0, 'x2', 0);
    names = fieldnames(v);
    entry = cell2struct(repmat({m.entry}, numel(names), 1), names, 1);
    v.stack_template = 'backlash';
    Fr = runout([m.z1, m.z2] * m.mn / cosd(m.beta), m.mn, 4 + planetary);
    if planetary
        E = [-40 25 -40 25];
        if m.internal
            E(3:4) = [-20 40];
        end
        Aa = 5;
        v.alphaH = 12.3e-6;
    else
        E = [-70 30 -90 40];
        Aa = 10;
    end
    [v.Esns1_um, v.Tsn1_um, v.Esns2_um, v.Tsn2_um] = deal(E(1), E(2), E(3), E(4));
    [v.Aa_um, v.Fr1_um, v.Fr2_um] = deal(Aa, Fr(1), Fr(2));
    words = 'stack_set_label';
    if isfield(res.params, 'engine_id') && ~strcmp(char(res.params.engine_id), 'study_t700')
        [v.Esns1_um, v.Tsn1_um, v.Esns2_um, v.Tsn2_um, v.Aa_um] = deal([]);
        words = 'stack_set_blank';
    end
    label = gbd.calc.shared.say(words, {m.label_tr, m.label_en});
    sets(k) = struct('label_tr', label{1}, 'label_en', label{2}, 'values', v, 'entry', entry);
end
end

function Fr = runout(d, mn, A)
% The runout [µm] of gears of reference diameters d [mm] and module mn [mm] in class A.
Fp = (0.002 * d + 0.55 * sqrt(d) + 0.7 * mn + 12) * sqrt(2)^(A - 5);
fine = Fp < 10;
Fp(fine) = round(Fp(fine) * 10) / 10;
Fp(~fine) = round(Fp(~fine));
Fr = round(0.9 * Fp);
end
