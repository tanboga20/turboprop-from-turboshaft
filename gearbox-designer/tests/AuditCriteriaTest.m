classdef AuditCriteriaTest < matlab.unittest.TestCase
%AUDITCRITERIATEST The criteria of the full check (gbd.audit.criteria, data/audit): every
%   row whole in both languages, with a limit or with whose limit it is; every check of the
%   app used by a criterion or left out with its reason, so that a new check cannot stay
%   unnoticed; every check a criterion names there; the user's own limits, and a chosen
%   design, through the project file.

    properties (Constant)
        % checks a criterion names before the calculation that gives them is there. A tool that
        % has arrived must have all of its own; the last two come with the housing's coupling
        COMING_TOOLS = {}
        COMING = {'advanced.housingfea:teeth', 'advanced.housingfea:coupling_tilt'}
        % what the full check works out itself (gbd.audit.housingRows, gbd.audit.evaluate)
        OWN = {'teeth_tilted', 'housing_vibration', 'mesh_vibration', 'overhaul', 'efficiency', 'shaft_slope', 'prop_whirl', 'prop_whirl_back', 'gear_modes'}
    end

    methods (Test)
        function testEveryRowIsWhole(tc)
            k = gbd.audit.criteria();
            tc.verifySize(k, [1 numel(k)]);
            tc.verifyGreaterThan(numel(k), 70);
            tc.verifyEqual(numel(unique({k.id})), numel(k), 'every id once');
            allowed = struct('sense', {{'min', 'max'}}, 'tier', {{'fast', 'final', 'none'}}, 'origin', ...
                {{'rule', 'published', 'standard', 'material', 'input', 'assumption', 'company'}}, 'group', ...
                {{'static', 'fatigue', 'flank', 'bearing', 'oil', 'heat', 'stiffness', 'speed', 'transient', ...
                'joint', 'life', 'making', 'special', 'accessory'}});
            for c = k
                tc.verifyTrue(isvarname(c.id), c.id);
                for f = reshape(fieldnames(allowed), 1, [])
                    tc.verifyTrue(any(strcmp(c.(f{1}), allowed.(f{1}))), [c.id ' ' f{1} ' ' c.(f{1})]);
                end
                for f = {'name_tr', 'name_en', 'case_tr', 'case_en', 'source_tr', 'source_en', 'unit'}
                    tc.verifyNotEmpty(strtrim(c.(f{1})), [c.id ' ' f{1}]);
                end
                tc.verifyEmpty(regexp([c.name_en c.case_en c.limit_en c.why_en], '[ığşçöüİĞŞÇÖÜ]', 'once'), c.id);
                tc.verifyFalse(c.changed, c.id);
            end
            % the groups stand together, in the order of the list above, and have their words
            groups = unique({k.group}, 'stable');
            tc.verifyEqual(groups, allowed.group);
            tc.verifyEqual(nnz(~strcmp({k(1:end - 1).group}, {k(2:end).group})), numel(groups) - 1);
            for g = groups
                tc.verifyNotEmpty(gbd.ui.str(['audit_group_' g{1}], 'tr'), g{1});
            end
            for o = unique({k.origin})
                tc.verifyNotEmpty(gbd.ui.str(['audit_origin_' o{1}], 'en'), o{1});
            end
        end

        function testEveryRowHasALimitOrSaysWhose(tc)
            for c = gbd.audit.criteria()
                tc.verifyNotEmpty(strtrim(c.limit_tr), c.id);
                tc.verifyNotEmpty(strtrim(c.limit_en), c.id);
                if strcmp(c.origin, 'company')
                    tc.verifyTrue(isnan(c.limit), [c.id ': the value of a company has no number of ours']);
                end
                if strcmp(c.origin, 'assumption')
                    tc.verifyTrue(contains(c.source_en, 'app'), [c.id ': an assumption is called one']);
                    tc.verifyTrue(contains(c.source_tr, 'uygulama'), c.id);
                end
            end
        end

        function testRowsWithoutACalculationSaySo(tc)
            for c = gbd.audit.criteria()
                none = strcmp(c.tier, 'none');
                tc.verifyEqual(isempty(c.from), none, [c.id ': checks of a row that is evaluated']);
                tc.verifyEqual(isempty(strtrim(c.why_tr)), ~none, c.id);
                tc.verifyEqual(isempty(strtrim(c.why_en)), ~none, c.id);
                tc.verifyFalse(none && c.own, [c.id ': a limit for a row that is not evaluated']);
                tc.verifyTrue(isempty(c.optional) || all(ismember(c.optional, c.from)), [c.id ' optional']);
            end
        end

        function testEveryCheckOfTheAppIsUsed(tc)
            % A new check of the app, without a criterion or a reason, stops here: it then gets
            % its row in data/audit/criteria.csv or, with a reason, in outside.csv.
            [used, outside] = named(tc);
            there = checksOfTheApp(tc);
            tc.verifyGreaterThan(numel(there), 150);
            missing = setdiff(there, [used, outside]);
            tc.verifyEmpty(missing, strjoin(missing, ', '));
            tc.verifyEmpty(intersect(used, outside), 'used and left out at once');
        end

        function testEveryFromExists(tc)
            [used, outside] = named(tc);
            there = [checksOfTheApp(tc), strcat('design.audit:', tc.OWN)];
            tools = gbd.tools.catalog();
            soon = setdiff(tc.COMING_TOOLS, {tools.id});
            unknown = setdiff([used, outside], [there, tc.COMING]);
            unknown = unknown(~ismember(extractBefore(unknown, ':'), soon));
            tc.verifyEmpty(unknown, strjoin(unknown, ', '));
            % what the full check works out itself has its criterion
            tc.verifyEmpty(setdiff(strcat('design.audit:', tc.OWN), used));
        end

        function testCuresNameTheirCriteria(tc)
            C = readAudit('cures', {'order', 'mass'});
            k = gbd.audit.criteria();
            tc.verifyEqual(numel(unique(C.id)), height(C));
            fields = {'walls', 'ribs', 'mount', 'crown_um', 'tip_relief', 'Ra_um', 'bolts', 'dowels', ...
                'hub_mm', 'bearings', 'liners', 'pipes', 'd_o', 'stage', 'flow', 'Tin_C', 'lube_oil'};
            for j = 1:height(C)
                for id = strtrim(strsplit(char(C.criteria(j)), ','))
                    tc.verifyTrue(any(strcmp({k.id}, id{1})), [char(C.id(j)) ': ' id{1}]);
                end
                tc.verifyTrue(any(strcmp(fields, C.detail(j))), char(C.id(j)));
                tc.verifyTrue(any(C.mass(j) == [0 1]) && C.order(j) >= 1, char(C.id(j)));
            end
            % a larger bore turns a bearing faster: no cure for its speed
            speed = C(contains(C.criteria, 'bearing_speed'), :);
            tc.verifyFalse(any(speed.id == "larger_bore"));
        end

        function testOwnLimitsSurviveTheProjectFile(tc)
            P = project(struct('pitting', struct('value', 1.35, 'source', 'Şirket el kitabı, 4.2'), ...
                'overhaul', struct('value', 6000, 'source', '')));
            [Q, notes] = gbd.project.decode(gbd.project.encode(P));
            tc.verifyEmpty(notes);
            tc.verifyEqual(Q.design.limits, P.design.limits);
            [own, lost] = gbd.audit.limits(Q);
            tc.verifyEmpty(lost);
            tc.verifyEqual(own, P.design.limits);
            k = gbd.audit.criteria(own);
            a = k(strcmp({k.id}, 'pitting'));
            tc.verifyEqual({a.limit, a.origin, a.changed, a.source_tr}, {1.35, 'company', true, 'Şirket el kitabı, 4.2'});
            a = k(strcmp({k.id}, 'overhaul'));
            tc.verifyEqual({a.limit, a.source_en}, {6000, gbd.ui.str('audit_own_source', 'en')});
            rest = ~ismember({k.id}, {'pitting', 'overhaul'});
            table = gbd.audit.criteria();
            tc.verifyTrue(isequaln(k(rest), table(rest)));
            tc.verifyFalse(any([table.changed]), 'the table itself stays');
        end

        function testLimitsThatAreNone(tc)
            tc.verifyEqual(gbd.audit.limits([]), struct());
            tc.verifyEqual(gbd.audit.limits(project(struct())), struct());
            own = struct('pitting', struct('value', 1.3, 'source', ''), 'nothing', struct('value', 1, 'source', ''), ...
                'fire', struct('value', 1, 'source', ''), 'overhaul', struct('value', NaN, 'source', ''));
            [L, lost] = gbd.audit.limits(project(own));
            tc.verifyEqual(fieldnames(L), {'pitting'});
            tc.verifyEqual(sort(lost), {'fire', 'nothing', 'overhaul'});
            % a file with a limit that is no number, and one the project cannot hold
            text = strrep(gbd.project.encode(project(struct('pitting', struct('value', 1.3, 'source', '')))), '1.3', '"x"');
            [Q, notes] = gbd.project.decode(text);
            tc.verifyFalse(isfield(Q.design, 'limits'));
            tc.verifyEqual({notes.code}, {'unknown_field'});
            tc.verifySubstring(notes.msg_en, 'design.limits.pitting');
            bad = project(struct('pitting', struct('value', NaN, 'source', '')));
            tc.verifyError(@() gbd.project.encode(bad), 'gbd:project:value');
        end

        function testChoiceSurvivesTheProjectFile(tc)
            ch = struct('goal', 'efficiency', 'arch', 'M1', 'teeth', [31 112 28 41 110 3], ...
                'stage', struct('mn', {2, 2.25}, 'psi', {0.8, 0.7}, 'KHb', {1.15, 1 + 1 / 3}), ...
                'detail', struct('walls', 6, 'mount', 'float', 'dowels', true, 'cures', ...
                struct('criterion', {'bolts', 'splines'}, 'kg', {0.4, 1.1})), ...
                'inputs', 'a1b2', 'why_tr', 'Kaybı en az.', 'why_en', 'It loses least.');
            P = project(struct());
            P.design.choice = ch;
            [Q, notes] = gbd.project.decode(gbd.project.encode(P));
            tc.verifyEmpty(notes);
            tc.verifyEqual(Q.design.choice, ch);
            % one stage, a list of texts and a value not given
            ch.stage = ch.stage(1);
            ch.detail.liners = {'pinion', 'prop'};
            ch.detail.hub_mm = [];
            P.design.choice = ch;
            Q = gbd.project.decode(gbd.project.encode(P));
            tc.verifyEqual(Q.design.choice, ch);
            % without a choice and limits the file is the one of before
            text = gbd.project.encode(project(struct()));
            tc.verifyFalse(contains(text, 'choice') || contains(text, 'limits'));
            tc.verifyEqual(fieldnames(gbd.project.decode(text).design), {'inputs'});
            P.design.choice = struct('goal', @sin);
            tc.verifyError(@() gbd.project.encode(P), 'gbd:project:value');
        end
    end
