function [W, sets] = everyWidth(a, S, progress, worth)
%EVERYWIDTH The lightest design of an architecture over every module and face width.
%   [W, sets] = gbd.goal.everyWidth(a, S)
%   [W, sets] = gbd.goal.everyWidth(a, S, progress)
%   [W, sets] = gbd.goal.everyWidth(a, S, progress, worth)
%
%   The ordinary search while the face width ratio is not fixed (input face_width_ratio). a is
%   the architecture (an element of gbd.arch.catalog with a space) and S the inputs. Every
%   tooth set is tried with every module and every ratio of gbd.arch.stage.widths in each
%   stage, best first (gbd.goal.search, option each): a set whose least possible mass is above
%   that of a design built is left out, so nothing lighter is missed. With worth, 0 by default, the
%   search for a planet count ends when no design is left that could be lighter by more than this
%   share, by the estimated mass. There is no limit of
%   time, so the design does not depend on the speed of the computer. progress(n) is called
%   while it searches, n the designs built so far; an error it raises stops the search. sets is
%   the number of tooth sets of the architecture.
%
%   W is [] when no tooth set gives a design, else a struct with
%     designs    1xD, the designs built, each with the architecture's fields (a.build) and
%                stage, its stages: mn, psi, KHb (gbd.arch.stage.only)
%     group      1xD, the group of each: the index of its planet counts in the groups of the
%                architecture run (planet_counts in ascending order, the first stage's count
%                outer; 1 for an architecture without planets)
%     best       the index of the lightest design
%     n_pruned   1xG: the tooth sets of each group that could stand and were not built, as
%                they are heavier
%     variants   how many combinations of teeth, modules and widths the space holds

if nargin < 3
    progress = [];
end
if nargin < 4
    worth = 0;
end
opt = struct('each', true, 'arch', a.code, 'worth', worth);
if ~isempty(progress)
    progress(0);                            % a quick search ends before it speaks again
    opt.Progress = @(~, n) progress(n);
end
res = struct('ok', true, 'params', S, 'choice', [], 'arch', a.code, 'candidates', [], 'catalog', a);
E = gbd.goal.search(res, gbd.goal.spec(struct(), 'goal', 'mass'), opt);
sets = E.counts.sets;
W = [];
if isempty(E.designs)
    return
end
X = a.space(S);
of = groupOf(X.N, X.in.N_list);
G = numel(X.in.N_list) ^ size(X.N, 2);
D = [E.designs{:}];
[D.stage] = E.stages{:};
keys = [D.key];
[~, best] = min([keys.mass]);
W = struct('designs', D, 'group', reshape(of(E.at(:, 2)), 1, []), 'best', best, ...
    'n_pruned', accumarray(reshape(of(E.left{1}), [], 1), 1, [G, 1]).', 'variants', E.counts.variants);
end

function g = groupOf(N, list)
% The index of the group of each row of planet counts N, the first column outer.
g = ones(size(N, 1), 1);
for j = 1:size(N, 2)
    [~, at] = ismember(N(:, j), list);
    g = (g - 1) * numel(list) + at;
end
end
