function [kind, R] = cornerOf(S, j, side)
%CORNEROF The corner at one end of a step.
%   [kind, R] = cornerOf(S, j, side): step j of shaftSteps, side 'start' or 'end'; kind
%   'edge' where the step stands above what is beside it (a smaller step, or the end of the
%   part), 'root' where a larger step rises beside it, 'none' between two steps of one
%   diameter; R the radius of what is beside it, that of the bore at an end of the part.

i = j - 1 + 2 * strcmp(side, 'end');
kind = 'edge';
R = S.ri;
if i >= 1 && i <= S.n
    R = S.R(i);
    if abs(R - S.R(j)) < 1e-9
        kind = 'none';
    elseif R > S.R(j)
        kind = 'root';
    end
end
end
