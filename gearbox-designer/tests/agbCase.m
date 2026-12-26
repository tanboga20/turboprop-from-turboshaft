function c = agbCase(name)
%AGBCASE An accessory list with the reducer it hangs on, made without running a design.
%   c = agbCase(name) for an engine of the library, 'study_t700', 'ct7_9', 't56_a1' or
%   'pt6a_1971', has the fields
%     acc   gbd.agb.list of the published list of the engine
%     in    gbd.arch.baseInputs of the inputs of its example
%     A     gbd.agb.duties(acc, in)
%     Y     the fields of gbd.agb.site the search reads: the shafts, faces, bosses and keep-out
%           circles of a design the app found for this engine, written down here (M1, for the
%           PT6A M2)
%     t     the shaft the accessories are driven from in the tests: the intermediate shaft, for
%           the T56 the input shaft, for the PT6A the propeller shaft
%   Shared helper of the tests (not a test itself).

persistent kept
if isempty(kept)
    kept = containers.Map();
end
if ~isKey(kept, name)
    reg = todayMaterials(gbd.accept.inputsOf(name));
    S = reg.toStruct();
    c.in = gbd.arch.baseInputs(S);
    c.acc = gbd.agb.list(gbd.agb.defaults(name), struct('ok', false, 'params', S));
    c.A = gbd.agb.duties(c.acc, c.in);
    switch name
        case 'study_t700'
            c.Y = offset(148.0445, 278.6, [22000 6089.3], [40 45], [388.5 1403.6], [-22.72 -25.36], 70, 85, 554.3, [154 325.8]);
        case 'ct7_9'
            c.Y = offset(184.0203, 366.4, [22000 5808], [45 50], [692 2621.2], [-18.36 -21], 32.5, 90, 502.1, [162 227.6]);
        case 't56_a1'
            c.Y = offset(267.75, 463.5, [13800 4401.7], [60 70], [2322 7279.8], [-30.78 -36.06], 40, 125, 648.4, [218 289.9]);
        case 'pt6a_1971'
            c.Y = coaxial(263, [2199 33000], [65 20], [2429 162], 388.3, [138 207.3]);
    end
    c.t = c.Y.takeoffs(1 + any(strcmp(name, {'study_t700', 'ct7_9'})));
    kept(name) = c;
end
c = kept(name);
end

function Y = offset(a, D, n, d, T, z, r_engine, r_flange, front, nose)
% An offset stage: the input shaft at [0 a], the intermediate shaft on the propeller axis.
t = [takeoff('in', n(1), 1, [0 a], 'rear', d(1), T(1), z(1), 'shaft'), ...
    takeoff('mid', n(2), -1, [0 0], 'rear', d(2), T(2), z(2), 'own')];
Y = site('M1', t, 'rear', front, nose, [0 a 100 z(1); 0 0 110 z(2)], [0 0 D; 0 a D]);
Y.keep = [circle([0 a], r_engine, 'rear'), circle([0 0], r_flange, 'front')];
end

function Y = coaxial(D, n, d, T, front, nose)
% All shafts on one axis: the propeller shaft in front, the floating input shaft behind.
t = [takeoff('prop', n(1), 1, [0 0], 'front', d(1), T(1), front, 'shaft'), ...
    takeoff('in', n(2), 1, [0 0], 'rear', d(2), T(2), 0, 'sleeve')];
Y = site('M2', t, 'front', front, nose, zeros(0, 4), [0 0 D]);
Y.keep = [circle([0 0], d(2) / 2 + 10, 'rear'), circle([0 0], d(1) + 10, 'front')];
end

function Y = site(arch, t, mount, front, nose, bosses, outline)
Y = struct('ok', true, 'arch', arch, 'takeoffs', t, 'keep', [], 'mount', mount, ...
    'face', struct('rear', 0, 'front', front), 'nose', struct('D', nose(1), 'length', nose(2), 'ribs', 0), ...
    'bosses', bosses, 'outline', outline, 'flange', gbd.cad.rule('housing_flange_width'));
end

function t = takeoff(id, n, rot, xy, side, d_o, T, z, drive)
t = struct('id', id, 'n', n, 'rot', rot, 'xy', xy, 'side', side, 'd_o', d_o, 'd_i', 0.6 * d_o, 'T', T, 'z', z, 'ahead', 0, 'room', 20, ...
    'direct', strcmp(drive, 'own'), 'drive', drive, 'floating', strcmp(drive, 'sleeve'));
end

function k = circle(xy, r, side)
k = struct('xy', xy, 'r', r, 'side', side);
end
