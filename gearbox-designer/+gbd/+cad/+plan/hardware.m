function H = hardware(housing, walls, bolt)
%HARDWARE The bolts, dowels, pins and snap rings of a part plan, bought and not modelled.
%   H = gbd.cad.plan.hardware(housing, walls, bolt): housing the parts of the housing, walls
%   those of gbd.cad.plan.wall, bolt thread and class of the bolts of the joint
%   (gbd.cad.plan.jointBolt), [] for M6 8.8. H is a struct array with
%     id               'joint_bolt', 'joint_nut', 'joint_washer', 'joint_dowel', and for each ring
%                      gear 'ring_pin' and 'ring_snap', with a 2 behind it for the second one
%     name_tr, name_en
%     size             'M6 x 35', '5 x 50 mm'
%     thread, class    of a bolt its thread and its property class (ISO 898-1): 'M6', '8.8';
%                      '' for the others
%     standard         'ISO 4017', '' for a snap ring that is made to size
%     qty, grip_mm     the number of pieces, and the thickness a bolt or dowel goes through
%                      (for a pin its length in the ring)
%     mass_kg          of one piece, from its volume and the density of steel
%     material_tr, material_en   what it is made of, with its class or hardness, and
%     class_source_tr, class_source_en   where these come from (data/cad/fastener_classes.csv)
%     source_tr, source_en   where the sizes come from
%   The bolts go through the flanges of the halves and the plate between them, with a washer
%   under head and nut; their length is the next one of the usual lengths that leaves two
%   threads beyond the nut. The sizes of bolt, nut and washer are those of
%   data/cad/fasteners.csv. A dowel is as long as the parts are thick; a ring pin has the
%   next smaller usual length to the width of its ring. Nut and washer have the class that goes
%   with the class of the bolt.

joint = gbd.cad.plan.jointSize(bolt);
root = fileparts(fileparts(fileparts(fileparts(mfilename('fullpath')))));
T = gbd.lib.readLibrary(fullfile(root, 'data', 'cad', 'fasteners.csv'), ...
    {'d', 'P', 's', 'k', 'm', 'washer_d1', 'washer_d2', 'washer_h'});
B = table2struct(T(T.size == string(joint.thread), :));
LENGTHS = [16 20 25 30 35 40 45 50 55 60 65 70 80 90 100 110 120];      % mm, bolts and parallel pins
rho = gbd.cad.material('carb_steel').rho;
bar = @(d, L) pi / 4 * d^2 * L * rho;
hex = @(s, h) sqrt(3) / 2 * s^2 * h * rho;
core = B.d - 0.6495 * B.P;                     % the pitch diameter, as heavy as the thread
value = @(name) housing(1).params(strcmp({housing(1).params.name}, name)).value;
flange = arrayfun(@(p) p.features(strcmp({p.features.name}, 'Flange')).args, housing);
grip = sum([flange.z1] - [flange.z0]);
L = LENGTHS(find(LENGTHS >= grip + 2 * B.washer_h + B.m + 2 * B.P, 1));
n = value('n_bolts');
[size_, dowel] = deal(char(B.size), value('d_dowel'));
own = {char(B.source_tr), char(B.source_en)};
H = [row('joint_bolt', sprintf('%s x %g - %s', size_, L, joint.class), 'ISO 4017', n, grip, hex(B.s, B.k) + bar(core, L), own)
    row('joint_nut', size_, 'ISO 4032', n, NaN, hex(B.s, B.m) - bar(core, B.m), own)
    row('joint_washer', size_, 'ISO 7089', 2 * n, NaN, bar(B.washer_d2, B.washer_h) - bar(B.washer_d1, B.washer_h), own)
    row('joint_dowel', sprintf('%g x %g mm', dowel, grip), 'ISO 8734', value('n_dowels'), grip, bar(dowel, grip), ...
        ruleSource('housing_dowel_d'))].';
[H(1).thread, H(1).class] = deal(joint.thread, joint.class);
k = 0;
for w = walls
    if isempty(w.hold)
        continue
    end
    k = k + 1;
    tag = '';
    if k > 1
        tag = '2';
    end
    h = w.hold;
    len = min(h.L, max([LENGTHS(LENGTHS <= h.L), 0]));
    if len == 0
        len = h.L;
    end
    H = [H, row(['ring_pin' tag], sprintf('%g x %g mm', h.d, len), 'ISO 8734', h.n, h.L, bar(h.d, len), ruleSource('ring_pins_min')), ...
        row(['ring_snap' tag], sprintf('%.5g x %g mm', h.groove_d, h.snap_t), '', 1, NaN, ...
        bar(h.groove_d, h.snap_t) - bar(h.snap_d_i, h.snap_t), ruleSource('ring_snap_t'))]; %#ok<AGROW>
end
KIND = struct('joint_bolt', 'bolt', 'joint_nut', 'nut', 'joint_washer', 'washer', 'joint_dowel', 'pin', ...
    'ring_pin', 'pin', 'ring_snap', 'ring');
kinds = cellfun(@(id) KIND.(regexprep(id, '2$', '')), {H.id}, 'UniformOutput', false);
H = gbd.cad.plan.madeOf(H, kinds, joint.class);
end

function r = row(id, size_, standard, qty, grip, mass, source)
name = gbd.calc.shared.say(['cadplan_' regexprep(id, '2$', '')]);
r = struct('id', id, 'name_tr', name{1}, 'name_en', name{2}, 'size', size_, 'thread', '', 'class', '', 'standard', standard, 'qty', qty, ...
    'grip_mm', grip, 'mass_kg', mass, 'source_tr', source{1}, 'source_en', source{2});
end

function s = ruleSource(id)
[~, tr, en] = gbd.cad.rule(id);
s = {tr, en};
end
