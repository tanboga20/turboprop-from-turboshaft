classdef Saat < matlab.unittest.plugins.TestRunnerPlugin
%SAAT Starts no test after a time (posixtime), for isci.m: the run then ends with the error isci:time.
%   Done and Took: the tests that ended before, and their seconds; run gives no results then. Setup: the seconds of the
%   setup of the class, which MATLAB adds to its first test.
    properties (SetAccess = private)
        Limit
        Done = {}
        Took = []
        Setup = 0
    end

    methods
        function p = Saat(limit)
            p.Limit = limit;
        end
    end

    methods (Access = protected)
        function setupTestClass(p, data)
            t = tic;
            setupTestClass@matlab.unittest.plugins.TestRunnerPlugin(p, data);
            p.Setup = p.Setup + toc(t);
        end

        function runTest(p, data)
            if posixtime(datetime('now')) > p.Limit
                error('isci:time', 'The time of this check is over.');
            end
            t = tic;
            runTest@matlab.unittest.plugins.TestRunnerPlugin(p, data);
            p.Done{end + 1} = data.Name;
            p.Took(end + 1) = toc(t);
        end
    end
end
