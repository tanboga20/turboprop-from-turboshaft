function g = catalog(id)
%CATALOG The goals a design can be searched for, with the measure of each.
%   g = gbd.goal.catalog()      every goal, a 1xG struct array
%   g = gbd.goal.catalog(id)    one of them; error gbd:goal:unknown for another word
%
%   Fields:
%     id         'mass', 'efficiency', 'overhaul', 'size', 'cost', 'margin', 'quiet' or 'mix',
%                the values of the input goal
%     name_tr, name_en   its name (data/strings/goal.csv, goal_<id>)
%     unit       of its measure: kg, %, h, mm, TRY, ×, dB, –
%     sense      1 when less is better, -1 when more is
%     bounded    true when the stages of a design alone bound its measure closely, so that
%                the search usually proves its result within its time; false for a weak bound,
%                with which it mostly ends with "best found"
%     available  false when the calculation behind it is not in this version of the app
%   What the measures are: gbd.goal.measures. Why their bounds hold: gbd.goal.bound and
%   gbd.goal.grid.

persistent G
if isempty(G)
    id_ = {'mass', 'efficiency', 'overhaul', 'size', 'cost', 'margin', 'quiet', 'mix'};
    [T, E] = deal(gbd.ui.str('tr'), gbd.ui.str('en'));
    name = @(D) cellfun(@(x) D.(['goal_' x]), id_, 'UniformOutput', false);
    has = @(f) ~isempty(which(f));
    G = struct('id', id_, 'name_tr', name(T), 'name_en', name(E), ...
        'unit', {'kg', '%', 'h', 'mm', 'TRY', '×', 'dB', '–'}, 'sense', {1, 1, -1, 1, 1, -1, 1, 1}, ...
        'bounded', {true, true, false, true, false, true, false, true}, ...
        'available', {true, true, true, true, has('gbd.prod.plan'), true, has('gbd.calc.noise.index'), true});
end
g = G;
if nargin > 0
    g = G(strcmp({G.id}, char(id)));
    if isempty(g)
        error('gbd:goal:unknown', 'There is no goal "%s".', char(id));
    end
end
end
