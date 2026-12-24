classdef (Hidden) EngineDataPanel < handle
%ENGINEDATAPANEL The panel "Motorun kendi verileri" of the page Engine and mission.
%   p = gbd.tools.design.EngineDataPanel(parent, ctx) puts it into parent, the scrollable
%   grid of the input steps. show(p, reg, lang) fills it from the inputs: the engine's own
%   data (gbd.lib.ownData), what is missing first. Each value that is not given has its
%   name, what it affects, where one finds it, what is used now, and what the user can do:
%   enter it, take an estimate, or go on without it. take(p, id, way) does one of these,
%   as a press on its button; a decision on an empty input is kept in its source
%   (gbd.params.decision), so the project, the history and the comparison know it.

    properties (SetAccess = private)
        Part                % the HTML component
        Rows                % what it shows (gbd.lib.ownData)
    end

    properties (Access = private)
        Ctx
    end

    methods
        function p = EngineDataPanel(parent, ctx)
            p.Ctx = ctx;
            p.Part = gbd.tools.HtmlPart(parent, @(what) pressed(p, what));
        end

        function show(p, reg, lang)
            p.Rows = gbd.lib.ownData(reg, lang);
            [body, lines] = pageOf(p.Rows, char(reg.value('engine_id')), lang);
            show(p.Part, body, css(), @(width) 30 + 19 * lines(width));
        end

        function take(p, id, way)
            r = p.Rows(strcmp({p.Rows.id}, id));
            input = r.field;
            switch way
                case 'enter'
                    goToInput(p.Ctx, input);
                case 'estimate'
                    if isempty(r.lacks)
                        enterInputs(p.Ctx, struct(id, NaN), gbd.params.decision('estimated'));
                    else
                        goToInput(p.Ctx, r.lacks{1});
                    end
                case 'usual'
                    enterInputs(p.Ctx, struct(id, 8000), gbd.ui.str('src_l10_usual', 'tr'));
                case 'without'
                    enterInputs(p.Ctx, struct(id, NaN), gbd.params.decision('without'));
                case 'continuous'
                    chooseInput(p.Ctx, 'mission_mode', 'continuous');
                case 'left_out'
                    chooseInput(p.Ctx, 'onep_mode', 'left_out');
                case 'undo'
                    if strcmp(id, 'mission')
                        chooseInput(p.Ctx, 'mission_mode', 'given');
                    elseif strcmp(r.origin, 'left_out')
                        chooseInput(p.Ctx, 'onep_mode', 'given');
                    else
                        enterInputs(p.Ctx, struct(id, NaN), '');
                    end
            end
        end
    end

    methods (Access = private)
        function pressed(p, what)
            % A press on a button, "way:id"; one of a page that is no longer shown does nothing.
            part = strsplit(what, ':');
            r = p.Rows(strcmp({p.Rows.id}, part{end}));
            if isscalar(r) && (any(strcmp(r.ways, part{1})) || strcmp(part{1}, 'enter'))
                take(p, part{end}, part{1});
            end
        end
    end
end

function [s, lines] = pageOf(R, engine, lang)
% The panel, and its height in lines of text for a width.
T = gbd.ui.str(lang);
e = @(t) gbd.ui.esc(t);
s = ['<div class="box"><h2>' e(T.engdata_title) '</h2>'];
long = {};
if isempty(R)
    custom = gbd.ui.choiceName('engine_id', 'custom', lang);
    text = sprintf(T.engdata_no_engine, custom);
    s = [s '<p>' e(text) '</p></div>'];
    lines = @(width) 3 + ceil(numel(text) * 6.6 / width);
    return
end
intro = T.engdata_intro;
if strcmp(engine, 'custom')
    intro = T.engdata_own_engine;
end
s = [s '<p class="muted">' e(intro) '</p>'];
long{end + 1} = intro;
if ~any(ismember({R.group}, {'blocks', 'open'}))
    s = [s '<p class="done">' e(T.engdata_complete) '</p>'];
end
extra = 0;
for group = {'blocks', 'open', 'estimated', 'without'}
    r = R(strcmp({R.group}, group{1}));
    if isempty(r)
        continue
    end
    s = [s '<h3 class="' group{1} '">' e(sprintf(T.(['engdata_group_' group{1}]), numel(r))) '</h3>']; %#ok<AGROW>
    if isfield(T, ['engdata_note_' group{1}])
        s = [s '<p class="muted">' e(T.(['engdata_note_' group{1}])) '</p>']; %#ok<AGROW>
        long{end + 1} = T.(['engdata_note_' group{1}]); %#ok<AGROW>
    end
    for q = r
        [t, texts] = rowHtml(q, T, lang);
        s = [s t]; %#ok<AGROW>
        long = [long texts]; %#ok<AGROW>
        extra = extra + 3;
    end
    extra = extra + 2;
