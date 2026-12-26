function changed = update_readme()
%UPDATE_README Write the numbers of the front page and of docs again from the app's own data.
%   update_readme replaces in README.md and docs/en/*.md (in English) and in README.tr.md and
%   docs/tr/*.md (in Turkish) the text of every pair of markers
%     <!-- sayi:name --> ... <!-- /sayi -->
%   with the value that name has now: the version, the number of pages, conditions,
%   chapters and tests, and the tables of the example engines, of the arrangements and of
%   the comparisons with real gearboxes and with ANSYS. The version in the name of the manual's PDF, to which
%   the front page has a link, and in docs/images/badge_release_*.svg is written too. Nothing
%   is calculated here:
%     version                    gbd.version
%     pages, calculators         gbd.tools.catalog
%     engines, propellers        data/engines.csv, data/propellers.csv
%     conditions, conditions_open   gbd.audit.criteria, all and those the app cannot evaluate
%     glossary                   gbd.terms.list
%     chapters                   manual/chapters.csv
%     tests                      the tests of the folder tests
%     engines_table              the designs of data/fea (make_fea_results)
%     arrangements_table         gbd.arch.catalog and data/labels.csv
%     compare_table              data/validation.csv
%     ansys_table                manual/ansys.csv (gbman.ansys)
%   So the data comes first: run it after make_fea_results and after the validation data
%   and the manual are renewed. The masses of old designs would be wrong numbers:
%   when the results in data/fea are out of date (gbd.fea.outdated), everything else is written,
%   the table of the engines stays empty and the script ends with the error
%   update_readme:outdated. The validation data is not checked here: ValidationTest says when
%   it is older than the app. It takes about two and a half minutes. An unknown name, or a value
%   that no marker of a language shows, is an error; so is a link to a file that does not exist.
%   A screenshot that does not exist yet is only named in the command window (make_screenshots
%   makes them).
%   changed = update_readme() returns true when a file changed.

root = fileparts(mfilename('fullpath'));
gbd_setup();
addpath(fullfile(root, 'manual'));
why = gbd.fea.outdated();
values = readValues(root, isempty(why));
different = false;
for lang = {'en', 'tr'}
    files = pagesOf(root, lang{1});
    old = cellfun(@(f) readText(fullfile(root, f)), files, 'UniformOutput', false);
    text = cellfun(@(t) strrep(t, sprintf('\r\n'), newline), old, 'UniformOutput', false);
    checkNames(text, values.(lang{1}), lang{1});
    for k = 1:numel(files)
        text{k} = fillIn(text{k}, values.(lang{1}));
        checkLinks(root, files{k}, text{k});
        if contains(old{k}, sprintf('\r\n'))
            text{k} = strrep(text{k}, newline, sprintf('\r\n'));
        end
        if ~strcmp(text{k}, old{k})
            writeText(fullfile(root, files{k}), text{k});
            fprintf('update_readme: %s written\n', files{k});
            different = true;
        end
    end
    badge = fullfile(root, 'docs', 'images', ['badge_release_' lang{1} '.svg']);
    old = readText(badge);
    new = regexprep(old, '\d+\.\d+\.\d+', values.(lang{1}).version);
    if ~strcmp(new, old)
        writeText(badge, new);
        fprintf('update_readme: %s written\n', badge);
        different = true;
    end
end
if ~different
    fprintf('update_readme: every page has its numbers already\n');
end
if ~isempty(why)
    error('update_readme:outdated', ['The table of the engines in docs is empty, because the designs in data/fea ' ...
        'are older than the app. Run make_fea_results, then update_readme again. Out of date: %s.'], ...
        strjoin(extractBefore(string(why), ":"), ', '));
end
if nargout > 0
    changed = different;
end
end

function files = pagesOf(root, lang)
% The pages with numbers in one language, from root: the front page, then those of docs.
front = struct('en', 'README.md', 'tr', 'README.tr.md');
found = dir(fullfile(root, 'docs', lang, '*.md'));
files = [{front.(lang)}, strcat(['docs/' lang '/'], {found.name})];
end

function checkNames(text, V, lang)
% Every marker of the pages of a language has a value of V, every value a marker.
names = regexp([text{:}], '<!-- sayi:(\w+) -->', 'tokens');
names = cellfun(@(c) c{1}, names, 'UniformOutput', false);
unknown = setdiff(names, fieldnames(V));
unused = setdiff(fieldnames(V), names);
if ~isempty(unknown) || ~isempty(unused)
    error('update_readme:names', 'The pages in %s: no value for: %s; no marker for: %s.', lang, ...
        strjoin(unknown, ', '), strjoin(unused, ', '));
end
end

function text = fillIn(text, V)
% Every marker of text with its value of V, a struct with one field per name.
[names, from, to] = regexp(text, '<!-- sayi:(\w+) -->.*?<!-- /sayi -->', 'tokens', 'start', 'end');
for k = numel(names):-1:1
    name = names{k}{1};
    text = [text(1:from(k) - 1), sprintf('<!-- sayi:%s -->', name), V.(name), '<!-- /sayi -->', text(to(k) + 1:end)];
end
text = regexprep(text, '(User_Manual|Kullanim_Kilavuzu)-\d+\.\d+\.\d+(?=\.pdf)', ['$1-' V.version]);
end

function values = readValues(root, current)
% The values in both languages, texts; without the table of the engines unless data/fea is current.
tools = gbd.tools.catalog();
rules = gbd.audit.criteria();
suite = matlab.unittest.TestSuite.fromFolder(fullfile(root, 'tests'));
chapters = gbd.lib.readLibrary(fullfile(root, 'manual', 'chapters.csv'), {});
counts = struct('pages', numel(tools), 'calculators', nnz(strcmp({tools.group}, 'calc')), ...
    'engines', height(gbd.lib.engines()), 'propellers', height(gbd.lib.propellers()), ...
    'conditions', numel(rules), 'conditions_open', nnz(strcmp({rules.tier}, 'none')), ...
    'glossary', numel(gbd.terms.list()), 'chapters', height(chapters), 'tests', numel(suite));
for lang = {'tr', 'en'}
    V = struct('version', gbd.version());
    for name = fieldnames(counts).'
        V.(name{1}) = whole(counts.(name{1}), lang{1});
    end
    V.engines_table = newline;
    if current
        V.engines_table = engineTable(lang{1});
    end
    V.arrangements_table = arrangementTable(root, lang{1});
    V.compare_table = compareTable(root, lang{1});
    [heads, rows] = gbman.ansys('stress', lang{1});
    V.ansys_table = markdown(heads, num2cell(rows, 2).');
    values.(lang{1}) = V;
end
end

function s = engineTable(lang)
% The design each engine of the library gives as its example stands. A turboshaft has no
% propeller gearbox: it is the example of a conversion and stands last.
E = gbd.lib.engines();
E = [E(E.type ~= "turboshaft", :); E(E.type == "turboshaft", :)];
G = gbd.lib.gearboxes();
none.tr = {'yayımlanmamış', 'yok, turboşaftı dönüştürme örneği'};
none.en = {'not published', 'none, example of converting a turboshaft'};
rows = cell(1, height(E));
for k = 1:height(E)
    [~, L] = gbd.fea.library(char(E.id(k)));
    L = L([L.chosen]);
    if ~isscalar(L)
        error('update_readme:design', 'data/fea has no chosen design of %s: run make_fea_results.', E.id(k));
    end
    actual = unique(G.arch(G.example == E.id(k)));
    if ~isscalar(actual)
        R = gbd.lib.realGearbox(E.id(k));
        actual = none.(lang){1 + (E.type(k) == "turboshaft")};
        if ~isempty(R.(['layout_' lang]))
            actual = R.(['layout_' lang]);
        end
    end
    rows{k} = {char(E.(['name_' lang])(k)), char(actual), L.arch, [number(L.mass, 1, lang) ' kg'], number(L.ratio, 2, lang)};
end
heads.tr = {'Motor', 'Gerçek kutunun düzeni', 'Uygulamanın seçtiği düzen', 'Kütle', 'Devri kaça böler?'};
heads.en = {'Engine', 'Arrangement of the real gearbox', 'Arrangement the app chose', 'Mass', 'Speed divided by'};
s = markdown(heads.(lang), rows);
end

function s = arrangementTable(root, lang)
% The arrangements, what they are and their label.
C = gbd.arch.catalog();
T = gbd.lib.readLibrary(fullfile(root, 'data', 'labels.csv'), {});
rows = cell(1, numel(C));
for k = 1:numel(C)
    label = char(T.label(T.arch == C(k).code));
    rows{k} = {C(k).code, gbd.ui.str(['arch_' C(k).code '_short'], lang), gbd.ui.str(['arch_label_' label], lang)};
end
heads.tr = {'Düzen', 'Nedir?', 'Etiketi'};
heads.en = {'Arrangement', 'What is it?', 'Its label'};
s = markdown(heads.(lang), rows);
end

function s = compareTable(root, lang)
% The published values of the real gearboxes beside those of the app: the runs with the real
% arrangement, every value that decides something or that has a published counterpart in size.
V = gbd.lib.readLibrary(fullfile(root, 'data', 'validation.csv'), ...
    {'stage', 'published', 'app', 'deviation_pct', 'pass'});
E = gbd.lib.engines();
digits = struct('ratio', 2, 'planets', 0, 'paths', 0, 'prop_shaft_d', 0, 'mass_family', 1, 'mass_bound', 1);
stage = struct('tr', ' (%d. kademe)', 'en', ' (stage %d)');
rows = {};
for k = find(V.run == "forced" & ismember(V.quantity, fieldnames(digits)) & isfinite(V.published) & isfinite(V.app)).'
    what = char(V.quantity(k));
    name = gbd.ui.str(['val_q_' what], lang);
    if isfinite(V.stage(k))
        name = [name, sprintf(stage.(lang), V.stage(k))]; %#ok<AGROW>
    end
    unit = '';
    if V.unit(k) ~= "–"
        unit = [' ' char(V.unit(k))];
    end
    rows{end + 1} = {char(E.(['name_' lang])(E.id == V.example(k))), name, ...
        [number(V.published(k), digits.(what), lang) unit], [number(V.app(k), digits.(what), lang) unit], ...
        difference(what, V.deviation_pct(k), lang)}; %#ok<AGROW>
end
if isempty(rows)
    error('update_readme:validation', 'data/validation.csv has no comparison with a real gearbox.');
end
heads.tr = {'Motor', 'Değer', 'Yayımlanan', 'Uygulama', 'Uygulamanın farkı'};
heads.en = {'Engine', 'Value', 'Published', 'App', 'Difference of the app'};
s = markdown(heads.(lang), rows);
end

function s = difference(what, d, lang)
% The deviation in words.
words.tr = {'yalnız üst sınır', 'aynı', '%%%s büyük', '%%%s küçük'};
words.en = {'only an upper limit', 'the same', '%s%% larger', '%s%% smaller'};
w = words.(lang);
if strcmp(what, 'mass_bound')
    s = w{1};
elseif abs(d) < 0.05
    s = w{2};
else
    s = sprintf(w{3 + (d < 0)}, number(abs(d), 1, lang));
end
end

function s = markdown(heads, rows)
% A table with an empty line before and after it, so that the markers stay outside.
line = @(cells) ['| ' strjoin(strrep(cells, '|', '\|'), ' | ') ' |'];
rows = cellfun(line, rows, 'UniformOutput', false);
s = [newline newline strjoin([{line(heads), line(repmat({'---'}, 1, numel(heads)))}, rows], newline) newline newline];
end

function s = number(x, digits, lang)
s = sprintf('%.*f', digits, x);
if strcmp(lang, 'tr')
    s = strrep(s, '.', ',');
end
end

function s = whole(n, lang)
% A count, its thousands apart.
s = sprintf('%d', n);
mark = struct('tr', '.', 'en', ',');
s = regexprep(s, '\d(?=(\d{3})+$)', ['$0' mark.(lang)]);
end

function checkLinks(root, page, text)
% The files a page names, from its own folder: a missing one is an error, a missing screenshot
% only a line. The links of Markdown and those of HTML (href, src, srcset).
links = [regexp(text, '\]\((?!https?:|#)([^)#]+)[^)]*\)', 'tokens'), ...
    regexp(text, '(?:href|src|srcset)="(?!https?:|#)([^"#]+)[^"]*"', 'tokens')];
links = unique(cellfun(@(c) c{1}, links, 'UniformOutput', false));
at = fullfile(root, fileparts(page));
missing = links(~cellfun(@(f) isfile(fullfile(at, f)), links));
shot = contains(missing, 'screenshots/');
if any(~shot)
    error('update_readme:link', '%s names files that do not exist: %s.', page, strjoin(missing(~shot), ', '));
end
if any(shot)
    fprintf('update_readme: these pictures do not exist yet (make_screenshots): %s\n', strjoin(missing, ', '));
end
end

function writeText(file, text)
fid = fopen(file, 'w', 'n', 'UTF-8');
if fid < 0
    error('update_readme:write', '%s could not be written.', file);
end
closer = onCleanup(@() fclose(fid));
fwrite(fid, unicode2native(text, 'UTF-8'), 'uint8');
end

function text = readText(file)
fid = fopen(file, 'r');
if fid < 0
    error('update_readme:read', '%s could not be read.', file);
end
closer = onCleanup(@() fclose(fid));
text = native2unicode(fread(fid, Inf, '*uint8').', 'UTF-8');
end
