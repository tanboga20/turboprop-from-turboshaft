function left = runIn(f, own, over)
%RUNIN What running-in leaves of the tilt of case-hardened or nitrided teeth.
%   left = gbd.calc.housingfea.runIn(f, own, over): f the misalignments a tilt brings over the face
%   width [µm], an array of values not below zero. own [µm] is the misalignment the K_Hβ of the sizing
%   stands for. K_Hβ holds for teeth that have run in, so own is what is left of the deviations of
%   making and mounting, and they are not reduced once more. over is the rating load, K_A K_v times that
%   of f and own (1 when left out): f and own grow with the load, the limit of the wear does not. left is
%   the part of f that stays, so that own + left is the effective misalignment F_βy.
%
%   ISO 6336-1:2019, 7.5.3.2 c), (50): teeth of case-hardened (Eh, IF) or nitrided steel lose y_β = 0.15 F_βx of
%   the misalignment F_βx they start with, at most 6 µm, at any speed.

if nargin < 3
    over = 1;
end
[SHARE, MOST] = deal(0.15, 6 / over);
F = min(own / (1 - SHARE), own + MOST) + f;
left = F - min(SHARE * F, MOST) - own;
end
