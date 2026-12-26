function [in, sel] = apply(in, S)
%APPLY The materials of a design: chosen, and their values put into the inputs of the run.
%   [in, sel] = gbd.mat.apply(in, S): in the inputs gbd.arch.baseInputs has built so far, S its struct
%   of the values of the registry. sel is the choice for each part (gbd.mat.choose), and in
%   gets its values (gbd.mat.put). Without the inputs mat_... in S nothing is chosen: in stays as it
%   is and sel is struct().

sel = gbd.mat.choose(S);
mat = struct();
for p = reshape(fieldnames(sel), 1, [])
    mat.(p{1}) = sel.(p{1}).grade;
end
in = gbd.mat.put(in, mat);
end
