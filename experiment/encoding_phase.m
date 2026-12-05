
% Parameters
%ISI
ISI = 1;
ITI = 1.5;

% memory display duration
obj_duration = 3; 


disp("encoding_phase");

if iBlock==1
   welcomeText1(screenData);
elseif iBlock==2
    welcomeText2(screenData);
else
    welcomeText3(screenData);
end
fixationCross(ITI, screenData);


% Encoding phase loop
for iTrial = startIdx:endIdx
    stimInd = iTrial;
    StimulusSet = StimulusSet;
    image = StimulusSet(stimInd).rgbImage_uint8;
    dstRect = StimulusSet(stimInd).dstRect;
    % image = StimulusSet(stimInd).rgbImage_uint8;
    % dstRect = StimulusSet(stimInd).dstRect;
    encodingDisp(image, dstRect, obj_duration, screenData);
    fixationCross(ISI, screenData);
end

endingText(screenData);


% ------ Execution ends here, functions below ------



function welcomeText1(screenData)
    window = screenData.window;    
    DrawFormattedText(window, ['\nWelcome to the first block of the experiment. Please read the instructions for each part carefully.' ...
        '\n\nIn this part, you will see 12 different scenes. Please try to memorize the scenes to be tested in the next phases.' ...
        '\n\nIt will start when you press the space button.'], 'center', screenData.yPos, [0, 0, 0]);
        
    Screen('Flip', window);
    
    SPACE = KbName('Space');
    WaitSecs(2);
    [~, keyCode] = KbWait();
    while keyCode(SPACE) == 0
        [~, keyCode] = KbWait();
    end
end
function welcomeText2(screenData)
    window = screenData.window;    
    DrawFormattedText(window, ['\nWelcome to the second block of the experiment. Please read the instructions for each part carefully.' ...
        '\n\nIn this part, you will see 12 different scenes. Please try to memorize the scenes to be tested in the next phases.' ...
        '\n\nIt will start when you press the space button.'], 'center', screenData.yPos, [0, 0, 0]);
        
    Screen('Flip', window);
    
    SPACE = KbName('Space');
    WaitSecs(2);
    [~, keyCode] = KbWait();
    while keyCode(SPACE) == 0
        [~, keyCode] = KbWait();
    end
end
function welcomeText3(screenData)
    window = screenData.window;    
    DrawFormattedText(window, ['\nWelcome to the third block of the experiment. Please read the instructions for each part carefully.' ...
        '\n\nIn this part, you will see 12 different scenes. Please try to memorize the scenes to be tested in the next phases.' ...
        '\n\nIt will start when you press the space button.'], 'center', screenData.yPos, [0, 0, 0]);
        
    Screen('Flip', window);
    
    SPACE = KbName('Space');
    WaitSecs(2);
    [~, keyCode] = KbWait();
    while keyCode(SPACE) == 0
        [~, keyCode] = KbWait();
    end
end

function encodingDisp(image, dstRect, encodingTime, screenData)

    window = screenData.window; 

    % Make new texture
    imageTexture = Screen('MakeTexture', window, image);
    
    % Draw texture
    Screen('DrawTexture', window, imageTexture, [], dstRect);

    Screen('Flip', window);
    WaitSecs(encodingTime);

end

function endingText (screenData)
    window = screenData.window;
    % Ending block
    DrawFormattedText(window, sprintf('Encoding phase is over.\nPlease press the spacebar to continue.'), 'center', screenData.yPos, [0, 0, 0]);  % Siyah renk
    Screen('Flip', window);
    KbWait;
end




