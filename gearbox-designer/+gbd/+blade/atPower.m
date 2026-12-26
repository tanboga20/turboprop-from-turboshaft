function R = atPower(B, op)
%ATPOWER A constant speed propeller at one flight point: the blade angle that takes the power.
%   R = gbd.blade.atPower(B, op) with the blade B and the point op as in gbd.blade.analyse,
%   but .P [W] shaft power instead of .turn. The governor of such a propeller turns the
%   blades until they take the engine's power at the set speed; R is the result of
%   gbd.blade.analyse at that angle, and
%     .beta75   blade angle at 75 % of the radius [deg]
%     .eta      thrust times speed over the power asked for, when it was found
%     .found    false when no angle takes the power: then R is the point of the greatest power
%   Of several angles the smallest is taken: the one whose sections have not stalled.

b75 = interp1(B.r / (B.D / 2), B.beta, 0.75);
from = (-6:3:75) - b75;
found = true;
for k = 1:3
    op.turn = from;
    R = gbd.blade.analyse(B, op);
    i = find(R.P(1:end - 1) < op.P & R.P(2:end) >= op.P, 1);
    if isempty(i)
        found = false;
        break
    end
    from = linspace(from(i), from(i + 1), 13);
end
if found
    w = (op.P - R.P(i)) / (R.P(i + 1) - R.P(i));
    op.turn = R.turn(i) + w * (R.turn(i + 1) - R.turn(i));
else
    [~, i] = max(R.P);
    op.turn = R.turn(i);
end
R = gbd.blade.analyse(B, op);
if found                        % the search ends a few millionths beside the power asked for
    R.eta = R.T * op.V / op.P;
end
R.beta75 = b75 + op.turn;
R.found = found;
end