end
own = ismember({R.origin}, {'design', 'agb'});                 % sizes the design finds: no data of the engine
known = strcmp({R.group}, 'known');
for group = {'known', 'design'}
    r = R(known & own == strcmp(group{1}, 'design'));
    if isempty(r)
        continue
    end
    s = [s '<h3 class="known">' e(sprintf(T.(['engdata_group_' group{1}]), numel(r))) '</h3>']; %#ok<AGROW>
    kin = r(strcmp({r.origin}, 'family'));
    if ~isempty(kin)                                % in sight: not of this very engine
        text = sprintf(T.engdata_note_family, strjoin({kin.name}, ', '));
        s = [s '<p>' e(text) '</p>']; %#ok<AGROW>
        long{end + 1} = text; %#ok<AGROW>
    end
    s = [s '<details><summary>' e(T.engdata_sources) '</summary><table>']; %#ok<AGROW>
    for q = r
        from = T.(['engdata_origin_' q.origin]);
        if ~isempty(q.source)
            from = [from ': ' q.source]; %#ok<AGROW>
        end
        if strcmp(q.origin, 'design')
            from = q.source;
        end
        s = [s '<tr><td><a data-click="enter:' q.id '" tabindex="0">' ...
            e(gbd.ui.upperFirst(q.name, lang)) '</a></td><td>' ...
            e(q.value) '</td><td class="muted">' e(from) '</td></tr>']; %#ok<AGROW>
    end
    s = [s '</table></details>']; %#ok<AGROW>
    extra = extra + 3;
end
s = [s '</div>'];
lines = @(width) 3 + extra + sum(cellfun(@(t) ceil(numel(t) * 6.6 / (width - 40)), long));
end

function [s, long] = rowHtml(r, T, lang)
% One value that is not given.
e = @(t) gbd.ui.esc(t);
line = @(key, text) ['<p><span class="key">' e(T.(['engdata_' key])) '</span> ' e(text) '</p>'];
s = ['<div class="row"><b>' e(gbd.ui.upperFirst(r.name, lang)) '</b>'];
long = {};
if r.decided && ~any(strcmp(r.origin, {'continuous', 'left_out'}))
    s = [s '<p class="done">' e(T.(['engdata_decided_' decisionOf(r)])) '</p>'];
end
fold = @(title, text) ['<details><summary>' e(title) '</summary>' text '</details>'];
waits = strcmp(r.now, T.engdata_waits);
switch r.group
    case 'blocks'                                   % the run needs a decision: all in sight
        s = [s line('effect', r.effect) line('where', r.where)];
        long = [long {r.effect, r.where}];
    case 'open'
        s = [s line('effect', r.effect)];
        long{end + 1} = r.effect;
        if isempty(r.now) || waits
            s = [s fold(T.engdata_more_where, ['<p>' e(r.where) '</p>'])];
        else
            s = [s fold(T.engdata_more_open, [line('where', r.where) line('now', r.now)])];
        end
        if waits
            s = [s '<p>' e(r.now) '</p>'];
            long{end + 1} = r.now;
        end
    case 'estimated'
        used = ['<p>' e(r.now) '</p>'];             % it names the value it speaks of
        if ~isempty(r.value) && startsWith(r.now, r.value)
            used = line('used', r.now);
        end
        s = [s used fold(T.engdata_more, [line('effect', r.effect) line('where', r.where)])];
        long{end + 1} = r.now;
    otherwise                                       % without: the sentence says what is left out
        s = [s '<p>' e(r.now) '</p>'];
        long{end + 1} = r.now;
end
if ~isempty(r.lacks) && any(strcmp(r.ways, 'estimate'))
    names = cellfun(@(id) labelOf(id, lang), r.lacks, 'UniformOutput', false);
    text = sprintf(T.engdata_lacks, strjoin(names, ', '), T.engdata_way_lacks);
    s = [s '<p>' e(text) '</p>'];
    long{end + 1} = text;
end
s = [s '<div class="ways">'];
for w = r.ways
    word = w{1};
    if strcmp(word, 'estimate') && strcmp(r.group, 'estimated')
        word = 'accept';
    elseif strcmp(word, 'estimate') && ~isempty(r.lacks)
        word = 'lacks';                             % it leads to the first missing field
    end
    s = [s '<span class="way" role="button" tabindex="0" data-click="' w{1} ':' r.id '">' ...
        e(T.(['engdata_way_' word])) '</span>']; %#ok<AGROW>
end
s = [s '</div></div>'];
end

function d = decisionOf(r)
if strcmp(r.group, 'without')
    d = 'without';
else
    d = 'estimated';
end
end

function s = labelOf(id, lang)
defs = gbd.params.definitions();
s = defs(strcmp({defs.id}, id)).(['label_' lang]);
end

function s = css()
s = ['.box{border:1px solid #d5dce5;border-radius:6px;padding:8px 12px 10px;background:#fff}' ...
    'h2{font-size:13.5px;margin:0 0 4px}h3{font-size:13px;margin:12px 0 2px}p{margin:2px 0}' ...
    'h3.blocks{color:#b42318}h3.open{color:#9a6700}h3.estimated{color:#1b5ca8}' ...
    '.row{border-left:3px solid #d5dce5;padding:2px 0 4px 9px;margin:7px 0}' ...
    '.key{font-weight:600}.done{color:#16794a}' ...
    '.ways{display:flex;flex-wrap:wrap;gap:6px;margin-top:5px}' ...
    '.way{border:1px solid #1b5ca8;color:#1b5ca8;border-radius:5px;padding:2px 9px;cursor:pointer;font-weight:600}' ...
    '.way:hover,.way:focus-visible{background:#1b5ca8;color:#fff;outline:none}' ...
    'summary{color:#1b5ca8;cursor:pointer}a{color:#1b5ca8;cursor:pointer}' ...
    'table{border-collapse:collapse;width:100%}td{border-top:1px solid #e6ebf1;padding:3px 8px 3px 0;vertical-align:top}'];
end
