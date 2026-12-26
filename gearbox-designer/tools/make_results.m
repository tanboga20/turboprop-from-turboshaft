function T = make_results(engines, folder)
%MAKE_RESULTS Makes the finished designs that come with the app.
%   make_results()                  for every engine of the library that has an example, into data/results
%   make_results(engines)           for these engines only, a name or a cell of names
%   make_results(engines, folder)   into another folder
%   T = make_results(...)           the designs of that folder as a table (gbd.results.Store list)
%
%   A name is an engine of the library (gbd.lib.engines) or an example (gbd.lib.examples). An engine
%   without an example has no propeller and no mission, so no design can be calculated for it:
%   make_results says so and stops before the first calculation.
%
%   For each engine it calculates the example as "Örnek yükle" and "Hesapla" do: the design
%   (gbd.run), its shafts, bearings and oil settled for its temperatures (gbd.size.settle), the other
%   designs found (gbd.goal.others) and its quick full check (gbd.audit.run). The housing is not
%   sized. It writes
%     <example>.mat   the stored design (gbd.results.pack)
%     <example>.csv   its row of the table: the key it is found under, the version of the calculation
%                     and of the app, the day, the seconds it took, the layout and the mass
%     code.txt        the version of the calculation, which the compiled app cannot work out
%   A new user then sees a finished design seconds after choosing an example. The app works without
%   the files, it calculates the examples then.
%
%   Run it from the root folder after gbd_setup, once at the very end before a release: after a change
%   of any file of gbd.results.files the files no longer count, and ResultsStoreTest says so. It
%   takes four to ten minutes per engine. The engines do not depend on each other, so several
%   computers can share them: make_results('pt6a_1971', 'out') on one, the next engine on another.
%   Copy the files of all of them into data/results. Nothing has to run there afterwards.

if nargin < 2
    folder = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'data', 'results');
end
folder = char(folder);
X = gbd.lib.examples();
listed = unique(X.example(X.param == "name_tr"), 'stable');
if nargin < 1
    engines = listed;
end
names = string(engines);
for k = 1:numel(names)
    names(k) = exampleOf(X, listed, names(k));
end
v = gbd.results.writeVersion(folder);
for id = reshape(unique(names, 'stable'), 1, [])
    e = oneEngine(char(id));
    save(fullfile(folder, char(id + ".mat")), 'e', '-v7');
    row = sprintf('%s;%s;%s;%s;%s;%.0f;%s;%.4f', id, e.key, v, e.app, ...
        char(datetime(e.time, 'ConvertFrom', 'datenum', 'Format', 'yyyy-MM-dd')), e.seconds, e.res.arch, ...
        gbd.arch.massOf(e.res.R.best));
    gbd.io.writeAtomic(fullfile(folder, char(id + ".csv")), ...
        ['engine;key;code;app;time;seconds;layout;mass_kg' newline row newline]);
end
T = list(gbd.results.Store('', folder));
end

function name = exampleOf(X, listed, id)
% The example of a name: the example itself, or the first one that takes that engine of the library.
if any(listed == id)
    name = id;
    return
end
k = find(X.param == "engine_id" & X.value == id & ismember(X.example, listed), 1);
if ~isempty(k)
    name = X.example(k);
    return
end
if any(gbd.lib.engines().id == id)
    error('gbd:results:example', ['The engine %s has no example in data/examples.csv. Without its propeller ' ...
        'and mission no design can be calculated.'], id);
end
error('gbd:results:engine', 'Not an engine of the library: %s.', id);
end

function e = oneEngine(id)
start = tic;
reg = gbd.params.Registry();
gbd.lib.applyExample(reg, id);
clock = containers.Map();                           % arrangement -> how long its search took [s]
res = gbd.run(reg, 'Progress', @(code, varargin) mark(clock, char(code)));
mark(clock, '');
settling = tic;
res = gbd.goal.withNear(gbd.size.settle(res));
settling = toc(settling);
if ~res.ok
    error('gbd:results:design', 'The example of %s gives no design.', id);
end
seconds = toc(start);
search = NaN;                                       % what one more run in this arrangement takes, as the app notes it
if isKey(clock, res.arch)
    search = clock(res.arch) + settling;
end
e = gbd.results.pack(gbd.results.key(reg), res, gbd.goal.others(res), seconds, search);
A = gbd.audit.run(res, struct('tier', 'fast', 'limits', struct()));
e.checks = struct('design', gbd.audit.designKey(res), 'A', A);
fprintf('%s: %s, %.2f kg after %.0f s\n', id, res.arch, gbd.arch.massOf(res.R.best), toc(start));
end

function mark(clock, code)
% The search of the arrangement code starts ('' for none), or goes on with a word from within it (width_M1):
% the time since the call before is added to that of the arrangement it named.
if isKey(clock, 'now')
    now_ = clock('now');
    clock(now_{1}) = clock(now_{1}) + toc(now_{2});
end
if isempty(code)
    return
end
name = regexprep(code, '^(width|weigh)_', '');
if strcmp(name, code) || ~isKey(clock, name)
    clock(name) = 0;
end
clock('now') = {name, tic};
end
