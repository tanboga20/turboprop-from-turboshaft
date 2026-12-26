function writeScript(res, file)
%WRITESCRIPT Annotated MATLAB script that reproduces a gbd.run result.
%   gbd.report.writeScript(res, file)
%
%   file is the .m file to write (UTF-8; its folder is made when missing). Its name must
%   be a valid MATLAB name, as a script runs by its name (gbd:report:file otherwise).
%   Its first line, the help line of the script, names the architecture res shows
%   (res.arch) and the kind of run (res.mode: forced or automatic), either left out when
%   res does not know it. The script, in Turkish, calls gbd_setup, sets the independent
%   parameters (every non-derived one of gbd.params.definitions, by step) as fields of
%   the struct S, each with a comment giving its Turkish name, its unit (the choices for
%   a choice) and its source at run time (res.sources; not named when res has no
%   sources), builds the design again and shows gbd.report.summaryText(res, 'tr',
%   'point') in plain text (gbd.ui.prose: its symbols SH, zs), the summary with a
%   decimal point like the rest of the script; only the
%   message of a failed run, which the summary quotes as the run wrote it, keeps the
%   Turkish decimal comma. The derived values appear as comments only, each with its
%   unit ([–] for a pure number): gbd.run ignores derived fields and computes them
%   again. The values are those of res.params, so the script reproduces the result, a
%   failed run included; a run stopped before its values were known (res.params empty)
%   gives an empty S. A design that was settled comes with what its settling found, W
%   (gbd.size.written), and one chosen in place of the lightest with that choice, C (gbd.arch.choice):
%   gbd.size.rebuild builds exactly this design from them, and searches anew when a value in S was
%   changed. For a design that was not settled the script searches and settles it, as the app does before it
%   shows one. The script holds no trace references; its fixed texts come from
%   the texts table of gbd.report (script_*).
%   Every number, in code and in comments, has a decimal point: sprintf('%.10g'), or
%   '%.17g' when ten digits do not give the same double back; a vector as [3 4 5]; NaN
%   for an optional value not given and [] for a blank input.

[folder, name, ext] = fileparts(char(file));
if ~strcmp(ext, '.m') || ~isvarname(name)
    error('gbd:report:file', ['The script file must be a .m file with a valid MATLAB ' ...
        'name (letters, digits and underscores, starting with a letter): %s'], char(file));
end
if ~isempty(folder) && ~isfolder(folder)
    mkdir(folder);
end
T = texts('tr');
defs = gbd.params.definitions();
P = res.params;
src = struct();
if isfield(res, 'sources')
    src = res.sources;
end

head = [{sprintf('%%%s %s', upper(name), sprintf(T.script_title, runText(res, T)))}
    commentLines(T.script_about)
    commentLines(T.script_path)
    commentLines(T.script_decimal)
    {''; 'gbd_setup;'; ''; 'S = struct();'}];
body = {};
for k = 1:3
    inStep = defs([defs.step] == k & isfield(P, {defs.id}));
    inputs = inStep(~strcmp({inStep.kind}, 'derived'));
    derived = inStep(strcmp({inStep.kind}, 'derived'));
    if isempty(inputs) && isempty(derived)
        continue
    end
    body{end + 1} = ''; %#ok<AGROW>
    body{end + 1} = ['% ---- ' T.(sprintf('script_step%d', k))]; %#ok<AGROW>
    code = arrayfun(@(d) sprintf('S.%s = %s;', d.id, codeValue(P.(d.id))), inputs, 'UniformOutput', false);
    width = min(40, max([0, cellfun(@numel, code)]));
    for j = 1:numel(inputs)
        body{end + 1} = sprintf('%-*s  %% %s', width, code{j}, inputComment(inputs(j), src, T)); %#ok<AGROW>
    end
    if ~isempty(derived)
        body{end + 1} = ['% ' T.script_derived]; %#ok<AGROW>
        for d = derived
            body{end + 1} = sprintf('%%   %s = %s [%s]  (%s)', d.id, commentValue(P.(d.id)), ...
                d.unit, oneLine(d.label_tr)); %#ok<AGROW>
        end
    end
end
txt = strjoin([head; body(:); design(res, T); {'disp(gbd.ui.prose(gbd.report.summaryText(res, ''tr'', ''point''), ''plain''));'}], newline);

gbd.io.writeAtomic(file, [txt newline]);
end

function lines = design(res, T)
% The lines that build the design of res again from S: with what its settling found (W) and its
% choice (C), where it has them.
w = gbd.size.written(res);
limits = ownLimits(res);
lines = {''};
choice = '';
if res.ok && isfield(res, 'choice') && ~isempty(res.choice)
    choice = 'C';
    lines = [lines; commentLines(T.script_choice); assigned(choice, rmfield(res.choice, 'inputs'))];
end
if isempty(w)
    if ~isempty(choice)
        lines = [lines; {'C.inputs = gbd.arch.inputTexts(S);'}];
        choice = ', ''Choice'', C';
    end
    lines = [lines; {['res = gbd.run(S' choice limits ');']; 'if res.ok'; '    res = gbd.size.settle(res);'; 'end'}];
    return
