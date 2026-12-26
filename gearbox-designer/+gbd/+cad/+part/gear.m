function p = gear(id, G, blank, opts)
%GEAR An external gear of the part plan: a disc on its shaft, or teeth cut on the shaft.
%   p = gbd.cad.part.gear(id, G, blank)
%   p = gbd.cad.part.gear(id, G, blank, opts)
%   p = gbd.cad.part.gear(id, G, [], struct('shaft', S))   a gear shaft
%
%   G: z, mn [mm], alpha_n [deg], b [mm] and, when they differ from the values in
%   brackets, beta [deg, 0, without a sign], hand ('right' or 'left', needed when beta is
%   not 0), x [0], mate (the id of the mating gear, ['']) and da (the tip diameter of the
%   design [mm], [the formula of gbd.cad.gearData]).
%   blank: bore [mm], web [share of b, rule('web_ratio'); 1 for none], hub_len [mm, b], bore_type, the type of the surface of the bore:
%   ['gear_bore'], or 'raceway' for a planet, whose bore runs on the rollers or, with a
%   plain bearing, on the oil film; chamfer [mm, 0] breaks the edge of the bore at both ends at
%   45°, so that a gear against a shoulder of its shaft stays clear of the fillet in its corner.
%   opts, every field optional:
%     shaft    the shaft the teeth are cut on: its profile (r, z), closed, and z0, the
%              place of the first tooth face on it; its surfaces, params and findings,
%              when given, join those of the part. An output of gbd.cad.part.shaft with z0
%              added will do
%     group    1 or 2, the stage of the gear; the digit the id ends in, else 1
%     qty      number of instances, 1
%     src      where the design holds each value: a struct with a text per parameter, as
%              src.z = 'L.t.zs'; a parameter without one has 'input:<name>'
%
%   The part (gbd.cad.newPart) turns about Z. The teeth run from z = 0 to b (on a shaft
%   from z0 to z0 + b); one tooth space is centred on +Y at the first face.
%   Blank of a disc: a rim down to rf - rule('rim_modules') mn, a hub of
%   rule('hub_ratio') times the bore, at most as large as the rim's inside, and between
%   them a web of rule('web_ratio') b at mid-width when there is more room than
%   rule('web_min_rims') rims, else the full width. A hub_len other than b lies
%   symmetrically about the mid-plane. On a shaft the blank is the shaft joined with the
%   cylinder of the tip circle.
%   Volume: that of the blank less z times the area of a tooth space times b; a helical
%   space keeps its transverse area.
%
%   Features and the fields of their args:
%     'Blank' (Shaft)            profile
%     spur: 'Space' (Pocket)     points, edges (tool and toolEdges of gbd.cad.toothSpace),
%                                z0, z1 (the tooth faces), run
%           'Teeth' (CircPattern)   of ('Space'), step_deg
%     helical, in the body 'Tool': 'SpaceSolid' (CloseSurface)   those of 'Space', the
%                                points at the plane z0, and radius (of the pitch
%                                circle), lead [mm per turn], hand ('right': seen from
%                                +Z the space turns anticlockwise as z grows)
%           'SpacePattern' (CircPattern)   of ('SpaceSolid'), step_deg
%           and 'Teeth' (Remove)  of ('Tool')
%     run is the length [mm] past the faces z0 and z1 the cutter may go on without touching
%     the part, Inf where nothing stands in its way.
%   Surfaces: bore, teeth (d the tip diameter), face_a (z0), face_b, and those of the shaft
%   outside the teeth. References: AXIS_Z, and REF_A at face_a.
%   Finding gear_runout: the shaft beside the teeth is thicker than the root circle.
%   Errors: gbd:cad:gear for sizes that make no gear, gbd:cad:gearShaft for teeth that do
%   not fit on the shaft.

if nargin < 4
    opts = struct();
end
[G, g] = gearInput(G, false);
p = gearStart(id, 'gear', 'carb_steel', opts);
if isfield(opts, 'shaft') && ~isempty(opts.shaft)
    S = opts.shaft;
    z0 = S.z0;
    [seg, run, beside] = gearShaftBlank(S.profile, z0, z0 + G.b, g.ra, g.rf);
    [p, V] = gearTeeth(p, opts, G, g, z0, run);
    if isfield(S, 'params')
        p.params = [p.params, reshape(S.params, 1, [])];
    end
    p = gearParam(p, opts, 'z0', z0, 'mm');
    if isfield(S, 'surfaces')
        s = reshape(S.surfaces, 1, []);
        under = [s.z0] >= z0 - 1e-6 & [s.z1] <= z0 + G.b + 1e-6;
        p.surfaces = [p.surfaces, s(~under)];
    end
    if isfield(S, 'findings')
        p.findings = reshape(S.findings, 1, []);
    end
    p = runout(p, run, beside, g.rf);
