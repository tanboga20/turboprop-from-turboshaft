function needLegacy(tc)
%NEEDLEGACY Leaves a test out where the folder legacy/ is missing.
%   needLegacy(tc) filters the test case tc by assumption. legacy/ holds the sizing engine
%   that came before the app. Tests compare the app with it; the app does not need it, and
%   the published files do not hold it.
%
%   Shared helper of the tests (not a test itself).

root = fileparts(fileparts(mfilename('fullpath')));
tc.assumeTrue(isfolder(fullfile(root, 'legacy', 'rgb_sizing')), 'legacy/ is not here: nothing to compare with');
end
