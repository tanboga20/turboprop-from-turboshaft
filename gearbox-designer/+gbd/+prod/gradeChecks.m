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
%                              the ring), which the message gives. A nitrided ring does not
%                              suit a design whose ring was computed carburized
%     materials_no_route       a carrier with a carburized or nitrided surface: the app has no
%                              route for it
%     materials_weak           a shaft whose tensile strength is below the design's
%     materials_unknown        a shaft of a grade without a tensile strength in the catalogue
%     materials_other          (info) the grade suits, but the design was computed in another
%                              one (part.grade), and only the production plan takes this one
%   Each action names the grades of the catalogue that suit. A bought part has no warnings:
%   its maker chooses the material.

W = gbd.calc.warn();
if strcmp(part.make_buy, 'buy')
    return
end
if nargin < 3
    res = [];
end
better = say('materials_pick', suitable(part));
nitrided = strcmp(part.kind, 'ring') && strcmp(g.heat_class, 'nitride') && isfield(res, 'R') ...
    && strcmp(gbd.arch.stage.ringSteel(res.R.in), 'case');       % the design took the class of a carburized ring
if ~suits(part.kind, g) || nitrided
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
    why = ['materials_class_' part.kind];
    if strcmp(part.kind, 'carrier') && any(strcmp(g.heat_class, {'carburize', 'nitride'}))
        why = 'materials_no_route';
    end
    msg = strcat(say(what, g.name), {' '}, say(why, args{:}));
    W(end + 1) = gbd.calc.warn(why, 'grade', 'warning', msg, better);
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
own = part.grade;
if isempty(W) && ~isempty(own) && ~strcmp(own, g.id)
    W(end + 1) = gbd.calc.warn('materials_other', 'grade', 'info', ...
        say('materials_other', char(gbd.mat.grade(own).name_en), g.name), say('materials_other_action'));
end
end

function names = suitable(part)
% The grades for a part with the treatment of the one the design gave it: 'A, B, C'. Without such a
% grade, or when it does not suit the part, that of the one its kind has without a design. A casting is aged in one of three ways.
kind = part.kind;
id = part.grade;
if isempty(id) || ~suits(kind, gbd.prod.grade(id))
    id = gbd.mat.today(kind);
end
first = gbd.prod.grade(id);
names = {first.name};
for id = reshape(cellstr(gbd.prod.grade().id), 1, [])
    g = gbd.prod.grade(id{1});
    if ~strcmp(g.id, first.id) && (strcmp(g.heat_class, first.heat_class) || strcmp(kind, 'housing')) && suits(kind, g)
        names{end + 1} = g.name; %#ok<AGROW>
    end
end
names = strjoin(names, ', ');
end

function t = say(key, varargin)
t = gbd.calc.shared.say(key, varargin{:});
end
