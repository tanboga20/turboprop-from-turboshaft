classdef EngineStubContext < StubContext
%ENGINESTUBCONTEXT A stand-in for the shell that also holds the inputs of the engine's page.
%   ctx = EngineStubContext() is a StubContext with the parameter model the engine's page
%   (gbd.tools.design.EnginePage) reads through the hidden methods of the window: a
%   registry of its own (Reg: a fresh one, or the registry reg of
%   EngineStubContext(reg)), the definitions and the
%   libraries (inputModel). What the page enters goes into Reg as the window enters it,
%   then the page is refreshed from it (Page, set by the test once the page is built):
%     enterInput(ctx, id, text)        a number typed in the format of Lang
%     chooseInput(ctx, id, value)      a choice; an engine of the library with its data
%     enterRecommended(ctx, id, v)     v with the source "öneri" (src_recommended)
%     goToInput(ctx, id)               GoneTo, then the page's focusField(id)
%   Entered lists each enterRecommended call, {id, v}. The others (choosePropeller,
%   chooseExample, compute, loadExample, clearAll) do nothing;
%   showCallbackError keeps the error in Errors.
%
%   Shared helper of the tests (not a test itself).

    properties
        Reg             % the registry of the inputs (gbd.params.Registry)
        Page = []       % the engine's page it refreshes
        Entered = {}    % the enterRecommended calls, {id, v} each
    end

    properties (Access = private)
        Model
    end

    methods
        function ctx = EngineStubContext(reg)
            if nargin < 1
                reg = gbd.params.Registry();
            end
            ctx.Reg = reg;
            ctx.Model = struct('Reg', ctx.Reg, 'Defs', gbd.params.definitions(), ...
                'Engines', gbd.lib.engines(), 'Propellers', gbd.lib.propellers(), ...
                'Examples', gbd.lib.examples(), 'ReadBy', struct());
        end

        function goToInput(ctx, id)
            ctx.GoneTo = id;
            focusField(ctx.Page, id);
        end
    end

    methods (Hidden)
        function M = inputModel(ctx)
            M = ctx.Model;
        end

        function enterInput(ctx, id, text)
            ctx.Reg.set(id, gbd.ui.parseNum(text, ctx.Lang));
            refresh(ctx);
        end

        function chooseInput(ctx, id, value)
            if strcmp(id, 'engine_id') && any(ctx.Model.Engines.id == value)
                ctx.Reg.set('engine_id', value);
                gbd.lib.applyEngine(ctx.Reg, value);
            else
                ctx.Reg.set(id, value);
            end
            refresh(ctx);
        end

        function enterInputs(ctx, S, source)
            for id = reshape(fieldnames(S), 1, [])
                if nargin > 2
                    ctx.Reg.set(id{1}, S.(id{1}), source);
                else
                    ctx.Reg.set(id{1}, S.(id{1}));
                end
            end
        end

        function enterRecommended(ctx, id, v)
            ctx.Entered{end + 1} = {id, v};
            ctx.Reg.set(id, v, gbd.ui.str('src_recommended', 'tr'));
            refresh(ctx);
        end

        function choosePropeller(~, ~)
        end

        function chooseExample(~, ~)
        end

        function compute(~)
        end

        function loadExample(~, ~)
        end

        function clearAll(~)
        end

        function showCallbackError(ctx, err)
            ctx.Errors{end + 1} = err;
        end

        function refresh(ctx)
            % The page from the registry, as the window refreshes it after a change.
            if ~isempty(ctx.Page)
                refreshInputs(ctx.Page, {[], [], []});
            end
        end
    end
end
