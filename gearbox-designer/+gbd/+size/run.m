function res = run(src, varargin)
%RUN A design as the app shows it: found, and then made to agree with its own temperatures.
%   res = gbd.size.run(src, ...) is gbd.run(src, ...) followed by gbd.size.settle: the shafts,
%   bearings and oil of the design are those its temperatures ask for. Every place that shows the
%   mass of a design uses it, so the pages, the comparisons and the report name one mass. The
%   options are those of gbd.run; 'Progress' also gets the words of the settling. A run without a design
%   comes back as gbd.run gave it.

res = gbd.run(src, varargin{:});
if ~res.ok
    return
end
at = find(strcmpi(varargin(1:2:end), 'Progress'), 1);
progress = [];
if ~isempty(at)
    progress = varargin{2 * at};
end
res = gbd.size.settle(res, progress);
end
