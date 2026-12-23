function k = shown(M)
%SHOWN The entities of a drawing on visible layers, as rows of M.entities (1xK).
visible = {M.layers([M.layers.visible]).name};
k = find(ismember({M.entities.layer}, visible));
end
