function s = scaleText(x)
%SCALETEXT A scale as the sheet writes it: '1:2' for 0.5, '2:1' for 2.

s = sprintf('1:%g', 1 / x);
if x >= 1
    s = sprintf('%g:1', x);
end
end
