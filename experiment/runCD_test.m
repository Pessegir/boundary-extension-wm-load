%-------------------------------------------------------------------------
% Script for a color change detection task (Test Phase - Single Trial)
% To be run AFTER Run_ChangeDetection_Encoding_SingleTrial
%-------------------------------------------------------------------------

function [] = runCD_test(CD_trialData, screenData)

win = {};
window = screenData.window;

% Colors
win.black = screenData.black;
win.white = screenData.white;
win.gray = screenData.grey;
win.backColor = win.gray;
win.foreColor = win.gray;
win.colors_9 = [
    0.7843  0.3922  0.3922;    % Muted Red / Salmon
    0.3922  0.7843  0.3922;    % Muted Green
    0.3922  0.3922  0.7843;    % Muted Blue / Periwinkle
    0.7843  0.7843  0.4706;    % Khaki / Olive Yellow
    0.7843  0.5882  0.7843;    % Lavender / Light Purple
    0.4706  0.7843  0.7843;    % Cyan / Teal
    0.5451  0.2706  0.0745;    % Warm Brown (new)
    0.900779048364118	0.0801847824760330	0.224681039623538;   % Soft Orange (new)
    0.9412  0.7059  0.4706     % Light Orange / Peach
];
win.colors = win.colors_9; % Use the 9 colors
win.fontsize = 24;
win.screenX = screenData.screenXpixels;
win.screenY = screenData.screenYpixels;
win.onScreen = screenData.window;
win.centerX = screenData.center(1);
win.centerY = screenData.center(2);
ifi = screenData.ifi;

%win.screenRect = [0 0 win.screenX win.screenY];
win.screenRect = screenData.windowRect;
win.foreRect = [0 0 700 700];
win.foreRect = CenterRect(win.foreRect, win.screenRect);

% Fixation cross parameters
fixCrossDimPix = 10; % size of the arms of our fixation cross
allCoords = [[-fixCrossDimPix fixCrossDimPix 0 0];[0 0 -fixCrossDimPix...
    fixCrossDimPix]]; % Coordinates for the fixation cross
lineWidthPix = 3; % line width for our fixation cross
%%

% --- Key Setup ---
KbName('UnifyKeyNames');
escape = KbName('ESCAPE');
prefs.changeKey = KbName('d');
prefs.nochangeKey = KbName('a');

prefs.stimSize = CD_trialData.stimSize;
prefs.testDuration = CD_trialData.testDuration;
prefs.ITI = CD_trialData.ITI;

% Draw test probe
%Screen('FillRect', win.onScreen, win.foreColor);
%Screen('DrawLines', screenData.window, allCoords, lineWidthPix, screenData.black, screenData.center, 2); % Draw fixation cross
% Use probe location and color loaded from CD_trialData
probeLoc = CD_trialData.probeLoc;
testColor = CD_trialData.probeColor;
Screen('DrawLines', screenData.window, allCoords, lineWidthPix, screenData.black, screenData.center, 2); % Draw fixation cross
Screen('FillRect', win.onScreen, win.colors(testColor,:)', ...
    [(probeLoc(1)-prefs.stimSize/2), (probeLoc(2)-prefs.stimSize/2), ...
     (probeLoc(1)+prefs.stimSize/2), (probeLoc(2)+prefs.stimSize/2)]);
Screen('DrawingFinished', win.onScreen);
[~, CDtest_onset] = Screen('Flip', win.onScreen);
%%%WaitSecs('UntilTime', CDtest_onset + prefs.testDuration - 0.5*ifi);

rtStart = CDtest_onset;
cdDuration = prefs.testDuration;  % zaman sınırı (saniye)

responded = false;

while 1
    [keyIsDown, secs, keyCode] = KbCheck;
    
    % Zaman sınırını kontrol et
    if (secs - rtStart) > cdDuration
        CD_trialData.response = NaN; % Yanıt gelmedi
        rtEnd = rtStart + cdDuration;
        responded = false;
        break;
    end

    if keyIsDown
        if keyCode(escape) % Abort on escape
            ListenChar(0);
            return;
        end
        kp = find(keyCode);
        kp = kp(1); % Handle multiple key presses
        if kp == prefs.changeKey || kp == prefs.nochangeKey
            CD_trialData.response = kp; % Store response
            rtEnd = GetSecs;
            responded = true;
            break;
        end
    end
end

% Zaman dolduysa ekrana mesaj göster
if ~responded
    window = screenData.window;
    yPos = screenData.yPos;
    DrawFormattedText(window, 'Reply faster!', 'center', yPos, [0 0 0]);  % siyah renk
    Screen('Flip', window);
    WaitSecs(1);  % 1 saniye göster
end


% Blank screen after response
Screen('FillRect', win.onScreen, win.foreColor);
Screen('DrawingFinished', win.onScreen);
[~, ITI_onset] = Screen('Flip', win.onScreen);
WaitSecs('UntilTime', ITI_onset + prefs.ITI - 0.5*ifi);

% Store RT
CD_trialData.rt = rtEnd - rtStart;

% Check accuracy
feedback_correct = 'Correct!';
feedback_incorrect = 'Incorrect!';
change = CD_trialData.change;
if change == 1
    if CD_trialData.response == prefs.changeKey
        CD_trialData.accuracy = 1;
        DrawFormattedText(window, feedback_correct, 'center', 'center', win.black);
    else
        CD_trialData.accuracy = 0;
        DrawFormattedText(window, feedback_incorrect, 'center', 'center', win.black);
    end
else
    if CD_trialData.response == prefs.nochangeKey
        CD_trialData.accuracy = 1;
        DrawFormattedText(window, feedback_correct, 'center', 'center', win.black);
    else
        CD_trialData.accuracy = 0;
        DrawFormattedText(window, feedback_incorrect, 'center', 'center', win.black);
    end
end
Screen('Flip', window);
WaitSecs(1);  % 1 saniye göster
assignin('base', 'CD_trialData', CD_trialData);

end



