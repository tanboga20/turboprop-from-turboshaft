function tf = isJudged(f, x)
%ISJUDGED The modes of the frequencies f [Hz] that are compared with the excitations x.
%   tf = isJudged(f, x): those below three times the highest excitation, all of them when none
%   is.

tf = f < 3 * max([x.hi]);
tf = tf | ~any(tf);
end
