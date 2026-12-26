function B = balance(part, res, bearings)
%BALANCE How far the centre of gravity of a rotating part may lie off its axis.
%   B = gbd.prod.balance(part, res)
%   B = gbd.prod.balance(part, res, bearings)
%     part       a gbd.cad.newPart of the part plan of res
%     res        the gbd.run result, [] for none
%     bearings   those that sit on the part (gbd.prod.bearingsOn)
%   Fields of B, NaN where not known:
%     G        the balance quality grade [mm/s]: 6.3, that of ISO 21940-11:2016, Table 1 for
%              gears and for aircraft gas turbines
%     n        the highest continuous speed of the part [rpm]: that of its shaft in
%              gbd.arch.parts, times n_cont_max of the design
%     rated    true where n is the rated speed: the engine has no higher continuous speed, or
%              none is known (n_cont_max 1)
%     e_um     the permitted distance of the centre of gravity from the axis [µm]:
%              1000 G/(2 pi n/60) (ISO 21940-11:2016, 6.3.3)
%     U_gmm    the permitted residual unbalance of the part [g mm], e_um times its mass in kg.
%              A part balanced on its own gets the same e_um as the whole rotor (9.3)
%     mass_kg  the mass of the part
%     d        the bore of the bearing with the largest run-out on the part [mm]
%     K_ia     the run-out of its inner ring in class P5 [µm] (gbd.std.iso492.innerRunout). The
%              ring moves the axis of the balanced part by half of it

B = struct('G', 6.3, 'n', NaN, 'rated', true, 'e_um', NaN, 'U_gmm', NaN, 'mass_kg', part.mass_kg, ...
    'd', NaN, 'K_ia', NaN);
if nargin > 1 && ~isempty(res)
    s = shaftOf(part.id, gbd.arch.parts(res).shafts);
    if ~isempty(s)
        k = max(1, s.in.n_cont_max);
        [B.n, B.rated] = deal(s.n * k, k == 1);
    end
end
B.e_um = 1000 * B.G / (2 * pi * B.n / 60);
B.U_gmm = B.e_um * B.mass_kg;
if nargin > 2 && ~isempty(bearings)
    K = arrayfun(@(b) gbd.std.iso492.innerRunout(b.d), bearings);
    [B.K_ia, k] = max(K);
    if ~isnan(B.K_ia)
        B.d = bearings(k).d;
    end
end
end

function s = shaftOf(id, S)
% The shaft a part turns with: S holds the input shaft first and the propeller shaft last,
% between them the intermediate shaft of a design with two stages. [] for other parts.
s = S([]);
if isempty(S)
    return
end
switch id
    case {'pinion', 'quill', 'sun1'}
        s = S(1);
    case {'prop_shaft', 'coupling', 'carrier', 'carrier2'}
        s = S(end);
    case {'mid_shaft', 'inter', 'carrier1', 'sun', 'sun2', 'idler_pinion', 'idler_gear'}
        s = S(end - 1);
end
end
