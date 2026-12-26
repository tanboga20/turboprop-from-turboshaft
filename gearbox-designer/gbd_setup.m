function gbd_setup()
%GBD_SETUP Add the repository folders to the MATLAB path.
root = fileparts(mfilename('fullpath'));
addpath(root, fullfile(root, 'sizing'));
for d = {'data', 'tests', 'tools'}
    p = fullfile(root, d{1});
    if isfolder(p), addpath(p); end
end
fprintf('gbd_setup: paths added for %s\n', root);
end
