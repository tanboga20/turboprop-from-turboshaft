function reg = todayMaterials(reg)
%TODAYMATERIALS Sets the materials the app took for the main parts before it chose them.
%   reg = todayMaterials(reg) sets the inputs mat_gear, mat_ring, ... of the registry reg (or of
%   the struct of its values) to those of data/materials/components.csv (column today), as
%   gbd.lib.studyCase has them. For the tests that hold numbers from before the choice: they
%   show that nothing else moved them.
%
%   Shared helper of the tests (not a test itself).

C = gbd.mat.data('components');
for p = gbd.mat.inputs()
    v = strrep(char(C.today(C.id == p.part)), '-', '_');
    if isstruct(reg)
        reg.(p.id) = v;
    else
        reg.set(p.id, v);
    end
end
end
