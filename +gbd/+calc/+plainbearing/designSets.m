function sets = designSets(res)
%DESIGNSETS The input sets of the plain bearing calculator from the planet bearings of a
%   design, as a trial.
%   sets = gbd.calc.plainbearing.designSets(res) is a struct array with one set per
%   planetary stage of gbd.arch.parts(res), in its order: the planet's bearing taken as a
%   plain journal bearing, to try what it would be. The design keeps its rolling bearing;
%   the trial changes nothing in it. Each set has the fields
%     label_tr, label_en   the stage's label and the words that it is a trial
%     values               the inputs of gbd.calc.plainbearing.spec the stage gives: the
%                          bore as the pin diameter d_pin, the width as the roller length
%                          L_w, the bearing force as the planet bearing's load P_100, the
%                          stationary pin (n_J = 0) with the planet turning on it at its
%                          speed relative to the carrier (n_B = n_p,rel) and the load fixed
%                          to the carrier (n_F = 0)
%     entry                the trace entry of each value, by input id: the bearings'
%                          entry, where d_pin, L_w, P_100 and n_p,rel are
%   The other inputs keep the page's values. An empty result, a run without a design or a
%   design without a planetary stage gives a 0x0 array with these fields.

P = gbd.arch.parts(res);
sets = struct('label_tr', {}, 'label_en', {}, 'values', {}, 'entry', {});
for k = 1:numel(P.planetary)
    s = P.planetary(k).ref;
    v = struct('D_mm', s.brg.d_pin, 'B_mm', s.brg.L_w, 'F_N', s.brg.P100, ...
        'nJ_rpm', 0, 'nB_rpm', s.n_p_rel, 'nF_rpm', 0);
    names = fieldnames(v);
    entry = cell2struct(repmat({'layout.bearings'}, numel(names), 1), names, 1);
    label = gbd.calc.shared.say('plainbearing_set_label', ...
        {P.planetary(k).label_tr, P.planetary(k).label_en});
    sets(k) = struct('label_tr', label{1}, 'label_en', label{2}, 'values', v, 'entry', entry);
end
end
