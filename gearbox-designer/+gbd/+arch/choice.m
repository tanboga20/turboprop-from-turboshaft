function ch = choice(res, L, goal, varargin)
%CHOICE One design of a search as a choice, from which gbd.run builds it again.
%   ch = gbd.arch.choice(res, L, goal)
%   ch = gbd.arch.choice(res, L, goal, 'Stage', st, 'Detail', d, 'Why', {tr, en}, 'Arch', code)
%
%   res is a result of gbd.run, L one of the designs of its search (an element of
%   res.R.designs, or a design gbd.goal.search found for the inputs of res) and goal the
%   goal it was found for ('mass', 'efficiency', ..., gbd.goal.catalog; '' for a design the
%   user picked). gbd.run(reg, 'Choice', ch) then does not search: it builds this design
%   with the code that sizes every design and describes it as the result of the run. ch is
%   what a project file keeps (texts, numbers and structs only):
%     goal     the goal
%     arch     the code of its architecture ('M1'); res.arch unless 'Arch' names another
%     teeth    its tooth counts, the fields the architecture names: z1 z2 (M0), z1 z2 zs zp
%              N (M1), zs1 zp1 N1 zs2 zp2 N2 (M2), z1 z2 z3 z4 (M3), zs zp N (M4)
%     stage    1xS struct, one per stage from the input: mn, the module [mm]; psi, the face
%              width ratio; KHb, the face load factor the stage is rated with. 'Stage' gives
%              them; else those of L (L.stage, gbd.goal.everyWidth), or mn is that of L, psi and
%              KHb those res was sized with
%     detail   the measures of its details (res.detail of gbd.run); struct() for none
%     inputs   every input of the design as text, by which a later run sees that the choice
%              was made with other inputs (gbd.arch.readChoice)
%     why_tr, why_en   why it was chosen; '' for none
%   Error gbd:arch:choice for an architecture without a choice.

p = inputParser;
p.FunctionName = 'gbd.arch.choice';
p.addParameter('Stage', []);
p.addParameter('Detail', struct());
p.addParameter('Why', {'', ''});
p.addParameter('Arch', res.arch);
p.parse(varargin{:});
o = p.Results;
[teeth, mn] = teethOf(char(o.Arch), L);
st = o.Stage;
if isempty(st)
    psi = [res.R.in.psi1, res.R.in.psi2];       % the same for every stage of the ordinary search
    KHb = repmat(res.R.in.f.KHb, 1, 2);
    if isfield(L, 'stage')                      % found by the search over every width
        [psi, KHb] = deal([L.stage.psi], [L.stage.KHb]);
    elseif isfield(res.R.in, 'stage')
        psi = [res.R.in.stage.psi];
        KHb = [res.R.in.stage.KHb];
    end
    st = struct('mn', num2cell(mn), 'psi', num2cell(psi(1:numel(mn))), 'KHb', num2cell(KHb(1:numel(mn))));
end
ch = struct('goal', char(goal), 'arch', char(o.Arch), 'teeth', teeth, 'stage', st, 'detail', o.Detail, ...
    'inputs', gbd.arch.inputTexts(res.params), 'why_tr', o.Why{1}, 'why_en', o.Why{2});
end

function [t, mn] = teethOf(arch, L)
% The tooth counts of the design L of architecture arch and the modules of its stages.
switch arch
    case 'M0'
        t = struct('z1', L.t.z1, 'z2', L.t.z2);
        mn = L.s.mn;
    case 'M1'
        t = struct('z1', L.t.z1, 'z2', L.t.z2, 'zs', L.t.zs, 'zp', L.t.zp, 'N', L.t.N);
        mn = [L.s1.mn, L.s2.m];
    case 'M2'
        t = struct('zs1', L.t1.zs, 'zp1', L.t1.zp, 'N1', L.t1.N, 'zs2', L.t2.zs, 'zp2', L.t2.zp, 'N2', L.t2.N);
        mn = [L.s1.m, L.s2.m];
    case 'M3'
        t = struct('z1', L.t.z1, 'z2', L.t.z2, 'z3', L.t.z3, 'z4', L.t.z4);
        mn = [L.s1.mn, L.s2.mn];
    case 'M4'
        t = struct('zs', L.t.zs, 'zp', L.t.zp, 'N', L.t.N);
        mn = L.s.m;
    otherwise
        error('gbd:arch:choice', 'A design of the architecture "%s" cannot be chosen.', arch);
end
end
