function [bolt, load, ok] = jointBolt(res, P)
%JOINTBOLT The bolts of the housing joint that hold it at the limit load.
%   [bolt, load, ok] = gbd.cad.plan.jointBolt(res, P): res the gbd.run result of the plan P.
%   bolt has thread and class, as gbd.cad.plan.jointSize takes them; load is what they carry
%   (gbd.calc.bolt.jointLoad); ok tells whether they pass the checks of the bolt page
%   (gbd.calc.bolt.compute) with its default friction, tightening and safety.
%
%   The bolts press the flanges together, and the friction between the flanges carries the
%   torque of the housing; the two dowels only centre the parts. The first of M6, M8, M10 and
%   M12, each in class 8.8 and then 10.9, that is enough is taken: the spacing of the bolts
%   stays, so the least diameter gives the narrowest flange. Class 12.9 is left out, as so hard
%   a steel is sensitive to hydrogen (assumption of the app). Where none is enough, the last
%   one is returned.

S = gbd.calc.bolt.spec();
in = gbd.calc.defaults(S);
in.bolt_mode = 'flange';
H = {gbd.calc.housingfea.designHousing(res, true, false, P), gbd.calc.housingfea.designHousing(res, true, true, P)};
for thread = gbd.cad.plan.jointThreads()
    cast = P.layout.cast;
    cast.bolt = struct('thread', thread{1}, 'class', '8.8');
    half = gbd.cad.plan.housingParts(cast);
    c = half(1).features(strcmp({half(1).features.name}, 'FlangeHoles')).args.circles;
    load = gbd.calc.bolt.jointLoad(H, c(:, 1:2));
    [in.thread, in.FA_N, in.Tf_Nm, in.nb, in.Dt_mm] = deal(thread{1}, load.FA, load.T, load.n, load.Dt);
    for class = {'8.8', '10.9'}
        in.strength_class = ['c' strrep(class{1}, '.', '_')];
        bolt = struct('thread', thread{1}, 'class', class{1});
        ok = all(strcmp({gbd.calc.bolt.compute(in).checks.state}, 'pass'));
        if ok
            return
        end
    end
end
end
