function M = shaftMoment(v, L, d)
%SHAFTMOMENT The bending moment of a gear shaft at a gear midway between its bearings, for a guide.
%   M = gbd.arch.entries.shaftMoment(v, L, d) is the bending moment [N·m] of a shaft at
%   the first-stage gear it carries midway between two bearings, from the values of a
%   guide (v(name), gbd.trace.guideCalc): L names the span [mm], d the pitch diameter
%   [mm] of the gear on the shaft. The tangential force F_t1 bends the shaft in one
%   plane, the radial force F_r1 and the couple of the axial force F_a1 at the pitch
%   radius in the other; a force at mid-span gives F·L/4 and the couple F_a1·d/2 half of
%   itself (rgb_layout's first-stage shafts):
%     M = √((F_t1·L/4)² + (F_r1·L/4 + F_a1·d/4)²)/1000
%   gbd.arch.m0.run and gbd.arch.m1.run give the moments of their shafts with it.

M = sqrt((v('F_t1') * v(L) / 4)^2 + (v('F_r1') * v(L) / 4 + v('F_a1') * v(d) / 4)^2) / 1e3;
end
