function c = lit()
%LIT The surface lighting of the 3-D views, as name-value pairs.
%   c = lit() gives the lighting options of every surface and patch the drawings of
%   gbd.viz draw (gouraud lighting with its ambient, diffuse and specular strengths).

c = {'FaceLighting', 'gouraud', 'AmbientStrength', 0.45, 'DiffuseStrength', 0.75, ...
    'SpecularStrength', 0.35};
end
