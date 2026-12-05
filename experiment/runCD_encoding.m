%-------------------------------------------------------------------------
% Script for a color change detection task (Encoding Phase - Single Trial)
% Based on Kirsten Adam's script (June 2014; updated July 2017)
% Updated to use conditions from designMatrix_VC
%-------------------------------------------------------------------------

function CD_trialData = runCD_encoding(screenData, iTrial, designMatrix_VC) 

warning('off','MATLAB:dispatcher:InexactMatch');
dbstop if error;
AssertOpenGL;
%%

win = {};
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

    % 0.8627  0.8627  0.8627;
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

% --- Data Structure Initialization (for a single trial) ---
CD_trialData = struct(...
    'setSize', NaN, ...
    'change', NaN, ...
    'response', NaN, ...
    'accuracy', NaN, ...
    'rt', NaN, ...
    'probeLoc', NaN(1, 2), ... % (x,y) coordinates
    'presentedColor', NaN, ... % color originally presented at the probed location
    'probeColor', NaN, ... % color presented during the actual probe test
    'itemLocs', [], ... % cell to store [x;y] for all items
    'itemColors', [] ... % cell to store color indices for all items
);

% --- Trial Conditions (for a single trial) ---
% Using values from designMatrix_VC for this single trial (assuming iTrial = 1)
% Make sure designMatrix_VC is defined and accessible in your MATLAB environment
nItems = designMatrix_VC(iTrial, 3); % Set size from column 5
change = designMatrix_VC(iTrial, 5); % Change condition (0 or 1) from column 6

% Store conditions in trialData struct
CD_trialData.setSize = nItems;
CD_trialData.change = change;

% --- Preferences ---
prefs = getPreferences(nItems); % Load experiment parameters

% --- Determine Stimulus Properties ---
colorIndex = randperm(size(win.colors,1)); % Random color indices
[xPos,yPos] = getStimLocs(prefs, win, nItems); % Get item locations
RECTS = [(xPos-prefs.stimSize/2); (yPos-prefs.stimSize/2); (xPos+prefs.stimSize/2); (yPos+prefs.stimSize/2)]; % Calculate rects

% Store item locations and colors and stimulus size and durations
CD_trialData.itemLocs = [xPos; yPos];
CD_trialData.itemColors = colorIndex(1:nItems);
CD_trialData.stimSize = prefs.stimSize;
CD_trialData.testDuration = prefs.testDuration;
CD_trialData.ITI = prefs.ITI;



