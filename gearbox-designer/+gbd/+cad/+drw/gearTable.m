function G = gearTable(part, P, T, lang)
%GEARTABLE The gear data of a sheet: what the maker of the teeth needs beside the view.
%   G = gbd.cad.drw.gearTable(part, P, T, lang): part with teeth, P the part plan it comes
%   from (for its mate), T its proposals (the accuracy class), lang 'tr' or 'en'. A row struct
%   array with label_tr, label_en and value (a text in lang), 1x0 for a part without teeth:
%     number of teeth, normal module, normal pressure angle, helix angle with the hand,
%     lead, profile shift coefficient, addendum and dedendum, reference, tip, root and base
%     diameter, face width; external gears: the base tangent length over k teeth; accuracy class;
%     the mating gear, its number of teeth and the centre distance
%   The tip diameter and the face width stand in brackets: the view gives them.
%
%   Lengths in mm to 0.001, angles in degrees to 0.0001. Lead pi d / tan(beta). Base tangent
%   length without backlash, W_k = mn cos(an) [pi (k - 1/2) + z inv(at)] + 2 x mn sin(an), over
%   k teeth, the whole number nearest to z/pi (tan(at)/cos(bb)^2 - inv(at)) + 1/2, at which the
%   gauge touches near the reference circle (involute geometry: the tangent of the base
%   cylinder; bb the base helix angle). A gear with g.crown [mm] has a row for the crown along its
%   teeth. One with g.helix [mm] has a row for the slope of its flanks: metal is off at the engine end where it is
%   positive, at the propeller end where it is negative, on both flanks with g.helix_both.

G = struct('label_tr', {}, 'label_en', {}, 'value', {});
G = reshape(G, 1, 0);
g = part.gear;
if isempty(g)
    return
end
say = @(key) gbd.ui.str(['drwsheet_' key], lang);
num = @(x, n) gbd.cad.drw.fmtValue(round(x, n), lang);
row('z', num(g.z, 0));
row('mn', [num(g.mn, 4) ' mm']);
row('alpha_n', [num(g.alpha_n, 4) '°']);
hand = say(['hand_' g.hand]);
ends = {'engine', 'propeller'};
if g.beta == 0
    row('beta', ['0° (' say('hand_none') ')']);
else
    row('beta', [num(g.beta, 4) '° ' hand]);
    row('lead', [num(pi * g.d / tand(g.beta), 3) ' mm']);
end
row('x', num(g.x, 4));
row('depth', [num(abs(g.da - g.d) / 2, 3) ' / ' num(abs(g.d - g.df) / 2, 3) ' mm']);
row('d', [num(g.d, 3) ' mm']);
row('da', ['(' num(g.da, 3) ' mm)']);
row('df', [num(g.df, 3) ' mm']);
row('db', [num(g.db, 3) ' mm']);
row('b', ['(' num(g.b, 3) ' mm)']);
if isfield(g, 'crown') && ~isempty(g.crown) && g.crown > 0
    row('crown', [num(g.crown, 4) ' mm']);
end
if isfield(g, 'helix') && ~isempty(g.helix) && g.helix ~= 0
    both = '';
    if isfield(g, 'helix_both') && g.helix_both
        both = '_both';
    end
    row(['helix_' ends{1 + (g.helix < 0)} both], [num(abs(g.helix), 3) ' mm']);
end
if ~g.internal
    at = atan(tand(g.alpha_n) / cosd(g.beta));
    bb = asin(sind(g.beta) * cosd(g.alpha_n));
    inv = tan(at) - at;
    k = max(2, round(g.z / pi * (tan(at) / cos(bb)^2 - inv) + 0.5));
    W = g.mn * cosd(g.alpha_n) * (pi * (k - 0.5) + g.z * inv) + 2 * g.x * g.mn * sind(g.alpha_n);
    if W * sin(bb) < g.b                   % the gauge finds both flanks
        G(end + 1) = struct('label_tr', sprintf(gbd.ui.str('drwsheet_gear_span', 'tr'), k), ...
            'label_en', sprintf(gbd.ui.str('drwsheet_gear_span', 'en'), k), 'value', [num(W, 3) ' mm']);
    end
end
c = T.classes(strcmp({T.classes.kind}, 'gear_class'));
if ~isempty(c)
    row('class', c(1).class);
end
mate = P.parts(strcmp({P.parts.id}, g.mate));
if ~isempty(mate)
    row('mate', mate(1).partNo);
    row('mate_z', num(mate(1).gear.z, 0));
    if ~isempty(mate(1).instances) && ~isempty(part.instances)
        v = part.instances(1).t(1:2) - mate(1).instances(1).t(1:2);
        row('centre', [num(hypot(v(1), v(2)), 3) ' mm']);
    end
end

    function row(key, value)
        G(end + 1) = struct('label_tr', gbd.ui.str(['drwsheet_gear_' key], 'tr'), ...
            'label_en', gbd.ui.str(['drwsheet_gear_' key], 'en'), 'value', value);
    end
end
