classdef DesignShell < handle
%DESIGNSHELL What the window of the app answers about a design that has just been calculated.
%   ctx = gbd.accept.DesignShell(res, check) for the gbd.run result res and its full check
%   (gbd.audit.run), [] for none. gbd.status.now(ctx) and gbd.failure.now(ctx) then read the design
%   as they do in the window, where nobody has done more with it yet: no page has inputs or a result,
%   no input was changed and the limits are those of the app. The finite element results are the
%   stored ones of the app; nothing is written.

    properties (SetAccess = private)
        Result
        Check
        Log
    end

    methods
        function ctx = DesignShell(res, check)
            [ctx.Result, ctx.Check, ctx.Log] = deal(res, check, gbd.status.Log());
        end

        function res = designResult(ctx)
            res = ctx.Result;
        end

        function tf = designStale(~)
            tf = false;
        end

        function T = currentInputs(ctx)
            T = gbd.arch.inputTexts(ctx.Result.params);
        end

        function A = designCheck(ctx)
            A = ctx.Check;
        end

        function own = ownLimits(~)
            own = struct();
        end

        function L = statusLog(ctx)
            L = ctx.Log;
        end

        function in = toolInputs(~, ~)
            in = [];
        end

        function out = toolResult(~, ~)
            out = [];
        end

        function folders = feaFolders(~)
            folders = {'', ''};         % none of a user, those of the app (gbd.fea.Store)
        end
    end
end
