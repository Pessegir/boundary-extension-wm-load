
validKeys = [KbName('1!'), KbName('2@'), KbName('3#'), KbName('4$')];
% Load intro and practice textures
MRT_intro_tex = Screen('MakeTexture', window, MRT_intro);
MRT_practice_tex = Screen('MakeTexture', window, MRT_practice);

KbName('UnifyKeyNames')
Space= KbName('Space');

Screen('FillRect', window, grey);
Screen('Flip', window);
WaitSecs(1);

  
% Welcome screen
DrawFormattedText(window, 'Welcome to the Mental Rotation Task.\n\nPress SPACE to see the instructions.', 'center', 'center', [255 255 255]);
Screen('Flip', window);
while true
    [~, keyCode] = KbWait();
    if keyCode(Space)
        break;
    end
end

Screen('FillRect', window, grey);
Screen('Flip', window);
WaitSecs(1);

Screen('DrawTexture', window, MRT_intro_tex, [], []);
DrawFormattedText(window, 'Please read the instructions carefully.\n\nPress SPACE to continue.', 'center', windowRect(4) - 100, [255 255 255]);
Screen('Flip', window);

[~, keyCode] = KbWait();
while true
    [~, keyCode] = KbWait();
    if keyCode(Space)
        break;
    end
end

% while keyCode(Space) == 0
%     [~, keyCode] = KbWait();
%     if keyCode(Space)
%         confirmText = 'Are you sure you understood the instructions? (Y/N)';
%         DrawFormattedText(window, confirmText, 'center', 'center', [255 255 255]);
%         Screen('Flip', window);
% 
%         KbReleaseWait;  % Wait for key release first (prevents accidental confirm)
% 
%         while true
%             [~, ~, keyCodeConfirm] = KbCheck(-1);
%             if keyCodeConfirm(KbName('y'))
%                 commandwindow;
%                 WaitSecs(1);
%                 return
%             elseif keyCodeConfirm(KbName('n'))
%                 break  % Just go back to the main loop
%             end
%         end
%     end
% end

Screen('FillRect', window, grey);
Screen('Flip', window);
WaitSecs(1);

Screen('DrawTexture', window, MRT_practice_tex, [], []);
DrawFormattedText(window, 'Please read the instructions carefully and practice those examples\nPress SPACE to start.', 'center', windowRect(4) - 100, [255 255 255]);
Screen('Flip', window);
% [~, keyCode] = KbWait();
% 
% while keyCode(Space) == 0
%     [~, keyCode] = KbWait();
%     if keyCode(Space)
%         confirmText = 'Are you sure you understood the instructions? (Y/N)';
%         DrawFormattedText(window, confirmText, 'center', 'center', [255 255 255]);
%         Screen('Flip', window);
% 
%         KbReleaseWait;  % Wait for key release first (prevents accidental confirm)
% 
%         while true
%             [~, ~, keyCodeConfirm] = KbCheck(-1);
%             if keyCodeConfirm(KbName('y'))
%                 commandwindow;
%                 WaitSecs(1);
%                 return
%             elseif keyCodeConfirm(KbName('n'))
%                 break  % Just go back to the main loop
%             end
%         end
%     end
% end

[~, keyCode] = KbWait();
while true
    [~, keyCode] = KbWait();
    if keyCode(Space)
        break;
    end
end

Screen('FillRect', window, grey);
Screen('Flip', window);
WaitSecs(1);

startTime_MRT = GetSecs();
% Loop through 12 trials
for trial = startIdx:endIdx
    currentTime_MRT = GetSecs();
    timeLimit = currentTime_MRT - startTime_MRT;
    if timeLimit < 180
        % Load image & texture
        rgbImage = StimulusSet_MRT(trial).image;
        rgbUint8 = im2uint8(rgbImage);
        texture = Screen('MakeTexture', window, rgbUint8);
        
        % --- First Response ---
        Screen('DrawTexture', window, texture, [], []);
        qNumber = sprintf('Question %d:',trial);
        DrawFormattedText(window, qNumber, 'center', yCenter - 300, [255 255 255]);
        options1 = {'1', '2', '3', '4'};
        options1_ = {'1!', '2@', '3#', '4$'};
        optionStr1 = strjoin(options1, '     ');
        optionText1 = ['Choose the first option \n\n' optionStr1];
        DrawFormattedText(window, optionText1, 'center', windowRect(4) - 100, [255 255 0]);
        Screen('Flip', window);
        [response1, rt1] = wait_for_number(options1_);
        response1_digit = response1(1);  % Extract just the number part (e.g., '1' from '1!')
    
        % --- Second Response ---
        Screen('DrawTexture', window, texture, [], []);
        DrawFormattedText(window, qNumber, 'center', yCenter - 300, [255 255 255]);
        % Remove the previously selected response
        options2 = setdiff({'1', '2', '3', '4'}, response1_digit);  % Exclude response1
        options2_ = setdiff({'1!', '2@', '3#', '4$'}, response1);
        optionStr2 = strjoin(options2, '     ');
        optionText2 = ['Choose the second option \n\n' optionStr2];
        DrawFormattedText(window, optionText2, 'center', windowRect(4) - 100, [255 255 0]);
        Screen('Flip', window);
        [response2, rt2] = wait_for_number(options2_);
        response2_digit = response2(1);  % Extract just the number part (e.g., '1' from '1!')

        % Save data
        imageID = StimulusSet_MRT(trial).imageID;
        MRT_data(trial).image_number = imageID;
        MRT_data(trial).response1 = str2double(response1_digit);
        MRT_data(trial).response2 = str2double(response2_digit);
        MRT_data(trial).rt1 = rt1;
        MRT_data(trial).rt2 = rt2;
    else
            % Save data
        imageID = StimulusSet_MRT(trial).imageID;
        MRT_data(trial).image_number = imageID;
        MRT_data(trial).response1 = NaN;
        MRT_data(trial).response2 = NaN;
        MRT_data(trial).rt1 = NaN;
        MRT_data(trial).rt2 = NaN;
    end

end


% Thank you screen
save(['sbj' num2str(SbjNo) '_MRT_data.mat'], 'MRT_data');

Screen('FillRect', window, grey);
DrawFormattedText(window, ['Thank you! Time is up!' ...
    '\n\nThis is the end of Block ' num2str(iBlock) '.' ...
    '\n' num2str(3 - iBlock) ' block(s) remaining.' ...
    '\n\nYou can rest a few minutes here.' ...
    '\n\n\nPress space to continue to the experiment.'], ...
    'center', screenData.yPos, [0, 0, 0]);
Screen('Flip', window);
KbStrokeWait;


function [response, rt] = wait_for_number(validKeys)
    response = '';
    tStart = GetSecs;
    while true
        [keyIsDown, tEnd, keyCode] = KbCheck;
        for k = 1:length(validKeys)
            if keyCode(KbName(validKeys{k}))
                response = validKeys{k};
                rt = tEnd - tStart;
                KbReleaseWait;  % Wait for key release first (prevents accidental confirm)
                return;
            end
        end
    end
end

