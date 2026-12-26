function out = eachOne(C, S, in, c, progress, from, at)
%EACHONE The runs of several architectures, none of which needs another one.
%   c = gbd.arch.eachOne(C, S, in, c, progress, from, at) runs the architectures C (rows of gbd.arch.catalog) on
%   the inputs S with their sizing inputs in, next to each other where the computer can (gbd.calc.shared.inThreads).
%   c are their candidates, which gbd.arch.candidate fills. progress is the function of gbd.run, from what
%   the proofs start from (gbd.arch.candidate), with the mass of designs that an earlier run knows, and at a
%   column for each: its place and the number of architectures, in the order in which they begin. The one that
%   lasts longest begins first, so that nobody waits for it alone at the end.
%   First every face width of each is searched and the lightest design found is weighed (gbd.arch.firstLook).
%   Then each is weighed further beside the lightest of these masses. The proof of that one may take the work
%   from.work, those of the others OTHERS at most: they only have to show that none is lighter than it. So
%   the result is the same in every order, and with any number of threads. A run that ends with an error in a thread
%   is done once more without one.
%   tf = gbd.arch.eachOne(C, S) tells whether this suits: more than one, the face width left to the app and no
%   complete proof, which goes from one to the next.

if nargin < 3
    out = numel(C) > 1 && ~gbd.arch.select.complete(S) && isfield(C, 'space') ...
        && all(arrayfun(@(a) ~isempty(a.space), C)) && everyWidth(S);
    return
end
OTHERS = 10;                                        % a choice of the app; the T56, TWD-10B and M601E take 3 to 6
MOST = 1;                                           % at a time: two next to each other were slower and took twice the memory
halt = [];
n = numel(C);
[~, order] = sort(arrayfun(@(a) lasts(a.code), C), 'descend');
[C, c] = deal(C(order), c(order));
x = cell(1, n);
for j = 1:n
    own = S;
    if isfield(S, 'least_bore') && ~strcmp(S.least_bore.arch, C(j).code)
        own = rmfield(S, 'least_bore');             % found for another architecture
    end
    x{j} = struct('a', C(j), 'S', own, 'in', in, 'at', at(:, j), 'wide', {known(C(j), own, in)}, 'c', c(j), 'from', from);
end
new = cellfun(@(q) isempty(q.wide), x);
needs = Inf;                                        % they run one after the other
if nnz(new) > 1
    needs = NEEDS();
end
[wide, kg, broke] = ran(@gbd.arch.firstLook, x, needs);
late = [broke{:}] & isfinite(needs);
[wide(late), kg(late)] = ran(@gbd.arch.firstLook, x(late), Inf);
kg = [kg{:}];
for j = 1:n
    if new(j) && ~isempty(wide{j})                  % a thread keeps nothing for this one
        gbd.arch.select.widthsOf(x{j}.a, x{j}.S, in, @() deal(wide{j}{:}));
    end
    below = min([from.below, kg([1:j - 1, j + 1:n])]);
    if kg(j) <= below
        below = Inf;                                % the lightest one: compared with its own designs
    else
        x{j}.from.work = min(from.work, OTHERS);
    end
    [x{j}.from.below, x{j}.from.wide] = deal(below, wide{j});
end
c = ran(weighing(), x, needs);
late = cellfun(@broken, c) & isfinite(needs);
c(late) = ran(weighing(), x(late), Inf);
out = [c{:}];
out(order) = out;

    function varargout = ran(fcn, x, needs)
        try
            [varargout{1:nargout}] = gbd.calc.shared.inThreads(fcn, x, @told, needs, MOST);
        catch err
            if ~isempty(halt)
                rethrow(halt)
            end
            rethrow(err)
        end
    end

    function stop = told(~, varargin)
        % The words of the runs go on to progress. An error it raises stops all of them.
        stop = ~isempty(halt);
        if ~stop && ~isempty(progress)
            try
                progress(varargin{:});
            catch err_
                [halt, stop] = deal(err_, true);
            end
        end
    end
end

function MB = NEEDS()
% The most memory that the run of one architecture takes in a thread [MB]: with four of them the CT7-9 took
% 4,900 MB at most, of which about 1,000 at rest.
MB = 1000;
end

function t = lasts(code)
% How long the search of an architecture lasts beside the others, by a rough measure [s]. The result does not
% depend on it.
t = 1;
at = strcmp(code, {'M3', 'M1', 'M2', 'M4'});
if any(at)
    long = [80 50 20 10];                           % the TWD-10B on one core
    t = long(at);
end
end

function tf = broken(c)
% Whether the run of a candidate ended with an error, by the words of gbd.arch.candidate and of the runs.
tf = strcmp(c.status, 'failed') && contains(c.reason_en, {'stopped with an error', 'calculation could not be completed'});
end

function f = weighing()
% The second part, away from the variables above: a thread gets nothing but its input.
f = @(q, tell) gbd.arch.candidate(q.a, q.S, q.in, q.c, tell, q.from);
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
