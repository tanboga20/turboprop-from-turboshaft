function mb = solverMemory(nodes)
%SOLVERMEMORY The free memory that the solution of a housing takes.
%   mb = gbd.calc.housingfea.solverMemory(nodes) in MB, for a mesh of that many nodes, in a MATLAB that has the design
%   already. Without nodes it is for 100 000, what the housings of the library engines have about with the elements of
%   the page.
%   Measured with MATLAB R2023b on Windows, the peak of the memory in use minus what MATLAB held before: 78 000 nodes
%   (PT6A) 2000, 85 000 (T56) 2200, 101 000 (TWD-10B) 2750, 109 000 (T700) 2500, 150 000 (T700 with thick walls and 18
%   ribs) 4450.

if nargin < 1
    nodes = 100000;
end
mb = 0.030 * nodes;
end
