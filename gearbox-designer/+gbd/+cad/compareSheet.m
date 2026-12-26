function C = compareSheet(sheet, folder)
%COMPARESHEET A drawing CATIA has made against its sheet.
%   C = gbd.cad.compareSheet(sheet, folder): sheet of gbd.cad.drawingPlan, folder the job folder
%   with the report GeriOkuma/<id>.check.csv (gbd.cad.readback), or the folder of the reports
%   itself. What the drawing must hold is gbd.cad.drw.checklist(sheet).
%
%   Fields of C, as of gbd.cad.compareProduct:
%     id           of the sheet
%     state        'finding' when a row is one, else 'not_evaluated' when a row is, else 'pass'
%     rows         gbd.calc.check rows; value is what CATIA has, limit what is planned:
%       report, error_<k>, saved, closed   as in gbd.cad.compare
%       views        views of the planned name, type and scale. A section that became a side
%                    view is a finding
%       dims         dimensions that are there, with the planned value
%       dim_<id>     one whose value is off by more than 1e-4 mm (half a unit of what
%                    a sheet shows at its finest is 5e-4 mm), or is not a number
%       fits         dimensions with the planned texts before and after the value
%       texts        texts of title block, tables, notes, frames and balloons
%       frames       tolerance frames CATIA made itself, where the sheet asks for them. One that
%                    was drawn instead is a finding
%       line, circle, arc   how many of them were drawn
%       pdf, dxf     the exported file. One that was there before passes with a note
%     missing, extra   names of views, dimensions, frames and files, and texts: planned but not
%                  in CATIA, in CATIA but not planned
%     planned, created   how many of them are planned, and are there as planned
%     text_tr, text_en   'planned = created: 87/87'
%   Without a whole report the row report stands alone and nothing passes.

OFF = 1e-4;                             % mm; assumption of the app, see dim_<id> above
reports = fullfile(char(folder), 'GeriOkuma');
if ~isfolder(reports)
    reports = char(folder);
end
K = gbd.cad.drw.checklist(sheet);
C = struct('id', K.id, 'state', '', 'rows', [], 'missing', {cell(1, 0)}, 'extra', {cell(1, 0)}, ...
    'planned', K.planned, 'created', 0, 'text_tr', '', 'text_en', '');
[RB, C.rows] = reportRows(fullfile(reports, [K.id '.check.csv']), {K.id, K.partNo});
if RB.complete
    compareViews();
    compareDims();
    compareTexts();
    if ~isempty(K.frames)
        compareFrames();
    end
    compareDrawn();
    compareExports();
    C.rows = [C.rows, fileRows(RB)];
