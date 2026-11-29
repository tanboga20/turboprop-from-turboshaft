function results = run_tests()
%RUN_TESTS Run every test of the repository; an error when one fails.
%   run_tests() adds the repository folders to the path (gbd_setup), runs every test
%   class of the tests folder (about ten minutes) and prints the totals. It raises an
%   error when a test fails (assertSuccess); a test filtered by its assumption (the
%   visible-window test where MATLAB cannot show windows) is reported, not an error.
%   results = run_tests() also returns the results (matlab.unittest.TestResult).

root = fileparts(mfilename('fullpath'));
gbd_setup();
r = runtests(fullfile(root, 'tests'));
fprintf('run_tests: %d passed, %d failed, %d incomplete, %.0f s\n', nnz([r.Passed]), ...
    nnz([r.Failed]), nnz([r.Incomplete]), sum([r.Duration]));
assertSuccess(r);
if nargout > 0
    results = r;
end
end
