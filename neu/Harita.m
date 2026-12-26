classdef Harita < matlab.unittest.plugins.TestRunnerPlugin
%HARITA Notes which files of the program each test class runs (HARITA=1), for hangi.py.
%   Before a class the functions of the program are cleared from memory, all but those that keep something
%   (persistent) and the classes; after it, those in memory again are the ones it used. So a class begins as in a
%   MATLAB just started. Not before every test: the first window after it needs 15 s and more, and tests with a time
%   limit failed. The profiler would say the same and makes every design three to five times slower.
%   Lines of the file: f;<number>;<file>  s;<class>;<seconds of its setup>;  t;<class>;<seconds>;<numbers of its files>
    properties (Access = private)
        File
        Root
        Files
        Keeps
        Before = {}
        Since
    end

    methods
        function p = Harita(file, root)
            p.File = file;
            p.Root = [root filesep];
            p.Files = containers.Map('KeyType', 'char', 'ValueType', 'double');
            p.Keeps = containers.Map('KeyType', 'char', 'ValueType', 'logical');
        end
    end

    methods (Access = protected)
        function setupTestClass(p, data)
            p.Before = cleared(p);
            p.Since = tic;
            setupTestClass@matlab.unittest.plugins.TestRunnerPlugin(p, data);
            h = fopen(p.File, 'a', 'n', 'UTF-8');
            fprintf(h, 's;%s;%.2f;\n', data.Name, toc(p.Since));
            fclose(h);
        end

        function teardownTestClass(p, data)
            teardownTestClass@matlab.unittest.plugins.TestRunnerPlugin(p, data);
            note(p, data.Name, toc(p.Since), p.Before);
        end
    end

    methods (Access = private)
        function before = cleared(p)
            before = {};
            try
                L = loaded(p);
                go = L(~cellfun(@(f) keeps(p, f), L));
                if ~isempty(go), clear(go{:}); end
                before = loaded(p);
            catch
                % then the class counts everything that is loaded
            end
        end

        function L = loaded(p)
            L = inmem('-completenames');
            L = reshape(L(startsWith(L, p.Root, 'IgnoreCase', true) & endsWith(L, '.m')), 1, []);
        end

        function tf = keeps(p, f)
            if ~isKey(p.Keeps, f)
                s = fileread(f);
                p.Keeps(f) = ~isempty(regexp(s, '(?m)^\s*(persistent|classdef|mlock)\>', 'once'));
            end
            tf = p.Keeps(f);
        end

        function note(p, name, seconds, before)
            h = fopen(p.File, 'a', 'n', 'UTF-8');
            try
                n = [];
                for f = setdiff(loaded(p), before)
                    g = strrep(f{1}(numel(p.Root) + 1:end), '\', '/');
                    if ~isKey(p.Files, g)
                        p.Files(g) = double(p.Files.Count) + 1;
                        fprintf(h, 'f;%d;%s\n', p.Files(g), g);
                    end
                    n(end + 1) = p.Files(g); %#ok<AGROW>
                end
                fprintf(h, 't;%s;%.2f;%s\n', name, seconds, strtrim(sprintf('%d ', sort(n))));
            catch err                       % a note that fails is no failure of the test
                fprintf(h, 'e;%s;%s\n', name, strrep(getReport(err, 'extended', 'hyperlinks', 'off'), newline, ' | '));
            end
            fclose(h);
        end
    end
end
