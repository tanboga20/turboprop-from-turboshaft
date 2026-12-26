classdef DataTablesTest < matlab.unittest.TestCase
    %DATATABLESTEST Every table of data/ is read by its own loader, and a row that rests on a
    %   choice of the app or of the example needs no address (gbd.lib.ownChoice).

    properties (Constant)
        % the folders whose loader checks every row, its error, and a table with documents
        CHECKED = struct('folder', {'agb', 'production', 'maintenance', 'materials', 'failure'}, ...
            'load', {@gbd.agb.data, @gbd.prod.data, @gbd.maint.data, @gbd.mat.data, @gbd.failure.data}, ...
            'error', {'gbd:agb:data', 'gbd:prod:data', 'gbd:maint:data', 'gbd:mat:data', 'gbd:failure:data'}, ...
            'table', {'accessories', 'operations', 'published', 'sources', 'levels'})
    end

    methods (Test)
        function testEveryLoaderTakesItsTable(tc)
            % all of them in one test: a table one page needs is not found out by that page
            for c = tc.CHECKED
                for file = dir(fullfile(root(), 'data', c.folder, '*.csv')).'
                    name = erase(file.name, '.csv');
                    takes(tc, @() c.load(name), [c.folder '/' name]);
                end
            end
            takes(tc, @() gbd.cad.drw.rules(), 'drawing');
            takes(tc, @() gbd.cad.rule(), 'cad/geometry');
            takes(tc, @() gbd.cad.edit.rule(), 'cad/edit_rules');
            takes(tc, @() gbd.therm.coef(), 'thermal/coefficients');
            for id = reshape(gbd.therm.coef().id, 1, [])
                takes(tc, @() gbd.therm.coef(id), ['thermal/coefficients ' char(id)]);
            end
            for id = reshape(unique(plain('engine_data').engine), 1, [])
                takes(tc, @() gbd.lib.engineData(char(id)), ['engine_data ' char(id)]);
            end
            for id = reshape(unique(plain('general_choices').field), 1, [])
                takes(tc, @() gbd.lib.generalChoice(char(id)), ['general_choices ' char(id)]);
            end
            takes(tc, @() gbd.lib.studyCase(), 'the example');
        end

        function testEveryTableHoldsWhereItsValuesComeFrom(tc)
            % every other table too: an address, or a text that says why there is none
            for file = dir(fullfile(root(), 'data', '**', '*.csv')).'
                T = gbd.lib.readLibrary(fullfile(file.folder, file.name), {});
                tc.verifyGreaterThan(height(T), 0, file.name);
                names = T.Properties.VariableNames;
                if ~ismember('source_url', names)
                    continue
                end
                texts = names(ismember(names, {'source_en', 'text_en', 'source'}));
                if isempty(texts)
                    continue
                end
                url = fillmissing(string(T.source_url), 'constant', "");
                for k = reshape(find(url == ""), 1, [])
                    say = strjoin(string(T{k, texts}), ' ');
                    tc.verifyTrue(strlength(say) > 15, sprintf('%s, row %d', file.name, k + 1));
                end
                tc.verifyTrue(all(url == "" | startsWith(url, 'https://')), file.name);
                if all(ismember({'source_tr', 'source_en'}, names))
                    [~, oneSided] = gbd.lib.ownChoice(T.source_tr, T.source_en);
                    tc.verifyFalse(any(oneSided), file.name);
                end
            end
        end

        function testAChoiceNeedsNoAddress(tc)
            % in each folder whose rows are checked: the same row without its address is
            % refused as a source and taken as an assumption or as a value of the example
            marks = {'uygulamanın varsayımı: ', 'assumption of the app: '
                'bu örnek için seçilen değer: ', 'chosen for this example: '};
            for c = tc.CHECKED
                folder = tempname();
                copyfile(fullfile(root(), 'data', c.folder), folder);
                tc.addTeardown(@() rmdir(folder, 's'));
                file = fullfile(folder, [c.table '.csv']);
                T = gbd.lib.readLibrary(file, {});
                text = fileread(file, 'Encoding', 'UTF-8');
                own = fillmissing(T.source_tr + ";" + T.source_en + ";" + T.source_url + ";" + T.read_date, ...
                    'constant', ";;");
                k = find(~gbd.lib.ownChoice(T.source_tr, T.source_en) & own ~= ";;" & ...
                    arrayfun(@(s) contains(text, s), own), 1);              % a row without quotes
                tc.assertNotEmpty(k, c.folder);
                own = own(k);
                tail = @(tr, en, url, date) strjoin([tr + T.source_tr(k), en + T.source_en(k), url, date], ';');
                write(file, replace(text, own, tail("", "", "", "")));
                err = [];
                try
                    c.load(c.table, folder);
                catch err
                end
                tc.assertNotEmpty(err, c.folder);
                tc.verifyEqual(err.identifier, c.error);
                tc.verifySubstring(err.message, 'source_url');
                for m = marks.'
                    write(file, replace(text, own, tail(string(m{1}), string(m{2}), "", "")));
                    takes(tc, @() c.load(c.table, folder), [c.folder ' ' m{2}]);
                    write(file, replace(text, own, tail(string(m{1}), "", "", "")));
                    tc.verifyError(@() c.load(c.table, folder), c.error, 'said in one language only');
                end
            end
        end
    end
end

function takes(tc, f, what)
% f reads something, or the message says what it refused.
try
    x = f();
    tc.verifyNotEmpty(x, what);
catch err
    tc.verifyFail([what ': ' err.message]);
end
end

function T = plain(name)
T = gbd.lib.readLibrary(fullfile(root(), 'data', [name '.csv']), {});
end

function r = root()
r = fileparts(fileparts(mfilename('fullpath')));
end

function write(file, text)
% A new length or time makes the loaders read the file again.
f = fopen(file, 'w', 'n', 'UTF-8');
fwrite(f, text, 'char');
fclose(f);
pause(0.02);
end
