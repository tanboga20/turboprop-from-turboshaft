function [top, bottom] = twoAxes(ax)
%TWOAXES Two axes one above the other for a drawing of two curves over one x axis.
%   [top, bottom] = gbd.calc.shared.twoAxes(ax) takes the axes ax a drawing was given:
%   ax becomes the upper one and a second axes is added under it; their x limits move
%   together. ax fills the cell of a grid of one cell (the page of a tool) or a figure (the
%   report). Not yyaxis: the curve of its left axis was missing in a window of the app on
%   a computer with software graphics (R2023b Update 11).

top = ax;
if isa(ax.Parent, 'matlab.ui.container.GridLayout')
    ax.Parent.RowHeight = {'1x', '1x'};
    bottom = uiaxes(ax.Parent);
    bottom.Layout.Row = 2;
else
    top.Position = [0.08 0.58 0.88 0.35];
    bottom = axes('Parent', ax.Parent, 'Position', [0.08 0.10 0.88 0.35]);
end
linkaxes([top, bottom], 'x');
end
