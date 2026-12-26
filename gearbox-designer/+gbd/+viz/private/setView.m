function setView(ax)
%SETVIEW The camera, lighting and axes of the 3-D views, after a drawing.
%   setView(ax) gives the axes ax of a finished drawing equal axes without ticks, the
%   view from the propeller side and slightly from above (view(35, 18)), gouraud
%   lighting with a headlight and a second light, no clipping, and releases its hold.

axis(ax, 'equal');
axis(ax, 'off');
view(ax, 35, 18);
lighting(ax, 'gouraud');
camlight(ax, 'headlight');
camlight(ax, 60, 30);
ax.Clipping = 'off';
hold(ax, 'off');
end
