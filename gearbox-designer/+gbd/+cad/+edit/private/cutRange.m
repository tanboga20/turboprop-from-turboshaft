function z = cutRange(I, L)
%CUTRANGE Where an operation lies on its step.
%   z = cutRange(I, L): [z0 z1] of the item I from the start of its step of the length L [mm].

switch I.type
    case 'cross_hole'
        z = I.z + [-1 1] * I.d / 2;
    case 'relief'
        z = [0, I.L];
        if strcmp(I.side, 'end')
            z = L - [I.L, 0];
        end
    otherwise
        z = [I.z, I.z + I.L];
end
end
