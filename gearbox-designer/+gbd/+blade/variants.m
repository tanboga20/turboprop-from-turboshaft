function L = variants(in, P)
%VARIANTS What one blade more or less and a diameter 5 % larger or smaller would bring.
%   L = gbd.blade.variants(in, P) with the inputs in of gbd.blade.propose and its result P
%   gives a struct array with .id ('fewer', 'more', 'smaller', 'larger'), .blades, .D and .P,
%   the blade calculated anew for the same points: with the same lift coefficient, or 0.05
%   beside it where that serves the take-off better (gbd.blade.propose). A blade number below
%   2 or above 8 is left out.

L = struct('id', {}, 'blades', {}, 'D', {}, 'P', {});
in.design = P.design;
if isnan(in.cl(1)) || ~isscalar(in.cl)
    in.cl = min(max(P.cl + [0.05 0 -0.05], 0.30), 0.70);
end
new = {'fewer', in.blades - 1, in.D; 'more', in.blades + 1, in.D; ...
    'smaller', in.blades, 0.95 * in.D; 'larger', in.blades, 1.05 * in.D};
for k = 1:4
    [id, in.blades, in.D] = new{k, :};
    if in.blades >= 2 && in.blades <= 8
        L(end + 1) = struct('id', id, 'blades', in.blades, 'D', in.D, 'P', gbd.blade.propose(in)); %#ok<AGROW>
    end
end
end
