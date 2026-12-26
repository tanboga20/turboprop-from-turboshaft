classdef WordingTest < matlab.unittest.TestCase
%WORDINGTEST The texts of the app follow its writing guide, as far as a machine can tell.
%   wordingFindings checks every text of a file: the length of its sentences, their
%   punctuation and verb, who is addressed, the symbols, the terms, the names of inputs,
%   the numbers of both languages. The files that still hold their old texts stand in
%   tests/fixtures/wording_todo.csv, one path a line, and are not checked; who has
%   rewritten a file takes its line out. A file that is not on the list is checked, a new
%   one from its first day. What a machine cannot see, whether a text is true, natural and
%   answers "what is this, is it good, what do I do", a reader decides on the screen.
%
%   To see what a file still breaks:  [found, n] = wordingFindings('data/strings/bolt.csv')

    methods (Test)
        function testRewrittenFilesFollowTheGuide(tc)
            todo = todoFiles();
            for file = setdiff(textFiles(), todo)
                found = wordingFindings(file{1});
                tc.verifyEmpty(found, sprintf('%s: %d findings\n%s', file{1}, numel(found), ...
                    strjoin(found(1:min(end, 40)), newline)));
            end
        end

        function testTheListNamesEachFileOnce(tc)
            % paths from the root with forward slashes, each once. A path may name a file
            % that is not in this version yet
            todo = todoFiles();
            tc.verifyEqual(numel(unique(todo)), numel(todo));
            for f = todo
                tc.verifyNotEmpty(regexp(f{1}, '^(data|\+gbd)/[\w+/]+\.(csv|m)$', 'once'), f{1});
            end
        end

        function testTheApprovedTextPasses(tc)
            % the sample of the guide, which the owner of the app approved, and the text it
            % replaced
            good = table({'x_intro'; 'x_strength_msg'; 'x_strength_action'; 'x_share'}, ...
                {['Dişli kutusu beş farklı düzende kurulabilir. Uygulama önce bu motora uymayan düzenleri ' ...
                'çıkarır. Kalanların her biri için en hafif tasarımı bulur ve onları hafiften ağıra sıralar. ' ...
                'Yeşil satır, senin için seçilen tasarımdır.']
                'Girişim var: çarkın diş ucu, pinyonun evolvent profilinin altına iniyor. Dişler böyle düzgün dönemez.'
                'Pinyonun profil kaydırma katsayısını artır. Ya da çarkın diş ucu çapını küçült, en çok 251,3 mm olabilir.'
                'Gücü %%%s kıs.'}, ...
                {['A gearbox can be built in five different arrangements. The app first drops those that do not ' ...
                'suit this engine. For each of the rest it finds the lightest design and lists them from light to ' ...
                'heavy. The green row is the design chosen for you.']
                'There is interference: the tip of the gear reaches below the involute profile of the pinion. The teeth cannot run smoothly like this.'
                'Raise the profile shift of the pinion. Or reduce the tip diameter of the gear to at most 251.3 mm.'
                'Reduce the power by %s %%.'}, ...
                'VariableNames', {'id', 'tr', 'en'});
            tc.verifyEmpty(wordingFindings(written(tc, good)));
            bad = table({'x_old'; 'x_old_action'; 'x_in_a'; 'x_scope_1'; 'x_noverb'}, ...
                {['Hesap her mimariyi eksenine, dönüş yönüne ve oran penceresine göre eler, geçenlerin ' ...
                'tasarımlarını arar ve onları sıralar; Δm bir adayın kütlesinin en hafif adayınkinden farkıdır.']
                '%s: değeri artırın, en az %s mm; sınır %s''den büyük'
                'Temel kremayerin diş dibi yuvarlatma yarıçapı'
                'Bunu sen girersin (gbd.arch.rank).'
                'Kirlilik sınıfın alt değeriyle, süzgeç ayrıntısı olmadan ve ölçülen yağ sıcaklığı için.'}, ...
                {['The run screens each architecture by its axis, its rotation and its ratio window, searches the ' ...
                'designs of those that pass and ranks them, and Δm is how much heavier a candidate is than the lightest one.']
                '%s: at least %s mm'
                'Root fillet radius of the basic rack'
                'You enter this (gbd.arch.rank).'
                'With the lower value of the class, without the detail of the filter.'}, ...
                'VariableNames', {'id', 'tr', 'en'});
            found = wordingFindings(written(tc, bad));
            rules = unique(regexp(strjoin(found, newline), '(?<=^|\n)D\d+', 'match'));
            tc.verifyEqual(rules, {'D1', 'D10', 'D12', 'D13', 'D15', 'D2', 'D3', 'D4', 'D7', 'D8'}, strjoin(found, newline));
        end

        function testTextsOfCodeAreRead(tc)
            % the literals of a bracket are one text, a value between them a filled-in part;
            % a comment, a formula and a message in English alone are no texts
            folder = fullfile(repoRoot(), 'tests');
            file = [tempname(folder) '.m'];
            tc.addTeardown(@() delete(file));
            code = {'function s = f(x)', '% a comment that ''is not a text of the page''', ...
                's = {[''Uygulama bu değeri bulur; '' num2str(x'') '' mm''''den büyük '' ...', ...
                '    ''olan her delik elenir.''], ''The app finds this value and drops every larger bore.''};', 'end'};
            fid = fopen(file, 'w');
            fwrite(fid, unicode2native(strjoin(code, newline), 'UTF-8'));
            fclose(fid);
            [found, n] = wordingFindings(strrep(extractAfter(file, [repoRoot() filesep]), '\', '/'));
            tc.verifyEqual(n, 2);
            tc.verifyTrue(any(startsWith(found, 'D2 tr line 3')), strjoin(found, newline));
            tc.verifyTrue(any(startsWith(found, 'D7 tr line 3')), strjoin(found, newline));
        end

        function testTheTermsAreComplete(tc)
            % every term in both languages, its explanation in both or in neither, and no
            % text of the list that breaks the rules itself
            T = gbd.lib.readLibrary(fullfile(repoRoot(), 'data', 'terms.csv'), {});
            tc.verifyEqual(T.Properties.VariableNames, {'tr', 'en', 'old_tr', 'old_en', 'explain_tr', ...
                'explain_en', 'kind', 'page', 'also', 'where'});
            filled = @(x) ~ismissing(x) & strlength(strtrim(x)) > 0;
            kinds = {'term', 'word', 'abbreviation', 'symbol', 'standard'};  % empty means term
            tc.verifyTrue(all(ismember(T.kind(filled(T.kind)), kinds)), ...
                strjoin(T.tr(filled(T.kind) & ~ismember(T.kind, kinds)), ', '));
            click = filled(T.kind) & T.kind ~= "term";                   % explained by a click
            tc.verifyTrue(all(filled(T.explain_tr(click))), strjoin(T.tr(click & ~filled(T.explain_tr)), ', '));
            tc.verifyTrue(all(filled(T.tr) & filled(T.en)));
            tc.verifyEqual(filled(T.explain_tr), filled(T.explain_en));
            where = fillmissing(T.where, 'constant', "");                % a word may mean two things on two pages
            tc.verifyEqual(numel(unique(T.tr + "|" + where)), height(T));
            tc.verifyEmpty(wordingFindings('data/terms.csv'));
        end

        function testAWordOfTwoMeaningsIsExplainedAsItsPageUsesIt(tc)
            % "interference" is the tip of a tooth in the root of another (girişim), but on
            % the page of the shaft-hub joints the shaft that is thicker than its hole
            % (sıkılık): only the pages with the first meaning must explain it (rule D6)
            texts = @(name) table({[name '_howto_1']}, {'Kısa bir cümle.'}, {'The interference is given.'}, ...
                'VariableNames', {'id', 'tr', 'en'});
            onHub = strjoin(wordingFindings(written(tc, texts('shafthub'))), newline);
            onGears = strjoin(wordingFindings(written(tc, texts('gearpair'))), newline);
            tc.verifyFalse(contains(onHub, 'touches the root'), onHub);
            tc.verifySubstring(onGears, 'touches the root');
        end
    end
end

function files = textFiles()
% Every file that may hold texts of the app, as paths from the root: the dictionaries, the
% other tables of data and the code.
root = repoRoot();
list = [dir(fullfile(root, 'data', '**', '*.csv')); dir(fullfile(root, '+gbd', '**', '*.m'))];
files = strcat({list.folder}, filesep, {list.name});
files = strrep(strrep(files, [root filesep], ''), '\', '/');
end

function files = todoFiles()
% The files that still hold their old texts. A line '-' stands between two of them and
% stays when one is taken out: two branches that take out neighbours then merge.
lines = readlines(fullfile(repoRoot(), 'tests', 'fixtures', 'wording_todo.csv'), 'Encoding', 'UTF-8');
lines = strtrim(lines);
files = cellstr(lines(lines ~= "" & lines ~= "file" & lines ~= "-"))';
end

function file = written(tc, T)
% T as a dictionary in a temporary file under tests, its path from the root.
folder = fullfile(repoRoot(), 'tests');
file = [tempname(folder) '.csv'];
tc.addTeardown(@() delete(file));
writetable(T, file, 'Delimiter', ';', 'QuoteStrings', true, 'Encoding', 'UTF-8');
file = strrep(extractAfter(file, [repoRoot() filesep]), '\', '/');
end

function root = repoRoot()
root = fileparts(fileparts(mfilename('fullpath')));
end
