function largeScreen()
%LARGESCREEN A screen that holds the window of the screenshots.
%   largeScreen() does nothing on a screen of at least 1440 x 800 pixels. Windows cuts a
%   window to the size of the screen, also a hidden one, and the machines of GitHub start
%   with 1024 x 768: there (environment variable GITHUB_ACTIONS) the screen is set to
%   1920 x 1080. On any other computer a smaller screen is the error gbman:screen; the
%   setting of a user is never changed.

LEAST = [1440 800];
screen = get(groot, 'ScreenSize');
if all(screen(3:4) >= LEAST)
    return
end
if strcmp(getenv('GITHUB_ACTIONS'), 'true')
    system(['powershell -NoProfile -Command "Set-DisplayResolution -Width 1920 -Height 1080 -Force; ' ...
        'Start-Sleep -Seconds 2"']);
    screen = get(groot, 'ScreenSize');
end
if any(screen(3:4) < LEAST)
    error('gbman:screen', 'The screenshots need a screen of %d x %d pixels; this one has %d x %d.', LEAST, screen(3:4));
end
end
