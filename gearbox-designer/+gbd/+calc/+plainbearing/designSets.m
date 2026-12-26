function sets = designSets(res)
%DESIGNSETS The input sets of the plain bearing calculator from the planet bearings of a
%   design.
%   sets = gbd.calc.plainbearing.designSets(res) is a struct array with one set per
%   planetary stage of gbd.arch.parts(res), in its order. Each set has the fields
%     label_tr, label_en   the stage's label and the words that the bearing is the
%                          design's own plain one or, for a design with roller planet
%                          bearings, a trial
%     values               the inputs of gbd.calc.plainbearing.spec the stage gives: the
%                          bore as the pin diameter d_pin, the width (of a roller bearing
%                          the roller length L_w), the bearing force as the planet
%                          bearing's load P_100, the stationary pin (n_J = 0) with the
%                          planet turning on it at its speed relative to the carrier (n_B =
%                          n_p,rel) and the load fixed to the carrier (n_F = 0)
%     entry                the trace entry of each value, by input id: the bearings' entry
%   A plain bearing of the design also gives the clearance, the oil, its feed and the
%   pressure and outlet temperature limits it was sized with (gbd.arch.stage.plainOptions),
%   h_lim empty (the same table), so that the page computes the same bearing. A roller bearing
%   is only tried: the design keeps it, and the other inputs keep the page's values. An
%   empty result, a run without a design or a design without a planetary stage gives a 0x0
%   array with these fields.

P = gbd.arch.parts(res);
sets = struct('label_tr', {}, 'label_en', {}, 'values', {}, 'entry', {});
for k = 1:numel(P.planetary)
    s = P.planetary(k).ref;
    v = struct('D_mm', s.brg.d_pin, 'B_mm', s.brg.L_w, 'F_N', s.brg.P100, ...
        'nJ_rpm', 0, 'nB_rpm', s.n_p_rel, 'nF_rpm', 0);
    words = 'plainbearing_set_label';
    if strcmp(P.planetary(k).bearing, 'plain')
        words = 'plainbearing_set_plain';
        v = own(v, gbd.arch.stage.plainOptions(P.planetary(k).in));
    end
    names = fieldnames(v);
    entry = cell2struct(repmat({'layout.bearings'}, numel(names), 1), names, 1);
    label = gbd.calc.shared.say(words, {P.planetary(k).label_tr, P.planetary(k).label_en});
    sets(k) = struct('label_tr', label{1}, 'label_en', label{2}, 'values', v, 'entry', entry);
end
end

function v = own(v, o)
% The values v with those of the options o a plain planet bearing is sized with.
S = gbd.calc.plainbearing.spec();
t = S.inputs(strcmp({S.inputs.id}, 'eta_table')).default;
t = t(ones(numel(o.oil.T), 1), :);
t.T_C = o.oil.T(:);
t.eta_Pas = o.oil.eta(:);
v.psi_pm = 1000 * o.psi;
v.alphaB = o.alphaB;
v.alphaJ = o.alphaJ;
v.pb_feed = 'force_feed';
v.eta_table = t;
v.rhoc = o.oil.rhoc;
v.Ten_C = o.T_en;
v.pen_MPa = o.p_en;
v.dL_mm = o.dL_mm;
v.plim_MPa = o.p_lim_MPa;
v.Tlim_C = o.T_lim_C;
v.hlim_um = [];
end
