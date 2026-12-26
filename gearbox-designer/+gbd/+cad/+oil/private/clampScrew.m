function s = clampScrew(cast)
%CLAMPSCREW The screw of a tube clamp and its wire insert in a post of the housing.
%   s = clampScrew(cast): cast the material of the housing, as gbd.mat.physics gives it. The
%   insert is sized as those of the liner rings (gbd.cad.plan.linerHold): the thread in the
%   casting has to hold the whole preload. Fields thread, class, d, P, L, insert, tap (the hole
%   for the insert), depth (of that hole), head, s, F_M, pull and M_A, lengths in mm.

persistent kept metal
if isempty(kept) || ~strcmp(metal, cast.id)
    root = fileparts(fileparts(fileparts(fileparts(fileparts(mfilename('fullpath'))))));
    T = gbd.lib.readLibrary(fullfile(root, 'data', 'cad', 'fasteners.csv'), {'d', 'P', 's', 'k'});
    T = T(T.size == "M5", :);                              % the hole of the clamps takes no thicker one
    in = gbd.calc.defaults(gbd.calc.bolt.spec());
    [in.bolt_mode, in.FA_N, in.thread, in.strength_class] = deal('axial', 0, 'M5', 'c8_8');
    r = gbd.calc.bolt.compute(in);
    of = @(id) r.rows(strcmp({r.rows.id}, id)).value;
    Rm = gbd.cad.grade(cast.id).Rm_MPa * gbd.cad.rule('hold_hot');
    for insert = [1.5 2 2.5 3] * T.d
        pull = pi * (T.d + 0.65 * T.P) * 0.6 * Rm * insert / 3;
        if pull >= of('F_M')
            break
        end
    end
    t = 2 * gbd.lib.readLibrary(fullfile(root, 'data', 'cad', 'oil_clamps.csv'), {'band_mm'}).band_mm(1);
    LENGTHS = [8 10 12 16 20];                             % ISO 4017
    L = LENGTHS(find(LENGTHS >= t + insert, 1));
    kept = struct('thread', 'M5', 'class', '8.8', 'd', T.d, 'P', T.P, 'L', L, 'insert', insert, 'tap', T.d + 1.299 * T.P, ...
        'depth', L - t + gbd.cad.rule('hold_runout') * T.P, 'head', T.k, 's', T.s, 'F_M', of('F_M'), 'pull', pull, 'M_A', of('M_A'));
    metal = cast.id;
end
s = kept;
end
