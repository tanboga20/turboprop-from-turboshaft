function B = build(E, part)
%BUILD The body of an edited part: profile, planned features, volume, surfaces.
%   B = gbd.cad.edit.build(E, part): E a list of gbd.cad.edit.fromPart in which
%   gbd.cad.edit.check finds no error, part the design's part it belongs to. B has
%     profile    closed profile (r, z) with every turned operation
%     features   the planned features in their order, as gbd.cad.newPart has them. The first,
%                'Body' (a shaft or pin) or 'Blank' (a gear), is the turned body of the steps
%                with their chamfers and fillets and the bore, a disc with its hub, web and
%                rim; then those of the teeth or, on the flange of a shaft, the holes for the
%                propeller, as long as the last step has room for them; then one or two per
%                operation, named after its
%                number: Groove_<n>, Relief_<n>, CentreHole_<n> (type 'Groove'), Keyway_<n>,
%                CrossHole_<n>, Holes_<n> ('Pocket'), HolesPattern_<n> ('CircPattern').
%                args.dV_mm3 is the volume the feature adds to the part or, below zero, takes
%                away: what a measurement after it has to find. args.item is the id of the
%                item, args.items those of the turned body
%     volume_mm3 the sum of the dV_mm3
%     dV         the volume of each item [mm³], in the order of E.items; the teeth have
%                their tooth spaces taken off
%     surfaces   the functional surfaces of the design's part that the edited one still has,
%                and those of its new splines
%     refs       its references

gear = strcmp(part.kind, 'gear');
teeth = 0;                                 % the volume of the tooth spaces
if gear
    [A, rc] = gbd.cad.profileArea(part.features(1).args.profile);
    teeth = 2 * pi * rc * A - part.volume_mm3;
end
if strcmp(E.body, 'disc')
    Q = discBody(E, part);
    dz = 0;
    own = strcmp({E.items.type}, 'gear');
else
    Q = shaftBody(E);
    S = shaftSteps(E);
    own = strcmp({E.items.type}, 'teeth');
    dz = 0;
    if any(own)
        s = part.surfaces(strcmp({part.surfaces.id}, 'teeth'));
        z = [S.z0(S.k == find(own)), S.z1(S.k == find(own))];
        dz = z(1) - s.z0;
        run = runOf(Q.blank, z, part.gear.df / 2);
    end
end
B.profile = Q.profile;
B.dV = Q.dV;
B.dV(own) = B.dV(own) - teeth;
F = reshape(part.features(2:end), 1, []);
holes = strcmp({F.name}, 'PropellerHoles');
if any(holes)
    a = F(holes).args;
    if max(hypot(a.circles(:, 1), a.circles(:, 2)) + a.circles(:, 3) / 2) < S.R(end)
        [a.z0, a.z1] = deal(S.z0(end), S.z1(end));
        a.dV_mm3 = -pi / 4 * sum(a.circles(:, 3).^2) * (a.z1 - a.z0);
        B.dV(S.k(end)) = B.dV(S.k(end)) + a.dV_mm3;
        F(holes).args = a;
    else
        F(holes) = [];                     % a flange cut down has lost them
    end
    Fh = F;
    F = F([]);
else
    Fh = F([]);
end

cut = {Q.cuts.args};
cut = unique(cellfun(@(a) a.item, cut, 'UniformOutput', false));
turned = ~ismember({E.items.id}, cut);
first = struct('name', part.features(1).name, 'type', 'Shaft', 'body', 'PartBody', 'count', 1, ...
    'args', struct('profile', Q.blank, 'dV_mm3', sum(Q.dV(turned)), 'items', {{E.items(turned).id}}));
