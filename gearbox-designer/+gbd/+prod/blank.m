function B = blank(part, mfg, allowance)
%BLANK The blank a part is made from and the volume cut off it.
%   B = gbd.prod.blank(part, mfg)              allowances of data/production/allowances.csv
%   B = gbd.prod.blank(part, mfg, allowance)   a struct with radial_mm, axial_mm, bore_mm
%
%   part a gbd.cad.newPart, mfg 'forged', 'bar', 'casting' or 'bought'. Fields of B:
%     shape     'cylinder', 'stepped' (a forging of several diameters), 'tube' (a ring gear)
%               or 'casting'; '' for a bought part
%     D, d, L   its largest outer diameter, bore and length [mm]; of a casting those of the
%               part (gbd.prod.envelope) with the allowances
%     steps     of a forging, bar or tube its cylinders, rows [z0 z1 D] in the frame of the
%               part; [] for a casting and a bought part
%     V_blank   its volume [mm³]
%     V_part    the planned volume of the part
%     V_teeth   the volume of the tooth spaces, z times the area of a space
%               (gbd.cad.toothSpace) times the face width; 0 without teeth
%     V_chip    V_blank - V_part - V_teeth, what turning, milling and boring take away
%     mass_kg   V_blank times the density of the part's material (gbd.cad.material)
%     source_tr, source_en   the source of the allowances
%   A bar is the solid cylinder around the part, radial_mm larger all round and axial_mm longer
%   at each end. A forging is solid too but follows the steps of the outside of the part
%   (gbd.prod.outline), each with the same allowances on its cylinder and its two faces; a step
%   narrower than axial_mm goes with its larger neighbour. This shape is an assumption of the
%   app, which source names: the forge decides the shape of its die. A ring starts as a tube,
%   bore_mm smaller at its tip circle on each side. A casting is the part with bore_mm of metal
%   left in each bearing seat and axial_mm on the face of the joint, the faces the design gives.
%   The volumes and the mass of a bought part are NaN, its sizes those of the part.
%   Error gbd:prod:mfg as gbd.prod.facts.

gbd.prod.facts(part, [], mfg);             % refuses a mfg that does not suit the part
E = gbd.prod.envelope(part);
B = struct('shape', '', 'D', E.D, 'd', E.d, 'L', E.L, 'V_blank', NaN, 'V_part', NaN, ...
    'V_teeth', NaN, 'V_chip', NaN, 'mass_kg', NaN, 'steps', [], 'source_tr', '', 'source_en', '');
if strcmp(mfg, 'bought')
    return
end
if nargin > 2
    A = allowance;
else
    T = gbd.prod.data('allowances');
    A = table2struct(T(T.mfg == string(mfg), :));
    B.source_tr = char(A.source_tr);
    B.source_en = char(A.source_en);
end
B.D = E.D + 2 * A.radial_mm;
B.L = E.L + 2 * A.axial_mm;
B.V_part = part.volume_mm3;
B.V_teeth = 0;
if ~isempty(part.gear)
    q = part.gear;
    g = gbd.cad.gearData(q.z, q.mn, q.beta, q.alpha_n, q.x, q.internal, q.da);
    B.V_teeth = q.z * gbd.cad.toothSpace(g, q.z).area * q.b;
end
if strcmp(mfg, 'casting')
    B.shape = 'casting';
    B.V_blank = B.V_part + B.V_teeth + machinedLayer(part, E, A);
else
    B.shape = 'cylinder';
    B.d = 0;
    S = gbd.prod.outline(part);
    ends = [S(1, 1) - A.axial_mm, S(end, 2) + A.axial_mm];
    B.steps = [ends, B.D];
    if strcmp(part.kind, 'ring')
        B.shape = 'tube';
        B.d = max(E.d - 2 * A.bore_mm, 0);
    elseif strcmp(mfg, 'forged')
        B.steps = grown(S, A);
        if size(B.steps, 1) > 1
            B.shape = 'stepped';
            if nargin < 3
                more = gbd.calc.shared.say('production_source_stepped');
                B.source_tr = [regexprep(B.source_tr, '\.$', '') '. ' more{1}];
                B.source_en = [regexprep(B.source_en, '\.$', '') '. ' more{2}];
            end
        end
    end
    B.V_blank = sum(pi / 4 * (B.steps(:, 3).^2 - B.d^2) .* diff(B.steps(:, 1:2), 1, 2));
end
B.V_chip = B.V_blank - B.V_part - B.V_teeth;
B.mass_kg = B.V_blank * gbd.cad.material(part.material).rho;
end

function S = grown(S, A)
% The steps of a part with the allowances on every cylinder and every face: where two steps
% reach over each other the larger one counts.
z = unique([S(:, 1) - A.axial_mm; S(:, 2) + A.axial_mm]);
z = z([true; diff(z) > 1e-9]);
T = [z(1:end - 1), z(2:end), zeros(numel(z) - 1, 1)];
for k = 1:size(T, 1)
    m = mean(T(k, 1:2));
    on = S(:, 1) - A.axial_mm < m & S(:, 2) + A.axial_mm > m;
    T(k, 3) = max(S(on, 3)) + 2 * A.radial_mm;
end
for k = 1:size(T, 1)                       % a die has no step narrower than the allowance: such
    beside = T(max(k - 1, 1):min(k + 1, end), 3);          % a one goes with its larger neighbour
    if diff(T(k, 1:2)) < A.axial_mm - 1e-9
        T(k, 3) = max(beside);
    end
end
S = T([true; abs(diff(T(:, 3))) > 1e-9], :);
S(:, 2) = [S(2:end, 1); z(end)];
end

function V = machinedLayer(part, E, A)
% The metal a casting has on its bearing seats and on the face of its joint.
V = 0;
for s = part.surfaces(strcmp({part.surfaces.type}, 'bearing_seat_housing'))
    V = V + pi / 4 * (s.d^2 - (s.d - 2 * A.bore_mm)^2) * (s.z1 - s.z0);
end
joint = part.surfaces(strcmp({part.surfaces.type}, 'joint_face'));
if isempty(joint)
    return
end
f = part.features;
flange = f(strcmp({f.name}, 'Flange'));
wall = [part.params(strcmp({part.params.name}, 'wall')).value];
if ~isempty(flange)
    face = gbd.cad.profileArea(flange.args.outline);
    for c = f(startsWith({f.name}, 'Cavity'))
        if any(abs([c.args.z0, c.args.z1] - joint(1).z0) < 1e-6)
            face = face - gbd.cad.profileArea(c.args.outline);
        end
    end
else
    face = pi / 4 * (E.D^2 - (E.D - 2 * wall)^2);
end
V = V + A.axial_mm * face;
end
