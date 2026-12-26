classdef PictureChoice < handle
%PICTURECHOICE The options of a choice as drawings with short explanations, under its field.
%   C = gbd.tools.PictureChoice(parent, id, onPick) puts the part of choice id (an input of a
%   calculator or of the design with a list of options) in parent, a grid layout; C.Component
%   is what the page places, in the row under the list of the field. Closed, it shows the
%   drawing of the chosen option and what that option is, in one sentence. A press on the
%   drawing or on "Resimlerle seç" opens the options in the same place: a card for each, with
%   its drawing, its name and when to take it. A press on a card chooses it, closes the cards
%   and calls onPick(value). The list of the field stays beside it, for who knows the name.
%   A long list (more than MANY options) has small cards and one place for the words. A choice
%   whose options have no drawings has no cards: it shows the words of the chosen option, beside
%   the drawing of the choice as a whole when there is one.
%
%   Everything comes from gbd.ui.choiceCards, that is from data/choices: a new option needs a
%   row in choices.csv and its drawing. The look and the keys (Enter, arrows, Escape) are
%   those of cards.css and cards.js there.
%
%   C = gbd.tools.PictureChoice(parent, id, onPick, true)   the cards are always open, for the
%                            choice a panel is about (the goal of the design)
%   tf = gbd.tools.PictureChoice.has(id)   whether there is anything to show for the choice
%   show(C, value, lang)     the chosen option ('' for none) and the language
%   rule(C, values, texts)   the options the other inputs rule out and why, a sentence each, in
%                            red on their cards and, for the chosen one, under the field
%   lock(C, tf)              locked: it shows the chosen option and takes no press
%   open(C, tf)              the cards opened or closed, as by a press
%   pick(C, value)           value chosen, as by a press on its card

    properties (Constant)
        MANY = 8            % more options than these: small cards
    end

    properties (SetAccess = private)
        Id                  % the choice
        Component           % its HTML component, for the page to place
        Value = ''          % the option shown as chosen
        IsOpen = false      % the cards are open
        IsLocked = false
        Stays = false       % the cards are always open
        RuledOut = {{}, {}} % the options the other inputs rule out, and why
    end

    properties (Access = private)
        Part                % gbd.tools.HtmlPart
        OnPick
        Lang = ''
        Count = 0           % the messages sent: each reaches the page, one with the same values too
    end

    methods (Static)
        function tf = has(id)
            C = gbd.ui.choiceCards(id);
            tf = ~isempty(C.options) || ~isempty(C.drawing);
        end
    end

    methods
        function C = PictureChoice(parent, id, onPick, stays)
            if nargin > 3
                [C.Stays, C.IsOpen] = deal(stays);
            end
            C.Id = id;
            C.OnPick = onPick;
            C.Part = gbd.tools.HtmlPart(parent, @(name) pressed(C, name));
            C.Component = C.Part.Component;
            C.Component.Tag = ['pictures.' id];
        end

        function show(C, value, lang)
            value = char(value);
            if strcmp(value, C.Value) && strcmp(lang, C.Lang)
                return
            end
            C.Value = value;
            tell(C);                            % before the page, which reads it when it loads
            if ~strcmp(lang, C.Lang)
                C.Lang = lang;
                D = gbd.ui.choiceCards(C.Id);
                show(C.Part, body(D, lang, C.MANY, C.Stays), D.css, @(width) closedHeight(D, width), D.js);
            end
        end

        function rule(C, values, texts)
            R = {reshape(values, 1, []), reshape(texts, 1, [])};
            if ~isequal(R, C.RuledOut)
                C.RuledOut = R;
                tell(C);
            end
        end

        function lock(C, tf)
            if tf ~= C.IsLocked
                C.IsLocked = tf;
                C.IsOpen = C.Stays || C.IsOpen && ~tf;
                tell(C);
            end
        end

        function open(C, tf)
            C.IsOpen = C.Stays || tf && ~C.IsLocked;
            tell(C);
        end

        function pick(C, value)
            pressed(C, ['=' char(value)]);
        end
    end

    methods (Access = private)
        function pressed(C, name)
            % A press on the page: '+' the cards opened, '-' closed, '=<value>' an option.
            switch name(1)
                case '+'
                    C.IsOpen = true;
                case '-'
                    C.IsOpen = C.Stays;
                case '='
                    if C.IsLocked
                        return
                    end
                    C.IsOpen = C.Stays;
                    C.Value = name(2:end);
                    C.OnPick(C.Value);
                    tell(C);                    % what the input took, shown again
            end
        end

        function tell(C)
            C.Count = C.Count + 1;
            C.Component.Data = struct('value', C.Value, 'open', C.IsOpen, 'on', ~C.IsLocked, ...
                'unfit', C.RuledOut(1), 'why', C.RuledOut(2), 'n', C.Count);
        end
    end
