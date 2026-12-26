function ok = holds(in)
%HOLDS Whether a bolt passes every check of its page.
%   ok = gbd.calc.bolt.holds(in) is true where all checks of gbd.calc.bolt.compute(in) pass, for a
%   search over many bolts and loads, which needs no texts. in has all inputs of the page
%   (gbd.calc.defaults). What the bolt can carry comes from the page, once for each bolt. A load
%   closer to a limit than rounding (1e-9 of it), or outside the range of its input, is left to
%   the page itself, so both always say the same.

[FREE, CLOSE] = deal({'thread', 'strength_class', 'nu', 'friction_class', 'muG', 'muK', 'DKm_mm', 'alphaA', 'Phi', ...
    'bolt_mode', 'muT', 'SH'}, 1e-9);
b = gbd.calc.shared.known('bolt_strength', cellfun(@(f) in.(f), FREE, 'UniformOutput', false), @() strengthOf(in));
load = [in.FA_N, in.Tf_Nm, in.nb, in.Dt_mm];
flange = strcmp(in.bolt_mode, 'flange');
need = 0;                                   % the least clamping force
if flange
    need = 2000 * in.Tf_Nm * in.SH / (in.muT * in.nb * in.Dt_mm);
end
spare = [b.most - in.Phi * in.FA_N, b.clamp - (1 - in.Phi) * in.FA_N - need];
asked = [true flange flange flange];
if numel(load) == 4 && all(load(asked) >= b.lo(asked) & load(asked) <= b.hi(asked)) ...
        && all(abs(spare) > CLOSE * [b.most, b.clamp + need])
    ok = all(spare > 0);
else
    ok = all(strcmp({gbd.calc.bolt.compute(in).checks.state}, 'pass'));
end
end

function b = strengthOf(in)
% The most a load may add to the force of the bolt and its least preload [N], and the ranges of the
% loads as the page has them.
S = gbd.calc.bolt.spec();
[~, k] = ismember({'FA_N', 'Tf_Nm', 'nb', 'Dt_mm'}, {S.inputs.id});
[in.FA_N, in.Tf_Nm] = deal(0);
[in.nb, in.Dt_mm] = deal(S.inputs(k(3)).default, S.inputs(k(4)).default);
rows = gbd.calc.bolt.compute(in).rows;
of = @(id) rows(strcmp({rows.id}, id)).value;
b = struct('most', of('F_SAlim'), 'clamp', of('F_Mmin'), 'lo', [S.inputs(k).lo], 'hi', [S.inputs(k).hi]);
end
