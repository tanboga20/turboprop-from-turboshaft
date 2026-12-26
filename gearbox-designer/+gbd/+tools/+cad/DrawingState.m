classdef DrawingState < handle
%DRAWINGSTATE The drawings of the design as the pages show them, planned one at a time.
%   S = gbd.tools.cad.DrawingState.of(ctx) is the state of the window. It is kept as the last
%   result of cad.drawings.
%
%   The project file keeps under the inputs of cad.drawings what the user sets: lang, the
%   language of the sheets ('tr' when left out), revision ('A'), overrides, a table with one
%   row for each changed proposal: key, class, value_mm, datums, modifier, Ra and remove as
%   gbd.cad.drw.proposals takes them, '' or NaN for what stays as the rule has it, and added, a
%   table of what the user has drawn on the sheets: partId and drawing (gbd.sketch.encode).
%
%   Methods; ctx is the shell:
%     bring(S, ctx)               takes over the design and the inputs. Sheets that no longer hold
%                                 are forgotten
%     L = list(S, ctx)            the sheets there are: id (the name of the file), partId, name_tr
%                                 and name_en. The assembly is the last one; it is there while
%                                 every part of the design is ticked
%     s = sheet(S, ctx, id)       one of them (gbd.cad.drawingPlan), planned when it is not yet
%     tf = isPlanned(S, id)
%     W = warnings(S, id)         of the proposals of a planned sheet, and its findings
%     D = plan(S, ctx, ids)       these sheets in the form of a gbd.cad.drawingPlan output
%     setLanguage(S, ctx, lang), setRevision(S, ctx, letter)
%     change(S, ctx, key, field, value)   one field of the change of a proposal
%     reset(S, ctx, keys)         these proposals as the rule has them, all without keys
%     M = drawn(S, partId)        what the user has drawn on this sheet, gbd.sketch.empty for nothing
%     take(S, ctx, partId, ov)    an edited sheet (gbd.sketch.toOverrides): its changes, and its
%                                 drawing in place of what was drawn on the sheet before
%     o = opts(S)                 lang, revision, overrides and added for gbd.cad.drawingPlan
%     s = state(S, ctx, id)       'none' (not in the job of these parts), 'not_drawn', 'changed' (the
%                                 sheet differs from that in the job), or the state of the
%                                 comparison of what CATIA has drawn

    properties (SetAccess = private)
        Lang = 'tr'
        Revision = 'A'
        Changes                 % the table overrides
        Added                   % the table added
    end

    properties (Access = private)
        Of = {}                 % the plan and the design the sheets were made of
        Sheets                  % containers.Map: id -> struct sheet, warnings, records
    end

    properties (Constant)
        FIELDS = {'key', 'class', 'value_mm', 'datums', 'modifier', 'Ra', 'remove'}
        TEXTS = {'key', 'class', 'datums', 'modifier'}
    end

    methods (Static)
        function S = of(ctx)
            S = toolResult(ctx, 'cad.drawings');
            if ~isa(S, 'gbd.tools.cad.DrawingState') || ~isvalid(S)
                S = gbd.tools.cad.DrawingState();
                setToolResult(ctx, 'cad.drawings', S);
            end
            bring(S, ctx);
        end
    end

    methods
        function S = DrawingState()
            S.Changes = none();
            S.Added = nothingDrawn();
            S.Sheets = containers.Map('KeyType', 'char', 'ValueType', 'any');
        end

        function bring(S, ctx)
            in = toolInputs(ctx, 'cad.drawings');
            [lang, revision, T, A] = deal('tr', 'A', none(), nothingDrawn());
            if isstruct(in)
                if isfield(in, 'lang') && any(strcmp(in.lang, {'tr', 'en'}))
                    lang = in.lang;
                end
                if isfield(in, 'revision') && isRevision(in.revision)
                    revision = in.revision;
                end
                if isfield(in, 'overrides') && istable(in.overrides)
                    T = asChanges(in.overrides);
                end
                if isfield(in, 'added') && istable(in.added)
                    A = asDrawn(in.added);
                end
            end
            res = designResult(ctx);
            now = {gbd.tools.cad.JobState.of(ctx).All, []};      % the plan and the inputs of the design
            if isstruct(res) && isfield(res, 'R') && isfield(res.R, 'in')
                now{2} = res.R.in;
            end
            if ~isequaln(S.Of, now) || ~strcmp(S.Lang, lang) || ~strcmp(S.Revision, revision)
                forget(S, keys(S.Sheets));
            else
                parts = [extractBefore(rowsThatDiffer(S.Changes, T), '/'), rowsThatDiffer(S.Added, A)];
                forget(S, touched(S, parts));
            end
            [S.Of, S.Lang, S.Revision, S.Changes, S.Added] = deal(now, lang, revision, T, A);
        end

        function L = list(~, ctx)
            J = gbd.tools.cad.JobState.of(ctx);
            L = struct('id', {}, 'partId', {}, 'name_tr', {}, 'name_en', {});
            if isempty(J.Plan)
                return
            end
            for p = J.Plan.parts
                if gbd.cad.drw.hasSheet(p)
                    L(end + 1) = struct('id', p.file, 'partId', p.id, 'name_tr', p.name_tr, 'name_en', p.name_en); %#ok<AGROW>
                end
            end
            if isfield(J.All, 'layout') && numel(J.Plan.parts) == numel(J.All.parts)
                X = gbd.cad.assemblyPlan(J.All);
                if ~isempty(X)
                    L(end + 1) = struct('id', X.normal.file, 'partId', 'assembly', ...
                        'name_tr', X.normal.name_tr, 'name_en', X.normal.name_en);
                end
            end
        end

        function s = sheet(S, ctx, id)
            if ~isKey(S.Sheets, id)
                L = list(S, ctx);
                at = L(strcmp({L.id}, id));
                o = opts(S);
                [o.res, o.include] = deal(designResult(ctx), {at.partId});
                D = gbd.cad.drawingPlan(gbd.tools.cad.JobState.of(ctx).All, o);
                S.Sheets(id) = struct('sheet', D.sheets(1), 'warnings', {D.warnings}, 'records', '');
            end
            s = S.Sheets(id).sheet;
        end

        function tf = isPlanned(S, id)
            tf = isKey(S.Sheets, id);
        end

        function W = warnings(S, id)
            W = gbd.calc.warn();
            if isKey(S.Sheets, id)
                x = S.Sheets(id);
                W = reshape(x.warnings, 1, []);
                for f = reshape(x.sheet.findings, 1, [])
                    W(end + 1) = gbd.calc.warn(f.code, ['sheet:' id], 'warning', {f.msg_tr, f.msg_en}, ...
                        gbd.calc.shared.say('drawpage_finding_action')); %#ok<AGROW>
                end
            end
        end

        function D = plan(S, ctx, ids)
            D = struct('sheets', [], 'warnings', gbd.calc.warn());
            for id = reshape(ids, 1, [])
                D.sheets = [D.sheets, sheet(S, ctx, id{1})];
                D.warnings = [D.warnings, warnings(S, id{1})];
            end
        end

        function setLanguage(S, ctx, lang)
            keep(S, ctx, lang, S.Revision, S.Changes, S.Added);
        end

        function setRevision(S, ctx, letter)
            letter = upper(strtrim(char(letter)));
            if ~isRevision(letter)
                error('gbd:cad:revision', 'The revision is one to three letters or digits, not ''%s''.', letter);
            end
            keep(S, ctx, S.Lang, letter, S.Changes, S.Added);
        end

        function change(S, ctx, key, field, value)
            keep(S, ctx, S.Lang, S.Revision, changed(S.Changes, key, field, value), S.Added);
        end

        function M = drawn(S, partId)
            M = gbd.sketch.decode(strjoin(S.Added.drawing(strcmp(S.Added.partId, partId)).', ''));
        end

        function take(S, ctx, partId, ov)
            T = S.Changes;
            for c = reshape(ov.changes, 1, [])
                T = changed(T, c.key, c.field, c.value);
            end
            A = S.Added(~strcmp(S.Added.partId, partId), :);
            if ~isempty(ov.added)
                A = [A; table({partId}, {gbd.sketch.encode(ov.added)}, 'VariableNames', {'partId', 'drawing'})];
            end
            keep(S, ctx, S.Lang, S.Revision, T, A);
        end

        function reset(S, ctx, which)
            T = none();
            if nargin > 2
                T = S.Changes(~ismember(S.Changes.key, which), :);
            end
            keep(S, ctx, S.Lang, S.Revision, T, S.Added);
        end

        function o = opts(S)
            o = struct('lang', S.Lang, 'revision', S.Revision, 'overrides', table2struct(S.Changes), ...
                'added', table2struct(S.Added));
        end

        function s = state(S, ctx, id)
            J = gbd.tools.cad.JobState.of(ctx);
            s = 'none';
            there = sheetInJob(J, id);
            if isempty(there) || ~isCurrent(J)
                return
            end
            if isKey(S.Sheets, id)                      % what is planned now against the job
                x = S.Sheets(id);
                if isempty(x.records)
                    x.records = undated(gbd.cad.drw.sheetRecords(x.sheet));
                    S.Sheets(id) = x;
                end
                if ~strcmp(x.records, undated(there))
                    s = 'changed';
                    return
                end
            end
            s = 'not_drawn';
            if ~isempty(J.Drawings) && any(strcmp({J.Drawings.id}, id))
                s = J.Drawings(strcmp({J.Drawings.id}, id)).state;
            end
        end
    end

    methods (Access = private)
        function keep(S, ctx, lang, revision, T, A)
            % The settings into the inputs of the project; what is as at the start is left
            % out, and without anything else the project counts as unchanged.
            in = struct();
            if ~strcmp(lang, 'tr')
                in.lang = lang;
            end
            if ~strcmp(revision, 'A')
                in.revision = revision;
            end
            if ~isempty(T)
                in.overrides = T;
            end
            if ~isempty(A)
                in.added = A;
            end
            if isempty(fieldnames(in))
                in = [];
            end
            setToolInputs(ctx, 'cad.drawings', in);
            bring(S, ctx);
        end

        function forget(S, ids)
            for id = ids
                if isKey(S.Sheets, id{1})
                    remove(S.Sheets, id{1});
                end
            end
        end

        function ids = touched(S, parts)
            % The planned sheets of these parts.
            ids = keys(S.Sheets);
            ids = ids(cellfun(@(k) any(strcmp(S.Sheets(k).sheet.partId, parts)), ids));
        end
    end
end

function T = none()
T = rowOf('');
T(1, :) = [];
end

function T = rowOf(key)
T = table({key}, {''}, NaN, {''}, {''}, NaN, 0, 'VariableNames', gbd.tools.cad.DrawingState.FIELDS);
end

function T = asChanges(given)
% The rows a project file holds as the table of the changes, a missing column as no change.
T = none();
n = height(given);
if n == 0 || ~ismember('key', given.Properties.VariableNames)
    return
end
blank = {repmat({''}, n, 1), nan(n, 1)};
for f = gbd.tools.cad.DrawingState.FIELDS
    isText = any(strcmp(f{1}, gbd.tools.cad.DrawingState.TEXTS));
    v = blank{2 - isText};
    if ismember(f{1}, given.Properties.VariableNames)
        x = given.(f{1});
        if isText && (iscell(x) || isstring(x))
            v = cellfun(@(t) char(string(t)), cellstr(x), 'UniformOutput', false);
        elseif ~isText && (isnumeric(x) || islogical(x))
            v = double(x);
        end
    end
    columns.(f{1}) = v;
end
columns.remove(isnan(columns.remove)) = 0;
T = struct2table(columns);
T = T(contains(T.key, '/'), :);
end

function T = changed(T, key, field, value)
% The table of the changes with one field set; a row without any change is left out.
k = find(strcmp(T.key, key), 1);
if isempty(k)
    T = [T; rowOf(key)];
    k = height(T);
end
if any(strcmp(field, gbd.tools.cad.DrawingState.TEXTS))
    T.(field){k} = char(value);
else
    T.(field)(k) = double(value);
end
blank = cellfun(@isempty, T.class) & cellfun(@isempty, T.datums) & cellfun(@isempty, T.modifier) ...
    & isnan(T.value_mm) & isnan(T.Ra) & T.remove == 0;
T = T(~blank, :);
end

function A = nothingDrawn()
A = table(cell(0, 1), cell(0, 1), 'VariableNames', {'partId', 'drawing'});
end

function A = asDrawn(given)
% The drawings of a project file on the sheets; what is no drawing is left out.
A = nothingDrawn();
if ~all(ismember(A.Properties.VariableNames, given.Properties.VariableNames))
    return
end
for k = 1:height(given)
    row = cellfun(@(x) char(string(x)), table2cell(given(k, A.Properties.VariableNames)), 'UniformOutput', false);
    M = gbd.sketch.decode(row{2});
    if ~isempty(M.entities) && ~any(strcmp(A.partId, row{1}))
        A(end + 1, :) = row; %#ok<AGROW>
    end
end
end

function k = rowsThatDiffer(A, B)
% The first column of the rows that are in one of the two tables only, or differ.
k = {};
for key = union(A.(1), B.(1)).'
    if ~isequaln(A(strcmp(A.(1), key{1}), :), B(strcmp(B.(1), key{1}), :))
        k{end + 1} = key{1}; %#ok<AGROW>
    end
end
end

function tf = isRevision(x)
tf = (ischar(x) || isstring(x)) && ~isempty(regexp(char(x), '^[A-Z0-9]{1,3}$', 'once'));
end

function t = undated(t)
t = regexprep(t, '\d{4}-\d{2}-\d{2}', '');
end
