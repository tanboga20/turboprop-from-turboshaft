function N = near(what, x)
%NEAR The designs of a finished search that are practically as light as its lightest one.
%   N = gbd.goal.near(candidates, S): candidates are those of a gbd.run result, with the designs of
%   their searches, S its parameter values. Nothing is searched or weighed: the search did both.
%   N = gbd.goal.near(N, res): the same list with the design that the result res shows, which the list
%   then holds however heavy it is.
%   gbd.run keeps N as res.near, gbd.goal.nearEqual shows it. The designs of a search are dropped
%   after the run (gbd.diff.keep), this short list stays. N has the fields
%     limit_pct  the limit of the list [%], LIMIT_PCT below
%     designs    struct array from light to heavy, at most twelve and the one of res: arch, choice
%                (gbd.arch.choice), L (the design as the search built it), in (the sizing inputs), name
%                (arrangement and counts), group (arrangement and planet counts), mass [kg] and extra
%                (true for the design of res where the twelve do not have it: its mass is NaN)
%     rest       cellstr, the names of the designs within the limit that are left out
%     open       how many sets of teeth the search saw within the limit by its estimate and did not weigh
%     least      the mass of the lightest design [kg], NaN where the search weighed none that holds
%     inputs     the sizing inputs of each arrangement searched, a field each named by its code, by which
%                gbd.goal.nearEqual builds the design of res as the search would have
%     table      what gbd.goal.nearEqual worked out for the design of res (gbd.goal.withNear); [] before
%                that and for another design
%   Two designs are different when their arrangement or their tooth and planet counts are. Of those
%   that differ in the module or the face width alone the lightest one stands for all. The twelve are
%   the lightest design of each arrangement and planet count first, then the next ones by their
%   mass, so that the list has what there is to choose between. Designs up to twice the limit are in
%   it: gbd.goal.nearEqual leaves out those that do not last, and the lightest of the others can then
%   be heavier than the lightest of all.
%   Every mass is that of the drawn parts, with the shafts that the design needs for all its conditions
%   (gbd.arch.select.weigh). Only designs that were weighed and that hold are in the list. The estimate
%   the search orders its designs by does not do for it: a design with a shaft too thin for its bearings
%   looks light there.

% 3 %: the masses are not better known than that. The running temperatures, which the search does not
% know, make a design of the engine library 0 to 14 % heavier, one more than the other.
LIMIT_PCT = 3;
MOST = 12;

if isfield(what, 'limit_pct')
    N = with(what, x);
    return
end
N = struct('limit_pct', LIMIT_PCT, 'designs', noDesigns(), 'rest', {{}}, 'open', 0, 'least', NaN, ...
    'inputs', struct(), 'table', []);
[name, group, seen] = deal({});             % of each design that was weighed and holds, and of the others
[mass, guess, from] = deal([], [], zeros(0, 2));
for c = 1:numel(what)
    R = what(c).R;
    if ~isstruct(R) || ~isscalar(R) || ~isfield(R, 'designs') || isempty(R.designs)
        continue
    end
    [code, D] = deal(what(c).code, R.designs);
    N.inputs.(code) = plain(R.in);
    [m, failed] = weighed(R);
    may = allowed(D, x) & ~failed;
    names = arrayfun(@(d) nameOf(code, d), D, 'UniformOutput', false);
    k = find(may & ~isnan(m));
    name = [name, reshape(names(k), 1, [])]; %#ok<AGROW>
    group = [group, arrayfun(@(d) groupOf(code, d), reshape(D(k), 1, []), 'UniformOutput', false)]; %#ok<AGROW>
    [mass, from] = deal([mass, m(k)], [from; [repmat(c, numel(k), 1), k(:)]]);
    k = find(may & isnan(m));
    [seen, guess] = deal([seen, reshape(names(k), 1, [])], [guess, arrayfun(@(d) d.mass.total, reshape(D(k), 1, []))]);
end
if isempty(mass)
    return