end

% ---------------------------------------------------------------- helpers

function P = project(own)
P = struct('language', 'tr', 'design', struct('inputs', struct('P_TO_kW', struct('value', 900, 'source', 'x'))), ...
    'tools', containers.Map('KeyType', 'char', 'ValueType', 'any'), 'ui', struct('lastTool', ''));
if ~isempty(fieldnames(own))
    P.design.limits = own;
end
end

function T = readAudit(name, numeric)
T = gbd.lib.readLibrary(fullfile(root(), 'data', 'audit', [name '.csv']), numeric);
end

function r = root()
r = fileparts(fileparts(mfilename('fullpath')));
end

function [used, outside] = named(tc)
% The checks the criteria rest on, without the load, and those left out with a reason.
k = gbd.audit.criteria();
names = [k.from, k.needs];
for n = names
    tc.verifyNotEmpty(regexp(n{1}, '^[a-z]+\.[a-z]+:\w+(@(rated|limit))?$', 'once'), n{1});
end
used = unique(regexprep(names, '@\w+$', ''));
O = readAudit('outside', {});
tc.verifyTrue(all(strlength(O.reason_tr) > 0 & strlength(O.reason_en) > 0));
outside = reshape(cellstr(O.check), 1, []);
end

function ids = checksOfTheApp(tc)
% Every check of the app as '<tool>:<check>': of the calculators the rows of their
% dictionaries that name a check and the checks their results have with the values of the page
% and with those of a design; the rules of manufacturability; the findings of the part plan in
% its code; the checks of the accessory gearbox.
persistent kept
if ~isempty(kept)
    ids = kept;
    return
