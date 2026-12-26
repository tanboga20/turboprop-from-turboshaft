function T = tree(L, A)
%TREE The chain of causes behind "no power reaches the propeller".
%   T = gbd.failure.tree(L, A) for the layout L of a design (gbd.failure.layout) and its full check A
%   (gbd.audit.run, [] without one) has
%     top_tr, top_en   the event on top
%     groups           a 1x5 struct array, the ways to it, each of which is enough: id, name_tr/en
%                      and items, a 1xN struct array:
%                        id, name_tr/en   what fails
%                        order            its place in the flow of power, 0 outside that path
%                        mark             'single'   it is enough alone
%                                         'shared'   one of several alike that share the load
%                                         'guard'    another part takes over or limits it
%                                         'action'   the engine is stopped on purpose
%                                         'outside'  this app does not look at it
%                        note_tr/en       a few words on it, '' for most
%   The path of the power follows the arrangement: an offset pair (M0), a pair before a planetary
%   stage (M1), two planetary stages (M2), two paths that meet at one gear (M3) or one planetary
%   stage (M4). How the other planets bear the load of one that carries nothing is the condition
%   'planet_out' of the full check; the app does not calculate one path of M3 alone.

path = way('path', 'failure_way_path');
path.items = [item('input', 'single'), toStage(L, A), item('prop_shaft', 'single', say('failure_note_release'))];
for k = 1:numel(path.items)
    path.items(k).order = k;
end
jam = way('jam', 'failure_way_jam');
jam.items = [item('piece', 'single'), item('bearing', 'single')];
if ~isempty(L.planets)
    jam.items = [jam.items, item('planet_jam', 'single')];
end
oil = way('oil', 'failure_way_oil');
oil.items = [item('pump', 'single'), item('leak', 'single'), item('jet', 'single'), ...
    item('filter', 'guard', say('failure_note_bypass'))];
stop = way('stop', 'failure_way_stop');
stop.items = [item('low_oil', 'action'), item('chips', 'action'), item('false_chips', 'action'), item('feather', 'single')];
engine = way('engine', 'failure_way_engine');
engine.items = item('no_power', 'outside');

top = say('failure_top');
T = struct('top_tr', top{1}, 'top_en', top{2}, 'groups', [path, jam, oil, stop, engine]);
end

function i = toStage(L, A)
% The parts between the input shaft and the propeller shaft.
pair = [item('pinion', 'single'), item('gear', 'single')];
switch L.arch
    case 'M0'
        i = pair;
    case 'M1'
        i = [pair, item('mid_shaft', 'single'), stage(L, A, 1, ''), item('coupling', 'single')];
    case 'M2'
        i = [stage(L, A, 1, say('failure_note_stage', 1)), item('between', 'single'), ...
            stage(L, A, 2, say('failure_note_stage', 2)), item('coupling', 'single')];
    case 'M3'
        i = [item('pinion', 'single'), item('paths', 'shared', say('failure_note_paths')), item('gear', 'single')];
    case 'M4'
        i = [stage(L, A, 1, ''), item('coupling', 'single')];
    otherwise
        error('gbd:failure:arrangement', 'no chain of causes for the arrangement %s.', L.arch);
end
end

function i = stage(L, A, s, which)
% A planetary stage; which names it in a design that has two.
n = NaN;
if numel(L.planets) >= s
    n = L.planets(s);
end
planet = item('planet', 'shared', others(A));
if ~isnan(n)
    name = say('failure_item_planet_of', n);
    [planet.name_tr, planet.name_en] = deal(name{:});
end
i = [item('sun', 'single', which), planet, item('ring', 'single', which), item('carrier', 'single', which)];
end

function note = others(A)
% What the full check found for a stage in which one planet carries nothing.
note = '';
if isempty(A)
    return
end
r = A.rows(strcmp({A.rows.id}, 'planet_out'));
if isempty(r)
    return
end
switch r(1).state
    case {'pass', 'cured'}
        note = say('failure_note_others_hold');
    case 'fail'
        note = say('failure_note_others_break');
end
end

function w = way(id, key)
name = say(key);
w = struct('id', id, 'name_tr', name{1}, 'name_en', name{2}, 'items', []);
end

function i = item(id, mark, note)
if nargin < 3 || isempty(note)
    note = {'', ''};
end
name = say(['failure_item_' id]);
i = struct('id', id, 'name_tr', name{1}, 'name_en', name{2}, 'order', 0, 'mark', mark, 'note_tr', note{1}, 'note_en', note{2});
end

function t = say(varargin)
t = gbd.calc.shared.say(varargin{:});
end
