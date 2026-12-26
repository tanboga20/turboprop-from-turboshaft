function [mb, way] = solverMemory(nodes)
%SOLVERMEMORY The free memory that the solution of a housing takes.
%   [mb, way] = gbd.calc.housingfea.solverMemory(nodes) in MB, for a mesh of that many nodes. Without nodes they are for
%   100 000, what the housings of the library engines have about with the elements of the page.
%     mb    one solution in a MATLAB that has the design already
%     way   a process of its own that sizes one way to hold the planets, beyond what it takes when it waits
%   Measured with MATLAB R2023b on Windows, the peak of the memory in use minus what MATLAB held before: 78 000 nodes
%   (PT6A) 2000, 85 000 (T56) 2200, 101 000 (TWD-10B) 2750, 109 000 (T700) 2500, 150 000 (T700 with thick walls and 18
%   ribs) 4450. A process took up to 1600 more, for the design and for what earlier solutions leave behind: its whole peak
%   was 4500 for the T56, 5000 for the CT7-9, 5300 for the TWD-10B, 5700 and 7000 for two ways of the T700.

if nargin < 1
    nodes = 100000;
end
mb = 0.030 * nodes;
way = mb + 1500;
end