end
ids = {};
res = cachedRun(studyRegistry());
quick = {'calc', 'production'};
for e = gbd.tools.catalog()
    if isempty(e.compute)
        continue
    end
    name = extractAfter(e.id, '.');
    file = fullfile(root(), 'data', 'strings', [name '.csv']);
    if isfile(file)
        T = gbd.lib.readLibrary(file, {});
        hit = regexp(cellstr(T.id), ['^' name '_(?:chk|check)_(\w+)$'], 'tokens', 'once');
        hit = [hit{:}];
        hit = setdiff(hit, OTHER_TEXTS(name));
        ids = [ids, strcat(e.id, ':', reshape(hit, 1, []))]; %#ok<AGROW>
    end
    if ~any(strcmp(e.group, quick))
        continue
    end
    S = e.calc();
    sets = {gbd.calc.defaults(S)};
    if ~isempty(S.fromDesign)
        for s = reshape(S.fromDesign(res), 1, [])
            in = sets{1};
            for f = reshape(intersect(fieldnames(s.values), fieldnames(in)), 1, [])
                in.(f{1}) = s.values.(f{1});
            end
            sets{end + 1} = in; %#ok<AGROW>
        end
        sets = sets(1:min(end, 6));
    end
    for k = 1:numel(sets)
        out = e.compute(sets{k});
        ids = [ids, strcat(e.id, ':', {out.checks.id})]; %#ok<AGROW>
    end
