function g = gradesOf(res)
%GRADESOF The grade of each part of a design whose material the app chose, a field per part.
%   g = gradesOf(res): the form that the option 'Grades' of gbd.run takes; struct() without materials.

g = struct();
if isfield(res, 'materials')
    for part = reshape(fieldnames(res.materials), 1, [])
        if ~res.materials.(part{1}).user
            g.(part{1}) = res.materials.(part{1}).grade;
        end
    end
end
end
