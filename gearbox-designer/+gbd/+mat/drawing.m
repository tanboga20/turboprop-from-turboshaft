function svg = drawing(part, id)
%DRAWING A material as a picture for its card at the input.
%   svg = gbd.mat.drawing(part, id) for a part of gbd.mat.inputs and a grade of gbd.mat.data('grades')
%   is an SVG of 160 x 100 in the look of the other cards (gbd.ui.choiceCards): on the left the part,
%   on the right three bars in blue, how heavy the metal is (density), how much it carries (yield
%   strength) and how hot it may get (gbd.mat.highest). The full height is the largest value among the grades
%   of this part. A value nobody gives is an empty bar with a question mark. id 'auto' shows the bars
%   empty: the app chooses.

FULL = 64;                                            % the height of the longest bar
FOOT = 76;
p = gbd.mat.inputs();
p = p(strcmp({p.part}, part));
own = zeros(1, 3);
if ~strcmp(id, 'auto')
    own = worth(id);
end
most = max(cell2mat(cellfun(@worth, p.grades(:), 'UniformOutput', false)), [], 1);
s = shape(part);
x = [94, 116, 138];
for k = 1:3
    h = FULL * own(k) / most(k);
    if strcmp(id, 'auto') || isnan(h)
        s = [s sprintf('<rect class="line" stroke-dasharray="3 3" x="%g" y="%g" width="15" height="%g"/>', x(k), FOOT - FULL, FULL)]; %#ok<AGROW>
        if isnan(h)
            s = [s sprintf('<text x="%g" y="%g" text-anchor="middle" font-size="16">?</text>', x(k) + 7.5, FOOT - FULL / 2 + 5)]; %#ok<AGROW>
        end
    else
        s = [s sprintf('<rect class="key" x="%g" y="%.2f" width="15" height="%.2f"/>', x(k), FOOT - h, h)]; %#ok<AGROW>
    end
end
s = [s '<path class="line" d="M90 76L157 76"/>' ...
    '<path class="line" d="M95 95L97.5 86L105.5 86L108 95Z"/><circle class="line" cx="101.5" cy="83.7" r="2.2"/>' ...        % a weight
    '<path class="line" d="M116 90L131 90M119.5 86.5L116 90L119.5 93.5M127.5 86.5L131 90L127.5 93.5"/>' ...                % a pull
    '<path class="line" d="M144 90V82.5A1.7 1.7 0 0 1 147.4 82.5V90A3.4 3.4 0 1 1 144 90Z"/>'];                            % a thermometer
svg = ['<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 160 100"><style>.cut{fill:#dbe3ed;stroke:#1d2733;stroke-width:1.1}' ...
    '.key{fill:#9cc3ef;stroke:#1b5ca8;stroke-width:1.5}.h1{stroke:none;fill:url(#h1)}.line{fill:none;stroke:#1d2733;stroke-width:1.1}' ...
    '</style><defs><pattern id="h1" width="4.6" height="4.6" patternUnits="userSpaceOnUse" patternTransform="rotate(45)">' ...
    '<path d="M0 0V4.6" stroke="#8592a3" stroke-width=".9"/></pattern></defs>' s '</svg>'];
end

function v = worth(id)
v = [gbd.mat.value(id, 'rho', 20), gbd.mat.value(id, 'Rp02', 20), gbd.mat.highest(id)];
if isnan(v(1)) && strcmp(gbd.mat.grade(id).family, 'steel')
    v(1) = gbd.mat.value('4340', 'rho', 20);
end
end

function s = shape(part)
% The part, 80 wide and 90 high. A section is hatched.
hatched = @(d) ['<path class="cut" d="' d '"/><path class="h1" d="' d '"/>'];
box = @(x, y, w, h) sprintf('M%g %gH%gV%gH%gZ', x, y, x + w, y + h, x);
ring = @(x, y, r) sprintf('M%g %gA%g %g 0 1 0 %g %gA%g %g 0 1 0 %g %gZ', x - r, y, r, r, x + r, y, r, r, x - r, y);
switch part
    case 'gear'
        s = hatched('M4 96V56H20C26 55 27 51 28 45C30 32 35 20 38 12H46C49 20 54 32 56 45C57 51 58 55 64 56H80V96Z');
    case 'ring'
        n = 24;
        a = (0:4 * n - 1) * 2 * pi / (4 * n);
        r = 28 - 5 * (mod(0:4 * n - 1, 4) < 2);
        s = ['<path class="cut" fill-rule="evenodd" d="' ring(42, 50, 37) sprintf('%s%.1f %.1f', 'M', 42 + r(1), 50) ...
            sprintf('L%.1f %.1f', [42 + r(2:end) .* cos(a(2:end)); 50 + r(2:end) .* sin(a(2:end))]) 'Z"/>'];
    case 'pin'
        s = [hatched(box(8, 30, 68, 13)) hatched(box(8, 57, 68, 13)) ...
            '<path class="line" d="M8 43V57M76 43V57"/><path class="line" stroke-dasharray="9 3 2 3" d="M2 50H82"/>'];
    case 'shaft'
        s = ['<path class="cut" d="M4 40H22V32H46V24H60V32H72V40H80V60H72V68H60V76H46V68H22V60H4Z"/>' ...
            '<path class="line" d="M22 40V60M46 32V68M60 32V68M72 40V60"/><path class="line" stroke-dasharray="9 3 2 3" d="M0 50H84"/>'];
    case 'carrier'
        holes = arrayfun(@(t) ring(42 + 24 * cosd(t), 50 + 24 * sind(t), 7.5), 45:90:315, 'UniformOutput', false);
        s = ['<path class="cut" fill-rule="evenodd" d="' ring(42, 50, 37) ring(42, 50, 10) holes{:} '"/>'];
    case 'housing'
        s = [hatched('M6 92V84H14V34C14 18 26 8 42 8C58 8 70 18 70 34V84H78V92H62V34C62 23 54 16 42 16C30 16 22 23 22 34V92Z') ...
            '<path class="line" d="M22 92H62"/>'];
    otherwise                                         % a bearing
        s = [hatched(box(16, 10, 52, 22)) hatched(box(16, 68, 52, 22)) '<circle class="cut" cx="42" cy="50" r="22"/>'];
end
end
