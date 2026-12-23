function verifyTraceTexts(tc, E)
%VERIFYTRACETEXTS The rules every text of the calculation trace keeps, entry by entry.
%   verifyTraceTexts(tc, E) verifies with the test case tc, for each trace entry of E
%   (gbd.trace.Recorder entries: a gbd.run trace or a part of it):
%     - its formula is drawn by MATLAB's own LaTeX interpreter without a warning and,
%       with the $ delimiters, stays below the interpreter's limit of 1200 characters;
%     - every part of its reference (between '; '), in both languages, names a document
%       a reader can find: the public files of the earlier project
%       turboprop-from-turboshaft (its final report with section and page, its code
%       paths, its requirements v1 and assumptions v1), a standard (ISO, DIN, ICAO), a book
%       (Lynwander, Gudmundsson, Shigley, Dudley), NASA RP-1152, NASA NDARC (W. Johnson,
%       NDARC Theoretical Basis and Architecture), an SAE paper number,
%       ASME 84-GT-257, the bearing catalogues the app names (Schaeffler medias, JTEKT Bearing
%       knowledge), a type certificate data sheet (EASA or FAA TCDS), a certification
%       specification of EASA with its amendment (EASA CS-23, Amendment 4), a US patent
%       number, a rule or list of the app itself ("Bu uygulamanın ...", "... of this app")
%       or the app's own code (gbd.params.definitions, gbd.arch.catalog); never
%       the unpublished Phase 1 report or a dated decision. A requirement or assumption
%       id that the entry uses (sources, notes, reference) is named in its reference with
%       that document. A cited SAE paper number is followed by its place in the paper, a
%       table, figure, chapter, equation or PDF page in the words of the language
%       ("SAE 710433, Tablo 2, PDF s. 5", "SAE 710433, Table 2, PDF p. 5");
%     - its title, notes and reference, in both languages, name no function of the
%       code (toLegacyInputs) and no parameter id (rawIds: every id of
%       gbd.params.definitions, such as thrust_N, offset_min_mm or gear_steel): an
%       input reads by its label, a quantity by its symbol (v_max). Two deliberate
%       exceptions: a reference that cites the app's own rule names the row it cites
%       after the function ("gbd.params.definitions, T_design_Nm"), as a code path is
%       cited; and the source column of the input rows ("parametre: offset_min_mm") is not
%       checked, as it names the parameter an input row reads by its id;
%     - its notes are text in both languages or in neither, and the Turkish note and
%       reference write decimals with a comma (2,5 m), the English ones with a point
%       (2.5 m); the number of a figure, table, equation, chapter or section of a book
%       (Şekil 9.33) or of a certification rule (CS 23.371) is no decimal, nor is a US
%       patent number (US 4,312,244);
%     - the quantity names, check names and units of its tables read the same in both
%       languages: symbols and unit symbols, no Turkish word;
%     - its English page as the app shows it (gbd.report.entryHtml(e, k, 'en', [],
%       'lang'), the tags removed with textOf) holds no Turkish letter: every Turkish
%       source note has its English row (srcnote_* of data/strings.csv), and the guide
%       of the step, which the page shows, is English throughout;
%     - its guide (gbd.trace.guide), in both languages, names no raw id: every word with
%       an underscore is a trace symbol of one or two letters and one underscore (F_t1,
%       σ_H,sp), never a parameter id, file or field name (gear_steel, planet_stage.m,
%       SH_min), and the HTML of the guide shows no underscore; its numbers are in the
%       format of its language, as those of the notes, with no thousands group after a
%       lone 0 (0,850 in English is a decimal comma), and its English holds no common
%       Turkish word written in ASCII letters (ve, ile, kademe, sementasyon, pay, ...).
%
%   Shared helper of the tests (not a test itself).

