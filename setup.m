function setup()
%SETUP  Adds the design tools of this repository to the MATLAB path.
%   Run once from the repository root:   setup
%   Then try:   try_it          (change the engine and see the gearbox)
%               run_all_tests   (check every tool against its reference values)

root = fileparts(mfilename('fullpath'));
addpath(root);
addpath(genpath(fullfile(root, 'calc')));
v = ver('MATLAB');
fprintf('Turboprop power transmission tools added to the path (MATLAB %s).\n', v.Release);
if isempty(ver('pde'))
    fprintf('Note: the PDE Toolbox is not installed; the housing and dynamics FE tests will not run.\n');
end
end