end
if isempty(choice)
    choice = '[]';
end
lines = [lines; commentLines(T.script_settled); assigned('W', w)];
if ~isempty(limits)
    limits = [', [], {' limits(3:end) '}'];
end
lines = [lines; {['res = gbd.size.rebuild(S, ' choice ', W' limits ');']}];
end

function lines = assigned(name, v)
% The value v of a design as assignments to name: texts, numbers, lists of them, and structs of these
% (column vector).
if isstruct(v) && isscalar(v)
    lines = {[name ' = struct();']};
    for f = reshape(fieldnames(v), 1, [])
        lines = [lines; assigned([name '.' f{1}], v.(f{1}))]; %#ok<AGROW>
    end
elseif isstruct(v) && ~isempty(v)
    lines = {[name ' = struct([]);']};
    for k = 1:numel(v)
        for f = reshape(fieldnames(v), 1, [])
            lines = [lines; assigned(sprintf('%s(%d).%s', name, k, f{1}), v(k).(f{1}))]; %#ok<AGROW>
        end
    end
elseif iscell(v)
    lines = {[name ' = {' strjoin(cellfun(@codeValue, reshape(v, 1, []), 'UniformOutput', false), ', ') '};']};
elseif islogical(v) && isscalar(v)
    names = {'false', 'true'};
    lines = {[name ' = ' names{1 + v} ';']};
elseif isempty(v) && ~ischar(v)
    lines = {[name ' = [];']};
else
    lines = {[name ' = ' codeValue(v) ';']};
end
end

function s = runText(res, T)
% The architecture shown and the kind of run, "M1, zorlanmış koşu", each left out when
% res does not know it (no architecture shown: a run that stopped before one or found
% none; no kind: the architecture input not known), script_run_unknown when neither.
parts = {char(res.arch)};
if any(strcmp(res.mode, {'forced', 'auto'}))
    parts{end + 1} = T.(['script_run_' res.mode]);
end
parts = parts(~cellfun(@isempty, parts));
if isempty(parts)
    s = T.script_run_unknown;
else
    s = strjoin(parts, ', ');
end
end

function s = inputComment(d, src, T)
% Turkish name, unit or choices, and source of an input (script_not_given for a blank
% input or an optional one not given; left out when the result holds no sources).
if strcmp(d.type, 'choice')
    what = sprintf('(%s: %s)', T.script_choices, strjoin(d.choices, ', '));
else
    what = sprintf('[%s]', d.unit);
end
s = sprintf('%s %s', oneLine(d.label_tr), what);
if isfield(src, d.id)
    from = oneLine(src.(d.id));
    if isempty(from)
        from = T.script_not_given;
    end
    s = sprintf('%s; %s: %s', s, T.script_source, from);
end
end

function lines = commentLines(text)
% A paragraph as help comment lines of at most 88 characters (column vector).
words = strsplit(oneLine(text), ' ');
lines = {};
row = '%  ';
for k = 1:numel(words)
    if numel(row) + 1 + numel(words{k}) > 88 && numel(row) > 3
        lines{end + 1, 1} = row; %#ok<AGROW>
        row = '%  ';
    end
    row = [row ' ' words{k}]; %#ok<AGROW>
end
lines{end + 1, 1} = row;
end

function s = ownLimits(res)
% The user's own limits of the full check as an option of gbd.run, which a search for a goal
% checked its designs with; '' without any.
s = '';
if isfield(res, 'goal') && isfield(res.goal, 'limits') && ~isempty(fieldnames(res.goal.limits))
    L = res.goal.limits;
    parts = cellfun(@(id) sprintf('''%s'', struct(''value'', %s, ''source'', %s)', id, codeValue(L.(id).value), ...
        codeValue(L.(id).source)), fieldnames(L), 'UniformOutput', false);
    s = [', ''Limits'', struct(' strjoin(parts, ', ') ')'];
end
end

function s = codeValue(v)
% A value as MATLAB code: a quoted choice, a number or a row of numbers, [] when blank.
if ischar(v) || isstring(v)
    s = ['''' strrep(char(v), '''', '''''') ''''];
elseif isempty(v)
    s = '[]';
elseif isscalar(v)
    s = exactNumber(v);
else
    s = ['[' strjoin(arrayfun(@exactNumber, v, 'UniformOutput', false), ' ') ']'];
end
end

function s = exactNumber(x)
% x with a decimal point, in ten significant digits when they give x back, else in 17.
s = sprintf('%.10g', x);
if ~isnan(x) && str2double(s) ~= x
    s = sprintf('%.17g', x);
end
end

function s = commentValue(v)
% A derived value for a comment: ten significant digits; [] while it cannot be computed.
if isempty(v)
    s = '[]';
elseif isscalar(v)
    s = sprintf('%.10g', v);
else
    s = ['[' strjoin(arrayfun(@(x) sprintf('%.10g', x), v, 'UniformOutput', false), ' ') ']'];
end
end

function s = oneLine(s)
% Text for a comment: on one line.
s = strtrim(regexprep(char(s), '\s+', ' '));
end
