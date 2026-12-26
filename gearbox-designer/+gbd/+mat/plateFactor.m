function [f, why] = plateFactor(id)
%PLATEFACTOR How much thicker the plates of a planet carrier are in an alloy than in 4340.
%   f = gbd.mat.plateFactor(id) for a grade of the library. The load of the pins turns the two plates
%   in their own plane, so their stress goes with 1/t: f is the largest of 1, the ratio of the yield
%   strengths Rp0.2(4340)/Rp0.2(id) and the root (E(4340)/E(id))^(1/3), which keeps a plate as stiff
%   against bending. The strengths are the lowest ones a source guarantees.
%   Assumption of the app: the rule carrier_plate_ratio is right for
%   4340, whose carriers were sized with it. How far the pins lean, which goes with E itself, has its
%   own check (gbd.mat.carrierTilt), and so has fatigue at the bores of the pins and at the posts
%   (gbd.mat.carrierFatigue). [f, why]: 'strength', 'stiffness' or '' for 1. f is 1 for an alloy without values.

[E0, R0] = gbd.mat.plate('4340');
[E, R] = gbd.mat.plate(id);
[f, k] = max([1, R0 / R, (E0 / E)^(1 / 3)]);
why = {'', 'strength', 'stiffness'};
why = why{k};
end
