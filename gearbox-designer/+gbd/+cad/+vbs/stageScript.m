function txt = stageScript(X, S)
%STAGESCRIPT The CATIA script that takes a picture of every step of the assembly.
%   txt = gbd.cad.vbs.stageScript(X, S): X the assembly of the plan (gbd.cad.assemblyPlan, its
%   field normal), S the steps (gbd.cad.assemblySequence). txt is the text of
%   <X.file>-asamalar.vbs, ASCII with CR LF line ends.
%
%   The script opens the saved CAD\<X.file>.CATProduct. For each step it shows what is in place
%   and what the step adds, the new parts in their colour and the others pale, and writes the
%   picture Aktarim\<X.file>-asamalar\01.jpg and so on. The saved assembly stays as it was: the
%   changed copy is closed under another name and deleted (LeaveMotion of catlib.vbs).

lit = @gbd.cad.vbs.lit;
name = [X.file '-asamalar'];
line = {gbd.cad.vbs.loadLibrary(sprintf('%s.vbs - the steps of %s', name, X.name_en))
    sprintf('StartReport %s, %s', lit(name), lit(sprintf('Aktarim\\%s\\%02d.jpg', name, numel(S))))
    'Connect'
    'On Error Resume Next'};
add('OpenStages', sprintf('OpenStages %s, %s', lit(X.file), lit(name)));
names = {X.instances.name};
color = vertcat(X.instances.color);
solid = vertcat(X.instances.opacity) == 255;       % the housing lets the parts show through
pale = round(0.35 * color + 0.65 * 225);
paint(names, pale);
for s = S
    add(sprintf('Step %d', s.k), sprintf('ShowOnly %s', list([s.prev, s.moves])));
    paint(s.moves, color);
    line = [line; {sprintf('TakePicture %s, %d', lit(name), s.k); 'Check'}]; %#ok<AGROW>
    paint(s.moves, pale);
end
add('LeaveMotion', 'LeaveMotion');
txt = strrep(strjoin([line; {''; 'EndReport'; ''}], newline), newline, sprintf('\r\n'));

    function add(step, call)
        line = [line; {''; ['BeginStep ' lit(step)]; call; 'Check'}];
    end

    function paint(which, colors)
        % The instances which in their rows of colors, one call for each colour and opacity.
        [~, at] = ismember(which, names);
        look = [colors(at, :), 255 - 185 * ~solid(at)];
        [looks, ~, of] = unique(look, 'rows', 'stable');
        for k = 1:size(looks, 1)
            line = [line; {sprintf('PaintInstances %s, %d, %d, %d, %d', list(which(of == k)), looks(k, :)); 'Check'}]; %#ok<AGROW>
        end
    end

    function s = list(q)
        s = '';
        for k = 1:numel(q)
            s = [s lit(q{k})]; %#ok<AGROW>
            if k < numel(q)
                s = [s ', ']; %#ok<AGROW>
                if mod(k, 6) == 0
                    s = [s '_' newline '    ']; %#ok<AGROW>
                end
            end
        end
        s = ['Array(' s ')'];
    end
end
