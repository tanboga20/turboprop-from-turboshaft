function r = drawnRules(in)
%DRAWNRULES The rules of the drawings and what follows from them alone, read once.
%   r = gbd.arch.layout.drawnRules(): every rule of data/cad/geometry.csv as a field, and the
%   sizes of the bolts, pins and ribs that follow from the rules. gbd.arch.layout.drawnMass lays
%   out the parts of a design with them.
%   r = gbd.arch.layout.drawnRules(in): in the inputs of a run. r.alloy is then the metal of its housing
%   (gbd.mat.physics), on which the liners, the rings that hold them and their screws depend. It is []
%   without in, which stands for A357. r.web_ratio is the web the user gives, where in has one.

persistent R
if isempty(R)
    T = gbd.cad.rule();
    R = cell2struct(num2cell(T.value), cellstr(T.id), 1);
    R.pins = [3 4 5 6 8 10 12 16];             % mm, as gbd.cad.plan.ringHold
    R.thread = table2struct(gbd.lib.readLibrary(fullfile(fileparts(fileparts(fileparts(fileparts( ...
        mfilename('fullpath'))))), 'data', 'cad', 'fasteners.csv'), {'d', 'P', 's', 'k'}));
    R.hub_least = gbd.cad.edit.rule('hub_ratio_min');
    R.p_ring = gbd.cad.grade('A357').Rp02_MPa / R.casting_factor / R.ring_pin_margin;
    for k = 1:4
        R.joint(k) = joint(k, R);
    end
    phi = (0:119) * 2 * pi / 120;
    [R.cos, R.sin] = deal(cos(phi), sin(phi));
    rib = pi / 2 + (0:R.rib_n - 1).' * 2 * pi / R.rib_n;
    R.view = cos(rib - phi);
    R.view(R.view < 0.05) = NaN;               % tangents that lie along the rib or behind it
    R.alloy = [];
end
r = R;
if nargin > 0
    r.alloy = gbd.mat.physics(in, 'housing');
    if isfield(in, 'web_ratio')
        r.web_ratio = in.web_ratio;
    end
end
end

function J = joint(k, r)
% The bolts of the housing joint with the k-th thread of gbd.cad.plan.jointThreads: the width
% of the flange, the hole and the volume of a bolt with its nut and two washers, without and
% with a middle plate (gbd.cad.plan.hardware); for the classes 8.8 and 10.9 the most a bolt may
% take of the load and its least clamping force [N] (gbd.calc.bolt.compute with its defaults).
threads = gbd.cad.plan.jointThreads();
q = gbd.cad.plan.jointSize(struct('thread', threads{k}, 'class', '8.8'));
F = gbd.lib.readLibrary(fullfile(fileparts(fileparts(fileparts(fileparts(mfilename('fullpath'))))), ...
    'data', 'cad', 'fasteners.csv'), {'d', 'P', 's', 'k', 'm', 'washer_d1', 'washer_d2', 'washer_h'});
F = table2struct(F(F.size == string(threads{k}), :));
CLASSES = {'c8_8', 'c10_9'};
core = pi / 4 * (F.d - 0.6495 * F.P)^2;        % the thread weighs as its pitch diameter
hex = sqrt(3) / 2 * F.s^2;
set_ = zeros(1, 2);
for j = 1:2
    grip = 2 * r.housing_flange_t + (j - 1) * r.housing_plate_t;
    long = gbd.cad.plan.boltLength(grip + 2 * F.washer_h + F.m + 2 * F.P);
    set_(j) = hex * (F.k + F.m) + core * (long - F.m) + pi / 2 * (F.washer_d2^2 - F.washer_d1^2) * F.washer_h;
end
b = gbd.calc.defaults(gbd.calc.bolt.spec());
[b.bolt_mode, b.thread, b.FA_N] = deal('flange', threads{k}, 0);
[most, clamp] = deal(zeros(1, 2));
for j = 1:2
    b.strength_class = CLASSES{j};
    rows = gbd.calc.bolt.compute(b).rows;
    value = @(id) rows(strcmp({rows.id}, id)).value;
    [most(j), clamp(j)] = deal(0.1 * value('F_02'), value('F_Mmin'));
end
J = struct('thread', threads{k}, 'width', q.width, 'hole', q.hole, 'set', set_, 'most', most, 'clamp', clamp, 'Phi', b.Phi, ...
    'slip', 2000 * b.SH / b.muT, 'FA', NaN, 'T', NaN, 'n', NaN, 'Dt', NaN);
end
