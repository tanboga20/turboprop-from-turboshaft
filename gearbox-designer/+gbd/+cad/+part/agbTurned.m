function p = agbTurned(id, spec)
%AGBTURNED A turned part of the accessory gearbox: a shaft, a gear on or without its shaft, a
%   quill, a spacer or a seal.
%   p = gbd.cad.part.agbTurned(id, spec), a part of gbd.cad.newPart in group 6 that turns about
%   Z and starts at z = 0. Lengths in mm. Fields of spec:
%     kind       'shaft', 'spacer' or 'equipment'; with a gear the part has the kind 'gear'
%     name       {tr, en}
%     steps      rows [z0 z1 R], the outside without teeth, one behind the other from z = 0 on
%     bores      rows [z0 z1 r], the inside over the same length; r = 0 for solid material
%     gear       [] or a struct with z, mn, alpha_n, b, mate, z0 (its first tooth face; the teeth
%                stand within one step) and src, the sources of its parameters
%     chamfer    [at z = 0, at the other end], the edge breaks of the outside; [0 0] for none
%     bore_chamfer   the edge break at the ends of the bore, one number for both or [first last],
%                0 when left out: a gear put on a shaft clears the fillet at the shoulder it
%                stands against
%     neck       [] or [z0 z1], the step that is the shear neck: it runs into its neighbours
%                with a quarter circle, as large as their difference in radius allows, at most
%                a quarter of its length
%     params     rows {name, value, unit, source}
%     surfaces   rows {id, type, d, z0, z1}
%     bought     true for a part that is bought; material '' for one whose mass only its maker
%                knows
%
%   A gear is a disc between its faces. Where rim and hub leave room for it (more than
%   web_min_rims rims) it gets a web: rim_modules of rim under the root circle, and between
%   rim and step a web of web_ratio b, at least 3 mm so that it can be turned and heat treated
%   (assumption of the app). Volume in closed form (Pappus), less the tooth spaces. Material
%   carb_steel.
%     features  'Body' ('Shaft'), or with teeth 'Blank', 'Space' and 'Teeth' as those of
%               gbd.cad.part.gear
%     refs      AXIS_Z, REF_A at z = 0, with teeth at their first face
%   Error gbd:cad:agb for steps, bores or teeth that make no part.

TOL = 1e-9;
S = spec.steps;
B = spec.bores;
if any(abs(S(2:end, 1) - S(1:end - 1, 2)) > TOL) || any(abs(B(2:end, 1) - B(1:end - 1, 2)) > TOL) ...
        || abs(S(1, 1)) > TOL || abs(B(1, 1)) > TOL || abs(S(end, 2) - B(end, 2)) > 1e-6 ...
        || any(S(:, 2) - S(:, 1) <= TOL) || any(B(:, 2) - B(:, 1) <= TOL)
    error('gbd:cad:agb', 'The steps and bores of the part %s do not follow one another.', id);
end
B(end, 2) = S(end, 2);
for k = 1:size(S, 1)
    inside = B(B(:, 1) < S(k, 2) - TOL & B(:, 2) > S(k, 1) + TOL, 3);
    if any(inside >= S(k, 3) - 0.2)
        error('gbd:cad:agb', 'The bore of the part %s leaves no wall at z = %.4g mm.', id, S(k, 1));
    end
end
kind = spec.kind;
G = spec.gear;
if ~isempty(G)
    kind = 'gear';
end
material = 'carb_steel';
if isfield(spec, 'material')
    material = spec.material;
end
opts = struct('group', 6, 'src', struct());
if ~isempty(G)
    opts.src = G.src;
end
p = gearStart(id, kind, material, opts);
[p.name_tr, p.name_en] = deal(spec.name{:});
if isfield(spec, 'bought') && spec.bought
    p.make_buy = 'buy';
end

% ---- the outside, corner by corner
R = @(k) S(k, 3);
seg = struct('type', {}, 'p', {}, 'c', {}, 'ccw', {});
cb = [0 0];
if isfield(spec, 'bore_chamfer')
    cb = spec.bore_chamfer([1 end]);
