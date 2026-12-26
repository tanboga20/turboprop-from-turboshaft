function sets = designSets(res, which)
%DESIGNSETS The input sets of the bolt calculator from the flanges of a design.
%   sets = gbd.calc.bolt.designSets(res) is a struct array with two sets at the limit load,
%   from the CAD part plan (gbd.calc.shared.designPlan), each with the fields
%     label_tr, label_en   the flange
%     values               the inputs of gbd.calc.bolt.spec the design gives, for the mode
%                          'flange'
%     entry                the trace entry of each value the trace holds, by input id
%
%   The joint of the housing: the bolts of the plan (thread, class, number, places) and what
%   they carry at the limit load (gbd.calc.bolt.jointLoad).
%   The flange of the propeller: its thrust and moment at the limit load (weight and
%   gbd.arch.layout.limitMoment, about the face of the flange) on the bolts of the plan
%   (gbd.cad.plan.propFlange), F_A = 4 M/(n D_t) + F/n. Dowels carry the torque, not these
%   bolts. An inch bolt counts as the metric one next below it, its class is the one the plan
%   chose. Without a pattern in the plan
%   thread and number are the defaults of the page on a circle midway between the shaft and
%   the edge of the flange. The label says whether the bolts are published, those of the app
%   or such defaults.
%   An empty result or a run without a design gives a 0x0 array with these fields.
%   gbd.calc.bolt.designSets(res, 'all') has those of the accessory gearbox (res.agb) behind them.

if nargin < 2
    which = 'reducer';
end
sets = gbd.calc.shared.ofDesign('bolt_sets', res, @(r) setsOf(r, which), which);
end

function sets = setsOf(res, which)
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
L = gbd.calc.bolt.jointLoad({gbd.calc.housingfea.designHousing(res, true, false, Q), ...
    gbd.calc.housingfea.designHousing(res, true, true, Q)}, c(:, 1:2));
bolt = Q.layout.hardware(strcmp({Q.layout.hardware.id}, 'joint_bolt'));
sets(1) = setOf({'bolt_set_joint'}, struct('thread', bolt.thread, 'strength_class', page(bolt.class), ...
    'bolt_mode', 'flange', 'FA_N', L.FA, 'Tf_Nm', L.T, 'nb', L.n, 'Dt_mm', L.Dt), struct());

% ---- the flange of the propeller
p = Q.parts(strcmp({Q.parts.id}, 'prop_shaft'));
value = @(name) p.params(strcmp({p.params.name}, name)).value;
face = p.instances(1).t(3) + p.surfaces(strcmp({p.surfaces.type}, 'flange_face')).z0;
q = Q.parts(startsWith({Q.parts.id}, 'brg_prop_roller'));
outer = max(arrayfun(@(b) max(arrayfun(@(i) i.t(3), b.instances)) + b.bearing.B / 2, q));
lever = max(outer + in.prop_overhang - face, 0) / 1000;     % the propeller ahead of the flange, m
M = gbd.arch.layout.limitMoment(in) + in.nz_gyro * in.m_prop * in.g * lever;
S = gbd.calc.bolt.spec();
default = @(id) S.inputs(strcmp({S.inputs.id}, id)).default;
all = gbd.arch.parts(res).shafts;
shaft = all(strcmp({all.key}, 'prop'));
F = Q.layout.prop_flange;
[label, n, Dt, thread, class] = deal({'bolt_set_prop_assumed'}, default('nb'), (value('flange_d') + value('d_o')) / 2, ...
    default('thread'), default('strength_class'));
if ~isempty(F.holes)
    T = gbd.calc.bolt.tables();
    [label, n, Dt] = deal({'bolt_set_prop'}, F.n, F.circle);
    thread = char(T.size(find(T.d <= F.d_bolt + 1e-9, 1, 'last')));
    if ~isempty(F.model)                % a published pattern
        label = {'bolt_set_prop_known', gbd.calc.shared.short(F.d_bolt), thread};
    end
    if ~isempty(F.class)
        class = page(F.class);
    elseif ~isempty(F.model)            % none is enough: the strongest one shows what is missing
        class = 'c12_9';
    end
end
sets(2) = setOf(label, struct('thread', thread, 'strength_class', class, 'bolt_mode', 'axial', ...
    'FA_N', 4000 * M / (n * Dt) + in.thrust / n, ...
    'Tf_Nm', shaft.T_lim, 'nb', n, 'Dt_mm', Dt), struct('Tf_Nm', shaft.entry));
if strcmp(which, 'all')
    sets = [sets, gbd.agb.jointSets(res, 'bolts')];
end
end

function s = setOf(label, v, entry)
label = gbd.calc.shared.say(label{:});
s = struct('label_tr', label{1}, 'label_en', label{2}, 'values', v, 'entry', entry);
end

function c = page(class)
% A property class as the page has it: '10.9' is 'c10_9'.
c = ['c' strrep(class, '.', '_')];
end
