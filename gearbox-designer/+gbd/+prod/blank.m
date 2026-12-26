function B = blank(part, mfg, allowance)
%BLANK The blank a part is made from and the volume cut off it.
%   B = gbd.prod.blank(part, mfg)              allowances of data/production/allowances.csv
%   B = gbd.prod.blank(part, mfg, allowance)   a struct with radial_mm, axial_mm, bore_mm
%
%   part a gbd.cad.newPart, mfg 'forged', 'bar', 'casting' or 'bought'. Fields of B:
%     shape     'cylinder', 'stepped' (a forging of several diameters), 'die' (a gear forged in
%               a die with its hub and web), 'tube' (a rolled ring), 'casting', 'pipe' (ready
%               tube, for a tube) or 'plate' (a piece of bar or plate, for a block); '' for a
%               bought part
%     D, d, L   its largest outer diameter, bore and length [mm]; of a casting those of the
%               part (gbd.prod.envelope) with the allowances. A pipe has the diameters of the
%               tube and is axial_mm longer at each end; of a plate L, D and d are its length,
%               width and height
%     steps     of a forging, bar or tube its cylinders, rows [z0 z1 D] in the frame of the
%               part; [] for a casting, a bought part and the shape 'die'
%     section   of the shape 'die' the corners [z r] of its half section; else []
%     V_blank   its volume [mm³]
%     V_part    the planned volume of the part
%     V_teeth   the volume of the tooth spaces, z times the area of a space
%               (gbd.cad.toothSpace) times the face width; 0 without teeth
%     V_chip    V_blank - V_part - V_teeth, what turning, milling and boring take away
%     mass_kg   V_blank times the density of the part's material (gbd.cad.material)
%     source_tr, source_en   the source of the allowances
%   A bar is the solid cylinder around the part, radial_mm larger all round and axial_mm longer
%   at each end. How a forging is shaped follows from three rules, whose limits are in
%   data/production/facts.csv; source names them, the forge decides the shape of its die:
%     ring      a ring, and a gear with a large bore (ring_blank of gbd.prod.facts), is rolled:
%               a tube with the allowances 'rolled', bore_mm smaller at each side of its bore
%     die       a gear no longer than die_length times its diameter is forged in a die that
%               opens along its axis. The die forms what lies open to its two halves: hub, web
%               and rim. Every surface has the allowances, the side faces lean by die_draft. The
%               bore is pierced when it stays die_hole open, else it is solid
%     others    solid, along the steps of the outside of the part (gbd.prod.outline), each with
%               the allowances on its cylinder and its two faces; a step narrower than axial_mm
%               goes with its larger neighbour
%   A casting is the part with bore_mm of metal left in each bearing seat and axial_mm on each
%   of its machined faces (gbd.prod.machined): the face of the joint, both sides of a plate.
%   The volumes and the mass of a bought part are NaN, its sizes those of the part.
%   Error gbd:prod:mfg as gbd.prod.facts.

F = gbd.prod.facts(part, [], mfg);         % refuses a mfg that does not suit the part
E = gbd.prod.envelope(part);
B = struct('shape', '', 'D', E.D, 'd', E.d, 'L', E.L, 'V_blank', NaN, 'V_part', NaN, ...
    'V_teeth', NaN, 'V_chip', NaN, 'mass_kg', NaN, 'steps', [], 'section', [], ...
    'source_tr', '', 'source_en', '');
if strcmp(mfg, 'bought')
    return
end
if nargin > 2
    A = allowance;
else
    T = gbd.prod.data('allowances');
    row = string(mfg);
    if F.ring_blank
        row = "rolled";
    end
    A = table2struct(T(T.mfg == row, :));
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
    B.V_blank = B.V_part + B.V_teeth + machinedLayer(part, A);
elseif strcmp(part.kind, 'tube')
    B.shape = 'pipe';
    B.D = E.D;
    if nargin < 3
        source = gbd.calc.shared.say('production_source_pipe', A.axial_mm);
        [B.source_tr, B.source_en] = source{:};
    end
    B.V_blank = pi / 4 * (B.D^2 - B.d^2) * B.L;
elseif strcmp(part.kind, 'block')
    B.shape = 'plate';
    P = part.params;
    x = cellfun(@(id) P(strcmp({P.name}, id)).value, {'length', 'width', 'height'});
    [B.L, B.D, B.d] = deal(x(1) + 2 * A.axial_mm, x(2) + 2 * A.radial_mm, x(3) + 2 * A.radial_mm);
    B.V_blank = B.L * B.D * B.d;
else
    B.shape = 'cylinder';
    B.d = 0;
    S = gbd.prod.outline(part);
    ends = [S(1, 1) - A.axial_mm, S(end, 2) + A.axial_mm];
    B.steps = [ends, B.D];
    if strcmp(part.kind, 'ring') || F.ring_blank
        B.shape = 'tube';
        B.d = max(E.d - 2 * A.bore_mm, 0);
    elseif strcmp(mfg, 'forged') && strcmp(part.kind, 'gear') && ~isempty(part.profile) ...
            && E.L <= limit('die_length') * E.D
        B.shape = 'die';
        B.steps = [];
        [B.section, B.V_blank, B.d] = dieSection(part, A, limit('die_draft'), limit('die_hole'));
        B.D = 2 * max(B.section(:, 2));
        B.L = max(B.section(:, 1)) - min(B.section(:, 1));
        if nargin < 3
            B = noted(B, 'production_source_die');
        end
    elseif strcmp(mfg, 'forged')
        B.steps = grown(S, A);
        if size(B.steps, 1) > 1
            B.shape = 'stepped';
            if nargin < 3
                B = noted(B, 'production_source_stepped');
            end
        end
    end
    if ~isempty(B.steps)
        B.V_blank = sum(pi / 4 * (B.steps(:, 3).^2 - B.d^2) .* diff(B.steps(:, 1:2), 1, 2));
    end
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

function V = machinedLayer(part, A)
% The metal a casting has on its bearing seats and on its machined faces.
V = A.axial_mm * sum(prod(gbd.prod.machined(part).faces, 2));
for s = part.surfaces(strcmp({part.surfaces.type}, 'bearing_seat_housing'))
    V = V + pi / 4 * (s.d^2 - (s.d - 2 * A.bore_mm)^2) * (s.z1 - s.z0);
end
end

function B = noted(B, key)
% The assumption about the shape, behind the source of the allowances.
more = gbd.calc.shared.say(key);
B.source_tr = [regexprep(B.source_tr, '\.$', '') '. ' more{1}];
B.source_en = [regexprep(B.source_en, '\.$', '') '. ' more{2}];
end

function x = limit(id)
T = gbd.prod.data('facts');
x = T.limit(T.id == id);
end
