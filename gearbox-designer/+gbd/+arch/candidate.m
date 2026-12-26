function c = candidate(a, S, in, c, progress, from, varargin)
%CANDIDATE The run of one architecture for gbd.run.
%   c = gbd.arch.candidate(a, S, in, c, progress, from) runs the architecture a of the catalog on S (its sizing
%   inputs in) with a recorder of its own. Candidate c gets its trace and either its result (status 'ranked', the
%   mass of its selected design) or the reason it gave none (status 'failed': its message or the error text;
%   also a selected design whose key lacks a field, named in the reason).
%   While the inputs leave the face width ratio to the app, every ratio is searched first
%   (gbd.goal.everyWidth), until none is left that could be more than 1 % lighter (with the input goal_proof
%   'complete' until none could be lighter), and the run describes the lightest design found; when there is
%   none, the run with the ratio 0.8 says what stops the design. Then the weighing looks for a lighter
%   design among all of them and says whether one is left (gbd.arch.select.prove).
%   from is a struct with what the proof starts from: below, the mass of the lightest design of the other
%   architectures [kg], Inf without one, and work, the work that it may take. from.wide may hold the outputs of
%   gbd.goal.everyWidth in a cell; {} or left out, they are searched here.
%   progress is the function of gbd.run, [] for none. An error it raises goes on to the caller: it stops the
%   whole run. Further arguments are options of an architecture run (gbd.arch.select.runOptions).

worth = gbd.arch.select.worth(S);
rec = gbd.trace.Recorder();
[halt, W, sets] = deal([], [], 0);
if isfield(S, 'least_bore') && ~strcmp(S.least_bore.arch, a.code)
    S = rmfield(S, 'least_bore');                   % found for another architecture
end
try
    [ratios, free] = gbd.arch.stage.widths(S);
    free = free && isempty(varargin) && isfield(a, 'space') && ~isempty(a.space);
    if free
        if isfield(from, 'wide') && ~isempty(from.wide)
            [W, sets] = from.wide{:};
        else
            [W, sets] = gbd.arch.select.widthsOf(a, S, in, ...
                @() gbd.goal.everyWidth(a, S, @(n) report('width_', n), worth));
        end
        varargin = {'Wide', W};
    end
    if isempty(varargin) || ~isempty(W)
        varargin = [varargin, {'Proof', struct('key', {[gbd.arch.select.searchInputs(S, a.code, in), {a}]}, ...
            'below', from.below, 'work', from.work, 'worth', worth)}];
    end
    if ~isempty(progress)
        varargin = [varargin, {'Pace', @(n) report('weigh_', n)}];
    end
    [R, ok, tr, en] = a.run(S, rec, 'Weigh', true, varargin{:});
    if ~isempty(halt)                               % the run of the architecture made a message of it
        rethrow(halt);
    end
    if ok
        missing = setdiff({'mass', 'ratio', 'ratio_err', 'hunt', 'v', 'v_max', 'offset'}, ...
            fieldnames(R.best.key), 'stable');
        if isempty(missing)
            c.mass = gbd.arch.massOf(R.best);
        else
            [R, ok] = deal([], false);
            tr = ['Seçilen tasarımın bazı değerleri eksik: ' strjoin(missing, ', ') '.'];
            en = ['Some values of the chosen design are missing: ' strjoin(missing, ', ') '.'];
        end
    elseif free && isempty(W) && sets > 0
        [tr, en] = everyRatio(tr, en, ratios);
    end
catch err
    if ~isempty(halt)
        rethrow(halt);
    end
    [R, ok] = deal([], false);
    tr = ['Hesap bir hatayla durdu: ' err.message];
    en = ['The calculation stopped with an error: ' err.message];
end
c.trace = gbd.arch.entries.ownEntries(rec.entries(), S, in);
if ok
    [c.status, c.R] = deal('ranked', R);
else
    [c.status, c.reason_tr, c.reason_en, c.mass] = deal('failed', tr, en, NaN);
end

    function report(what, n)
        % The word on the search over every ratio ('width_': n designs built so far) and on the
        % weighing ('weigh_': n designs weighed).
        if isempty(progress)
            return
        end
        try
            progress([what a.code], n, NaN);
        catch err_
            halt = err_;
            rethrow(err_);
        end
    end
end

function [tr, en] = everyRatio(tr, en, psi)
% The message of a run without a design, with the word that every ratio psi was tried.
base = rgb_inputs();
add = @(lang) sprintf(gbd.ui.str('width_none', lang), gbd.ui.fmt(base.psi1, lang), gbd.ui.fmt(psi(1), lang), ...
    gbd.ui.fmt(psi(end), lang));
tr = [tr ' ' add('tr')];
en = [en ' ' add('en')];
end
