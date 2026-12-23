function f = padFace(a)
%PADFACE The face of the drive pad of an accessory, as the parts have it.
%   f = gbd.agb.padFace(a) for a struct a with the fields pad (gbd.agb.pads, [] for none), T
%   [N·m] and n [rpm], such as an element of gbd.agb.duties. Lengths in mm.
%
%   A pad without a published size, and an accessory without a pad, get a stand-in: of the
%   pads in force whose size is known, those with the same bolt circle where that is known,
%   the smallest one that carries the torque, else the strongest one; pads of starters only
%   for a pad of a starter. It gives the size of what is drawn, never a rating.
%   Fields of f:
%     id, standard   of the pad the sizes belong to;  stand_in  true for a stand-in
%     shape          'square' or 'round' (the outline is the circle around the pad)
%     outline, pilot, pilot_depth   diameter of the pad and of its pilot recess, its depth
%     shaft_back     how far the end of the shaft lies below the face
%     studs          rows [x y] of the studs about the axis;  d_stud their nominal diameter;
%                    thread, stud_out (NaN where it is not published)
%     z, m           teeth and module of the spline, NaN for a square end
%     hole           struct: depth of the bore in the shaft, its mouth D (0 for none) and the
%                    length F of the mouth; D_ei the major diameter of the spline behind it
%     d_end          least outer diameter of the shaft at its end: the chamfer of the mouth and
%                    a rim of 1 mm; NaN where the spline runs to the end
%     quill          struct with the shaft of the accessory that goes in: L (from its inner end
%                    to the end of the gearbox shaft), spline (its length), land (where its
%                    pilot begins), pilot (its diameter, NaN for none)

T = gbd.agb.data('faces');
p = a.pad;
known = ~isempty(p) && ~isnan(p.studs) && ~isnan(p.outline_mm) && any(T.standard == p.standard);
if ~known
    p = standIn(a, p, T);
end
q = T(T.standard == p.standard, :);
f = struct('id', p.id, 'standard', p.standard, 'stand_in', ~known, 'shape', char(q.shape), 'outline', p.outline_mm, ...
    'pilot', p.pilot_mm, 'pilot_depth', q.pilot_depth_mm, 'shaft_back', q.shaft_back_mm, 'studs', [], 'd_stud', NaN, ...
    'thread', p.stud, 'stud_out', q.stud_out_mm, 'z', p.spline_z, 'm', p.spline_m_mm, ...
    'hole', struct('depth', q.hole_mm, 'D', 0, 'F', 0, 'D_ei', NaN), 'd_end', NaN, ...
    'quill', struct('L', NaN, 'spline', NaN, 'land', NaN, 'pilot', NaN));
circle = p.bolt_circle_mm;
if isnan(circle)
    circle = p.outline_mm - 25.4;           % the four studs of AND20010 are on no circle
end
turn = 90 + (0:p.studs - 1).' * 360 / p.studs;
if f.shape == "square"
    turn = turn - 45;
end
f.studs = circle / 2 * [cosd(turn), sind(turn)];
f.d_stud = str2double(regexp(p.stud, '^\d*\.\d+', 'match', 'once')) * 25.4;
if isnan(f.z)                               % the square end of 0.250 in of AND20005
    f.hole.D_ei = 0.25 * 25.4 * sqrt(2);
    f.quill = struct('L', f.hole.depth - 0.5, 'spline', f.hole.depth - 1, 'land', NaN, 'pilot', NaN);
    return
end
f.hole.D_ei = f.m * (f.z + 1.5);
if q.hole == "plain"
    f.quill = struct('L', f.hole.depth - 0.5, 'spline', f.hole.depth - 0.5, 'land', NaN, 'pilot', NaN);
    return
end
S = gbd.agb.data('splines');
s = S(S.z == f.z & abs(S.m_mm - f.m) < 1e-3, :);
f.hole = struct('depth', s.hole_mm, 'D', s.bore_mm, 'F', s.bore_len_mm, 'D_ei', f.hole.D_ei);
f.d_end = s.chamfer_mm + 2;
f.quill = struct('L', s.quill_mm, 'spline', s.spline_mm, 'land', s.land_mm, 'pilot', s.pilot_mm);
end

function p = standIn(a, p, T)
% The pad whose size stands for one that is not published.
P = gbd.agb.pads();
starter = endsWith(P.id, 'S') | P.use_en == "Starter";
mine = ~isempty(p) && (endsWith(p.id, 'S') || strcmp(p.use_en, 'Starter'));
P = P(P.status == "active" & starter == mine & ismember(P.standard, T.standard) & ~isnan(P.studs), :);
if ~isempty(p) && any(P.bolt_circle_mm == p.bolt_circle_mm)
    P = P(P.bolt_circle_mm == p.bolt_circle_mm, :);
    round_ = ismember(P.standard, T.standard(T.shape == "round"));
    if any(round_)
        P = P(round_, :);
    end
end
P.can = max(P.T_Nm, P.P_kW * 1000 / (a.n * pi / 30));
P = sortrows(P, {'outline_mm', 'can', 'id'});
k = find(P.can >= a.T * (1 - 1e-5), 1);
if isempty(k)
    [~, k] = max(P.can);
end
p = gbd.agb.pads(P.id(k));
end