end
C.state = gbd.calc.shared.overallState(C.rows);
text = say('cadcompare_summary', sprintf('%d/%d', C.created, C.planned));
[C.text_tr, C.text_en] = text{:};

    function compareViews()
        [at, msg] = pairs({K.views.name}, {RB.views.name});
        right = at > 0;
        for k = find(right)
            [w, g] = deal(K.views(k), RB.views(at(k)));
            if strcmp(w.type, 'section') && ~strcmp(g.type, w.type)
                msg{end + 1} = say('drwcheck_section_lost', w.name); %#ok<AGROW>
            elseif ~strcmp(g.type, w.type)
                msg{end + 1} = say('cadcompare_type', w.name, g.type, w.type); %#ok<AGROW>
            elseif isnan(g.scale)
                msg{end + 1} = badNumber(RB, 'view', w.name); %#ok<AGROW>
            elseif abs(g.scale / w.scale - 1) > 1e-6
                msg{end + 1} = say('drwcheck_scale', w.name, g.scale, w.scale); %#ok<AGROW>
            else
                continue
            end
            right(k) = false;
        end
        count('views', right, msg);
    end

    function compareDims()
        [at, msg] = pairs({K.dims.name}, {RB.dims.name});
        [right, fit] = deal(at > 0);
        off = gbd.calc.check();
        wrong = {};
        for k = find(at > 0)
            [w, g] = deal(K.dims(k), RB.dims(at(k)));
            label = say('drwcheck_dim', w.name);
            if isnan(g.value)
                right(k) = false;
                off(end + 1) = gbd.calc.check(['dim_' w.name], label, 'not_evaluated', NaN, w.value, 'mm', ...
                    badNumber(RB, 'dim', w.name)); %#ok<AGROW>
            elseif abs(g.value - w.value) > OFF
                right(k) = false;
                off(end + 1) = gbd.calc.check(['dim_' w.name], label, 'finding', g.value, w.value, 'mm', ...
                    say('drwcheck_dim_off', abs(g.value - w.value), OFF)); %#ok<AGROW>
            end
            for side = {'before', 'after'}
                [want, got] = deal(strtrim(w.(side{1})), strtrim(g.(side{1})));
                if strcmp(want, got)
                    continue
                elseif isempty(got) && strcmp(side{1}, 'after')
                    wrong{end + 1} = say('drwcheck_fit_missing', w.name, want); %#ok<AGROW>
                else
                    wrong{end + 1} = say('drwcheck_reads', w.name, got, want); %#ok<AGROW>
                end
                fit(k) = false;
            end
        end
        if ~isempty(off)
            msg{end + 1} = say('drwcheck_dims_off', strjoin(strrep({off.id}, 'dim_', ''), ', '));
        end
        row('dims', isempty(msg), nnz(right), numel(right), msg);
        C.rows = [C.rows, off];
        row('fits', all(fit), nnz(fit), numel(fit), wrong);
        C.created = C.created + nnz(right & fit);
    end

    function compareTexts()
        % Each text as often as it is planned; those of a frame CATIA could not make may stand
        % on the sheet as well.
        left = cellfun(@gbd.cad.drw.sheetText, RB.texts, 'UniformOutput', false);
        there = false(1, numel(K.texts));
        for k = 1:numel(K.texts)
            there(k) = take(K.texts(k).text);
        end
        if ~isempty(RB.fallbacks)
            cellfun(@take, K.spare.texts);
        end
        absent = arrayfun(@(t) quoted(t.text, t.place), K.texts(~there), 'UniformOutput', false);
        more = cellfun(@(t) quoted(t, ''), left, 'UniformOutput', false);
        msg = [said('drwcheck_missing', absent), said('drwcheck_extra', more)];
        C.missing = [C.missing, {K.texts(~there).text}];
        C.extra = [C.extra, reshape(left, 1, [])];
        count('texts', there, msg);

        function found = take(t)
            j = find(strcmp(left, t), 1);
            found = ~isempty(j);
            left(j) = [];
        end
    end

    function compareFrames()
        want = K.frames;
        drawn = ismember({want.name}, RB.fallbacks);
        [~, at] = ismember({want.name}, {RB.frames.name});
        lost = at == 0 & ~drawn;
        more = {RB.frames(~ismember({RB.frames.name}, {want.name})).name};
        msg = [said('drwcheck_missing', twice({want(lost).shown})), said('drwcheck_extra', twice(more))];
        C.missing = [C.missing, {want(lost).name}];
        C.extra = [C.extra, more];
        right = at > 0 & ~drawn;
        for k = find(right)
            g = RB.frames(at(k));
            plain = @(s) strrep(s, ' ', '');
            if ~strcmp(g.type, want(k).type)
                msg{end + 1} = say('cadcompare_type', want(k).shown, g.type, want(k).type); %#ok<AGROW>
                right(k) = false;
            elseif ~strcmp(plain(g.text), plain(want(k).text))
                msg{end + 1} = say('drwcheck_reads', want(k).shown, g.text, want(k).text); %#ok<AGROW>
                right(k) = false;
            end
        end
        if any(drawn)
            msg = [msg, said('drwcheck_fallback', twice({want(drawn).shown}))];
        end
        count('frames', right, msg);
    end

    function compareDrawn()
        for type = {'line', 'circle', 'arc'}
            g = RB.drawn(strcmp({RB.drawn.name}, type{1}));
            n = K.drawn.(type{1});
            most = n;
            if ~isempty(RB.fallbacks)
                most = n + K.spare.drawn.(type{1});
            end
            if isempty(g) || isnan(g(end).count)
                add(type{1}, 'not_evaluated', NaN, n, '', badNumber(RB, 'geom', type{1}));
            else
                m = g(end).count;
                row(type{1}, m >= n && m <= most, m, n, {say('drwcheck_count', m, n)});
            end
        end
    end

    function compareExports()
        for w = K.exports
            g = RB.exports(strcmp({RB.exports.type}, w.type));
            if isempty(g)
                C.missing{end + 1} = w.name;
                add(w.type, 'finding', NaN, NaN, '', say('drwcheck_no_file', w.name));
                continue
            end
            bytes = str2double(g(end).result);
            if strcmp(g(end).result, 'skipped_exists')
                add(w.type, 'pass', NaN, NaN, '', say('drwcheck_kept_file', w.name));
            elseif bytes > 0
                add(w.type, 'pass', NaN, NaN, '', {'', ''});
            else
                add(w.type, 'finding', NaN, NaN, '', say('drwcheck_empty_file', w.name));
                continue
            end
            C.created = C.created + 1;
        end
    end

    function [at, msg] = pairs(want, got)
        % Which of got has each planned name (0 for none), and the messages of the others.
        [~, at] = ismember(want, got);
        at = reshape(at, 1, []);
        absent = want(at == 0);
        more = got(setdiff(1:numel(got), at));
        C.missing = [C.missing, reshape(absent, 1, [])];
        C.extra = [C.extra, reshape(more, 1, [])];
        msg = [said('drwcheck_missing', twice(absent)), said('drwcheck_extra', twice(more))];
    end

    function count(id, right, msg)
        % The row of a list: how many of the planned are there as planned.
        row(id, isempty(msg), nnz(right), numel(right), msg);
        C.created = C.created + nnz(right);
    end

    function row(id, good, value, limit, msg)
        if good
            add(id, 'pass', value, limit, '', {'', ''});
        else
            add(id, 'finding', value, limit, '', together(msg));
        end
    end

    function add(id, state, value, limit, unit, why)
        C.rows(end + 1) = gbd.calc.check(id, say(['drwcheck_' id]), state, value, limit, unit, why);
    end
