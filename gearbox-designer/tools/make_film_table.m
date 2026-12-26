function make_film_table()
%MAKE_FILM_TABLE Solves the film of the plain planet bearings and writes its table.
%   make_film_table() solves the Reynolds equation of the full journal bearing with
%   gbd.calc.plainbearing.characteristics at the relative widths B/D 0.25, 0.375, ...,
%   1.50 and its 22 relative eccentricities, and writes data/plain_film.csv: one row per
%   pair, columns BD;eps;So;beta_deg;fpsi;Q3 (all dimensionless but the attitude angle
%   beta_deg [°]; their meaning is that of gbd.calc.plainbearing.reynolds), numbers by
%   sprintf('%.12g') with a decimal point. The values are the app's own solution, taken
%   from no document. gbd.arch.stage.filmTable reads the file; the app never solves the
%   film in a design run. Run it from the repository root after gbd_setup when the solver
%   changes; it takes about a quarter of a minute.

root = fileparts(fileparts(mfilename('fullpath')));
lines = {'BD;eps;So;beta_deg;fpsi;Q3'};
for BD = 0.25:0.125:1.5
    K = gbd.calc.plainbearing.characteristics(BD);
    for k = 1:numel(K.eps)
        lines{end + 1} = sprintf('%.12g;%.12g;%.12g;%.12g;%.12g;%.12g', BD, K.eps(k), ...
            K.So(k), K.beta_deg(k), K.fpsi(k), K.Q3(k)); %#ok<AGROW>
    end
end
gbd.io.writeAtomic(fullfile(root, 'data', 'plain_film.csv'), [strjoin(lines, newline) newline]);
end
