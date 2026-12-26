function toothDxf(file, part, lang)
%TOOTHDXF The transverse tooth profile of a gear or a ring as a DXF drawing.
%   gbd.cad.toothDxf(file, part)         with its texts in Turkish
%   gbd.cad.toothDxf(file, part, lang)   lang 'tr' or 'en'
%
%   part is a part with teeth (part.gear, see gbd.cad.newPart). The drawing is in mm,
%   centred on the gear's axis, with a tooth space on the +Y axis as in the part. Layers:
%     PROFIL  the outline of all teeth, one closed polyline, anticlockwise: 40 points of the
%             involute on every flank, 8 steps on every root and tip arc
%     BOLUM   the pitch circle, centre line
%     TEMEL   the base circle, dashed
%     DELIK   the bore (surface 'gear_bore') or the outside of a ring ('outer_seat'); empty
%             for a gear cut on its shaft
%     METIN   the data of the teeth (numbers in the format of lang), and what the outline
%             leaves out
%   Below the base circle the flank is a radial line and the root has no fillet, as in
%   gbd.cad.toothSpace; no backlash is taken off. The chords stay within a thousandth of
%   the normal module of the true outline.
%   The tip circle is that of the design (part.gear.da), the root circle that of
%   gbd.cad.gearData. The number of points per arc, the colours, the text height of 2 % of
%   the outer radius and 24 dashes round the pitch circle are assumptions of the app: they
%   change only the look.
%   Error gbd:cad:toothDxf for a part without teeth.

POINTS = 40;
ARC = 8;
if nargin < 3
    lang = 'tr';
end
G = part.gear;
if isempty(G)
    error('gbd:cad:toothDxf', 'The part %s has no teeth.', part.id);
end
g = gbd.cad.gearData(G.z, G.mn, G.beta, G.alpha_n, G.x, G.internal, G.da);
xy = outline(gbd.cad.toothSpace(g, G.z, POINTS - 1).flank, g, G.z, ARC);

D.layers = struct('name', {'PROFIL', 'BOLUM', 'TEMEL', 'DELIK', 'METIN'}, 'color', {7, 1, 3, 7, 7}, ...
    'ltype', {'CONTINUOUS', 'CENTER', 'DASHED', 'CONTINUOUS', 'CONTINUOUS'});
D.entities = [item('POLYLINE', 'PROFIL', xy, []), item('CIRCLE', 'BOLUM', [0 0], g.r), ...
    item('CIRCLE', 'TEMEL', [0 0], g.rb)];
R = max(g.ra, g.rf);
kinds = {'gear_bore', 'outer_seat'};
if ~isempty(part.surfaces)
    d = [part.surfaces(strcmp({part.surfaces.type}, kinds{1 + G.internal})).d];
    if ~isempty(d)
        D.entities(end + 1) = item('CIRCLE', 'DELIK', [0 0], d(1) / 2);
        R = max(R, d(1) / 2);
    end
end

h = 0.02 * R;
num = @(x) gbd.ui.fmt(x, lang, 'Significant', 8);
texts = {sprintf(gbd.ui.str('cadnumbering_dxf_data', lang), num(G.z), num(G.mn), num(G.alpha_n), ...
    num(G.beta), num(G.x)), gbd.ui.str('cadnumbering_dxf_limits', lang)};
for k = 1:numel(texts)
    t = item('TEXT', 'METIN', [-R, -R - 2 * k * h], []);
    t.text = texts{k};
    t.h = h;
    D.entities(end + 1) = t;
end
D.ltscale = 2 * pi * g.r / (24 * 27);       % a period of the centre line is 27 long
gbd.cad.dxf.write(file, D);
end

function xy = outline(flank, g, z, nArc)
% The closed outline of the gear from the right flank of one space, root to tip: per space
% down the right flank, along the root, up the left flank and along the tip of the tooth
% that follows. For a ring the root is the outer circle.
p = complex(flank(:, 1), flank(:, 2));
root = g.rf * p(1) / abs(p(1));            % off the flank where a radial line leads to it
tip = g.ra * p(end) / abs(p(end));
radial = abs([root; tip] - p([1 end])) > 1e-9 * g.r;
p = [root(radial(1)); p; tip(radial(2))];
half = angle(1i / root);                   % of the space at the root, from +Y
a = linspace(-1, 1, nArc + 1).';
rootArc = 1i * g.rf * exp(1i * a(2:end - 1) * half);
tooth = pi / z - angle(1i / tip);          % half-angle of a tooth at the tip
tipArc = 1i * g.ra * exp(1i * (pi / z + a(2:end - 1) * tooth));
one = [flipud(p); rootArc; -conj(p); tipArc];
turned = one * exp(2i * pi * (0:z - 1) / z);
xy = [real(turned(:)), imag(turned(:))];
xy(end + 1, :) = xy(1, :);
end

function e = item(type, layer, xy, r)
e = struct('type', type, 'layer', layer, 'xy', xy, 'r', r, 'a0', [], 'a1', [], 'text', '', 'h', []);
end
