function U = filmSteps(U1, U2)
%FILMSTEPS The sliding speeds just above the steps of the film limit between two speeds.
%   U = gbd.calc.plainbearing.filmSteps(U1, U2) is a row, in ascending order, of the
%   sliding speeds a billionth above those at which the table of the film limit
%   (gbd.calc.plainbearing.limits, h_lim) steps up, 1, 3, 10 and 30 m/s, and that lie
%   above U1 and below U2 [m/s]; 1x0 when there is none. The limit is constant between
%   two steps and the film grows with the speed, so over a range of speeds the film is
%   nearest its limit at one end of the range or just above a step.

persistent S
if isempty(S)
    S = gbd.calc.plainbearing.limits().h_lim.U(2:end - 1) * (1 + 1e-9);
end
U = S(S > U1 & S < U2);
end
