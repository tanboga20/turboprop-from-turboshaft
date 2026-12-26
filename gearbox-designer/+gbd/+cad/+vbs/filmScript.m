function txt = filmScript(X, frames, step_s)
%FILMSCRIPT The CATIA script that takes the pictures of a film of the moving assembly.
%   txt = gbd.cad.vbs.filmScript(X, frames, step_s): X of gbd.cad.motionPlan, frames the
%   number of pictures, step_s the time of the simulation between two of them [s]. txt is
%   the text of <X.file>-video.vbs, ASCII with CR LF line ends.
%
%   The script opens the saved CAD\<X.file>.CATProduct, takes the housing away and makes the
%   rings and carriers see-through, so that the planets show. The mechanism turns the parts,
%   and the pictures go to Aktarim\<X.file>-video\0001.jpg and so on. The saved assembly stays
%   as it was: the turned copy is closed under another name and deleted (see catlib.vbs).

lit = @gbd.cad.vbs.lit;
name = [X.file '-video'];
line = {gbd.cad.vbs.loadLibrary(sprintf('%s.vbs - the film of %s', name, X.name_en))
    sprintf('StartReport %s, %s', lit(name), lit(sprintf('Aktarim\\%s\\%04d.jpg', name, frames)))
    'Connect'
    'On Error Resume Next'};
add('OpenMotion', sprintf('OpenMotion %s', lit(X.file)));
of = @(part) X.instances(startsWith({X.instances.partId}, part));
add('HideInstances', sprintf('HideInstances %s', list(of('housing_'))));
for q = [of('ring'), of('carrier')]
    add(q.name, sprintf('PaintInstances %s, %d, %d, %d, 100', list(q), q.color));
end
add('FilmMotion', sprintf('FilmMotion %s, %d, %s', lit(name), frames, gbd.cad.vbs.num(step_s)));
add('LeaveMotion', 'LeaveMotion');
txt = strrep(strjoin([line; {''; 'EndReport'; ''}], newline), newline, sprintf('\r\n'));

    function add(step, call)
        line = [line; {''; ['BeginStep ' lit(step)]; call; 'Check'}];
    end

    function s = list(q)
        s = ['Array(' strjoin(cellfun(lit, {q.name}, 'UniformOutput', false), ', ') ')'];
    end
end
