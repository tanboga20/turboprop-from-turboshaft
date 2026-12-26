classdef Calls < handle
%CALLS What a stand-in function of a test was called with: c.note(x) keeps x in c.List and
%   returns the outcome of a step that is done (gbd.accept.outcome).
%
%   Shared helper of the tests (not a test itself).

    properties
        List = {}
    end

    methods
        function r = note(c, x)
            c.List{end + 1} = x;
            r = gbd.accept.outcome('ok');
        end
    end
end
