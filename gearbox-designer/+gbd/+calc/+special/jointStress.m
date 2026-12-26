function s = jointStress(q, k)
%JOINTSTRESS The von Mises stress in the bolts or dowels of a flange that has slipped.
%   s = gbd.calc.special.jointStress(q, k) [MPa] for the joint q of gbd.calc.special.readParts at k
%   times its torque. The friction is taken as lost: the bolts carry the whole torque in shear and
%   the axial force in tension,
%     tau = 2000 k T/(n D_t A_s),  sigma = F_A/A_s,  s = sqrt(sigma^2 + 3 tau^2)
%   So this is the last line of defence; whether the joint slips at all is judged on the page of
%   the bolts (gbd.calc.bolt). Where dowels carry the torque they are a joint of their own, with
%   their whole section, and the bolts beside them have T = 0. The preload is not in here: it holds
%   the joint together and adds no load to a bolt that is pulled to its yield point.

tau = 2000 * k * q.T / (q.n * q.D_t * q.A_s);
s = hypot(q.F_A / q.A_s, sqrt(3) * tau);
end
