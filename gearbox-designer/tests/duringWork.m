function tf = duringWork()
%DURINGWORK Whether the program is still being changed.
%   The results that come with the app (data/results, data/fea) are calculated once, when the program is
%   finished. Until then every change would make them old, though the numbers stay the same. With the
%   environment variable GBD_DURING_WORK = 1 the tests that ask for results of exactly this program are
%   filtered (incomplete, not passed), and ResultsStoreTest compares the mass of one engine calculated anew
%   instead. Without the variable, as before a release, they have to pass.

tf = strcmp(getenv('GBD_DURING_WORK'), '1');
end
