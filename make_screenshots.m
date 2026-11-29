function files = make_screenshots()
%MAKE_SCREENSHOTS Make the screenshots of the README again (docs/screenshots).
%   make_screenshots adds the repository folders to the path (gbd_setup), opens the app
%   window hidden at its default size, enters the T700-class study as the acceptance
%   test does (enterStudy), computes it and writes the four views of the README with
%   the test's helper (studyScreenshots), in Turkish, over the files in
%   docs/screenshots. It takes about a minute. Look at the images before committing
%   them: none may show a folder of this computer, a user name or a date.
%   files = make_screenshots() also returns the paths of the four files.

root = fileparts(mfilename('fullpath'));
gbd_setup();
app = GearboxDesigner('Visible', 'off');
closer = onCleanup(@() delete(app));
enterStudy(app);
compute(app);
written = studyScreenshots(app, fullfile(root, 'docs', 'screenshots'));
fprintf('make_screenshots: %s written to docs/screenshots\n', ...
    strjoin(strrep(written, [fullfile(root, 'docs', 'screenshots') filesep], ''), ', '));
if nargout > 0
    files = written;
end
end