end
T = gbd.prod.data('dfm');
ids = [ids, strcat('production.dfm:', reshape(cellstr(T.id), 1, []))];
T = gbd.lib.readLibrary(fullfile(root(), 'data', 'strings', 'agb.csv'), {});
hit = regexp(cellstr(T.id), '^agb_check_(\w+)$', 'tokens', 'once');
ids = [ids, strcat('design.agb:', reshape([hit{:}], 1, []))];
for folder = {'+plan', '+part', '+oil'}
    for f = dir(fullfile(root(), '+gbd', '+cad', folder{1}, '*.m'))'
        src = fileread(fullfile(f.folder, f.name));
        hit = regexp(src, '(?:\<finding\(|''code'', )''(\w+)''', 'tokens');
        if ~isempty(hit)
            ids = [ids, strcat('cad.parts:', [hit{:}])]; %#ok<AGROW>
        end
    end
end
T = gbd.lib.readLibrary(fullfile(root(), 'data', 'strings', 'cadagb.csv'), {});     % the drawn accessory gearbox
hit = regexp(cellstr(T.id), '^cadagb_f_(\w+)$', 'tokens', 'once');
ids = [ids, strcat('cad.parts:agb_', reshape([hit{:}], 1, []))];
T = gbd.lib.readLibrary(fullfile(root(), 'data', 'strings', 'cadoil.csv'), {});     % names put together
hit = regexp(cellstr(T.id), '^cadoil_(no_room_\w+)$', 'tokens', 'once');
ids = [ids, strcat('cad.parts:', reshape([hit{:}], 1, []))];
T = gbd.lib.readLibrary(fullfile(root(), 'data', 'strings', 'cadplan.csv'), {});    % the states of the flange
hit = regexp(cellstr(T.id), '^cadplan_(prop_flange_\w+)$', 'tokens', 'once');
hit = setdiff([hit{:}], {'prop_flange_known', 'prop_flange_none'});                 % no finding; the text of a weak one
ids = [ids, strcat('cad.parts:', reshape(hit, 1, []))];
hit = regexp(fileread(fullfile(root(), '+gbd', '+cad', '+plan', 'orders.m')), '\<brg_\w+', 'match');
ids = [ids, strcat('cad.parts:', hit)];
ids = unique(ids);
tc.verifyTrue(any(strcmp(ids, 'calc.planetary:S_H_sp')));
kept = ids;
end

function c = OTHER_TEXTS(name)
% Rows of a dictionary that read like a check and are another name of one.
c = {};
switch name
    case 'bearing'
        c = {'speed_cage', 'life10'};       % the checks speed and life with other words
end
end
