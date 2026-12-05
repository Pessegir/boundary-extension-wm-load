
% Parameters
%ISI
ISI = 1;
ITI = 1.5;


surpriseTest = struct('response', [], 'RT', [], 'imageID', '');


disp("surpriseTest");
welcomeText(screenData, xCenter, yCenter);
fixationCross(ITI, screenData);

randOrder = randperm(length(StimulusSet)); 
StimulusSet = StimulusSet(randOrder);


% Encoding phase loop
for iTrial = 1:length(StimulusSet)
    stimInd = iTrial;
    image = StimulusSet(stimInd).rgbImage_uint8;
    dstRect = StimulusSet(stimInd).dstRect;
    [response, rt] = surpriseTestDisp(image, dstRect, screenData);
    fixationCross(ISI, screenData);


    surpriseTest(iTrial).response = response;
    surpriseTest(iTrial).RT = rt;
    surpriseTest(iTrial).imageID = StimulusSet(iTrial).ID;
end

endingText(screenData);

save(['sbj' num2str(SbjNo) '_surpriseTest.mat'], 'surpriseTest');


% ------ Execution ends here, functions below ------



function welcomeText(screenData, xCenter, yCenter)
    window = screenData.window;

    DrawFormattedText(window, ['\nWelcome to the final part of the experiment!' ...
        '\n\nSurprise Task:' ...
        '\n\nYou will now see the same images again.' ...
        '\n\nFor each image, decide whether it appears **closer** or **further** compared to how you originally learned it.' ...
        '\n\n- "Closer" means the image is zoomed in.' ...
        '\n- "Further" means the image is zoomed out.' ...
        '\n\nPress the SPACE key to begin.'], 'center', screenData.yPos, [0, 0, 0]);

    imageFolder_surpriseExample = fileparts(mfilename('fullpath'));  % example image not included, see README
    surpriseExample = imread(fullfile(imageFolder_surpriseExample, 'surpriseTest_example.png'));
    
    surpriseExample_tex = Screen('MakeTexture', window, surpriseExample);    
    % Draw texture

    % Get size of the image texture
    [imageHeight, imageWidth, ~] = size(surpriseExample);
    baseRect = [0 0 imageWidth imageHeight];
    
    % Center the texture at (xCenter, yCenter + 100)
    dstRect = CenterRectOnPointd(baseRect, xCenter, yCenter + 300);
    
    % Draw the texture at the specified location
    Screen('DrawTexture', window, surpriseExample_tex, [], dstRect);
    
    Screen('Flip', window);  
  
    SPACE = KbName('Space');
    WaitSecs(2);
    [~, keyCode] = KbWait();
    while keyCode(SPACE) == 0
        [~, keyCode] = KbWait();
    end
end


function [response, rt] = surpriseTestDisp(image, dstRect, screenData)

    window = screenData.window; 
    xCenter = screenData.center(1);
    yCenter = screenData.center(2);
    grey = screenData.grey;
    black = screenData.black;

    % Make texture
    imageTexture = Screen('MakeTexture', window, image);

    % Draw image
    Screen('DrawTexture', window, imageTexture, [], dstRect);

    % Draw scale labels and options
    scaleY = yCenter + 250;  % position below the image
    scaleX = linspace(xCenter - 200, xCenter + 200, 5);

    for i = 1:5
        DrawFormattedText(window, num2str(i), scaleX(i), scaleY, [0 0 0]);
    end

    % Update: position 'very close' to the left of 1, and 'very far' to the right of 5
    DrawFormattedText(window, 'Closer', scaleX(1) - 120, scaleY, [0 0 0]);  % more to the left
    DrawFormattedText(window, 'Further', scaleX(end) + 40, scaleY, [0 0 0]);   % more to the right

    Screen('Flip', window);

    % Wait for key press (1–5) and record RT (with 5 second timeout)
    rtStart = GetSecs;
    validKeys = KbName({'1!','2@','3#','4$','5%'});  % Handles standard number row keys
    response = NaN;
    rt = NaN;
    maxWait = 6;

    while true
        [keyIsDown, secs, keyCode] = KbCheck;

        if (secs - rtStart) > maxWait
            Screen('FillRect', window, grey);
            feedback_correct = 'Please reply faster!';
            DrawFormattedText(window, feedback_correct, 'center', 'center', black);
            Screen('Flip', window);
            WaitSecs(1);
            break;
        end

        if keyIsDown
            pressedKey = find(keyCode);
            if ismember(pressedKey, validKeys)
                response = find(validKeys == pressedKey);
                rt = secs - rtStart;
                break;
            end
        end
    end
end

function endingText (screenData)
    window = screenData.window;
    % Ending block
    DrawFormattedText(window, sprintf('Surprise test is over.\nPlease press the spacebar to escape.'), 'center', screenData.yPos, [0, 0, 0]);  % Siyah renk
    Screen('Flip', window);
    KbWait;
end