end

function t = quoted(s, place)
% A text in quotation marks, with the part of the sheet it belongs to, {tr, en}.
t = {['“' s '”'], ['“' s '”']};
if ~isempty(place)
    t = strcat(t, {' ('}, say(['drwcheck_place_' place]), {')'});
end
end

function n = twice(names)
% Names that read the same in both languages, as said takes them.
n = cellfun(@(s) {s, s}, reshape(names, 1, []), 'UniformOutput', false);
end

function msg = said(key, names)
% {the message key with a list of names}, each {tr, en}: five of them and how many there are
% beside. {} without names.
MOST = 5;
msg = {};
if isempty(names)
    return
end
names = reshape(names, 1, []);
some = names(1:min(end, MOST));
list = cell(1, 2);
for j = 1:2
    list{j} = strjoin(cellfun(@(n) n{j}, some, 'UniformOutput', false), ', ');
end
if numel(names) > MOST
    list = say('drwcheck_more', list, numel(names) - MOST);
end
msg = {say(key, list)};
end

function t = together(messages)
% The messages {tr, en} joined to one.
t = {'', ''};
for j = 1:2
    t{j} = strjoin(cellfun(@(m) m{j}, messages, 'UniformOutput', false), ' ');
end
end

function t = say(key, varargin)
t = gbd.calc.shared.say(key, varargin{:});
end
