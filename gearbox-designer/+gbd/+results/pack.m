function e = pack(key, res, goal, seconds, search)
%PACK A finished design as it is stored.
%   e = gbd.results.pack(key, res, goal, seconds, search) is a struct with
%     key, app, time     gbd.results.key, the version of the app and the time (datenum)
%     seconds, search    how long the run took, and one in its arrangement alone, settled (NaN not known)
%     res                the result without the designs of its search (gbd.diff.keep), as the history
%                        keeps it, and without the catalog of the layouts, which gbd.results.unpack
%                        puts back
%     goal               the designs found with it (gbd.goal.others or gbd.goal.search), [] for none
%     same               whether res held goal too, as its field goal
%     checks             its full checks so far: struct array of design (gbd.audit.designKey) and A
%                        (gbd.audit.run)
%     sizes              what "Gövdeyi boyutlandır" found for it, the inputs of the tool
%                        'cad.mounts'; [] before that (keepSizes of gbd.results.Store)

if nargin < 5
    search = NaN;
end
res = gbd.diff.keep(res);
e_goal = false;
if isfield(res, 'catalog')
    res.catalog = [];
end
if isfield(res, 'goal') && isequaln(res.goal, goal)
    res = rmfield(res, 'goal');         % not twice in the file
    e_goal = true;
end
e = struct('key', key, 'app', gbd.version(), 'time', convertTo(datetime('now'), 'datenum'), ...
    'seconds', seconds, 'search', search, 'res', res, 'goal', {goal}, 'same', e_goal, ...
    'checks', {struct('design', {}, 'A', {})}, 'sizes', []);
end
