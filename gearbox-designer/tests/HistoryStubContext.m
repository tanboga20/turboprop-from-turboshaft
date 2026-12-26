classdef HistoryStubContext < StubContext
%HISTORYSTUBCONTEXT A stand-in for the shell that also holds a run history.
%   ctx = HistoryStubContext() is a StubContext with the hidden methods of the window that
%   the page of the comparison (gbd.tools.design.ComparePage) reads the history by:
%     Runs                 the entries, newest first (gbd.history.empty)
%     add(ctx, res, withResult)   the gbd.run result res as the newest run, one minute after
%                          the last; without its result when withResult is false, as a run of
%                          an earlier session. Its time is 12 s
%     runHistory(ctx)      Runs
%     keepRunResult(ctx, key, res, seconds)   the result put into its entry; Kept lists the
%                          keys
%
%   Shared helper of the tests (not a test itself).

    properties
        Runs
        Kept = {}
    end

    methods
        function ctx = HistoryStubContext()
            ctx.Runs = gbd.history.empty();
        end

        function e = add(ctx, res, withResult)
            n = numel(ctx.Runs) + 1;
            sources = res.sources;
            values = res.params;
            defs = gbd.params.definitions();
            derived = {defs(strcmp({defs.kind}, 'derived')).id};
            s = gbd.history.summaryWith(struct('arch', res.arch, 'mode', res.mode, 'ok', res.ok, ...
                'message_tr', res.message, 'message_en', res.message_en));
            if res.ok
                s.mass = gbd.arch.massOf(res.R.best);
            end
            kept = [];
            if nargin < 3 || withResult
                kept = gbd.diff.keep(res);
            end
            e = struct('no', n, 'time', 740000 + n / 1440, 'id', sprintf('run%d', n), 'inputs', ...
                struct('values', rmfield(values, derived), 'sources', sources), 'summary', s, ...
                'digest', {gbd.diff.digest(res)}, 'seconds', 12, 'result', {kept});
            ctx.Runs = [e, ctx.Runs];
        end

        function H = runHistory(ctx)
            H = ctx.Runs;
        end

        function keepRunResult(ctx, key, res, seconds)
            r = strcmp(gbd.history.keys(ctx.Runs), key);
            [ctx.Runs(r).result, ctx.Runs(r).seconds] = deal(res, seconds);
            ctx.Kept{end + 1} = key;
        end
    end
end