end
[~, byName] = sort(name);
[~, k] = sort(mass(byName));
order = byName(k);                          % by the mass, equal ones by their names
[~, k] = unique(name(order), 'stable');
order = order(k);                           % the lightest one of each
N.least = mass(order(1));
most = (1 + LIMIT_PCT / 100) * N.least;
N.open = numel(setdiff(seen(guess <= most), name));
order = order(mass(order) <= (1 + 2 * LIMIT_PCT / 100) * N.least);
within = nnz(mass(order) <= most);
[~, first] = unique(group(order(1:within)), 'stable');
taken = [reshape(first, 1, []), setdiff(1:numel(order), first)];
taken = sort(taken(1:min(end, MOST)));
N.rest = name(order(setdiff(1:within, taken)));
for k = order(taken)
    c = what(from(k, 1));
    L = c.R.designs(from(k, 2));
    choice = gbd.arch.choice(struct('arch', c.code, 'params', x, 'R', struct('in', c.R.in)), L, 'mass', 'Arch', c.code);
    N.designs(end + 1) = one(choice, L, c.R.in, group{k}, mass(k), false);
end
end

function N = with(N, res)
% The list N with the design of res; one added before goes when it is not that design. A list of a search
% that weighed nothing stays empty: the design would have nothing beside it.
if isempty(N) || isnan(N.least) || ~res.ok || isempty(res.R) || isempty(res.R.best)
    return
end
N.table = [];
new = one(gbd.arch.choice(res, res.R.best, 'mass'), res.R.best, res.R.in, groupOf(res.arch, res.R.best), NaN, true);
same = arrayfun(@(d) isSame(d.choice, new.choice), N.designs);
N.designs = N.designs(~[N.designs.extra] | same);
if ~any(same)
    N.designs(end + 1) = new;
end
end

function tf = isSame(a, b)
% Whether two choices are one design: its arrangement, teeth, modules and widths.
of = @(c) jsonencode({c.arch, c.teeth, [c.stage.mn], [c.stage.psi]});
tf = strcmp(of(a), of(b));
end

function s = nameOf(arch, L)
s = [arch sprintf(' %04d', gbd.diff.teethOf(L))];
end

function [m, failed] = weighed(R)
% The drawn mass of each design of R, NaN without one, and which of them were found not to hold.
[m, failed] = deal(NaN(1, numel(R.designs)), false(1, numel(R.designs)));
for k = 1:numel(R.designs)
    if isfield(R.designs(k).mass, 'drawn') && ~isempty(R.designs(k).mass.drawn)
        m(k) = R.designs(k).mass.drawn;
    end
end
if isfield(R, 'weighed') && isstruct(R.weighed) && isfield(R.weighed, 'failed')
    failed(R.weighed.failed) = true;
end
end

function tf = allowed(D, S)
% Which of the designs D are within the limits of the selection (gbd.arch.select.pick).
K = [D.key];
tf = arrayfun(@(q) all(q.v <= q.v_max), K);
if isfield(S, 'offset_min_mm') && ~isempty(S.offset_min_mm) && ~isnan(S.offset_min_mm)
    a = [K.offset];
    tf = tf & (isnan(a) | a >= S.offset_min_mm);
end
end

function s = groupOf(arch, L)
% The arrangement and the planet counts of a design.
s = arch;
for f = {'t', 't1', 't2'}
    if isfield(L, f{1}) && isfield(L.(f{1}), 'N')
        s = [s sprintf(' %d', L.(f{1}).N)]; %#ok<AGROW>
    end
end
end

function d = one(choice, L, in, group, m, extra)
d = struct('arch', choice.arch, 'choice', choice, 'L', L, 'in', plain(in), 'name', nameOf(choice.arch, L), ...
    'group', group, 'mass', m, 'extra', extra);
end

function in = plain(in)
if isfield(in, 'sized')                     % the shafts of the design its search selected
    in = rmfield(in, 'sized');
end
end

function D = noDesigns()
D = struct('arch', {}, 'choice', {}, 'L', {}, 'in', {}, 'name', {}, 'group', {}, 'mass', {}, 'extra', {});
end
