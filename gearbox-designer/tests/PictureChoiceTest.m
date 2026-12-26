classdef PictureChoiceTest < matlab.unittest.TestCase
%PICTURECHOICETEST The choices of the app seen as drawings (gbd.tools.PictureChoice, data/choices):
%   every option of every list of the calculators and of the design has an explanation and a
%   drawing, or the table says why it has none; every drawing is there, is used and speaks the
%   common language of lines and colours; the tolerance zones are those of ISO 286; a press on a
%   card chooses on the page, in both languages, and a locked step takes none.

    methods (Test)
        function testEveryOptionIsExplainedAndDrawn(tc)
            for c = allChoices()
                D = gbd.ui.choiceCards(c.id);
                known = {D.options.value};
                asWhole = ~isempty(D.drawing) && isempty(D.options);     % explained as a whole (the letters of a datum)
                for v = reshape(c.values, 1, [])
                    if asWhole
                        break
                    end
                    k = strcmp(known, v{1});
                    tc.verifyEqual(nnz(k), 1, sprintf(['%s, option %s: one row in data/choices/choices.csv, with its ' ...
                        'drawing and what it is'], c.id, v{1}));
                    if ~any(k)
                        continue
                    end
                    o = D.options(k);
                    tc.verifyNotEmpty(o.explain_tr, [c.id ' ' v{1}]);
                    tc.verifyNotEmpty(o.explain_en, [c.id ' ' v{1}]);
                    if isempty(o.drawing)
                        tc.verifyNotEmpty(D.no_drawing, sprintf(['%s, option %s has no drawing: say why in the ' ...
                            'column no_drawing of the row without a value'], c.id, v{1}));
                    end
                end
                if asWhole
                    tc.verifyNotEmpty(D.note_tr, c.id);
                    tc.verifyNotEmpty(D.note_en, c.id);
                end
            end
        end

        function testEveryDrawingIsThereAndInOneStyle(tc)
            folder = fullfile(repoRoot(), 'data', 'choices');
            R = gbd.ui.choiceCards();
            used = unique({R.drawing});
            used = used(~cellfun(@isempty, used));
            made = used(contains(used, '/'));                             % drawn from the material library
            used = setdiff(used, made);
            files = dir(fullfile(folder, '*.svg'));
            tc.verifyEqual(sort(erase({files.name}, '.svg')), sort(used));      % none missing, none left over
            look = containers.Map();                                            % class -> its rule in the first drawing
            for f = [{files.name}, made]
                if contains(f{1}, '/')
                    at = split(f{1}, '/');
                    svg = gbd.mat.drawing(erase(at{1}, 'mat_'), at{2});
                    tc.verifyWarningFree(@() xmlread(org.xml.sax.InputSource(java.io.StringReader(svg))), f{1});
                else
                    svg = fileread(fullfile(folder, f{1}), 'Encoding', 'UTF-8');
                    tc.verifyWarningFree(@() xmlread(fullfile(folder, f{1})), f{1});
                end
                tc.verifySubstring(svg, 'viewBox="0 0 160 100"', f{1});
                rules = regexp(svg, '\.(\w+)\{([^}]*)\}', 'tokens');
                for r = rules
                    if ~isKey(look, r{1}{1})
                        look(r{1}{1}) = r{1}{2};
                    end
                    tc.verifyEqual(r{1}{2}, look(r{1}{1}), sprintf('%s: the class %s looks different', f{1}, r{1}{1}));
                end
                classes = regexp(svg, 'class="(\w+)"', 'tokens');
                classes = unique([classes{:}]);
                tc.verifyTrue(all(ismember(classes, cellfun(@(r) r{1}, rules, 'UniformOutput', false))), f{1});
                % no words, only marks that read the same in every language
                words = regexp(svg, '<text[^>]*>([^<]*)</text>', 'tokens');
                words = [{}, words{:}];                                             % {} for a drawing without text
                tc.verifyTrue(all(ismember(words, {'8.8', '10.9', '12.9', 'A', '?'})), strjoin([f, words], ' '));
            end
        end

        function testToleranceZonesAreThoseOfIso286(tc)
            % the blue field of a class at 50 mm, against its partner in grey
            for side = {'hole_class', 'h6', [-45 53]; 'shaft_class', 'H7', [-53 116]}'
                C = gbd.ui.choiceCards();
                files = unique({C(startsWith({C.drawing}, side{1})).drawing});
                tc.assertNotEmpty(files);
                k = 88 / diff(side{3});                                          % the scale of the drawings
                for f = files
                    svg = fileread(fullfile(repoRoot(), 'data', 'choices', [f{1} '.svg']));
                    for part = {'key', extractAfter(f{1}, [side{1} '_']); 'grey', side{2}}'
                        n = regexp(svg, ['class="' part{1} '" x="[\d.]+" y="([\d.]+)" width="[\d.]+" height="([\d.]+)"'], 'tokens', 'once');
                        y = str2double(n);
                        [upper, lower] = gbd.std.iso286.limits(50, part{2});
                        tc.verifyEqual(side{3}(2) - (y(1) - 6) / k, upper, 'AbsTol', 0.02, [f{1} ' ' part{2}]);
                        tc.verifyEqual(y(2) / k, upper - lower, 'AbsTol', 0.02, [f{1} ' ' part{2}]);
                    end
                end
            end
        end

        function testTheWordsGiveTheFitsOfIso286(tc)
            % the clearance or interference with the partner that the explanation of a class names
            R = gbd.ui.choiceCards();
            for r = R(ismember({R.choice}, {'hole_class', 'shaft_class', 'fit_shaft'}) & ~cellfun(@isempty, {R.value}))
                hole = r.value;
                shaft = 'h6';
                if ~strcmp(r.choice, 'hole_class')
                    [hole, shaft] = deal('H7', r.value);
                end
                [ES, EI] = gbd.std.iso286.limits(50, hole);
                [es, ei] = gbd.std.iso286.limits(50, shaft);
                play = [EI - es, ES - ei];
                for lang = {'tr', 'en'}
                    s = r.(['explain_' lang{1}]);
                    last = regexp(s, '50 mm.*$', 'match', 'once');
                    last = strrep(regexprep(last, '^50 mm|[hH][67]', ''), ',', '.');
                    n = str2double(regexp(last, '\d+(\.\d+)?', 'match'));
                    if play(1) >= 0 || play(2) <= 0
                        want = sort(abs(play));
                    else
                        want = [play(2), -play(1)];                              % clearance, then interference
                    end
                    tc.verifyEqual(n, want, 'AbsTol', 1e-9, [r.value ': ' s]);
                end
            end
        end

        function testAPressOnACardChooses(tc)
            ctx = StubContext();
            P = openPage(tc, ctx, 'calc.bearing');
            C = P.Pictures.brg_type;
            tc.verifyEqual(C.Value, 'deep_groove');
            tc.verifyFalse(C.IsOpen);
            for lang = {'tr', 'en'}
                ctx.Lang = lang{1};
                relabel(P);
                html = C.Component.HTMLSource;
                for o = gbd.ui.choiceCards('brg_type').options
                    tc.verifySubstring(html, gbd.ui.esc(gbd.ui.choiceName('brg_type', o.value, lang{1})));
                    tc.verifySubstring(html, gbd.ui.esc(o.(['explain_' lang{1}])));
                    tc.verifySubstring(html, gbd.ui.choiceCards('brg_type', o.drawing));
                end
            end
            open(C, true);
            tc.verifyTrue(C.IsOpen);
            tc.verifyTrue(C.Component.Data.open);
            pick(C, 'cyl_roller');
            tc.verifyFalse(C.IsOpen);
            tc.verifyEqual(P.In.brg_type, 'cyl_roller');
            tc.verifyEqual(P.Fields.brg_type.Value, 'cyl_roller');
            tc.verifyEqual(C.Component.Data.value, 'cyl_roller');
            % the list and a project change the drawing too, and other inputs stay
            P.Fields.brg_type.ValueChangedFcn(P.Fields.brg_type, struct('Value', 'four_point'));
            tc.verifyEqual(C.Value, 'four_point');
            setInputs(P, struct('brg_type', 'angular_40', 'd_mm', 35));
            tc.verifyEqual(C.Component.Data.value, 'angular_40');
            pick(C, 'deep_groove');
            tc.verifyEqual(P.In.d_mm, 35);
            tc.verifyEmpty(ctx.Errors);
        end

        function testACardSaysWhereTheLoadRulesItOut(tc)
            % a cylindrical roller bearing under an axial load, in the duty or the short static one
            ctx = StubContext();
            P = openPage(tc, ctx, 'calc.bearing');
            C = P.Pictures.brg_type;
            T = P.In.load_spectrum;
            tc.assertGreaterThan(T.Fa_N, 0);
            for lang = {'tr', 'en'}
                ctx.Lang = lang{1};
                relabel(P);
                tc.verifyEqual(C.RuledOut, {{'cyl_roller'}, {gbd.ui.str('pick_unfit_none', lang{1})}});
                tc.verifyEqual(C.Component.Data.unfit, {'cyl_roller'});
            end
            T.Fa_N(:) = 0;
            setInput(P, 'load_spectrum', T);
            tc.verifyEqual(C.RuledOut{1}, {'cyl_roller'});                       % the short load is left
            setInput(P, 'Fa0_N', 0);
            tc.verifyEmpty(C.RuledOut{1});
            pick(C, 'cyl_roller');                                               % it can be chosen all the same
            setInput(P, 'Fa0_N', 300);
            tc.verifyEqual(P.In.brg_type, 'cyl_roller');
            tc.verifyEqual(C.RuledOut{1}, {'cyl_roller'});
            tc.verifyEmpty(ctx.Errors);
        end

        function testTheKindOfTheCardsFollowsTheList(tc)
            % few options large cards, many small ones, none without drawings
            P = openPage(tc, StubContext(), 'calc.fits');
            tc.verifySubstring(P.Pictures.hole_class.Component.HTMLSource, '<div id="pc" class="many"');
            tc.verifySubstring(P.Pictures.fits_mode.Component.HTMLSource, '<div id="pc" class=""');
            P = openPage(tc, StubContext(), 'calc.bearing');
            tc.verifySubstring(P.Pictures.brg_mode.Component.HTMLSource, '<div id="pc" class="plain"');
            P = openPage(tc, StubContext(), 'calc.gdt');
            tc.verifySubstring(P.Pictures.gdt_datum1.Component.HTMLSource, '<div id="pc" class="whole"');
        end

        function testTheDesignChoosesByDrawingsToo(tc)
            app = GearboxDesigner('Visible', 'off', 'HistoryFile', '', 'SettingsFile', '', 'RecoveryFolder', '');
            tc.addTeardown(@() delete(app));
            P = toolPage(app, 'design.engine');
            tc.verifyTrue(P.Pictures.planet_bearing.IsLocked);                   % step 3 of an empty form
            pick(P.Pictures.planet_bearing, 'plain');
            tc.verifyNotEqual(inputState(app).values.planet_bearing, 'plain');
            tc.verifyTrue(P.Pictures.objective.IsOpen);                          % the goal can be chosen first
            pick(P.Pictures.objective, 'efficiency');
            tc.verifyEqual(inputState(app).values.objective, 'efficiency');
            tc.verifyTrue(P.Pictures.objective.IsOpen);
            chooseInput(app, 'axis_layout', 'coaxial');
            C = P.Pictures.axis_layout;
            tc.verifyEqual(C.Value, 'coaxial');
            tc.verifyFalse(C.IsLocked);
            pick(C, 'offset');
            tc.verifyEqual(inputState(app).values.axis_layout, 'offset');
            tc.verifyEqual(P.Fields.axis_layout.Value, 'offset');
        end

        function testTheCardsAnswerMouseAndKeys(tc)
            % the page of the cards itself, in a window that is drawn: opened, walked through by
            % the arrows, chosen with Enter, closed with Escape
            fig = uifigure('Position', [80 80 520 640]);
            tc.addTeardown(@() delete(fig));
            g = uigridlayout(fig, [2 1], 'RowHeight', {66, 66});
            C = gbd.tools.PictureChoice(g, 'brg_type', @(~) []);
            show(C, 'deep_groove', 'tr');
            log = {};
            t = uihtml(g, 'HTMLEventReceivedFcn', @(~, e) note(e));
            t.Data = C.Component.Data;
            act = ['var q=function(s){return document.querySelector(s);},key=function(k){document.activeElement.dispatchEvent(' ...
                'new KeyboardEvent("keydown",{key:k,bubbles:true}));};' ...
                'setTimeout(function(){window.focus();q(".face").click();key("ArrowRight");key("ArrowRight");key("Escape");' ...
                'q(".turn").focus();key("Enter");key("ArrowRight");key("Enter");' ...
                'q(".turn").click();document.querySelectorAll(".card")[3].click();' ...
                'window.host_.sendEventToMATLAB("click","end "+q(".what").textContent);},600);'];
            t.HTMLSource = strrep(C.Component.HTMLSource, 'function setup(c){', ['function setup(c){window.host_=c;' act]);
            t0 = tic;
            while toc(t0) < 100 && ~(~isempty(log) && startsWith(log{end}, 'end'))
                pause(0.1);
            end
            tc.assumeNotEmpty(log, 'No screen draws the window.');
            first = extractBefore(gbd.ui.choiceCards('brg_type').options(4).explain_tr, '. ');
            tc.verifyEqual(log, {'+', '-', '+', '=cyl_roller', '+', '=four_point', ['end ' first '.']});

            function note(e)
                if strcmp(e.HTMLEventName, 'click')
                    log{end + 1} = char(e.HTMLEventData);
                end
            end
        end
    end
