function out = eachOne(C, S, in, c, progress, from, at)
%EACHONE The runs of several architectures, none of which needs another one.
%   c = gbd.arch.eachOne(C, S, in, c, progress, from, at) runs the architectures C (rows of gbd.arch.catalog) on
%   the inputs S with their sizing inputs in, one after the other. c are their candidates, which gbd.arch.candidate
%   fills. progress is the function of gbd.run, from what the proofs start from (gbd.arch.candidate), with the mass of
%   designs that an earlier run knows, and at a column for each: its place and the number of architectures.
%   First every face width of each is searched and the lightest design found is weighed (gbd.arch.firstLook).
%   Then each is weighed further beside the lightest of these masses. The proof of that one may take the work
%   from.work, those of the others OTHERS at most: they only have to show that none is lighter than it. So
%   the result is the same in every order.
%   tf = gbd.arch.eachOne(C, S) tells whether this suits: more than one, the face width left to the app and no
%   complete proof, which goes from one to the next.

if nargin < 3
    out = numel(C) > 1 && ~gbd.arch.select.complete(S) && isfield(C, 'space') ...
        && all(arrayfun(@(a) ~isempty(a.space), C)) && everyWidth(S);
    return
end
OTHERS = 10;                                        % a choice of the app; the T56, TWD-10B and M601E take 3 to 6
[halt, out] = deal([], c);
n = numel(C);
[x, kg] = deal(cell(1, n), zeros(1, n));
try
    for j = 1:n
        own = S;
        if isfield(S, 'least_bore') && ~strcmp(S.least_bore.arch, C(j).code)
            own = rmfield(S, 'least_bore');         % found for another architecture
        end
        wide = known(C(j), own, in);
        new = isempty(wide);
        [wide, kg(j)] = gbd.arch.firstLook(struct('a', C(j), 'S', own, 'at', at(:, j), 'wide', {wide}), @tell);
        if new && ~isempty(wide)                    % kept for the next run
            gbd.arch.select.widthsOf(C(j), own, in, @() deal(wide{:}));
        end
        x{j} = struct('S', own, 'wide', {wide});
    end
    for j = 1:n
        start = from;
        start.below = min([from.below, kg([1:j - 1, j + 1:n])]);
        if kg(j) <= start.below
            start.below = Inf;                      % the lightest one: compared with its own designs
        else
            start.work = min(from.work, OTHERS);
        end
        start.wide = x{j}.wide;
        out(j) = gbd.arch.candidate(C(j), x{j}.S, in, c(j), @tell, start);
    end
catch err
    if ~isempty(halt)
        rethrow(halt)
    end
    rethrow(err)
end

    function tell(varargin)
        % The words of the runs go on to progress. An error it raises stops all of them.
        if isempty(halt) && ~isempty(progress)
            try
                progress(varargin{:});
            catch err_
                halt = err_;
            end
        end
        if ~isempty(halt)
            error('gbd:stopped', 'The calculation was stopped.');
        end
    end
end

function tf = everyWidth(S)
try
    [~, tf] = gbd.arch.stage.widths(S);
catch
    tf = false;                                     % the run says what is wrong with them
end
end

function wide = known(a, S, in)
% What an earlier search of the same inputs found, {} without one.
wide = {};
try
    [W, sets] = gbd.arch.select.widthsOf(a, S, in, @notYet);
    wide = {W, sets};
catch err
    if ~strcmp(err.identifier, 'gbd:arch:unknown')
        rethrow(err)
    end
end
end

function [W, sets] = notYet() %#ok<STOUT>
error('gbd:arch:unknown', 'The widths of this architecture were not searched yet.');
end
