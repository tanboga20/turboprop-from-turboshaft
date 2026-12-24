classdef TermKeysTest < matlab.unittest.TestCase
%TERMKEYSTEST The explanations by mouse and by keyboard: the script of the window (data/terms.js)
%   in a page that stands in for the window (tests/fixtures/terms/window.html), run by the
%   Edge of the computer without a window. The page clicks and types as a user does: Enter,
%   Esc, F1, the arrows and Tab, a word of two meanings, a value after a calculation, a label
%   and a part of the page that change. Left out where there is no Edge.

    methods (Test)
        function testMouseAndKeys(tc)
            edge = gbd.report.edgePath();
            tc.assumeNotEmpty(edge, 'No Edge on this computer.');
            root = fileparts(fileparts(mfilename('fullpath')));
            page = fileread(fullfile(root, 'tests', 'fixtures', 'terms', 'window.html'), 'Encoding', 'UTF-8');
            code = fileread(fullfile(root, 'data', 'terms.js'), 'Encoding', 'UTF-8');
            mark = '/* the script of the window: data/terms.js */';
            tc.assertSubstring(page, mark);
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            file = fullfile(folder, 'window.html');
            gbd.io.writeAtomic(file, strrep(page, mark, code));
            [~, said] = system(sprintf(['"%s" --headless=new --disable-gpu --no-first-run --user-data-dir="%s" ' ...
                '--virtual-time-budget=20000 --dump-dom "file:///%s"'], edge, fullfile(folder, 'profile'), ...
                strrep(file, '\', '/')));
            lines = regexp(regexprep(said, '<[^>]*>', ''), '(?<=^|\n)(ok   |FAIL )[^\n]*', 'match');
            tc.verifyNotEmpty(strfind(said, 'DONE'), said(max(1, end - 600):end)); %#ok<STREMP>
            tc.verifyGreaterThan(numel(lines), 30);
            bad = lines(startsWith(strtrim(lines), 'FAIL'));
            tc.verifyEmpty(bad, strjoin(bad, newline));
        end
    end
end
