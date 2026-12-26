function commaTicks(fig)
%COMMATICKS The numbers at the axes of a drawing with a decimal comma.
%   gbd.report.doc.commaTicks(fig) writes them so in every axes of the figure fig that has
%   numbers with a decimal point, on both sides of one with two vertical axes. Such an axis
%   keeps the numbers it has now: the drawing has its final size and limits. An axis with a
%   common factor (x 10^5) gets whole numbers instead, as MATLAB leaves the factor out beside
%   numbers written by hand. An axis with words of its own stays as it is.

drawnow
for a = reshape(findobj(fig, 'Type', 'axes'), 1, [])
    for r = [{a.XAxis, a.ZAxis}, num2cell(reshape(a.YAxis, 1, []))]
        if isa(r{1}, 'matlab.graphics.axis.decorator.NumericRuler') && strcmp(r{1}.TickLabelsMode, 'auto')
            withComma(r{1});
        end
    end
end
end

function withComma(r)
if hasPoint(r) && strcmp(r.Scale, 'linear') && r.Exponent ~= 0
    r.Exponent = 0;
    drawnow
end
if hasPoint(r)
    r.TickValuesMode = 'manual';
    r.TickLabels = strrep(cellstr(r.TickLabels), '.', ',');
end
end

function tf = hasPoint(r)
tf = any(contains(cellstr(r.TickLabels), '.'));
end