else
    [p, V] = gearTeeth(p, opts, G, g, 0, [Inf Inf]);
    [p, seg] = disc(p, opts, blank, G, g);
end
p = gearBody(p, 'Blank', seg, V);
end

function [p, seg] = disc(p, opts, blank, G, g)
% The profile of a disc between its bore and its tip circle, with the parameters and the
% surface of the bore.
if ~isfield(blank, 'bore')
    error('gbd:cad:gear', 'A gear needs the bore of its disc or the shaft it is cut on.');
end
d = blank.bore;
b = G.b;
len = b;
if isfield(blank, 'hub_len') && ~isempty(blank.hub_len)
    len = blank.hub_len;
end
type = 'gear_bore';
if isfield(blank, 'bore_type') && ~isempty(blank.bore_type)
    type = blank.bore_type;
end
if ~any(strcmp(type, {'gear_bore', 'raceway'}))
    error('gbd:cad:gear', 'Unknown type of a gear bore: %s.', char(type));
end
if ~(isscalar(d) && d > 0 && d / 2 < g.rf && isscalar(len) && len > 0)
    error('gbd:cad:gear', ['A bore of %.4g mm and a hub of %.4g mm do not fit in a gear with a root ' ...
        'circle of %.4g mm.'], d, len, 2 * g.rf);
end
rim = gbd.cad.rule('rim_modules') * G.mn;
ri = g.rf - rim;
rh = gbd.cad.rule('hub_ratio') * d / 2;
hubSource = 'rule:hub_ratio';
if rh > ri
    rh = ri;
    hubSource = 'rule:rim_modules';
end
share = gbd.cad.rule('web_ratio');
webSource = 'rule:web_ratio';
if isfield(blank, 'web') && ~isempty(blank.web)
    [share, webSource] = deal(blank.web, 'in.web_ratio');
end
web = share < 1 && ri - rh > gbd.cad.rule('web_min_rims') * rim;
w = b;
if web
    w = share * b;
end
hub = web || abs(len - b) > 1e-9 * b;
if hub && rh <= d / 2
    error('gbd:cad:gear', 'A hub of %.4g mm has no room between the bore and the rim (%.4g and %.4g mm).', ...
        len, d, 2 * ri);
end

c = 0;                                     % the broken edge, at most half of the face it is in
if isfield(blank, 'chamfer') && ~isempty(blank.chamfer)
    room = rh - d / 2;
    if ~hub
        room = g.ra - d / 2;
    end
    c = min([blank.chamfer, room / 2, len / 4]);
end

p = gearParam(p, opts, 'bore', d, 'mm');
if c > 0
    p = gearParam(p, opts, 'chamfer', c, 'mm', 'rule:shoulder_fillet');
end
if hub
    p = gearParam(p, opts, 'hub_d', 2 * rh, 'mm', hubSource);
    p = gearParam(p, opts, 'hub_len', len, 'mm');
end
if web
    p = gearParam(p, opts, 'rim', rim, 'mm', 'rule:rim_modules');
    p = gearParam(p, opts, 'web', w, 'mm', webSource);
end
if hub
    z = (b + [-1 1] * len) / 2;            % the ends of the hub
else
    z = [0 b];
    rh = d / 2;
end
half = [d / 2, z(1); rh, z(1)];
if c > 0
    half = [d / 2, z(1) + c; d / 2 + c, z(1); half(2:end, :)];
end
if web
    half = [half; rh, (b - w) / 2; ri, (b - w) / 2; ri, 0; g.ra, 0];
else
    half = [half; rh, 0; g.ra, 0];
end
seg = gearPath([half; flipud([half(:, 1), b - half(:, 2)])]);
p.surfaces = [gearSurface('bore', type, d, z(1), z(2)), p.surfaces];
end

function p = runout(p, run, beside, rf)
% The finding of a shaft that is thicker than the root circle right beside the teeth.
at = run < 1e-6;
if ~any(at)
    return
end
d = 2 * max(beside(at));
code = 'gear_runout';
say = @(lang, name) sprintf(gbd.ui.str(['cadgear_finding_' code], lang), name, ...
    gbd.ui.fmt(d, lang), gbd.ui.fmt(2 * rf, lang));
p.findings(end + 1) = struct('code', code, 'msg_tr', say('tr', p.name_tr), 'msg_en', say('en', p.name_en));
end
