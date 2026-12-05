%Busenur Akbas & Nurullah May 2025

function window = setup_screen(PsychDef, debugmode, screenPreference)

%% Clear the workspace and the screengre
% sca;
% close all; clear all; %%cleans the function input
% clearvars
dbstop if error; % open the debugger if there is an error

%% decisions for the current experiment
%% Randomize
rng shuffle; rand_seed = rand; %randomize everything and save the index
%% get the subject number
%clc;
prompt = {'Subject Number','Age','Gender','Handedness'}; % What info do we want from the subject?
box = inputdlg(prompt, 'Enter Subject Information', 1); % Create the GUI
if length(box) == 4   % simple check for enough input, otherwise bail
    SbjNo = str2double(box{1});
    Age = num2str(box{2});
    Gender = num2str(box{3});
    Handedness = num2str(box{4});

else
    return;
end
StartEndTotalTime(1) = GetSecs; % Save exp start time

%% Default settings for setting up Psychtoolbox
PsychDefaultSetup(PsychDef);
screens = Screen('Screens'); % Get the screen numbers
screenNumber = max(screens); % Set the screen number
white = WhiteIndex(screenNumber); % Set white index
black = BlackIndex(screenNumber); % Set black index
Screen('Preference', 'SkipSyncTests', screenPreference); % skip for testing %normally 0 
Screen('Preference', 'DefaultFontSize', 30);% Set font size
grey = white / 2;
darkBlue= [27 0 146]/255;
green= [26 255 26]/255;

if debugmode == 1
    [window, windowRect] = PsychImaging('OpenWindow', screenNumber, grey, ...
        [100 100 800 600], [], [], [], [], [], kPsychGUIWindow);
else
    [window, windowRect] = PsychImaging('OpenWindow', screenNumber, grey);
    ListenChar(2); % to prevent writing to matlab
    HideCursor;

end

DisP.resolution = windowRect(3:4); % get the screen resolution for angle2pix conversion

[screenXpixels, screenYpixels] = Screen('WindowSize', window); % get the pixel numbers
[xCenter, yCenter] = RectCenter(windowRect); % Get the center coordinate of the window
yPos = yCenter / 2 - 100;

Screen('BlendFunction', window, GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA);
ifi = Screen('GetFlipInterval', window); % get the flip interval


%% tweaks for keyboards
KbName('UnifyKeyNames'); % one common naming scheme for all operating systems

% Save variables for use in other scripts
screenData = {};
screenData.window = window;
screenData.black = black;
screenData.white = white;
screenData.center= [xCenter, yCenter];
screenData.screenXpixels = screenXpixels;
screenData.screenYpixels = screenYpixels;
screenData.yPos= yPos;
screenData.ESC= KbName('ESCAPE');
screenData.A = KbName('a');
screenData.D = KbName('d');
screenData.SPACE = KbName('Space');
screenData.P = KbName('p');
screenData.green = green;
screenData.darkBlue = darkBlue;
screenData.grey = grey;
screenData.windowRect = windowRect;
screenData.ifi = ifi;
screenData.StartEndTotalTime = StartEndTotalTime;

sbjInfo = {};
sbjInfo.SbjNo = SbjNo;
sbjInfo.Age = Age;
sbjInfo.Gender = Gender;
sbjInfo.Handedness = Handedness;



assignin('base', 'screenData', screenData);
assignin('base', 'sbjInfo', sbjInfo);

%% Push variables to base workspace
assignin('base', 'rand_seed', rand_seed);
assignin('base', 'white', white);
assignin('base', 'black', black);
assignin('base', 'grey', grey);
assignin('base', 'green', green);
assignin('base', 'xCenter', xCenter);
assignin('base', 'yCenter', yCenter);
assignin('base', 'screenXpixels', screenXpixels);
assignin('base', 'screenYpixels', screenYpixels);
assignin('base', 'ifi', ifi);
assignin('base', 'window', window);
assignin('base', 'windowRect', windowRect);

assignin('base', 'SbjNo', SbjNo);
assignin('base', 'Age', Age);
assignin('base', 'Gender', Gender);
assignin('base', 'Handedness', Handedness);

end