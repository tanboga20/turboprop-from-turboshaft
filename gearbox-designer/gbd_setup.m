function gbd_setup()
%GBD_SETUP Add the repository folders to the MATLAB path.
root = fileparts(mfilename('fullpath'));
addpath(root, fullfile(root, 'legacy', 'rgb_sizing'));
for d = {'data', 'tests'}
    p = fullfile(root, d{1});
    if isfolder(p), addpath(p); end
end
fprintf('gbd_setup: paths added for %s\n', root);
end
