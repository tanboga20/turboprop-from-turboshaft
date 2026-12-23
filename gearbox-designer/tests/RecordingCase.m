classdef RecordingCase < handle
%RECORDINGCASE A stand-in test case that counts the failures of the qualifications it is given.
%   rc = RecordingCase() takes the place of the test case of a shared helper of the tests
%   (verifyGuide) when a test wants to see that helper fail on a case made wrong on
%   purpose: each qualification below records a failure, with its diagnostic, instead of
%   failing the running test. rc.Failures lists the diagnostics in turn.
%   Its qualifications are those verifyGuide uses: assertEqual, verifyEqual (isequal),
%   verifyEmpty, verifyNotEmpty, verifyTrue and verifyGreaterThanOrEqual.
%
%   Shared helper of the tests (not a test itself).

    properties
        Failures = cell(1, 0)   % the diagnostic of each failed qualification
    end

    methods
        function assertEqual(rc, actual, expected, varargin)
            rc.record(isequal(actual, expected), varargin{:});
        end

        function verifyEqual(rc, actual, expected, varargin)
            rc.record(isequal(actual, expected), varargin{:});
        end

        function verifyEmpty(rc, actual, varargin)
            rc.record(isempty(actual), varargin{:});
        end

        function verifyNotEmpty(rc, actual, varargin)
            rc.record(~isempty(actual), varargin{:});
        end

        function verifyTrue(rc, actual, varargin)
            rc.record(isequal(actual, true), varargin{:});
        end

        function verifyGreaterThanOrEqual(rc, actual, floor, varargin)
            rc.record(all(actual >= floor), varargin{:});
        end
    end

    methods (Access = private)
        function record(rc, ok, diagnostic)
            % A failure with its diagnostic ('' without one) when ok is false.
            if ~ok
                if nargin < 3
                    diagnostic = '';
                end
                rc.Failures{end + 1} = diagnostic;
            end
        end
    end
end
