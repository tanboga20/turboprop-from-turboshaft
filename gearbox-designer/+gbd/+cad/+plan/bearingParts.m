function parts = bearingParts(shaft, b, xy, d_o, src, in)
%BEARINGPARTS The parts of the main bearings of a shaft.
%   parts = gbd.cad.plan.bearingParts(shaft, b, xy, d_o, src, in)
%
%   b: the bearings of gbd.cad.plan.bearingRow on the shaft of the diameter d_o [mm], whose
%   place in the design is src ('L.prop.sh.d_o'); xy the axes [x y] they stand on, a row per
%   shaft of this kind; in the inputs of the run (res.R.in), for the mass model.
%   Bearings of one kind and one size, from the same source, are one part with several
%   instances: 'brg_<shaft>_roller' and 'brg_<shaft>_qj'. Where the two rollers of the
%   propeller shaft differ they are the parts 'brg_prop_roller_in' and '..._out'.
%   mass_model_kg is that of the mass model for the bore d_o, whatever is selected. A selected
%   bearing with another bore has the finding brg_bore_mismatch.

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
