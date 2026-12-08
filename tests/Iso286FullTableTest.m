classdef Iso286FullTableTest < matlab.unittest.TestCase
%ISO286FULLTABLETEST Every cell of the ISO 286-1:2010 tables against gbd.std.iso286, on
%   a machine that holds them.
%   The cells are read from a local file outside the repository, transcribed from the
%   licensed tables (one row per cell: kind;letter;grade_lo;grade_hi;d_lo;d_hi;value_um,
%   then the table and page); its path is the environment variable GBD_ISO286_TABLES or
%   C:\Users\Hamit\Desktop\uygulama-kaynaklar\iso286_cells.csv. Without it the tests are
%   skipped. A cell of kind it is a standard tolerance of Table 1 (IT1 to IT18, up to
%   3150 mm), one of kind fd a fundamental deviation of Tables 2 to 5 (up to 500 mm),
%   each for the grades and the size step of its row: it is checked at the middle and
%   at the upper end of the step, in every grade of the row.

    methods (Test)
        function testEveryCellAgainstThe2010Tables(tc)
            T = cells(tc);
            wrong = {};
            for k = 1:height(T)
                for D = points(T, k)
                    for g = T.grade_lo(k):T.grade_hi(k)
                        v = valueAt(T.kind(k), T.letter(k), g, D, true);
                        if ~isequal(v, T.value_um(k))
                            wrong{end + 1} = sprintf('%s %s%d at %g mm: %g, table %g', T.kind(k), ...
                                T.letter(k), g, D, v, T.value_um(k)); %#ok<AGROW>
                        end
                    end
                end
            end
            tc.verifyEmpty(wrong, strjoin(wrong, newline));
        end

        function testEveryExceptionIsNeeded(tc)
            cells(tc);
            file = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'data', 'std', 'iso286_exceptions.csv');
            X = gbd.lib.readLibrary(file, {'grade_lo', 'grade_hi', 'd_lo', 'd_hi', 'value_um'});
            X.letter(ismissing(X.letter)) = "";
            unneeded = {};
            for k = 1:height(X)
                % an exception is needed when the relation alone misses its value at some
                % point of its row (or computes no value there)
                needed = false;
                for D = points(X, k)
                    for g = X.grade_lo(k):X.grade_hi(k)
                        v = valueAt(X.kind(k), X.letter(k), g, D, false);
                        needed = needed || ~isequal(v, X.value_um(k));
                    end
                end
                if ~needed
                    unneeded{end + 1} = sprintf('row %d: %s %s, %g-%g mm', k + 1, X.kind(k), X.letter(k), ...
                        X.d_lo(k), X.d_hi(k)); %#ok<AGROW>
                end
            end
            tc.verifyEmpty(unneeded, strjoin(unneeded, newline));
        end
    end
end

function T = cells(tc)
% The cells of the local table file; the test is skipped without it.
file = getenv('GBD_ISO286_TABLES');
if isempty(file)
    file = 'C:\Users\Hamit\Desktop\uygulama-kaynaklar\iso286_cells.csv';
end
tc.assumeTrue(isfile(file), ['The ISO 286-1:2010 cell file is not on this machine (' file ...
    '); set GBD_ISO286_TABLES to its path to run the comparison.']);
T = gbd.lib.readLibrary(file, {'grade_lo', 'grade_hi', 'd_lo', 'd_hi', 'value_um'});
T.letter(ismissing(T.letter)) = "";
end

function D = points(T, k)
% The middle and the upper end of the size step of row k.
D = [(T.d_lo(k) + T.d_hi(k)) / 2, T.d_hi(k)];
end

function v = valueAt(kind, letter, grade, D, exceptions)
% The value of the module for a cell: the standard tolerance or the fundamental
% deviation; NaN when the module computes none.
try
    if kind == "it"
        v = gbd.std.iso286.it(D, sprintf('IT%d', grade), 'exceptions', exceptions);
    else
        [~, ~, info] = gbd.std.iso286.limits(D, sprintf('%s%d', letter, grade), 'exceptions', exceptions);
        v = info.fd;
    end
catch err
    if ~strcmp(err.identifier, 'gbd:iso286:notComputed')
        rethrow(err);
    end
    v = NaN;
end
end