for k = 1:numel(F)
    F(k).args.dV_mm3 = 0;                  % a cutter of helical teeth is a body of its own
    if isfield(F(k).args, 'z0')
        F(k).args.z0 = F(k).args.z0 + dz;
        F(k).args.z1 = F(k).args.z1 + dz;
        if strcmp(E.body, 'shaft')
            F(k).args.run = run;
        end
    end
    switch F(k).type
        case 'Pocket'
            F(k).args.dV_mm3 = -teeth / part.gear.z;
        case 'CircPattern'
            if strcmp(F(k).body, 'PartBody')
                F(k).args.dV_mm3 = -teeth * (part.gear.z - 1) / part.gear.z;
            end
        case 'Remove'
            F(k).args.dV_mm3 = -teeth;
    end
end
B.features = [first, F, Fh, Q.cuts];
B.volume_mm3 = sum(B.dV);
if strcmp(E.body, 'disc')
    [B.surfaces, B.refs] = discSurfaces(E, part);
else
    [B.surfaces, B.refs] = shaftSurfaces(E, S, part, dz);
end
end

function [s, refs] = discSurfaces(E, part)
s = part.surfaces;
refs = part.refs;
b = E.items(strcmp({E.items.type}, 'gear')).L;
hub = E.items(strcmp({E.items.type}, 'hub'));
len = b;
if ~isempty(hub)
    len = hub.L;
end
k = strcmp({s.id}, 'bore');
s(k).d = E.items(strcmp({E.items.type}, 'bore')).d;
[s(k).z0, s(k).z1] = deal((b - len) / 2, (b + len) / 2);
end

function [s, refs] = shaftSurfaces(E, S, part, dz)
% The cylinders take the diameter of the step they now lie on; a cylinder or a face that is
% no longer there is left out.
s = part.surfaces;
refs = part.refs;
keep = true(1, numel(s));
for k = 1:numel(s)
    if any(strcmp(s(k).id, {'teeth', 'face_a', 'face_b'})) && strcmp(part.kind, 'gear')
        [s(k).z0, s(k).z1] = deal(s(k).z0 + dz, s(k).z1 + dz);
    elseif isnan(s(k).d)
        keep(k) = any(abs([S.z0, S.z1(end)] - s(k).z0) < 1e-6);
    else
        j = find(S.z0 <= s(k).z0 + 1e-6 & S.z1 >= s(k).z1 - 1e-6, 1);
        keep(k) = ~isempty(j);
        if keep(k)
            if ~any(strcmp(s(k).type, {'bolt_hole', 'dowel_hole'}))      % those are drilled through it
                s(k).d = 2 * S.R(j);
            end
        end
    end
end
s = reshape(s(keep), 1, []);
n = sum(strcmp({s.type}, 'spline_seat'));
for I = E.items(strcmp({E.items.type}, 'spline'))
    n = n + 1;
    j = strcmp({E.items(S.k).id}, I.on);
    z = S.z0(j) + [I.z, I.z + I.L];
    s(end + 1) = struct('id', sprintf('spline_%d', n), 'type', 'spline_seat', 'd', 2 * S.R(j), ...
        'z0', z(1), 'z1', z(2), 'center', [0 0]); %#ok<AGROW>
end
k = strcmp({refs.name}, 'REF_A');
if strcmp(part.kind, 'gear')
    refs(k).z = refs(k).z + dz;
elseif any(k) && ~any(abs([S.z0, S.z1(end)] - refs(k).z) < 1e-6)
    refs(k).z = S.z0(1);
end
end

function run = runOf(seg, z, rf)
% The free length past the tooth faces z, as gbd.cad.part.gear gives it: up to the nearest
% place where the part leaves the root circle, Inf where it never does.
p = cat(3, seg.p);
wide = squeeze(max(p(:, 1, :))).' > rf + 1e-9;
hi = squeeze(max(p(:, 2, :))).';
lo = squeeze(min(p(:, 2, :))).';
run = [Inf Inf];
below = wide & hi <= z(1) + 1e-9 & lo < z(1) - 1e-9 | wide & hi < z(1) - 1e-9;
above = wide & lo >= z(2) - 1e-9 & hi > z(2) + 1e-9 | wide & lo > z(2) + 1e-9;
if any(below)
    run(1) = max(z(1) - max(hi(below)), 0);
end
if any(above)
    run(2) = max(min(lo(above)) - z(2), 0);
end
end
