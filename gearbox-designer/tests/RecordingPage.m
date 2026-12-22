classdef RecordingPage < gbd.tools.Page
%RECORDINGPAGE An empty tool page that notes the calls the shell makes on it.
%   P = RecordingPage(parent, ctx, id) is the page of tool id, with nothing in its
%   panel. Calls lists in turn what the shell called: 'relabel', 'designChanged',
%   'shown:1' (its tool opened) and 'shown:0' (another tool opened in its place).
%   ShellTest builds it through the build of a catalog entry ('Tools' option of the
%   window).
%
%   Shared helper of the tests (not a test itself).

    properties
        Calls = {}      % the calls of the shell, in turn
    end

    methods
        function P = RecordingPage(parent, ctx, id)
            P@gbd.tools.Page(parent, ctx, id);
        end

        function relabel(P)
            relabel@gbd.tools.Page(P);
            P.Calls{end + 1} = 'relabel';
        end

        function designChanged(P)
            P.Calls{end + 1} = 'designChanged';
        end

        function shown(P, isShown)
            P.Calls{end + 1} = sprintf('shown:%d', isShown);
        end
    end
end
