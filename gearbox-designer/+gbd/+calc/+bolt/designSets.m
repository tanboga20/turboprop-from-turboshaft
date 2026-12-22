function sets = designSets(res)
%DESIGNSETS The input sets of the bolt calculator from the flanges of a design.
%   sets = gbd.calc.bolt.designSets(res) is a struct array with two sets at the limit load,
%   from the CAD part plan (gbd.calc.shared.designPlan), each with the fields
%     label_tr, label_en   the flange
%     values               the inputs of gbd.calc.bolt.spec the design gives, for the mode
%                          'flange'
%     entry                the trace entry of each value the trace holds, by input id
%
%   The joint of the housing: the bolts of the plan (thread, number, places). The housing is
%   held at its engine side (as gbd.calc.housingfea takes it), so the joint carries what all
%   bearings and the ring gear ahead of it take: gbd.calc.housingfea.designHousing at the
%   limit load, with the moment of the propeller in both senses, the worse taken. With the
%   force F and the moment M of these about the middle of the bolts, in the joint plane:
%     Dt_mm   twice the mean distance of the bolts from their middle
%     FA_N    the most loaded bolt, F_z/n + the share of the bending moment of a stiff flange,
%             which grows with the distance from the middle
%     Tf_Nm   |M_z| + F_xy D_t/2: the friction also carries the lateral force; the dowels are
%             left out
%   The flange of the propeller: its torque, thrust and moment at the limit load (weight and
%   gyroscopic moment, about the face of the flange). The plan has no bolts in it, so their
%   thread and number are the defaults of the page and their circle lies midway between the
%   shaft and the edge of the flange: assumptions of the app, and the label says so.
%     FA_N    4 M/(n D_t) + F/n
%   An empty result or a run without a design gives a 0x0 array with these fields.

sets = struct('label_tr', {}, 'label_en', {}, 'values', {}, 'entry', {});
Q = gbd.calc.shared.designPlan(res);
if isempty(Q)
    return
end
in = res.R.in;

% ---- the joint of the housing
h = Q.parts(strcmp({Q.parts.kind}, 'housing'));
h = h(end);                             % the front half: its flange is the joint
c = h.features(strcmp({h.features.name}, 'FlangeHoles')).args.circles;
xy = c(:, 1:2);
mid = mean(xy, 1);
arm = xy - mid;
n = size(xy, 1);
Dt = 2 * mean(vecnorm(arm, 2, 2));
[FA, T] = deal(0);
for reversed = [false, true]
    H = gbd.calc.housingfea.designHousing(res, true, reversed);
    s = H.seats([H.seats.z0] + [H.seats.B] / 2 >= H.joint);
    F = vertcat(s.F);
    r = [[s.x].' - mid(1), [s.y].' - mid(2), [s.z0].' + [s.B].' / 2 - H.joint];
    M = sum(cross(r, F(:, 1:3), 2), 1) / 1000 + [0, 0, sum(F(:, 4))];      % N m
    share = 1000 * arm * ((arm.' * arm) \ [-M(2); M(1)]);
    FA = max(FA, sum(F(:, 3)) / n + max(share));
    T = max(T, abs(M(3)) + norm(sum(F(:, 1:2), 1)) * Dt / 2000);
end
bolt = Q.layout.hardware(strcmp({Q.layout.hardware.id}, 'joint_bolt'));
sets(1) = setOf('bolt_set_joint', struct('thread', bolt.size, 'bolt_mode', 'flange', 'FA_N', max(FA, 0), ...
    'Tf_Nm', T, 'nb', n, 'Dt_mm', Dt), struct());

% ---- the flange of the propeller
p = Q.parts(strcmp({Q.parts.id}, 'prop_shaft'));
value = @(name) p.params(strcmp({p.params.name}, name)).value;
face = p.instances(1).t(3) + p.surfaces(strcmp({p.surfaces.type}, 'flange_face')).z0;
q = Q.parts(startsWith({Q.parts.id}, 'brg_prop_roller'));
outer = max(arrayfun(@(b) max(arrayfun(@(i) i.t(3), b.instances)) + b.bearing.B / 2, q));
lever = max(outer + in.prop_overhang - face, 0) / 1000;     % the propeller ahead of the flange, m
M = in.M_gyro + in.nz_gyro * in.m_prop * in.g * lever;
S = gbd.calc.bolt.spec();
page = @(id) S.inputs(strcmp({S.inputs.id}, id)).default;
n = page('nb');
Dt = (value('flange_d') + value('d_o')) / 2;
all = gbd.arch.parts(res).shafts;
shaft = all(strcmp({all.key}, 'prop'));
sets(2) = setOf('bolt_set_prop', struct('thread', page('thread'), 'bolt_mode', 'flange', ...
    'FA_N', 4000 * M / (n * Dt) + in.thrust / n, ...
    'Tf_Nm', shaft.T_lim, 'nb', n, 'Dt_mm', Dt), struct('Tf_Nm', shaft.entry));
end

function s = setOf(key, v, entry)
label = gbd.calc.shared.say(key);
s = struct('label_tr', label{1}, 'label_en', label{2}, 'values', v, 'entry', entry);
end
