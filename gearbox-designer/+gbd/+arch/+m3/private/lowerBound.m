function x = lowerBound(s1, s2, g, p0, in)
% The lower bound LB of the mass of a design of M3 with the stages s1 and s2 at the offset
% g: its mass without its input and idler shafts and their bearings, the propeller shaft p0
% (gbd.arch.layout.propShaft) taken without the loads of its gear.
x = gbd.arch.layout.boxMass(gearParts(s1, s2, in), [], p0, envelope(s1, s2, g), in).total;
end
