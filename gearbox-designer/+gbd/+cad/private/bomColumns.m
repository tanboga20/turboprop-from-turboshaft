function [names, heads, numeric] = bomColumns(which, lang)
%BOMCOLUMNS The columns of the parts list ('list') and of the product tree ('tree').
%   [names, heads, numeric] = bomColumns(which, lang): the variables of the tables of
%   gbd.cad.bom and gbd.cad.bomTree that go into the files, in their order, their headings
%   in lang and whether they hold numbers. Shared by gbd.cad.writeBom and gbd.cad.readBom.

if strcmp(which, 'list')
    names = {'sira', 'part_no', 'name', 'qty', 'material', 'make_buy', 'mass_each_kg', ...
        'mass_readback_kg', 'mass_total_kg', 'mfg_type', 'mfg_evidence', 'mfg_basis', 'source', 'file'};
else
    names = {'position', 'level', 'part_no', 'name', 'qty', 'mass_total_kg', 'note'};
end
heads = cellfun(@(n) gbd.ui.str(['cadbom_' which '_' n], lang), names, 'UniformOutput', false);
numeric = ismember(names, {'sira', 'level', 'qty', 'mass_each_kg', 'mass_readback_kg', 'mass_total_kg'});
end
