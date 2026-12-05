function fixationCross(crossTime, screenData)
    %show cross for time
    % dimensions
    fixCrossDimPix = 10; % size of the arms of our fixation cross
    allCoords = [[-fixCrossDimPix fixCrossDimPix 0 0];[0 0 -fixCrossDimPix...
        fixCrossDimPix]]; % Coordinates for the fixation cross
    lineWidthPix = 3; % line width for our fixation cross

    % Showing Fixation Cross  (random time: using interStimInterval_pBlock_pTrial)
    Screen('DrawLines', screenData.window, allCoords, lineWidthPix, screenData.black, screenData.center, 2); % Draw fixation cross
    Screen('Flip', screenData.window);
    WaitSecs(crossTime); % Wait for random duration between 900ms and 1200ms
end