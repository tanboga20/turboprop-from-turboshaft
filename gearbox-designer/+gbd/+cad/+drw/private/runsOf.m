function r = runsOf(on)
%RUNSOF The runs of true in a list: rows [first last].
on = [false; on(:); false];
r = [find(diff(on) == 1), find(diff(on) == -1) - 1];
end
