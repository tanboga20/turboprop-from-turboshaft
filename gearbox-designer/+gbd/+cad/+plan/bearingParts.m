function parts = bearingParts(shaft, b, xy, d_o, src, in)
%BEARINGPARTS The parts of the main bearings of a shaft, with their liners and spacers.
%   parts = gbd.cad.plan.bearingParts(shaft, b, xy, d_o, src, in)
%
%   b: the bearings of gbd.cad.plan.bearingRow on the shaft of the diameter d_o [mm], whose
%   place in the design is src ('L.prop.sh.d_o'); xy the axes [x y] they stand on, a row per
%   shaft of this kind; in the inputs of the run (res.R.in), for the mass model.
%   Bearings of one kind and one size, from the same source, are one part with several
%   instances: 'brg_<shaft>_roller' and 'brg_<shaft>_qj'. Where the two rollers of the
%   propeller shaft differ they are the parts 'brg_prop_roller_in' and '..._out'.
%   mass_model_kg is that of the mass model for the bore d_o, whatever is selected. A selected
%   bearing with another bore has the finding brg_bore_mismatch, one that sits in the housing itself
%   because a gear leaves no room for a liner the finding liner_left_out.
%   With liners (b.seat) the bearings are followed by 'liner_<shaft>_<where>', one for each
%   seat (gbd.cad.part.liner), and 'spacer_<shaft>', the ring between the inner rings of the QJ
%   and its roller, as wide as the shoulder of the liner between their outer rings
%   (gbd.cad.part.spacer). The liner that takes the axial load of the shaft has the ring
%   'retainer_<shaft>' before its outer end (gbd.cad.part.retainer). The mass model knows none
%   of them, so their mass_model_kg is 0.

parts = {};
for kind = {'roller', 'qj'}
    left = b(strcmp({b.kind}, kind{1}));
    several = numel(left) > 1 && ~all(arrayfun(@(q) alike(left(1), q), left));
    while ~isempty(left)
        same = arrayfun(@(q) alike(left(1), q), left);
        parts{end + 1} = onePart(shaft, left(same), several, xy, d_o, src, in); %#ok<AGROW>
        left = left(~same);
    end
end
if ~isempty(b(1).seat)
    seats = [b.seat];
    [~, first] = unique([seats.no]);
    for s = seats(first)
        if isempty(s.size)                 % no room for a liner beside a gear
            for i = 1:numel(parts)
                z = vertcat(parts{i}.instances.t);
                if any(abs(z(:, 3) - s.z0) < 1e-9)
                    parts{i}.findings(end + 1) = gbd.cad.plan.finding('liner_left_out', {parts{i}.name_tr, parts{i}.name_en});
                end
            end
            continue
        end
        p = gbd.cad.part.liner(['liner_' shaft '_' s.where], s);
        p.mass_model_kg = 0;
        parts{end + 1} = gbd.cad.plan.place(p, [xy, repmat(s.z0, size(xy, 1), 1)]); %#ok<AGROW>
    end
    h = [seats(first).hold];
    if ~isempty(h)                         % the liner that takes the axial load
        p = gbd.cad.part.retainer(['retainer_' shaft], h);
        p.mass_model_kg = 0;
        turn = 0;
        if ~isempty(h.ring.flats)
            turn = h.ring.flats(1, 1);
        end
        parts{end + 1} = gbd.cad.plan.place(p, [xy, repmat(h.ring.z(1), size(xy, 1), 1)], turn);
    end
    k = find(strcmp({b.kind}, 'qj'));
    q = b([k, k + 1]);
    if min([q.d] + gbd.cad.rule('shoulder_ratio') * ([q.D] - [q.d])) > max([q.d]) + 1
        p = gbd.cad.part.spacer(['spacer_' shaft], q(1), q(2));
        p.mass_model_kg = 0;
        parts{end + 1} = gbd.cad.plan.place(p, [xy, repmat(b(k).z + b(k).B, size(xy, 1), 1)]);
    end                                    % else one of the two does not fit the shaft (brg_bore_mismatch)
end
parts = [parts{:}];
end

function tf = alike(p, q)
tf = abs(p.D - q.D) < 1e-9 && abs(p.B - q.B) < 1e-9 && abs(p.d - q.d) < 1e-9 ...
    && isequal(isempty(p.sel), isempty(q.sel)) ...
    && (isempty(p.sel) || strcmp(p.sel.designation, q.sel.designation));
end

function p = onePart(shaft, b, several, xy, d_o, src, in)
id = ['brg_' shaft '_' b(1).kind];
p = gbd.cad.part.bearing(id, b(1).d, b(1).D, b(1).B, b(1).kind, b(1).sel, struct('src', struct('d', src)));
if several
    % the parts of the inner and the outer roller
    side = regexp(b(1).position, '(in|out)$', 'match', 'once');
    for lang = {'tr', 'en'}
        T = gbd.ui.str(lang{1});
        f = ['name_' lang{1}];
        base = T.(['cad_part_' id]);
        p.(f) = [sprintf(T.(['cadplan_bearing_' side]), base), p.(f)(numel(base) + 1:end)];
    end
    p.id = [id '_' side];
    p.bearing.position = b(1).position;
end
if ~isempty(b(1).sel) && abs(b(1).d - d_o) > 1e-6
    p.findings(end + 1) = gbd.cad.plan.finding('brg_bore_mismatch', {p.name_tr, p.name_en}, b(1).d, d_o, d_o, b(1).d);
end
p.mass_model_kg = rgb_mass('bearing', in, d_o, b(1).kB);
t = zeros(0, 3);
for k = 1:size(xy, 1)
    t = [t; repmat(xy(k, :), numel(b), 1), [b.z].']; %#ok<AGROW>
end
p = gbd.cad.plan.place(p, t);
end
