% Busenur & Nurullah May 2025
% Note:  change the line 216 before the real exp accuracy = 1; %0 olarak değiştir. Şimdi deneme olsun diye hep accuracy 1 olarak kaydedilecek
%% Parameters
nTrials = 36; % 12 images x 3 times
maxTrials = 300;
numImages = 12;
numSteps = 128;
saturation = 0;
satWheelRadius = screenXpixels/4.5;
%duration
feedbackDuration= 1;
obj_duration = 2; 
saturation_duration = 4;
%ISI
ISI = 1;
%ITI
ITI = 1;
ifi = screenData.ifi;


%%
%Trial loop parameters
nCorrectPerImage = zeros(1, numImages);  % 12 görsel için sıfırlı sayaç
requiredCorrect = 3;  

totalTrials = 0;  

SaturationTest_Resp = {'imageID', 'response', 'targetSat', 'accuracy', 'deviationRate', 'RT'};

disp("saturationTesting_phase2");

DrawFormattedText(window, [
    '\n\nWelcome to the next task. You will now see the same images again, following a brief test screen.' ...
    '\n\nYour job is to select the correct saturation level using the saturation wheel.' ...
    '\n\n\nPlease wait for the system to update...'], ...
    'center', screenData.yPos, [0, 0, 0]);  % Black text
Screen('Flip', window);

[textures, textureTargetIndex]= createTextures(numImages, startIdx, endIdx, numSteps, StimulusSet, screenData);
WaitSecs(0.5);
DrawFormattedText(window, [
    '\n\nWelcome to the next task. You will now see the same images again, following a brief test screen.' ...
    '\n\nYour job is to select the correct saturation level using the saturation wheel.'], ...
    'center', screenData.yPos, [0, 0, 0]);  % Black text

DrawFormattedText(window, '\n\n\n\n\n\n\n\n Now you can press the spacebar to start.','center', screenData.yPos, [1, 0, 0]);  % Black text
Screen('Flip', window);

SPACE = KbName('Space');
WaitSecs(1);
[~, keyCode] = KbWait();
while keyCode(SPACE) == 0
    [~, keyCode] = KbWait();
end



%% Main Loop

%% we need to add fix numbers of shown let 's say 3 times
while any(nCorrectPerImage < requiredCorrect)
    totalTrials = totalTrials + 1;
    
    % Hala 4'e ulaşmamış görsellerden seç
    availableImages = find(nCorrectPerImage < requiredCorrect);
    idx = availableImages(randi(length(availableImages)));
    
    % ITI
    fixationCross(ITI, screenData);
    
    % Saturation Test çağır
    saturationTestOutput = saturationTest(startIdx, ISI, saturation_duration, obj_duration, feedbackDuration, ifi, StimulusSet, numSteps, textures, idx, satWheelRadius, screenData, textureTargetIndex);
    
    % ITI tekrar
    fixationCross(ITI, screenData);
    
    % Sayaç güncelle
    if saturationTestOutput.accuracy == 1
        nCorrectPerImage(idx) = nCorrectPerImage(idx) + 1;
    else
        nCorrectPerImage(idx) = 0;  % yanlışsa sıfırla
    end

    % Save
     SaturationTest_Resp = [SaturationTest_Resp; {saturationTestOutput.imageID, saturationTestOutput.response, saturationTestOutput.targetSat, saturationTestOutput.accuracy, saturationTestOutput.deviationRate, saturationTestOutput.RT}];
    
    % (isteğe bağlı) Max trial sayısı varsa kır
    if totalTrials >= maxTrials
        disp('Max trial sayısına ulaşıldı, döngü durdu.');
        break
    end
end

textOfEndingBlock(screenData);

data(iBlock).SaturationTest_Resp = SaturationTest_Resp;


%% --------Functions----

function [textures, textureTargetIndex]= createTextures(numImages, startIdx, endIdx, numSteps, StimulusSet, screenData)
        window = screenData.window;

        % Initialize textures as a 2D cell array
        textures = cell(numImages, numSteps);
        textureTargetIndex = zeros(1,numImages); 
        
        for imgIdx = startIdx:endIdx
            hsvImage = StimulusSet(imgIdx).hsvImage;
            randSatRange = 1 + (4-1) * rand(1);
        
            for satIdx = 1:numSteps
                
                satLevel = (satIdx - 1) / (numSteps - 1) * randSatRange;  % maps 0 → 2
                hsvMod = hsvImage;
                hsvMod(:,:,2) = hsvImage(:,:,2) * satLevel;
                hsvMod(:,:,2) = min(hsvMod(:,:,2), 1);
                
                rgbMod = hsv2rgb(hsvMod);
                rgbUint8 = im2uint8(rgbMod);
                
                % Store texture handle
                textures{imgIdx, satIdx} = Screen('MakeTexture', window, rgbUint8);
            end
            textureTargetIndex(imgIdx) = round(numSteps / randSatRange);
        end

