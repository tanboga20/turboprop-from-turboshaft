function psi = widths()
%WIDTHS The face width ratios a search for a goal tries for each stage.
%   psi = gbd.arch.stage.widths() is the row 0.4, 0.5, ... 1.0 of the ratio of the face width
%   to the pinion diameter (parallel stage) or to the smaller of the sun and planet diameters
%   (planetary stage). The ordinary search keeps the 0.8 of rgb_inputs (psi1, psi2).
%   Lower end: the turboprop gearbox of General Electric's propfan study, 12,500 hp, has 0.39
%   and 0.57 (NASA CR-168113, Table 4.13-2, p. 352: pinions of 30 teeth at 5.00/in and 22 at
%   4.15/in, faces of 2.35 and 3.00 in). Upper end: an assumption of the app. No published
%   limit for aircraft gears was found; a wider face needs a better aligned shaft, which the
%   check of the housing judges (gbd.calc.housingfea). The step 0.1 is an assumption too.

psi = [0.4 0.5 0.6 0.7 0.8 0.9 1.0];
end
