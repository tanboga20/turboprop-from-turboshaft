function [lowest, likely] = damping()
%DAMPING The damping of a vibrating gear body, as a share of critical.
%   [lowest, likely] = gbd.calc.gearbody.damping()
%
%   lowest: the lowest value found for a gear at rest. A blow with a hammer gave 0.0011, 0.0016, 0.0023
%   and 0.0012 in four modes between 3 and 7 kHz (El-Bayoumy, Gear Technology, August/September 1984,
%   figure 9: 109.77, 162.73, 229.77 and 118.19 thousandths of a percent). Another gear, hung free,
%   gave 0.0023 along its axis and 0.0042 across it (NASA/TM-2012-217630, table 3). Meshes, oil and the
%   seat on the shaft add to it, so a safety with it is a lowest one.
%
%   likely: 0.02. With it NASA's calculation of the running planetary stage of the UH-60A met the measured
%   stresses of the ring (NASA TP-2789, figure 16). It is the damping of the mesh. No published value was
%   found for the body of a running gear.

[lowest, likely] = deal(0.0011, 0.02);
end
