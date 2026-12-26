function [txt, data] = stageScript(A, S)
%STAGESCRIPT The CATIA script that takes a picture of every step of the assembly, and its table.
%   [txt, data] = gbd.cad.vbs.stageScript(A, S): A the assembly plan (gbd.cad.assemblyPlan), S
%   the steps (gbd.cad.assemblySequence). txt is the text of <X.file>-asamalar.wsf, X = A.normal
%   (gbd.cad.vbs.scriptFile), data that of <X.file>-asamalar.csv, which says for every instance
%   in which steps it is seen (gbd.cad.vbs.placeTable).
%
%   The script opens the saved CAD\<X.file>.CATProduct. For each step it shows what is in place
%   and what the step adds, the new parts in their colour and the others pale, and writes the
%   picture Aktarim\<X.file>-asamalar\01.jpg and so on. The saved assembly stays as it was: the
%   changed copy is closed under another name and deleted (LeaveMotion of catlib.vbs).
%   The oil system is one product within the assembly, whose parts cannot be shown one by one
%   without changing its file. So the copy gets each of them once more, at its place, and also
%   the pump and the tank, and the product stays hidden.

lit = @gbd.cad.vbs.lit;
X = A.normal;
places = gbd.cad.placesOf(A, true);
name = [X.file '-asamalar'];
line = {''; ''' The report of this run. Pictures that are already there are left as they are.'
    sprintf('StartReport %s, %s', lit(name), lit(sprintf('Aktarim\\%s\\%02d.jpg', name, numel(S))))
    'Connect'
    'On Error Resume Next'};
add('The saved assembly, opened for the pictures only', 'OpenStages', sprintf('OpenStages %s, %s', lit(X.file), lit(name)));
add('The parts of the oil system one by one, to show them step by step', 'Instances', 'AddListed');
add('Every part pale', 'Colours', 'PaintPale');
for s = S
    about = sprintf('Step %d', s.k);
    if ~isempty(s.moves)
        about = sprintf('%s: %s comes in', about, s.moves{1});
        if numel(s.moves) > 1
            about = sprintf('Step %d: %s and %d more come in', s.k, s.moves{1}, numel(s.moves) - 1);
        end
    end
    add([about ', in colour'], sprintf('Step %d', s.k), sprintf('ShowStep %d', s.k));
    line = [line; {sprintf('TakePicture %s, %d', lit(name), s.k); 'Check'}]; %#ok<AGROW>
end
add('The changed copy closed, the saved assembly as it was', 'LeaveMotion', 'LeaveMotion');
txt = gbd.cad.vbs.scriptFile([name '.wsf'], sprintf(['takes a picture of every step of the assembly %s. ' ...
    '%s.csv says which parts are seen in which step'], X.file, name), [line; {''; 'EndReport'}]);
data = gbd.cad.vbs.placeTable(places, S);

    function add(about, name, call)
        line = [line; gbd.cad.vbs.step(about, name, call)];
    end
end
