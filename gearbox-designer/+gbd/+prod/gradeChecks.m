function W = gradeChecks(part, g, res)
%GRADECHECKS Whether a material suits a part and the strength the design took for it.
%   W = gbd.prod.gradeChecks(part, g)
%   W = gbd.prod.gradeChecks(part, g, res)
%
%   part a gbd.cad.newPart, g a gbd.prod.grade, res the gbd.run result the part comes from
%   ([] for none). W is a gbd.calc.warn list with the field 'grade', empty when all is well:
%     materials_class_<kind>   the heat treatment of the grade cannot do what this kind of
%                              part needs. For a gear and a ring that also contradicts the
%                              strength the design was computed with (gbd.arch.gearSteels,
%                              the nitrided ring), which the message gives
%     materials_weak           a shaft whose tensile strength is below the design's
%     materials_unknown        a shaft of a grade without a tensile strength in the catalogue
%   Each action names the grades of the catalogue that suit. A bought part has no warnings:
%   its maker chooses the material.

W = gbd.calc.warn();
if strcmp(part.make_buy, 'buy')
    return
end
if nargin < 3
    res = [];
end
better = say('materials_pick', suitable(part.kind));
if ~suits(part.kind, g)
    args = {};
    if any(strcmp(part.kind, {'gear', 'ring'}))
        c = gearLoad(res, part);
        if isempty(c)                      % the values every design of the app starts from
            S = gbd.arch.gearSteels();
            c = struct('sHlim', S(1).sHlim, 'sFlim', S(1).sFlim);
            if strcmp(part.kind, 'ring')
                c = struct('sHlim', 1250, 'sFlim', 420);       % rgb_inputs.m
            end
        end
        args = {c.sHlim, c.sFlim};
    end
    what = ['materials_is_' g.heat_class];
    if strcmp(g.heat_class, 'through') && g.core_HRC_lo >= 58
        what = 'materials_is_bearing';
    end
    msg = strcat(say(what, g.name), {' '}, say(['materials_class_' part.kind], args{:}));
    W(end + 1) = gbd.calc.warn(['materials_class_' part.kind], 'grade', 'warning', msg, better);
elseif strcmp(part.kind, 'shaft') && isfield(res, 'R') && isfield(res.R, 'in')
    need = res.R.in.shaft_su;
    if isnan(g.Rm_MPa)
        W(end + 1) = gbd.calc.warn('materials_unknown', 'grade', 'warning', ...
            say('materials_unknown', g.name, need), say('materials_unknown_action', need));
    elseif g.Rm_MPa < need - 1e-9
        W(end + 1) = gbd.calc.warn('materials_weak', 'grade', 'warning', ...
            say('materials_weak', g.name, g.Rm_MPa, need), say('materials_weak_action', need));
    end
end
end

function names = suitable(kind)
% The grades for a kind of part, with the treatment of its default grade: 'A, B, C'.
T = gbd.prod.data('default_grades');
first = gbd.prod.grade(T.grade(T.kind == string(kind)));
names = {first.name};
for id = reshape(cellstr(gbd.prod.grade().id), 1, [])
    g = gbd.prod.grade(id{1});
    if ~strcmp(g.id, first.id) && strcmp(g.heat_class, first.heat_class) && suits(kind, g)
        names{end + 1} = g.name; %#ok<AGROW>
    end
end
names = strjoin(names, ', ');
end

function t = say(key, varargin)
t = gbd.calc.shared.say(key, varargin{:});
end
