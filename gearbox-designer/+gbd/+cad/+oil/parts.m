function Q = parts(Y)
%PARTS The parts of an oil system, each with its places in the assembly.
%   Q = gbd.cad.oil.parts(Y) for Y of gbd.cad.oil.system: a struct array of gbd.cad.newPart
%   parts of the group 5, in this order: the manifold, the tubes, one jet for each bore, length and
%   outer diameter, the clamps of the outer tubes, the transfer sleeves, the plugs of the planet pins, the plug and the ring in
%   the bore of the input shaft, the equipment on the gearbox, and the pump and the tank beside it.
%   ids: oil_manifold, oil_tube_a, ..., oil_jet_a, ..., oil_sleeve or oil_sleeve1,
%   oil_pin_plug, oil_filter, oil_chip, ... An instance stands at x_assembly = R x_part + t; R is
%   any turn, not only one about Z as in the parts of the gears, and phase is 0.
%   The drillings in the housing, the carriers and the pins are no parts; they are in
%   Y.branches.drills.

Q = [];
if ~isempty(Y.manifold)
    Q = gbd.cad.oil.manifold(Y.manifold);
end
n = 0;
for b = Y.branches
    for route = {b.route, b.inner}
        if ~isempty(route{1})
            n = n + 1;
            what = label(b);
            Q = [Q, gbd.cad.oil.tube(['oil_tube_' letters(n)], route{1}, b.bore_mm, b.tube_mm, what)]; %#ok<AGROW>
        end
    end
end

% ---- the jets, alike ones one part
J = [Y.branches.jets];
if ~isempty(J)
    J = J([J.nozzle]);
end
if ~isempty(J)
    [sizes, ~, which] = unique(round([[J.d_mm]; [J.L_mm]; [J.D_mm]].', 6), 'rows');
    for k = 1:size(sizes, 1)
        p = gbd.cad.oil.nozzle(['oil_jet_' letters(k)], sizes(k, 1), sizes(k, 2), sizes(k, 3));
        for j = J(which == k)
            p = stand(p, frameOf(j.aim), j.at - j.L_mm * j.aim);
        end
        Q = [Q, p]; %#ok<AGROW>
    end
end

% ---- the clamps of the outer tubes, alike ones one part
if ~isempty(Y.clamps)
    [~, first, which] = unique(round([[Y.clamps.od]; [Y.clamps.bore]].', 6), 'rows');
    for k = 1:numel(first)
        p = gbd.cad.oil.clamp(['oil_clamp_' letters(k)], Y.clamps(first(k)));
        for q = Y.clamps(which == k)
            p = stand(p, frameOf(cross(q.side, -q.in), q.side), q.at);
        end
        Q = [Q, p]; %#ok<AGROW>
    end
end

% ---- the sleeves and the plugs of the carriers
for b = Y.branches([Y.branches.rotating])
    tag = regexprep(b.id, '^carrier', '');
    into = b.drills(strcmp({b.drills.in}, ['oil_sleeve' tag]));
    e = into(1).from(1:2);
    Q = [Q, gbd.cad.oil.sleeve(['oil_sleeve' tag], b.sleeve, e / norm(e), Y.down)]; %#ok<AGROW>
    p = gbd.cad.oil.plug(['oil_pin_plug' tag], b.pins.bore, b.pins.plug_t);
    for k = 1:size(b.pins.at, 1)
        p = stand(p, eye(3), [b.pins.at(k, :), b.pins.z0]);
        p = stand(p, eye(3), [b.pins.at(k, :), b.pins.z1 - b.pins.plug_t]);
    end
    Q = [Q, p]; %#ok<AGROW>
end

% ---- the plug and the ring in the bore of the input shaft
for b = Y.branches(~cellfun(@isempty, {Y.branches.bore}))
    s = b.bore;
    p = gbd.cad.oil.plug('oil_bore_plug', s.d, diff(s.plug));
    Q = [Q, stand(p, eye(3), [s.xy, s.plug(1)])]; %#ok<AGROW>
    p = gbd.cad.oil.plug('oil_bore_ring', s.d, diff(s.dam), s.d_dam);
    Q = [Q, stand(p, eye(3), [s.xy, s.dam(1)])]; %#ok<AGROW>
end

% ---- the ring in the bore of the coupling to the propeller shaft
for b = Y.branches(~cellfun(@isempty, {Y.branches.joint}))
    s = b.joint;
    Q = [Q, stand(gbd.cad.oil.plug('oil_coupling_ring', s.d, diff(s.ring), s.d_open), eye(3), [0 0 s.ring(1)])]; %#ok<AGROW>
end

% ---- the bought parts
for kind = unique({Y.equipment.kind}, 'stable')
    same = Y.equipment(strcmp({Y.equipment.kind}, kind{1}));
    E = struct('kind', kind{1}, 'D', same(1).D, 'L', same(1).L);
    if strcmp(kind{1}, 'pump')
        E = Y.pump;
    elseif strcmp(kind{1}, 'tank')
        E.V_mm3 = pi / 4 * E.D^2 * E.L;
    end
    p = gbd.cad.oil.equipment(['oil_' kind{1}], E);
    for q = same
        p = stand(p, frameOf(q.dir), q.at);
    end
    Q = [Q, p]; %#ok<AGROW>
end
end

function p = stand(p, R, t)
k = numel(p.instances) + 1;
p.instances(k) = struct('name', sprintf('%s.%d', p.id, k), 'R', R, 't', t, 'explode', [0 0 0], 'phase', 0);
p.qty = k;
end

function s = letters(k)
% a, b, ..., z, aa, ab, ...
s = '';
while k > 0
    s = [char('a' + mod(k - 1, 26)), s]; %#ok<AGROW>
    k = floor((k - 1) / 26);
end
end

function t = label(b)
key = b.serves{1};
if b.rotating
    key = [key '_brg'];
end
t = gbd.cad.oil.label(key);
end
