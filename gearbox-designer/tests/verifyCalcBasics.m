function verifyCalcBasics(tc, S, compute, bad, unsure)
%VERIFYCALCBASICS The common test of a calculator: its page, defaults, bad inputs,
%   languages, drawings and design sets.
%   verifyCalcBasics(tc, S, compute, bad) verifies with the test case tc, for the page
%   definition S (spec()) and the handle compute of a calculator:
%     1. gbd.calc.validateSpec(S) raises no error;
%     2. with the defaults (gbd.calc.defaults) compute gives an output that passes
%        gbd.calc.validateOut(out, S), with the headline and every check 'pass'. When the
%        example of the page is a real design that a check leaves uncertain, unsure names
%        these checks: they and the headline are 'finding', their reason says so;
%     3. for each element of bad, a struct array with the fields field and value (an
%        invalid value of a required input) and, optional, set (empty or a struct whose
%        fields are written over the defaults first, so that the input is tried in its
%        own mode): compute does not throw, its output passes validateOut, at least one
%        warning is on that field, each with its action in both languages, at least one
%        check is not evaluated and says why, and the headline is not 'pass';
%     4. the two summaries differ; no English text of S or of the output (labels,
%        sections, sources, panels, coverage, row labels and methods, check labels and
%        reasons, warning messages and actions) holds a letter only Turkish has
%        (çğışÇĞİŞ); every Turkish text is filled wherever its English text is (the
%        labels in both languages: gbd.calc.validateSpec and validateOut);
%     5. each drawing of out.figures, drawn into the axes of a hidden figure in each
%        language, returns a filled title that differs between the languages and leaves
%        at least one graphics object in the axes;
%     6. S.fromDesign is [] or a handle; a handle gives an empty set for an empty result
%        and for a run without a design.
%
%   Shared helper of the tests (not a test itself).

% 1. the page
gbd.calc.validateSpec(S);

% 2. the defaults pass
out = compute(gbd.calc.defaults(S));
gbd.calc.validateOut(out, S);
if nargin < 5
    unsure = {};
end
state = 'pass';
if ~isempty(unsure)
    state = 'finding';
end
tc.verifyEqual(out.headline.state, state, 'With the defaults the headline passes.');
states = {out.checks.state};
open = ismember({out.checks.id}, unsure);
tc.verifyTrue(all(strcmp(states(~open), 'pass')) && all(strcmp(states(open), 'finding')), ...
    ['With the defaults every check passes: ' strjoin(strcat({out.checks.id}, '=', states), ', ')]);
for c = reshape(out.checks(open), 1, [])
    tc.verifyTrue(contains(c.reason_tr, 'kesin değil') && contains(c.reason_en, 'not certain'), [c.id ' says it is not certain']);
end

% 3. each bad input
for k = 1:numel(bad)
    in = gbd.calc.defaults(S);
    if isfield(bad, 'set') && isstruct(bad(k).set)
        for f = reshape(fieldnames(bad(k).set), 1, [])
            in.(f{1}) = bad(k).set.(f{1});
        end
    end
    in.(bad(k).field) = bad(k).value;
    what = sprintf('bad input %s', bad(k).field);
    try
        o = compute(in);
    catch err
        tc.verifyFail(sprintf('%s: compute threw %s (%s)', what, err.identifier, err.message));
        continue
    end
    gbd.calc.validateOut(o, S);
    W = warningsOn(o, bad(k).field);
    tc.verifyNotEmpty(W, [what ': a warning on the field']);
    for w = reshape(W, 1, [])
        tc.verifyTrue(isFilled(w.action_tr) && isFilled(w.action_en), [what ': an action in both languages']);
    end
    unevaluated = o.checks(strcmp({o.checks.state}, 'not_evaluated'));
    tc.verifyNotEmpty(unevaluated, [what ': a check that is not evaluated']);
    for c = reshape(unevaluated, 1, [])
        tc.verifyTrue(isFilled(c.reason_tr) && isFilled(c.reason_en), [what ': ' c.id ' says why']);
    end
    tc.verifyNotEqual(o.headline.state, 'pass', [what ': the headline does not pass']);
