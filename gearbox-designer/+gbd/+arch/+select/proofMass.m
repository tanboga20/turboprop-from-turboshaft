function [m, spread] = proofMass(code, L, in)
%PROOFMASS The estimate of a design with its final shafts, as the proof of the lightest one takes it [kg].
%   [m, spread] = gbd.arch.select.proofMass(code, L, in): code the architecture ('M0' to 'M4'), L the design and
%   in the inputs of the calculation. m is the mass of gbd.arch.layout.drawnMass, with the bolts of the
%   housing joint that hold PART of the limit load.
%
%   The drawing finds the loads of the joint from its own parts (gbd.cad.plan.jointBolt). They differ a
%   little from those of the estimate: FA is 0.997 to 1 times as large, measured on 45 designs of each
%   arrangement for six engines. So a design whose bolts just fail in the estimate can be drawn with the
%   next smaller ones, whose flange is narrower too, and is then up to 2 % lighter than its estimate. The
%   proof (gbd.arch.select.prove) must not leave out such a design.
%
%   spread: the drawn mass of a design divided by its m is at most so much smaller than that of the
%   lightest designs of its arrangement. This is an assumption of the proof, which the page names
%   (proof_assume_share). MassModelTest measures it on the same designs.

PART = 0.99;
spread = 0.003;
m = gbd.arch.layout.drawnMass(code, L, in, PART, true).total;
end
