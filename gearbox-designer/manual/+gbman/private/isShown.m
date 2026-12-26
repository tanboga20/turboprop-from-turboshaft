function tf = isShown(h)
%ISSHOWN Whether a component and everything around it is visible (its figure aside).

tf = true;
while tf && ~isempty(h) && ~isa(h, 'matlab.ui.Figure')
    tf = ~isprop(h, 'Visible') || strcmp(char(h.Visible), 'on');
    h = h.Parent;
end
end