end

function L = allChoices()
% Every list of options of the calculators and of the design, id and values; the engine is
% chosen from the library.
L = struct('id', {}, 'values', {});
for e = gbd.tools.catalog('All')
    if isempty(e.calc) || isempty(which(func2str(e.calc)))
        continue
    end
    S = e.calc();
    for d = reshape(S.inputs(strcmp({S.inputs.type}, 'choice')), 1, [])
        L(end + 1) = struct('id', d.id, 'values', {d.choices}); %#ok<AGROW>
    end
end
D = gbd.params.definitions();
for d = D(strcmp({D.type}, 'choice') & ~strcmp({D.id}, 'engine_id'))
    L(end + 1) = struct('id', d.id, 'values', {d.choices}); %#ok<AGROW>
end
end

function P = openPage(tc, ctx, id)
% The page of calculator id in a hidden window.
C = gbd.tools.catalog('All');
fig = uifigure('Visible', 'off', 'Position', [60 60 1280 860]);
tc.addTeardown(@() delete(fig));
g = uigridlayout(fig, [1 1], 'Padding', [0 0 0 0]);
P = gbd.tools.CalcPage(uipanel(g, 'BorderType', 'none'), ctx, C(strcmp({C.id}, id)));
end

function root = repoRoot()
root = fileparts(fileparts(mfilename('fullpath')));
end
