function A = analyses(id)
%ANALYSES The finite element analyses of the FEA page, in the order of its cards.
%   A = gbd.fea.analyses() is a struct array with the fields
%     id       the calculator, gbd.calc.<id>
%     tool     its page, a tool of gbd.tools.catalog
%     needs    the toolbox it cannot do without (gbd.calc.shared.toolbox), '' for none
%     picture  which of its drawings stands on the card
%     data     the files of the app its numbers and its texts come from, beside its code:
%              a change of one of them makes the stored results old (gbd.fea.fingerprint)
%   A = gbd.fea.analyses(id) is the one of that id.

own = @(id) {['data/strings/' id '.csv']};
A = cell2struct({ ...
    'toothfea',     'pde', 1, own('toothfea')
    'carrierfea',   'pde', 1, own('carrierfea')
    'housingfea',   '',    1, own('housingfea')
    'housingtherm', '',    1, own('housingtherm')
    'torsion',      '',    1, own('torsion')}, {'id', 'needs', 'picture', 'data'}, 2).';
for k = 1:numel(A)
    A(k).tool = ['advanced.' A(k).id];
end
if nargin > 0
    A = A(strcmp({A.id}, id));
    if isempty(A)
        error('gbd:fea:analysis', 'There is no finite element analysis "%s".', id);
    end
end
end
