function B = lineBores(values)
%LINEBORES The bores of the oil lines a design needs: suction, pressure and return.
%   B = gbd.calc.lube.lineBores(values): values the inputs the design gives the page of the
%   lubrication (gbd.calc.lube.designSets), the others are the defaults of the page. A line keeps
%   the bore of the page where its oil is slow enough (the limits of gbd.calc.lube.compute). Where
%   it is not, the line gets the smallest aircraft tube that holds the limit, data/tubes.csv: the
%   sizes go by the outer diameter, bore = outer diameter - 2 walls. The flow does not hang on the
%   bore, so v = v_0 (d_0/d)^2.
%   B is a row of three structs, in the order suction, pressure, return:
%     field         the input of the page, 'ds_mm', 'dp_mm' or 'dr_mm'
%     from, to      the bore before and after [mm]
%     size          the size of the tube ('-16'), '' where the bore of the page stays
%     v0, v, limit  the speed before and after and its limit [m/s]
%     mass          what the larger tube and the oil in it add [kg], over the length of the page
%     source_tr, source_en   of the tube, '' where the bore stays
%   Where no tube is large enough, 'to' is the largest one and v stays above the limit. An input
%   the page cannot take gives 1x0. The oil system of the CAD model reads the same bores.

in = gbd.calc.shared.standard('lube');
for f = reshape(fieldnames(values), 1, [])
    in.(f{1}) = values.(f{1});
end
B = struct('field', {'ds_mm', 'dp_mm', 'dr_mm'}, 'from', NaN, 'to', NaN, 'size', '', 'v0', NaN, 'v', NaN, ...
    'limit', NaN, 'mass', 0, 'source_tr', '', 'source_en', '');
out = gbd.calc.lube.compute(in);
[~, k] = ismember({'v_suction', 'v_pressure', 'v_return'}, {out.checks.id});
if any(isnan([out.checks(k).value]))
    B = B(1, zeros(1, 0));
    return
end
root = fileparts(fileparts(fileparts(fileparts(mfilename('fullpath')))));
T = gbd.lib.readLibrary(fullfile(root, 'data', 'tubes.csv'), {'od_in', 'wall_mm'});
od = 25.4 * T.od_in;
bore = od - 2 * T.wall_mm;
reach = [in.Ls_m, in.Lp_m, in.Lr_m];
rho = gbd.calc.shared.oil(char(in.lube_oil), in.Tin_C).rho;
for j = 1:3
    c = out.checks(k(j));
    d = in.(B(j).field);
    [B(j).from, B(j).to, B(j).v0, B(j).v, B(j).limit] = deal(d, d, c.value, c.value, c.limit);
    if c.value <= c.limit
        continue
    end
    v = c.value * (d ./ bore).^2;
    r = find(v <= c.limit, 1);
    if isempty(r)
        r = height(T);
    end
    [B(j).to, B(j).size, B(j).v] = deal(bore(r), char(T.size(r)), v(r));
    [B(j).source_tr, B(j).source_en] = deal(char(T.source_tr(r)), char(T.source_en(r)));
    steel = pi * T.wall_mm(r) * 7.85e-6 * ((bore(r) + T.wall_mm(r)) - (d + T.wall_mm(r)));     % kg/mm
    oil = pi / 4 * (bore(r)^2 - d^2) * rho * 1e-9;
    B(j).mass = (steel + oil) * reach(j) * 1000;
end
end
