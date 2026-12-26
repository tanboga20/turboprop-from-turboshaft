function M = ownRun(jobs, folder, opts)
%OWNRUN Engines of the user through every step of the app, for the last run before a release.
%   M = ownRun(jobs, folder) takes each job of the cellstr jobs, '<engine>-<which>' with the id
%   and which of ownEngine ('m601e-all'), or the id of a library engine to compare with
%   ('ct7_9'), through ownSteps() and writes into folder what gbd.accept.run writes, and
%   there in kendi.txt what was found: the inputs still asked for, the design with its mass and its
%   seconds, every step that is not 'ok' with its reason, the files, and every place in them
%   that names an engine of the library.
%   opts   every field optional:
%     Steps     the table of steps, ownSteps() by default
%     without   ids of steps to leave out; 'slow' stands for those that need minutes each
%     minutes   no further step after so many, 30
%   ownRun({}) takes all: every engine both ways.
%
%   Shared helper of the tests (not a test itself).

if nargin < 3
    opts = struct();
end
if ~isfield(opts, 'Steps')
    opts.Steps = ownSteps();
end
if isfield(opts, 'without')
    slow = {'change.power', 'change.speed', 'explain.power', 'explain.speed', 'design.sensitivity', ...
        'report.calcs', 'report.package'};
    out = [reshape(cellstr(opts.without), 1, []), slow(1:end * any(strcmp(opts.without, 'slow')))];
    opts.Steps = opts.Steps(~ismember({opts.Steps.id}, out));
end
if ~isfield(opts, 'minutes')
    opts.minutes = 30;
end
if isempty(jobs)
    jobs = [strcat(ownEngine(), '-asked'); strcat(ownEngine(), '-all')];
end
if ~isfolder(folder)
    mkdir(folder);
end
begun = tic;
out = fopen(fullfile(folder, 'kendi.txt'), 'w', 'n', 'UTF-8');
closing = onCleanup(@() fclose(out));
for job = reshape(cellstr(jobs), 1, [])
    asks(out, job{1});
end
M = gbd.accept.run(jobs, struct('InputsOf', @inputsOf, 'Steps', opts.Steps, 'folder', folder, ...
    'Progress', @(p) toc(begun) > 60 * opts.minutes));
for w = M.rows
    say(out, '\n=== %s | %s | %.0f s\n', w.engine, w.arch, sum([w.results.seconds]));
    states = {w.results.state};
    [names, ~, k] = unique(states);
    say(out, '%s\n', strjoin(compose('%s %d', string(names(:)), accumarray(k(:), 1)), ', '));
    for r = w.results
        if any(strcmp(r.step, {'design', 'own.agb', 'own.recompute', 'own.reopen', 'own.goals'})) || ~strcmp(r.state, 'ok')
            say(out, '- %s [%s %s] %.0f s: %s || %s %s\n', r.step, r.state, r.cause, r.seconds, ...
                short(r.reason_en), short(r.reason_tr), r.where);
        end
        for x = reshape(r.items, 1, [])
            if ~strcmp(x.state, 'ok') && ~strcmp(x.state, 'skipped')
                say(out, '    . %s [%s] %s\n', x.label_en, x.state, short(x.reason_en));
            end
        end
    end
    for f = reshape([w.results.files], 1, [])
        d = dir(f{1});
        if isempty(d)
            say(out, '  FILE MISSING %s\n', f{1});
        end
    end
    named(out, w);
end
end

function asks(out, job)
try
    [reg, missing] = inputsOf(job);
catch err
    say(out, '%s: %s %s\n', job, err.identifier, err.message);
    return
end
for x = missing
    say(out, '%s asks for %s: %s\n', job, x.id, x.why_en);
end
for x = reshape(reg.missing(), 1, [])
    if ~x.blocks
        say(out, '%s goes on without %s: %s\n', job, x.id, x.why_en);
    end
end
c = reg.conflicts();
if ~isempty(c)
    say(out, '%s conflicts: %s\n', job, short(jsonencode(c)));
end
end

function [reg, missing] = inputsOf(job)
part = strsplit(job, '-');
if isscalar(part)
    [reg, missing] = gbd.accept.inputsOf(job);
else
    [reg, missing] = ownEngine(part{:});
end
end

function named(out, w)
% Every text in the files of the design w that names an engine of the library.
files = reshape(unique([w.results.files]), 1, []);
N = libraryNames(files);
say(out, 'files %d; places that name a library engine: %d\n', numel(files), numel(N));
for x = N
    say(out, '    "%s" in %s\n', x.text, x.file);
end
end

function t = short(t)
t = regexprep(char(t), '\s+', ' ');
t = t(1:min(end, 400));
end

function say(out, form, varargin)
fprintf(out, form, varargin{:});
fprintf(form, varargin{:});
end