end
c = min([spec.chamfer(1), (R(1) - B(1, 3)) / 2, (S(1, 2) - S(1, 1)) / 2]);
at = [B(1, 3) + cb(1), 0];
to([R(1) - c, 0]);
to([R(1), c]);
if ~isempty(G)
    [G, g] = gearInput(G, false);
    z1 = G.z0 + G.b;
    on = find(S(:, 1) <= G.z0 + TOL & S(:, 2) >= z1 - TOL, 1);
    if isempty(on) || S(on, 3) >= g.rf + 1e-6
        error('gbd:cad:agb', 'The teeth of the part %s do not stand on one step below their root circle.', id);
    end
    ri = g.rf - gbd.cad.rule('rim_modules') * G.mn;
    web = max(gbd.cad.rule('web_ratio') * G.b, 3);
    deep = (G.b - web) / 2;
    if ri - S(on, 3) <= gbd.cad.rule('web_min_rims') * (g.rf - ri) || deep < 1
        deep = 0;
    end
end
f0 = gbd.cad.rule('shoulder_fillet');
for k = 1:size(S, 1)
    if ~isempty(G) && k == on
        to([R(k), G.z0 + deep]);
        if deep > 0
            to([ri, G.z0 + deep]);
            to([ri, G.z0]);
        end
        to([g.ra, G.z0]);
        to([g.ra, z1]);
        if deep > 0
            to([ri, z1]);
            to([ri, z1 - deep]);
        end
        to([R(k), z1 - deep]);
    end
    if k == size(S, 1)
        break
    end
    step(k);
end
c = min([spec.chamfer(2), (R(size(S, 1)) - B(end, 3)) / 2, (S(end, 2) - S(end, 1)) / 2]);
to([S(end, 3), S(end, 2) - c]);
to([S(end, 3) - c, S(end, 2)]);
to([B(end, 3) + cb(2), B(end, 2)]);
for k = size(B, 1):-1:1
    to([B(k, 3), B(k, 2) - cb(2) * (k == size(B, 1))]);
    to([B(k, 3), B(k, 1) + cb(1) * (k == 1)]);
end
to([B(1, 3) + cb(1), 0]);

% ---- the features and the volume
name = 'Body';
V = 0;
if ~isempty(G)
    name = 'Blank';
    wide = S(S(:, 3) > g.rf + 1e-9, 1:2);
    run = [min([Inf; G.z0 - wide(wide(:, 2) <= G.z0 + TOL, 2)]), min([Inf; wide(wide(:, 1) >= z1 - TOL, 1) - z1])];
    [p, V] = gearTeeth(p, opts, G, g, G.z0, run);
else
    p.refs(end + 1) = struct('name', 'REF_A', 'type', 'plane', 'z', 0, 'use', 'axial');
end
if isempty(material)                       % its mass is its maker's
    p.material = 'carb_steel';
    p = gearBody(p, name, seg, V);
    [p.material, p.mass_kg] = deal('', NaN);
else
    p = gearBody(p, name, seg, V);
end
for k = 1:size(spec.params, 1)
    p.params(end + 1) = cell2struct(spec.params(k, :), {'name', 'value', 'unit', 'source'}, 2);
end
for k = 1:size(spec.surfaces, 1)
    q = spec.surfaces(k, :);
    s = gearSurface(q{:});
    if isempty(p.surfaces)
        p.surfaces = s;
    else
        p.surfaces(end + 1) = s;
    end
end

    function step(k)
        % From the step k to the next one: a small fillet in the inner corner, and at the
        % shear neck a large one.
        z = S(k, 2);
        [a, b] = deal(S(k, 3), S(k + 1, 3));
        [La, Lb] = deal(S(k, 2) - S(k, 1), S(k + 1, 2) - S(k + 1, 1));
        if abs(a - b) < 1e-9
            return
        end
        f = min([f0, abs(b - a) / 2, La / 4, Lb / 4]);
        if ~isempty(spec.neck) && (abs(spec.neck(1) - z) < TOL || abs(spec.neck(2) - z) < TOL)
            f = min(abs(b - a), diff(spec.neck) / 4);
        end
        if ~isempty(G) && any(abs([G.z0, z1] - z) < TOL)
            f = 0;                         % the tooth faces lie there
        end
        if spec.chamfer(1) == 0 && strcmp(spec.kind, 'equipment')
            f = 0;
        end
        if b > a
            to([a, z - f]);
            to([a + f, z], [a + f, z - f]);
            to([b, z]);
        else
            to([a, z]);
            to([b + f, z]);
            to([b, z + f], [b + f, z + f]);
        end
    end

    function to(q, centre)
        % A line to q, or the arc about centre, which runs clockwise.
        if norm(q - at) <= 1e-9
            at = q;
            return
        end
        if nargin > 1
            seg(end + 1) = struct('type', 'arc', 'p', [at; q], 'c', centre, 'ccw', false);
        else
            seg(end + 1) = struct('type', 'line', 'p', [at; q], 'c', [], 'ccw', false);
        end
        at = q;
    end
end
