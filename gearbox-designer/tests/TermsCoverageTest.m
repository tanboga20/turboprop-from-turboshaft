classdef TermsCoverageTest < matlab.unittest.TestCase
%TERMSCOVERAGETEST No text of the app holds an abbreviation or the number of a standard that the
%   glossary (data/terms.csv) does not explain, so a reader who meets one can always click it.
%   A new text with a new short form fails here until its row is written.

    methods (Test)
        function testEveryAbbreviationAndStandardIsExplained(tc)
            % the words in capitals and the numbers of standards in every text the app ships,
            % in both languages: each is found by the glossary, is a symbol its calculator
            % explains itself, or stands in tests/fixtures/terms_not_needed.csv with the reason
            % why a reader needs no explanation. The number of a document (NASA TM-83716, SAE
            % 710433) needs none: the name before it has one
            root = fileparts(fileparts(mfilename('fullpath')));
            files = [dir(fullfile(root, 'data', '**', '*.csv')); dir(fullfile(root, '+gbd', '**', '*.m'))];
            files = strrep(strrep(strcat({files.folder}, filesep, {files.name}), [root filesep], ''), '\', '/');
            files = files(~startsWith(files, '+gbd/+cad/+vbs') & ~strcmp(files, 'data/terms.csv'));
            seen = {containers.Map('KeyType', 'char', 'ValueType', 'char'), ...
                containers.Map('KeyType', 'char', 'ValueType', 'char')};       % word -> its files
            languages = {'tr', 'en'};
            for f = files
                [~, ~, t] = wordingFindings(f{1}, 'texts');
                in = cellfun(@isempty, regexp(t.ids, '_keywords$|_formula_\d+$|^script_|^prefix_', 'once'));
                for l = 1:2
                    for w = shortForms(strjoin(t.(languages{l})(in), newline))
                        if ~isKey(seen{l}, w{1})
                            seen{l}(w{1}) = f{1};
                        elseif numel(seen{l}(w{1})) < 120
                            seen{l}(w{1}) = [seen{l}(w{1}) ', ' f{1}];
                        end
                    end
                end
            end
            tc.assertGreaterThan(seen{1}.Count, 200);           % the texts are read
            allowed = cellstr(gbd.lib.readLibrary(fullfile(root, 'tests', 'fixtures', 'terms_not_needed.csv'), {}).word);
            allowed = [allowed; plainSymbols()];
            for l = 1:2
                for w = reshape(setdiff(keys(seen{l}), allowed), 1, [])
                    left = setdiff(shortForms(unexplained(w{1}, languages{l})), allowed);
                    left = shortForms(strrep(strjoin(left, ' '), '-', ' '));    % UH-60A by its UH
                    left = setdiff(left, allowed);
                    tc.verifyEmpty(left, sprintf('%s (%s) has no row in data/terms.csv: %s', w{1}, languages{l}, ...
                        seen{l}(w{1})));
                end
            end
        end
    end
end

function s = unexplained(s, lang)
% A word without the parts the glossary finds in it.
[~, at, s] = gbd.terms.find(s, lang, '*');
for k = 1:size(at, 1)
    s(at(k, 1):at(k, 2)) = ' ';
end
end

function words = shortForms(s)
% The standards and the words in capitals of a text, without the numbers of documents, tasks
% and parts, of which only the name is a word.
s = regexprep(s, ['https?://\S+|(?:NASA[/ ]?)?(?:RP|CR|TM|TP|TN|SP)[- ]\d[\d-]*|SAE \d+|US \d[\d,]+( B2)?|' ...
    'E\d+[A-Z]*(?![a-z])|CAT\. ?No\. ?\S+|P\d{3}(-\d/E)?|(?:LD|SYS|STR|DYN|FE|ACC|ICD|PR|X|A|TC)-?\d+[a-z]?|' ...
    '[\w./]+\.(?:m|csv|pdf|md|py|json|bat|png|vbs|txt|xlsx|html)\w*|\w*_\{?[\w,\\]*\}?|\\[A-Za-z]+'], ' ');
s = regexprep(s, 'TCDS (No\. ?)?[\w.-]*\d[\w.-]*', ' ');
letter = 'A-Za-zçğıöşüÇĞİÖŞÜα-ωΑ-Ω0-9_';
standard = ['(?<![' letter '])(?:ISO/TR|ISO/TS|ISO|DIN|VDI|AGMA|ASTM|ASME|CS|CFR|AMC) [A-Z]?\d[\d.]*(?:-\d{1,3}(?!\d))*'];
words = regexprep(regexp(s, standard, 'match'), '\.$', '');
s = regexprep(s, standard, ' ');
C = 'A-ZÇĞİÖŞÜ';
words = [words, regexp(s, ['(?<![' letter './\\])(?:[' C '][' C '0-9]*[' C '&][' C '0-9]*(?:-[' C '0-9]+)*|' ...
    '[A-Z]\d{1,2}h?)(?![' letter '])'], 'match')];
words = reshape(unique(words), 1, []);
end

function c = plainSymbols()
% The symbols the calculators explain themselves, run on as the texts write them (KHβ).
c = {};
for e = gbd.tools.catalog()
    if ~isempty(e.calc)
        S = e.calc();
        symbols = {S.inputs.symbol};
        if startsWith(e.id, 'calc.')
            out = e.compute(gbd.calc.defaults(S));
            symbols = [symbols, {out.rows.symbol}]; %#ok<AGROW>
        end
        for s = symbols
            c = [c; {gbd.ui.sym(s{1}, 'plain')}]; %#ok<AGROW>
        end
    end
end
c = [c; regexprep(c, '[,\d]+$', '')];
end