E = reshape(E, 1, []);
verifyFormulasRender(tc, E);
verifyReferences(tc, E);
for k = 1:numel(E)
    e = E(k);
    % the notes in both languages, the numbers in the format of their language
    tc.verifyTrue(ischar(e.note_tr) && ischar(e.note_en), e.id);
    tc.verifyEqual(isempty(e.note_tr), isempty(e.note_en), e.id);
    % no function of the code and no parameter id in the title, the notes and the
    % reference (the exceptions are those of the help: a row of gbd.params.definitions
    % that a reference cites, and the source column, which is not checked here)
    for lang = {'tr', 'en'}
        for f = {'title', 'note', 'reference'}
            t = regexprep(e.([f{1} '_' lang{1}]), 'gbd\.params\.definitions, \w+', '');
            tc.verifyEmpty(rawIds(t, lang{1}), [e.id ' ' f{1} '_' lang{1} ': ' t]);
        end
    end
    numbering = '(Şekil|Tablo|denklem|bölüm|Figure|Table|equation|chapter|Section|CS|AMC) \d+(\.\d+)+';
    patent = 'US \d,\d{3},\d{3}';           % a US patent number groups its digits in both languages
    for t = {e.note_tr, e.reference_tr}
        tc.verifyEmpty(regexp(regexprep(t{1}, numbering, ''), '\d\.\d', 'match'), [e.id ': ' t{1}]);
    end
    for t = {e.note_en, e.reference_en}
        tc.verifyEmpty(regexp(regexprep(t{1}, patent, ''), '\d,\d', 'match'), [e.id ': ' t{1}]);
    end
    % names and units in no language
    cells = [e.inputs.name; e.outputs.name; reshape({e.checks.quantity}, [], 1); ...
        e.inputs.unit; e.outputs.unit];
    bad = cells(~cellfun(@isempty, regexp(cells, ...
        '[ığşçöüİĞŞÇÖÜ]|dizisi|jant|spektrum|modül|evet', 'once')));
    tc.verifyEmpty(bad, e.id);
    % the English page holds no Turkish letter
    txt = textOf(gbd.report.entryHtml(e, k, 'en', [], 'lang'));
    tc.verifyEmpty(regexp(txt, '[ığşçöüİĞŞÇÖÜ]', 'match', 'once'), e.id);
    verifyGuideTexts(tc, e, k);
end
end