end


function [saturationTestOutput] = saturationTest(startIdx, ISI, saturation_duration, obj_duration, feedbackDuration, ifi, StimulusSet, numSteps, textures, imageIndex, satWheelRadius, screenData, textureTargetIndex)
        
        imageIndex = imageIndex+startIdx-1;

        window = screenData.window;
        xCenter = screenData.center(1);
        yCenter = screenData.center(2);
        windowRect = screenData.windowRect;
        pauseKey = screenData.P;
        ESC = screenData.ESC;
        grey = screenData.grey;
        dstRect = StimulusSet(imageIndex).dstRect;
        black = screenData.black;
        imageID = StimulusSet(imageIndex).ID;


        targetTexture = textures{imageIndex, textureTargetIndex(imageIndex)};
        % textureImage = textureTargetIndex(imageIndex);
        Screen('DrawTexture', window, targetTexture, [], dstRect);
        [~, obj_onset] = Screen('Flip', window);
        WaitSecs('UntilTime', obj_onset + obj_duration - 0.5*ifi);

        Screen('FillRect', window, grey);
        fixCrossDimPix = 10; % size of the arms of our fixation cross
        allCoords = [[-fixCrossDimPix fixCrossDimPix 0 0];[0 0 -fixCrossDimPix...
            fixCrossDimPix]]; % Coordinates for the fixation cross
        lineWidthPix = 3; % line width for our fixation cross

        % Showing Fixation Cross  (random time: using interStimInterval_pBlock_pTrial)
        Screen('DrawLines', screenData.window, allCoords, lineWidthPix, screenData.black, screenData.center, 2); % Draw fixation cross
        [~, ISI_onset] = Screen('Flip', window);
        WaitSecs('UntilTime', ISI_onset + ISI - 0.5*ifi);


            % --- Color Wheel and Mouse Movement Section ---
      satWheelRect = CenterRect([0 0 satWheelRadius*2 satWheelRadius*2], windowRect);

      Screen('FrameOval', window, [128,128,128], satWheelRect);

      SetMouse(xCenter,yCenter,window);
      
      angleOffset = rand() * 360;  % random rotation
      buttons = [];
      oldIndex = 1;
      firstTime = GetSecs();
      timeout = 0;
      while ~any(buttons) 
          [curX, curY, buttons] = GetMouse(window);
          curAngle = GetPolarCoordinates(curX,curY,xCenter,yCenter);

          % Apply offset → rotate coordinate system
          adjustedAngle = curAngle - angleOffset;
          if adjustedAngle < 0
              adjustedAngle = adjustedAngle + 360;
          end

          % Map adjusted angle → index
          index = round(adjustedAngle / 360 * (numSteps-1)) + 1;
          index = max(1, min(numSteps, index));

    
          if index ~= oldIndex
              Screen('FrameOval', window, [128 128 128], satWheelRect);
              [dotX1, dotY1] = polar2xy(curAngle,satWheelRadius-5,xCenter,yCenter);
              [dotX2, dotY2] = polar2xy(curAngle,satWheelRadius+20,xCenter,yCenter);
              Screen('DrawLine', window, [0 0 0], dotX1, dotY1, dotX2, dotY2, 4);
              texture = textures{imageIndex, index};
              Screen('DrawTexture', window, texture, [], dstRect);
              Screen('Flip', window)

              oldIndex = index;
          end

          curTime = GetSecs(); 
          if curTime > firstTime + saturation_duration
              timeout = 1;
              break
          end
          % quit key
          [~,~,keys]=KbCheck;
          if keys(KbName('q'))
              break;
          end
      end


      startTime = GetSecs;  % Record the time at loop start

      % Wait up to 1 second for mouse release
      while any(buttons)
          [~,~,buttons] = GetMouse(window);

          % If 1 second has passed, break to show feedback
          if GetSecs - startTime > 1
              break;
          end
      end

      % If still holding after timeout, show warning and wait until release
      if any(buttons)
          feedback_release = 'Please release the mouse button!';
          DrawFormattedText(window, feedback_release, 'center', 'center', black);
          Screen('Flip', window);

          % Now wait until mouse is released
          while any(buttons)
              [~,~,buttons] = GetMouse(window);
              WaitSecs(0.01);  % Small pause to reduce CPU load
          end
      end
      finishedTime = GetSecs();
      % This loop waits for the user to release all mouse buttons after a click
      % before proceeding to the next image.
      targetSat = textureTargetIndex(imageIndex);
           %% Feedback
      Screen('FillRect', window, grey);
      response = index;  
      RT = finishedTime - firstTime;
      if timeout == 1
          accuracy = NaN;
          deviationRate = NaN;
          feedback_correct = 'Please reply faster!';
          DrawFormattedText(window, feedback_correct, 'center', 'center', black);
      elseif abs(response - targetSat) < numSteps/100*20
          accuracy = 1;
          deviationRate = round(abs(response - targetSat)/numSteps*100);
          feedback_correct = 'Correct!';
          DrawFormattedText(window, feedback_correct, 'center', 200, black);
          Screen('DrawTexture', window, targetTexture, [], dstRect);
      else
          accuracy = 0; %0 olarak değiştir. Şimdi deneme olsun diye hep accuracy 1 olarak kaydedilecek
          deviationRate = round(abs(response - targetSat)/numSteps*100);
          feedbackText = [...
              'Incorrect' ...
              '\n Deviation: ' num2str(deviationRate) '%'];
          DrawFormattedText(window, feedbackText, 'center', 200, black);
          % texture = textureTargetIndex(imageIndex);
          % Screen('DrawTexture', window, textureImage, [], dstRect);
          Screen('DrawTexture', window, targetTexture, [], dstRect);
      end

      [~, feedback_onset] = Screen('Flip', window);
      pauseScreen = '\nYou paused the experiment, please try not to wait here much!\nIf you think there is a problem, please contact with the experimenters.\n\n Nurullah Ertaş | Phone Number: +90 542 388 02 37\n\nIf not, the experiment will continue when you press the space';

      while (GetSecs - feedback_onset) < 1
          [keyIsDown, ~, keyCode] = KbCheck(-1);

          if keyCode(pauseKey)
              % Pause routine
              DrawFormattedText(window, pauseScreen, 'center', 'center', [255 255 255]);
              Screen('Flip', window);
              WaitSecs(0.3);
              KbStrokeWait;

          elseif keyCode(ESC)
              % Ask for confirmation
              confirmText = 'Are you sure you want to quit? (Y/N)';
              DrawFormattedText(window, confirmText, 'center', 'center', [255 255 255]);
              Screen('Flip', window);

              KbReleaseWait;  % Wait for key release first (prevents accidental confirm)

              while true
                  [~, ~, keyCodeConfirm] = KbCheck(-1);
                  if keyCodeConfirm(KbName('y'))
                      commandwindow;
                      WaitSecs(1);
                      sca;
                      return
                  elseif keyCodeConfirm(KbName('n'))
                      break  % Just go back to the main loop
                  end
              end
          end
      end

      Screen('FillRect', window, grey);
      [~,feedback_onset] = Screen('Flip', window);
      WaitSecs('UntilTime', feedback_onset + feedbackDuration- 0.5*ifi);

        saturationTestOutput = {};
        saturationTestOutput.imageID = imageID;
        saturationTestOutput.response = index;
        saturationTestOutput.targetSat= targetSat;
        saturationTestOutput.accuracy = accuracy;
        saturationTestOutput.deviationRate= deviationRate;
        saturationTestOutput.RT=RT;


    function [angle, radius] = GetPolarCoordinates(h,v,centerH,centerV)
        % get polar coordinates
        hdist   = h-centerH;
        vdist   = v-centerV;
        radius    = sqrt(hdist.*hdist + vdist.*vdist)+eps;

        % determine angle using cosine (hyp will never be zero)
        angle = acos(hdist./radius)./pi*180;

        % correct angle depending on quadrant
        angle(hdist == 0 & vdist > 0) = 90;
        angle(hdist == 0 & vdist < 0) = 270;
        angle(vdist == 0 & hdist > 0) = 0;
        angle(vdist == 0 & hdist < 0) = 180;
        angle(hdist < 0 & vdist < 0)=360-angle(hdist < 0 & vdist < 0);
        angle(hdist > 0 & vdist < 0)=360-angle(hdist > 0 & vdist < 0);


    end

% ----------------------------------------------------------
    function [x, y] = polar2xy(angle,radius,centerH,centerV)
        x = round(centerH + radius.*cosd(angle));
        y = round(centerV + radius.*sind(angle));
    end

end


function textOfEndingBlock(screenData)
    window = screenData.window;
    DrawFormattedText(window, sprintf('\nSaturation Testing phase is over.\n\nPlease rest 1 or 2 minutes and then press the spacebar to continue to the next part.'), ...
        'center', screenData.yPos, [0, 0, 0]);  % Siyah renk

    Screen('Flip', window);

    SPACE = KbName('Space');
    WaitSecs(2);
    [~, keyCode] = KbWait();
    while keyCode(SPACE) == 0
        [~, keyCode] = KbWait();
    end
end



