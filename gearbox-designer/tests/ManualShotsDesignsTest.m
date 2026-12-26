classdef ManualShotsDesignsTest < ManualShotsTest
%MANUALSHOTSDESIGNSTEST The pictures of the manual whose window needs a design of its own.
%   The tests of ManualShotsTest with the other half of the pictures: the goal, the accessory gearbox, two designs
%   beside each other, the CT7 and the PT6A. One class took all of them in 25 minutes, the longest of the suite.

    methods (Access = protected)
        function names = pictures(tc)
            T = gbman.shotList(fullfile(fileparts(mfilename('fullpath')), 'fixtures', 'manual_shots'));
            names = reshape(cellstr(T.shot(ismember(T.setup, tc.DESIGNS))), 1, []);
        end
    end
end
