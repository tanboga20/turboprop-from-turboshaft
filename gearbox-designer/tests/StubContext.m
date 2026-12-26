classdef StubContext < handle
%STUBCONTEXT A stand-in for the shell, the context of a tool page in the tests.
%   ctx = StubContext() offers the whole context API a page uses to reach the shell
%   (StubContext.API lists its methods, the window offers the same) and keeps in open
%   properties what a page asked of it, so a test sets the answers and reads the calls:
%     Lang          language of the interface, 'tr' (default) or 'en'
%     Result        the design result shown (designResult), [] for none
%     Stale         the inputs changed after that result (designStale), false
%     Seconds       the time that design took (designSeconds), NaN
%     Inputs, Results   containers.Map of each tool's inputs and last result by tool id
%                   (toolInputs / setToolInputs, toolResult / setToolResult); a tool's
%                   result is that of its inputs: a page clears it when an input changes
%     Status        the last setStatus call, struct text and tone; [] before one
%     Errors        cell of the MException objects reportError was given
%     Clipboard     the last text copyText was given, ''
%     SaveFile, OpenFile   what askSaveFile and askOpenFile return, '' (given up)
%     SaveAsked     the last askSaveFile(ctx, ext, name) call, struct ext and name; []
%                   before one. ext is the extension with its dot ('.csv', '.xlsx',
%                   '.pdf'), name the suggested file name with that extension; the
%                   shell's question takes the same form, and the stub refuses another
%                   (StubContext:ext)
%     Failing       names of the methods copyText and askSaveFile that raise
%                   StubContext:failing instead of answering (a shell that fails), {}
%     Confirm       what confirmAction returns, true
%     Opened        the tool last opened (openTool), which currentTool returns, ''
%     Given         what it was opened with (the third argument of openTool), []
%     FeaFolders    where the FEA results are kept (feaFolders), {'', ''}: the user's own
%                   in memory only, those of the app from data/fea
%     GoneTo        the input last asked for by goToInput, ''
%     PdfFcn        what printPdf calls, [ok, why] = f(htmlFile, pdfFile); by default
%                   one that writes nothing and answers false and 'no_edge'
%     OutputFolder  the output folder (outputFolder, chooseOutputFolder), ''
%     OutputMessage the last showOutputMessage call, struct text (@(lang) or text of one
%                   language, as given) and tone; [] before one
%
%   Shared helper of the tests (not a test itself).

    properties (Constant)
        API = {'language', 'designResult', 'designStale', 'currentInputs', 'statusLog', 'toolInputs', 'setToolInputs', ...
            'toolResult', 'setToolResult', 'setStatus', 'reportError', 'copyText', ...
            'askSaveFile', 'askOpenFile', 'confirmAction', 'openTool', 'currentTool', ...
            'compute', 'isComputeEnabled', 'chooseDesign', 'goalOf', 'goalsTried', 'goalInput', ...
            'designCheck', 'checkDesign', 'ownLimits', 'setOwnLimits', ...
            'designSeconds', 'goToInput', 'printPdf', 'outputFolder', 'feaFolders', ...
            'chooseOutputFolder', 'showOutputMessage'}
    end

    properties
        Lang = 'tr'
        Result = []
        Stale = false
        Seconds = NaN
        Inputs
        Results
        Status = []
        Errors = {}
        Clipboard = ''
        SaveFile = ''
        SaveAsked = []
        Failing = {}
        OpenFile = ''
        Confirm = true
        Opened = ''
        Given = []
        FeaFolders = {'', ''}
        GoneTo = ''
        PdfFcn = @noEdge
        OutputFolder = ''
        OutputMessage = []
        Goal = []               % goalOf
        Tried = []              % goalsTried
        Objective = 'min_mass'  % goalInput
        Check = []              % designCheck
        Limits = struct()       % ownLimits
        Typed = struct()        % currentInputs: the inputs that differ from those of the result
        Steps                   % statusLog
        Asked = {}              % the calls of compute, chooseDesign and checkDesign
    end

    methods
        function ctx = StubContext()
            ctx.Inputs = containers.Map('KeyType', 'char', 'ValueType', 'any');
            ctx.Results = containers.Map('KeyType', 'char', 'ValueType', 'any');
            ctx.Steps = gbd.status.Log();
        end

        function lang = language(ctx)
            lang = ctx.Lang;
        end

        function res = designResult(ctx)
            res = gbd.tools.cad.withDetail(ctx.Result, ctx.toolInputs('cad.mounts'), ctx.toolInputs('cad.parts'));
        end

        function tf = designStale(ctx)
            tf = ctx.Stale;
        end

        function T = currentInputs(ctx)
            T = struct();
            if ~isempty(ctx.Result)
                T = gbd.arch.inputTexts(ctx.Result.params);
            end
            for f = fieldnames(ctx.Typed).'
                T.(f{1}) = ctx.Typed.(f{1});
            end
        end

        function L = statusLog(ctx)
            L = ctx.Steps;
        end

        function compute(ctx)
            ctx.Asked{end + 1} = 'compute';
        end

        function tf = isComputeEnabled(~)
            tf = true;
        end

        function chooseDesign(ctx, choice)
            ctx.Asked{end + 1} = choice;
        end

        function F = goalOf(ctx)
            F = ctx.Goal;
        end

        function G = goalsTried(ctx)
            G = ctx.Tried;
        end

        function v = goalInput(ctx)
            v = ctx.Objective;
        end

        function chooseInput(ctx, id, v)
            if strcmp(id, 'objective')
                ctx.Objective = v;
            else
                ctx.Asked{end + 1} = {id, v};
            end
        end

        function A = designCheck(ctx, ~)
            A = ctx.Check;
        end

        function checkDesign(ctx, tier)
            ctx.Asked{end + 1} = tier;
        end

        function own = ownLimits(ctx)
            own = ctx.Limits;
        end

        function setOwnLimits(ctx, own)
            ctx.Limits = own;
        end

        function s = designSeconds(ctx)
            s = ctx.Seconds;
        end

        function S = toolInputs(ctx, id)
            S = [];
            if isKey(ctx.Inputs, id)
                S = ctx.Inputs(id);
            end
        end

        function setToolInputs(ctx, id, S)
            ctx.Inputs(id) = S;
        end

        function out = toolResult(ctx, id)
            out = [];
            if isKey(ctx.Results, id)
                out = ctx.Results(id);
            end
        end

        function setToolResult(ctx, id, out)
            ctx.Results(id) = out;
        end

        function setStatus(ctx, text, tone)
            ctx.Status = struct('text', text, 'tone', tone);
        end

        function reportError(ctx, err)
            ctx.Errors{end + 1} = err;
        end

        function copyText(ctx, text)
            failing(ctx, 'copyText');
            ctx.Clipboard = text;
        end

        function file = askSaveFile(ctx, ext, name)
            failing(ctx, 'askSaveFile');
            if isempty(regexp(ext, '^\.[A-Za-z0-9]+$', 'once')) || ~endsWith(name, ext)
                error('StubContext:ext', ['askSaveFile takes the extension with its dot ' ...
                    '(''.csv'') and a name with that extension: %s, %s'], ext, name);
            end
            ctx.SaveAsked = struct('ext', ext, 'name', name);
            file = ctx.SaveFile;
        end

        function file = askOpenFile(ctx, ~)
            file = ctx.OpenFile;
        end

        function tf = confirmAction(ctx, ~, ~)
            tf = ctx.Confirm;
        end

        function openTool(ctx, id, given)
            ctx.Opened = id;
            ctx.Given = [];
            if nargin > 2
                ctx.Given = given;
            end
        end

        function id = currentTool(ctx)
            id = ctx.Opened;
        end

        function goToInput(ctx, id)
            ctx.GoneTo = id;
        end

        function [ok, why] = printPdf(ctx, htmlFile, pdfFile)
            [ok, why] = ctx.PdfFcn(htmlFile, pdfFile);
        end

        function folders = feaFolders(ctx)
            folders = ctx.FeaFolders;
        end

        function folder = outputFolder(ctx)
            folder = ctx.OutputFolder;
        end

        function folder = chooseOutputFolder(ctx)
            folder = ctx.OutputFolder;
        end

        function showOutputMessage(ctx, text, tone)
            ctx.OutputMessage = struct('text', text, 'tone', tone);
        end
    end
end

function [ok, why] = noEdge(~, ~)
% The default PDF printer of the stand-in: no Edge, nothing written.
ok = false;
why = 'no_edge';
end

function failing(ctx, method)
% StubContext:failing when the test made method fail (Failing).
if any(strcmp(ctx.Failing, method))
    error('StubContext:failing', 'The shell could not do %s.', method);
end
end
