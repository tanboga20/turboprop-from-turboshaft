function [d, life, own] = leastBore(v, d_o, in)
%LEASTBORE The smallest bore at which the catalogue has a bearing for one place of a design.
%   [d, life, own] = gbd.size.leastBore(v, d_o, in): v are the values of the place
%   (gbd.calc.bearing.designSets), d_o is the diameter of its shaft [mm] and in the sizing inputs. d is
%   d_o where a bearing of that bore reaches the life asked for, else the next bore in steps of
%   in.shaft_step that has one, at most gbd.size.limits().more larger and not above in.shaft_d_max. It is
%   NaN when none has. life is the life the bearing taken there is judged by [h]
%   (gbd.calc.bearing.select): Inf for a place that no load reaches, NaN without a bearing. own is the
%   longest life at the bore d_o itself [h], NaN when nothing is made for it.
%   gbd.size.settle makes a shaft thicker by it, gbd.goal.nearEqual says whether a design can last.

v.d_mm = d_o;
[pick, cands] = gbd.calc.bearing.choose(v);
own = max([cands.life, NaN]);
[d, life] = deal(d_o, lifeOf(pick, cands));
if ~strcmp(pick.result, 'none')
    return
end
for d = d_o + in.shaft_step:in.shaft_step:min(d_o + gbd.size.limits().more, in.shaft_d_max)
    v.d_mm = d;
    if ~strcmp(gbd.calc.bearing.choose(v).result, 'none')
        if nargout > 1
            [pick, cands] = gbd.calc.bearing.choose(v);
            life = lifeOf(pick, cands);
        end
        return
    end
end
d = NaN;
end

function h = lifeOf(pick, cands)
h = NaN;
if strcmp(pick.result, 'unloaded')
    h = Inf;
elseif ~strcmp(pick.result, 'none')
    h = cands(find(strcmp({cands.designation}, pick.designation), 1)).life;
end
end