end

% 4. the languages
tc.verifyNotEqual(out.summary_tr, out.summary_en, 'The summaries of the two languages differ.');
pairs = [textPairs(S.inputs, {'label', 'section', 'source'}); ...
    panelPairs(S.panels); textPairs(S.coverage, {'item', 'reason'}); ...
    textPairs(out.headline, {'label'}); {out.summary_tr, out.summary_en, 'summary'}; ...
    textPairs(out.rows, {'label', 'method'}); textPairs(out.checks, {'label', 'reason'}); ...
    textPairs(out.warnings, {'msg', 'action'})];
for p = 1:size(pairs, 1)
    tr = pairs{p, 1};
    en = pairs{p, 2};
    tc.verifyEmpty(regexp(en, '[çğışÇĞİŞ]', 'once'), ['A Turkish letter in the English text of ' ...
        pairs{p, 3} ': ' en]);
    if isFilled(en)
        tc.verifyTrue(isFilled(tr), ['The Turkish text of ' pairs{p, 3} ' is filled.']);
    end
end

% 5. the drawings
f = figure('Visible', 'off');
tc.addTeardown(@() close(f));
for k = 1:numel(out.figures)
    titles = cell(1, 2);
    langs = {'tr', 'en'};
    for j = 1:2
        clf(f);
        ax = axes(f); %#ok<LAXES> a fresh axes for each language
        titles{j} = out.figures{k}(ax, langs{j});
        tc.verifyTrue(isFilled(titles{j}), sprintf('Drawing %d returns its title (%s).', k, langs{j}));
        tc.verifyGreaterThan(numel(findobj(ax)), 1, ...
            sprintf('Drawing %d draws into its axes (%s).', k, langs{j}));
    end
    tc.verifyNotEqual(titles{1}, titles{2}, sprintf('Drawing %d has a title in each language.', k));
end

% 6. the design sets
fd = S.fromDesign;
tc.verifyTrue(isempty(fd) || isa(fd, 'function_handle'), 'fromDesign is [] or a handle.');
if isa(fd, 'function_handle')
    tc.verifyEmpty(fd([]), 'No set from an empty result.');
    tc.verifyEmpty(fd(struct('ok', false)), 'No set from a run without a design.');
end
end

function P = textPairs(list, names)
% The Turkish and English texts of the fields <name>_tr and <name>_en of a struct
% array, with a name for the messages: a cell of rows {tr, en, what}.
P = cell(0, 3);
for k = 1:numel(list)
    for n = names
        P(end + 1, :) = {asText(list(k).([n{1} '_tr'])), asText(list(k).([n{1} '_en'])), ...
            sprintf('%s %d', n{1}, k)}; %#ok<AGROW>
    end
end
end

function P = panelPairs(panels)
% The lines of the four panels, Turkish and English side by side.
P = cell(0, 3);
for n = {'howto', 'sources', 'formulas', 'scope'}
    tr = panels.([n{1} '_tr']);
    en = panels.([n{1} '_en']);
    for k = 1:max(numel(tr), numel(en))
        P(end + 1, :) = {lineOf(tr, k), lineOf(en, k), sprintf('panel %s %d', n{1}, k)}; %#ok<AGROW>
    end
end
end

function s = lineOf(lines, k)
% Line k of a cellstr, '' past its end.
s = '';
if k <= numel(lines)
    s = asText(lines{k});
end
end

function s = asText(x)
% A text as char ('' for none).
if isstring(x)
    x = char(x);
end
if ~ischar(x)
    x = '';
end
s = x;
end

function tf = isFilled(s)
tf = ischar(s) && ~isempty(strtrim(s));
end