if nItems ~= 0
    % Determine probe location and colors
    changeIndex = randperm(nItems);
    changeLocX = xPos(changeIndex(1));
    changeLocY = yPos(changeIndex(1));
    sColor = colorIndex(changeIndex(1)); % Original color at probe location
    dColors = Shuffle(colorIndex(~ismember(colorIndex, sColor))); % Different colors
    changeColor = dColors(1); % Color for change trials
    
    if change == 1
        testColor = changeColor;
    else
        testColor = sColor;
    end
    
    % Store probe info
    CD_trialData.probeColor = testColor;
    CD_trialData.probeLoc = [changeLocX, changeLocY];
    CD_trialData.presentedColor = sColor; % Actual color presented
    % --- Trial Events (Encoding) ---
    
    % Draw fixation
    Screen('FillRect', win.onScreen, win.gray);
    % Showing Fixation Cross  (random time: using interStimInterval_pBlock_pTrial)
    Screen('DrawLines', screenData.window, allCoords, lineWidthPix, screenData.black, screenData.center, 2); % Draw fixation cross
    [~, ISI_onset] = Screen('Flip', win.onScreen);
    WaitSecs('UntilTime', ISI_onset + prefs.ISI - 0.5*ifi);
    
    Screen('FillRect', win.onScreen, win.foreColor);
    Screen('DrawingFinished', win.onScreen);
    Screen('Flip', win.onScreen);
    WaitSecs(0.1);
    
    % Draw sample stimuli
    Screen('DrawLines', screenData.window, allCoords, lineWidthPix, screenData.black, screenData.center, 2); % Draw fixation cross
    Screen('FillRect', win.onScreen, win.colors(colorIndex(1:nItems),:)', RECTS);
    Screen('DrawingFinished', win.onScreen);
    Screen('Flip', win.onScreen);
    WaitSecs(prefs.stimulusDuration);
    
    % Draw blank screen (retention interval)
    Screen('FillRect', win.onScreen, win.foreColor);
    Screen('DrawLines', screenData.window, allCoords, lineWidthPix, screenData.black, screenData.center, 2); % Draw fixation cross
    Screen('DrawingFinished', win.onScreen);
    Screen('Flip', win.onScreen);
    WaitSecs(prefs.retentionInterval);
else
    % Draw fixation
    Screen('FillRect', win.onScreen, win.gray);
    % Showing Fixation Cross  (random time: using interStimInterval_pBlock_pTrial)
    Screen('DrawLines', screenData.window, allCoords, lineWidthPix, screenData.black, screenData.center, 2); % Draw fixation cross
    [~, ISI_onset] = Screen('Flip', win.onScreen);
    WaitSecs('UntilTime', ISI_onset + prefs.noLoadDuration - 0.5*ifi);
    
end
% --- End of Encoding Phase for this trial ---
% Save the trial data so the test script can load it.
% Assuming p.subNum is set by setup_screen
assignin('base', 'CD_trialData', CD_trialData);


%%
% --- Helper Functions (Included for completeness, can be separate) ---

function prefs = getPreferences(setSizes)
    % Defines experiment parameters (simplified for single trial example)
    prefs.numBlocks = 1; % Only one block
    prefs.nTrialsPerCondition = 1; % Only one trial
    % setSizes and change values will come from designMatrix_VC
    prefs.setSizes = setSizes; % Keep for getStimLocs, but actual size comes from matrix
    prefs.change = [0,1]; % Keep for logic, but actual condition comes from matrix
    prefs.retentionInterval = 1.000;
    prefs.stimulusDuration = .250;
    prefs.ITI = 1.000;
    prefs.ISI = 0.5;
    prefs.breakLength = 0; % No breaks in single trial
    prefs.stimSize = 80;
    prefs.minDist = prefs.stimSize * 1.5;
    prefs.fixationSize = 6;
    prefs.noLoadDuration = prefs.ISI+prefs.stimulusDuration+prefs.retentionInterval;
    prefs.testDuration = 3;
end

%%


function [xPos,yPos] = getStimLocs(prefs,win,nItems)
    % Calculates stimulus locations ensuring minimum distance
    xCoords = [linspace((win.foreRect(1)+prefs.stimSize),win.centerX-prefs.stimSize,300); linspace(win.centerX+prefs.stimSize,(win.foreRect(3)-prefs.stimSize),300)];
    yCoords = [linspace((win.foreRect(2)+prefs.stimSize),win.centerY-prefs.stimSize,300); linspace(win.centerY+prefs.stimSize,(win.foreRect(4)-prefs.stimSize),300)];
    xLocInd = randperm(size(xCoords,2)); yLocInd = randperm(size(yCoords,2));



    % Simplified location logic (original script had detailed logic for different nItems)
    % This basic version just picks random locations, you might want to
    % reimplement the distance check if needed.
    xPos = NaN(1, nItems);
    yPos = NaN(1, nItems);
    if nItems == 2
        % One left, one right
        xPos = [xCoords(1, xLocInd(1)), xCoords(2, xLocInd(2))];
        yPos = [yCoords(randi(2), yLocInd(1)), yCoords(randi(2), yLocInd(2))];

    elseif nItems == 4
        % One per quadrant
        xPos = [xCoords(1, xLocInd(1)), xCoords(2, xLocInd(2)), xCoords(1, xLocInd(3)), xCoords(2, xLocInd(4))];
        yPos = [yCoords(1, yLocInd(1)), yCoords(1, yLocInd(2)), yCoords(2, yLocInd(3)), yCoords(2, yLocInd(4))];
    end
    % Note: The original getStimLocs had complex logic to ensure minimum
    % distance and balanced quadrant presentation. This simplified version
    % does not include that. You may need to add it back if required.
end
end