end

function s = body(D, lang, many, stays)
% The HTML of the part: the chosen option (filled in by the script) and the cards.
esc = @gbd.ui.esc;
str = @(key) esc(gbd.ui.str(key, lang));
class = '';
face = '<img alt="">';                          % the script puts that of the chosen option here
what = '';
note = '';
if ~isempty(D.drawing)
    face = ['<img alt="" src="' gbd.ui.choiceCards(D.id, D.drawing) '">'];
end
if isempty(D.options)                           % one drawing and one text for the choice
    class = 'whole';
    what = esc(D.(['note_' lang]));
elseif all(cellfun(@isempty, {D.options.drawing}))
    class = 'plain';
    if ~isempty(D.drawing)                      % one drawing, the words those of the option
        class = 'plain drawn';
        note = esc(D.(['note_' lang]));
    end
elseif numel(D.options) > many
    class = 'many';
end
if stays
    class = strtrim([class ' stay']);
end
cards = cell(1, numel(D.options));
for k = 1:numel(D.options)
    o = D.options(k);
    img = '';
    if ~isempty(o.drawing)
        img = ['<img alt="" src="' gbd.ui.choiceCards(D.id, o.drawing) '">'];
    end
    name = esc(gbd.ui.choiceName(D.id, o.value, lang));
    why = esc(o.(['explain_' lang]));
    cards{k} = sprintf(['<div class="card" role="radio" data-value="%s" data-name="%s" data-why="%s">%s' ...
        '<div class="name">%s</div><div class="why">%s</div><div class="no"></div>' ...
        '<div class="tick" aria-hidden="true">✓</div></div>'], ...
        esc(o.value), name, why, img, name, why);
end
s = [sprintf(['<div id="pc" class="%s" data-none="%s" data-note="%s"><div class="now"><div class="face">%s</div>' ...
    '<div class="words"><div class="what">%s</div><div class="no"></div>' ...
    '<span class="turn" role="button" tabindex="0">%s ▾</span></div></div>'], ...
    class, str('pick_none'), note, face, what, str('pick_open')), ...
    sprintf(['<div class="panel"><div class="top"><p>%s %s</p><span class="shut" role="button" tabindex="0">' ...
    '%s</span></div>'], str('pick_hint'), esc(D.(['note_' lang])), str('pick_close')), ...
    '<div class="grid" role="radiogroup">', cards{:}, '</div><p class="said"><b></b><span></span></p>' ...
    '<p class="said no"></p></div></div>'];
end

function h = closedHeight(D, width)
% About how tall the part is while its cards are closed, at about 6.4 pixels a letter.
picture = any(~cellfun(@isempty, [{D.drawing}, {D.options.drawing}]));
letters = numel(D.note_tr);
if ~isempty(D.options) && all(cellfun(@isempty, {D.options.drawing}))
    letters = letters * ~isempty(D.drawing) + max(cellfun(@numel, {D.options.explain_tr}));
elseif ~isempty(D.options)                  % the first sentence of an option
    letters = max(cellfun(@(s) numel(extractBefore([s '. '], '. ')), {D.options.explain_tr}));
end
h = 18 * ceil(6.4 * letters / max(width - 100 * picture, 120)) + 9;
if picture
    h = max(h + 18, 66);
end
end
