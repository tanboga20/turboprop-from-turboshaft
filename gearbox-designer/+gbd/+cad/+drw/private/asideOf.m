function S = asideOf(S, x)
%ASIDEOF A solid (solidOf) moved by -x, so that the plane at x becomes that of the axis.

if x == 0
    return
end
for k = 1:numel(S)
    if ~isempty(S(k).discs)
        S(k).discs(:, 1) = S(k).discs(:, 1) - x;
    end
    for i = 1:numel(S(k).path)
        S(k).path(i).p(:, 1) = S(k).path(i).p(:, 1) - x;
        if strcmp(S(k).path(i).type, 'arc')
            S(k).path(i).c(1) = S(k).path(i).c(1) - x;
        end
    end
end
end