function verifyGuideTexts(tc, e, k)
% The guide names no raw id, shows no underscore and writes the numbers of its language.
defs = gbd.params.definitions();
ids = setdiff({defs.id}, {'i_min'});        % i_min is the symbol of its own parameter
numbering = '(Şekil|Tablo|denklem|bölüm|Figure|Table|equation|chapter|Section) \d+(\.\d+)+';
for lang = {'tr', 'en'}
    g = e.(['guide_' lang{1}]);
    txt = strjoin(cellfun(@(p) strjoin(g.(p), newline), fieldnames(g)', 'UniformOutput', false), newline);
    words = regexprep(regexp(txt, '[A-Za-zα-ωΑ-Ω0-9_.]*_[A-Za-zα-ωΑ-Ω0-9_.,=]*', 'match'), '[.,]+$', '');
    bad = words(cellfun(@(w) numel(strfind(w, '_')) > 1 || any(w == '.') || ...
        numel(regexprep(w(1:find(w == '_', 1) - 1), '^Δ', '')) > 2 || any(strcmp(w, ids)), words));
    tc.verifyEmpty(bad, [e.id ' ' lang{1} ': raw ids in the guide']);
    html = gbd.report.entryHtml(e, k, lang{1}, [], 'lang');
    part = regexp(html, '<div class="guide">.*?</div>', 'match', 'once');
    tc.verifyFalse(contains(textOf(part), '_'), [e.id ' ' lang{1} ': an underscore on the page']);
    plain = regexprep(regexprep(txt, numbering, ''), gbd.trace.symbolPattern(), ' ');   % no subscript digits
    if strcmp(lang{1}, 'tr')
        tc.verifyEmpty(regexp(plain, '\d\.(\d{1,2}|\d{4,})(?!\d)', 'match'), [e.id ' tr: a decimal point']);
        % a thousands group never follows a lone 0 (0.850 is no number)
        tc.verifyEmpty(regexp(plain, '(?<![\d.,])0\.\d{3}(?!\d)', 'match'), [e.id ' tr: a decimal point']);
    else
        tc.verifyEmpty(regexp(plain, '\d,(\d{1,2}|\d{4,})(?!\d)', 'match'), [e.id ' en: a decimal comma']);
        tc.verifyEmpty(regexp(plain, '(?<![\d.,])0,\d{3}(?!\d)', 'match'), [e.id ' en: a decimal comma']);
        % no Turkish word the letter check misses, as it is written in ASCII letters
        words = regexp(txt, ['\<(ve|ile|bir|icin|olarak|degil|kademe\w*|sementasyon\w*|sinif\w*|pay|eksik|' ...
            'dis|disli\w*|mil|milin|rulman\w*|kutle\w*)\>'], 'match');
        tc.verifyEmpty(words, [e.id ' en: Turkish words in the guide: ' strjoin(words, ', ')]);
    end
end
end

function verifyFormulasRender(tc, E)
% Every formula drawn with the LaTeX interpreter: no warning, a drawn width, and within
% the interpreter's limit.
fig = figure('Visible', 'off');
closer = onCleanup(@() close(fig));
ax = axes(fig);
for e = E
    tc.verifyLessThan(numel(e.formula_tex) + 2, 1200, e.id);   % the interpreter's limit
    lastwarn('');
    h = text(ax, 0, 0.5, ['$' e.formula_tex '$'], 'Interpreter', 'latex');
    drawnow;
    id = drawingWarning();
    tc.verifyEmpty(id, e.id);
    tc.verifyGreaterThan(h.Extent(3), 0, e.id);
    delete(h);
end
end

function verifyReferences(tc, E)
% Every part of every reference names a document a reader can find; the requirement and
% assumption ids an entry uses are named in its reference with their document.
docs = ['turboprop-from-turboshaft |ISO \d|DIN \d|ICAO|gbd\.params\.definitions|gbd\.arch\.catalog|' ...
    '[Bb]u uygulamanın|of this app|' ...
    'Lynwander, Gear Drive Systems|Gudmundsson, General Aviation Aircraft Design|' ...
    'Shigley''s Mechanical Engineering Design|' ...
    'Dudley''s Handbook of Practical Gear Design and Manufacture|NASA RP-1152|SAE \d{6}|' ...
    'Schaeffler medias|JTEKT, Bearing knowledge|ASME 84-GT-257|(EASA|FAA) TCDS|EASA CS-23, Amendment \d|US \d,\d{3},\d{3}|W\. Johnson, NDARC'];
months = ['(Ocak|Şubat|Mart|Nisan|Mayıs|Haziran|Temmuz|Ağustos|Eylül|Ekim|Kasım|' ...
    'Aralık|January|February|March|April|May|June|July|August|September|October|' ...
    'November|December) \d{4}'];
requirements = struct('tr', 'turboprop-from-turboshaft gereksinimler v1, ', ...
    'en', 'turboprop-from-turboshaft requirements v1, ');
assumptions = struct('tr', 'turboprop-from-turboshaft varsayımlar v1, ', ...
    'en', 'turboprop-from-turboshaft assumptions v1, ');
% an SAE paper number without its place right after it: "SAE 710433 (" fails,
% "SAE 710433, Tablo 2" passes
bareSae = struct('tr', 'SAE \d{6}(?!, ((Tablo|Şekil|bölüm|denklem) \d|PDF s\. \d))', ...
    'en', 'SAE \d{6}(?!, ((Table|Figure|chapter|equation) \d|PDF p\. \d))');
for e = E
    used = strjoin([{e.note_tr, e.note_en, e.reference_tr, e.reference_en}, ...
        reshape(e.inputs.source, 1, [])], ' ');
    ids = reshape(unique(regexp(used, '\<(SYS|LD|STR|DYN)-\d{2}\>', 'match')), 1, []);
    assumed = reshape(unique(regexp(used, '\<A-\d{2}\>', 'match')), 1, []);
    for lang = {'tr', 'en'}
        ref = e.(['reference_' lang{1}]);
        what = [e.id ' ' lang{1}];
        for part = strsplit(ref, '; ')
            tc.verifyNotEmpty(regexp(part{1}, docs, 'once'), [what ': ' part{1}]);
        end
        tc.verifyEmpty(regexp(ref, ['Faz 1 rapor|Phase 1 report|Proje sahibi|' months], 'once'), what);
        tc.verifyEmpty(regexp(ref, bareSae.(lang{1}), 'match'), [what ': an SAE paper without its place']);
        if ~isempty(ids)
            tc.verifySubstring(ref, requirements.(lang{1}), what);
        end
        if ~isempty(assumed)
            tc.verifySubstring(ref, assumptions.(lang{1}), what);
        end
        for id = [ids, assumed]
            tc.verifySubstring(ref, id{1}, what);
        end
    end
end
end
